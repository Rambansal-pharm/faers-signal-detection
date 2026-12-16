# 02_clean.R
# Turn the record-level sample into an analysable table, and write down every
# decision taken on the way.
#
# This is the script that matters in an interview. Anyone can call a function
# that returns a PRR. What separates a candidate is knowing what the data does
# wrong and what you did about it. Every filter below appends a line to
# data/processed/cleaning_log.csv so the report can state exactly how many
# records each decision removed.

library(dplyr)
library(purrr)
library(tidyr)
library(stringr)

source("R/config.R")

records <- readRDS("data/raw/records.rds")
message("Loaded ", length(records), " raw records")

# ---- The decision log --------------------------------------------------------
cleaning_log <- tibble(
  step = character(), decision = character(),
  records_before = integer(), records_after = integer(), net_change = integer()
)

log_step <- function(log, step, decision, before, after) {
  bind_rows(log, tibble(
    step = step, decision = decision,
    records_before = before, records_after = after,
    net_change = after - before
  ))
}

# ---- Flatten the nested JSON -------------------------------------------------
# Each FAERS report is a nested object: one report, many drugs, many reactions.
# safetyreportid is the report identifier; keep it on every row so rows can be
# traced back and counted correctly.
flatten_report <- function(r) {
  reactions <- map_chr(r$patient$reaction %||% list(),
                       ~ .x$reactionmeddrapt %||% NA_character_)

  drugs <- map(r$patient$drug %||% list(), function(d) {
    list(
      drug_name      = d$medicinalproduct %||% NA_character_,
      generic_name   = d$openfda$generic_name[[1]] %||% NA_character_,
      characterisation = d$drugcharacterization %||% NA_character_,
      indication     = d$drugindication %||% NA_character_
    )
  })

  tibble(
    safetyreportid   = r$safetyreportid %||% NA_character_,
    receivedate      = r$receivedate %||% NA_character_,
    serious          = r$serious %||% NA_character_,
    seriousnessdeath = r$seriousnessdeath %||% NA_character_,
    seriousnesshospitalization = r$seriousnesshospitalization %||% NA_character_,
    seriousnesslifethreatening = r$seriousnesslifethreatening %||% NA_character_,
    seriousnessdisabling        = r$seriousnessdisabling %||% NA_character_,
    seriousnesscongenitalanomali = r$seriousnesscongenitalanomali %||% NA_character_,
    seriousnessother = r$seriousnessother %||% NA_character_,
    patient_age      = r$patient$patientonsetage %||% NA_character_,
    patient_sex      = r$patient$patientsex %||% NA_character_,
    country          = r$primarysource$reportercountry %||% NA_character_,
    qualification    = r$primarysource$qualification %||% NA_character_,
    reactions        = list(reactions),
    drugs            = list(drugs)
  )
}

df <- map_dfr(records, flatten_report)
n0 <- nrow(df)
cleaning_log <- log_step(cleaning_log, "load",
                         "Flattened nested JSON to one row per report",
                         n0, n0)

# ---- Decision 1: duplicate reports -------------------------------------------
# WHY: the same event reaches FDA through several routes. A patient tells the
# manufacturer, the manufacturer submits, the patient also submits directly,
# and a follow-up arrives later with new information. Each becomes a record.
# Counting them all inflates cell `a` and manufactures a signal.
#
# WHAT WE DO: keep the latest version of each safetyreportid. This catches exact
# duplicates and follow-ups, but NOT the harder case: genuinely distinct report
# IDs describing the same underlying event, which needs probabilistic matching
# on age, sex, country, onset date and reaction set. State that limitation
# rather than pretending it is solved.
before <- nrow(df)
df <- df |>
  arrange(safetyreportid, desc(receivedate)) |>
  distinct(safetyreportid, .keep_all = TRUE)
cleaning_log <- log_step(cleaning_log, "deduplicate",
  "Kept latest record per safetyreportid. Cross-ID duplicates NOT resolved.",
  before, nrow(df))

# ---- Decision 2: primary suspect only ----------------------------------------
# WHY: drugcharacterization marks each drug as 1 = suspect, 2 = concomitant,
# 3 = interacting. A patient on eight medicines generates one report, and the
# event is attributed to the suspect, not to everything in the list. Counting
# concomitant drugs makes every commonly co-prescribed medicine look causal.
#
# WHAT WE DO: keep reports where the study drug is a SUSPECT drug.
is_suspect_drug <- function(drug_list, target) {
  any(map_lgl(drug_list, function(d) {
    name_match <- str_detect(str_to_lower(d$generic_name %||% ""), str_to_lower(target)) |
                  str_detect(str_to_lower(d$drug_name %||% ""),    str_to_lower(target))
    suspect <- (d$characterisation %||% "") %in% c("1", "3")
    isTRUE(name_match) && isTRUE(suspect)
  }))
}

before <- nrow(df)
df <- df |> filter(map_lgl(drugs, is_suspect_drug, target = DRUG))
cleaning_log <- log_step(cleaning_log, "primary_suspect",
  "Kept reports where the study drug is suspect (characterisation 1) or interacting (3).",
  before, nrow(df))

# ---- Decision 3: missing demographics ----------------------------------------
# WHY: age and sex are missing in a large share of reports. The temptation is
# to drop incomplete records. Resist it: missingness in FAERS is not random,
# consumer reports carry less detail than clinician reports, and dropping them
# biases the sample towards professionally reported cases.
#
# WHAT WE DO: keep them, flag them, report the missingness rate. Only the
# stratified sub-analyses exclude them, and those say so.
df <- df |>
  mutate(
    patient_age = suppressWarnings(as.numeric(patient_age)),
    patient_sex = recode(patient_sex, "1" = "Male", "2" = "Female",
                         .default = NA_character_),
    missing_age = is.na(patient_age),
    missing_sex = is.na(patient_sex),
    # Ages above 120 are data entry errors, not centenarians
    patient_age = if_else(patient_age > 120 | patient_age < 0,
                          NA_real_, patient_age)
  )

cleaning_log <- log_step(cleaning_log, "demographics",
  sprintf("Retained records with missing demographics. Age missing %.1f%%, sex missing %.1f%%. Implausible ages set to NA.",
          100 * mean(df$missing_age), 100 * mean(df$missing_sex)),
  nrow(df), nrow(df))

# ---- Decision 4: reporter qualification --------------------------------------
# WHY: qualification 1-3 are health professionals, 5 is a consumer. Consumer
# reports are not worthless, but they carry less diagnostic certainty. A
# sensitivity analysis restricted to professional reports tells you whether the
# signal survives.
#
# WHAT WE DO: keep everything, tag the source, and run the sensitivity analysis
# in 03_analysis.R rather than silently filtering here.
df <- df |>
  mutate(reporter_type = case_when(
    qualification %in% c("1", "2", "3") ~ "Health professional",
    qualification == "4"                ~ "Lawyer",
    qualification == "5"                ~ "Consumer",
    TRUE                                ~ "Unknown"
  ))

# ---- Decision 5: seriousness -------------------------------------------------
# Derive the regulatory seriousness criteria into readable columns. These are
# the ICH criteria that determine the reporting clock, and the case narratives
# in docs/case-examples/ are assessed against them.
df <- df |>
  mutate(
    serious_flag = serious == "1",
    seriousness_criteria = pmap_chr(
      list(seriousnessdeath, seriousnesshospitalization,
           seriousnesslifethreatening, seriousnessdisabling,
           seriousnesscongenitalanomali, seriousnessother),
      function(death, hosp, life, disab, congen, other) {
        criteria <- c(
          "Death"                    = identical(death,  "1"),
          "Hospitalisation"          = identical(hosp,   "1"),
          "Life-threatening"         = identical(life,   "1"),
          "Disabling"                = identical(disab,  "1"),
          "Congenital anomaly"       = identical(congen, "1"),
          "Other medically significant" = identical(other, "1")
        )
        if (!any(criteria)) "Non-serious" else paste(names(criteria)[criteria], collapse = "; ")
      }
    )
  )

# ---- Decision 6: one row per reaction ----------------------------------------
# Reports carry several reaction terms. Unnesting gives one row per report-
# reaction pair, which is the unit disproportionality counts over. Note that
# this means a report with six reactions contributes to six event counts: that
# is correct, and it is why cell counts do not sum to the report total.
df_long <- df |>
  select(-drugs) |>
  unnest_longer(reactions, values_to = "event") |>
  filter(!is.na(event)) |>
  mutate(event = str_to_upper(str_trim(event)))

cleaning_log <- log_step(cleaning_log, "unnest_reactions",
  "Expanded to one row per report-reaction pair. Reports contribute to multiple event counts by design.",
  nrow(df), nrow(df_long))

# ---- Save --------------------------------------------------------------------
dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
saveRDS(df, "data/processed/reports_clean.rds")
saveRDS(df_long, "data/processed/reports_long.rds")
write.csv(cleaning_log, "data/processed/cleaning_log.csv", row.names = FALSE)

message("\nCleaning log:")
print(as.data.frame(cleaning_log))
message("\n", nrow(df), " reports retained, ", nrow(df_long), " report-reaction rows.")
message("Paste the log into docs/cleaning-decisions.md before writing the report.")
