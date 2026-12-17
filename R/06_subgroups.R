# 06_subgroups.R
# Subgroup SDR analysis by age band and reporting region, and the masking check.
#
# GVP Module IX Addendum I reports that subgroup analysis consistently
# outperformed stratification, and names age and reporting region as the most
# promising subgrouping variables. It also describes masking: an SDR that
# subgrouping would expose but whole-database screening misses, because the
# subgroup's excess is diluted by everyone else.
#
# This script answers one question. Does any drug-event pair cross threshold in
# a subgroup while staying below it overall?

source("R/config.R")
source("R/disproportionality.R")
if (!exists("count_reports")) source("R/01_fetch.R")

library(dplyr)
library(purrr)

# ---- Subgroup query fragments ------------------------------------------------
# Age is held in patient.patientonsetage with a separate unit field. Only
# unit 801 (years) is counted; reports in months or days would otherwise be
# read as if they were years, which would put an 11-month-old in the adult band.
age_query <- function(lo, hi) {
  and_all(
    sprintf("patient.patientonsetage:[%d TO %d]", lo, hi),
    "patient.patientonsetageunit:801"
  )
}

region_query <- function(codes) {
  paste0("occurcountry:(", paste(sprintf('"%s"', codes), collapse = " OR "), ")")
}

# ---- Counts for one subgroup -------------------------------------------------
# Four counts per event, as for the whole database, but with the subgroup
# condition on every one of them. The subgroup is the universe here: d is the
# subgroup total, not the database total. Getting that wrong inflates every
# estimate.
subgroup_counts <- function(sub_name, sub_query) {
  key <- janitor::make_clean_names(sub_name)

  n_total <- count_reports(
    and_all(sub_query, date_filter()),
    cache_name = paste0("sg_", key, "_total")
  )
  n_drug <- count_reports(
    and_all(drug_query(DRUG), sub_query, date_filter()),
    cache_name = paste0("sg_", key, "_drug")
  )

  if (is.na(n_total) || n_total == 0) {
    warning("Subgroup '", sub_name, "' has no reports at all. ",
            "Check the query fragment before reading anything into this.",
            call. = FALSE)
    return(NULL)
  }

  map_dfr(EVENTS_OF_INTEREST, function(ev) {
    ek <- janitor::make_clean_names(ev)
    n_event <- count_reports(
      and_all(event_query(ev), sub_query, date_filter()),
      cache_name = paste0("sg_", key, "_event_", ek)
    )
    n_drug_event <- count_reports(
      and_all(drug_query(DRUG), event_query(ev), sub_query, date_filter()),
      cache_name = paste0("sg_", key, "_drug_event_", ek)
    )

    tibble(
      subgroup     = sub_name,
      event        = ev,
      n_total      = as.numeric(n_total),
      n_drug       = as.numeric(n_drug),
      n_event      = as.numeric(n_event %||% 0),
      n_drug_event = as.numeric(n_drug_event %||% 0)
    )
  })
}

# ---- Build every subgroup ----------------------------------------------------
message("Subgroup analysis: ", length(AGE_SUBGROUPS) + length(REGION_SUBGROUPS),
        " subgroups x ", length(EVENTS_OF_INTEREST), " events")

age_tbl <- imap_dfr(AGE_SUBGROUPS, function(band, nm) {
  subgroup_counts(paste0("age:", nm), age_query(band[[1]], band[[2]]))
})

region_tbl <- imap_dfr(REGION_SUBGROUPS, function(codes, nm) {
  subgroup_counts(paste0("region:", nm), region_query(codes))
})

subgroups <- bind_rows(age_tbl, region_tbl)

# ---- Disproportionality within each subgroup ---------------------------------
# The paediatric band gets the lower count threshold Addendum I recommends.
subgroup_results <- subgroups %>%
  mutate(
    rule_n = if_else(subgroup == "age:paediatric",
                     RULE_OF_N_PAEDIATRIC, RULE_OF_N),
    a = n_drug_event,
    b = n_drug - n_drug_event,
    c = n_event - n_drug_event,
    d = n_total - n_drug - n_event + n_drug_event
  )

stats <- pmap_dfr(
  list(subgroup_results$a, subgroup_results$b,
       subgroup_results$c, subgroup_results$d,
       subgroup_results$rule_n),
  function(a, b, c, d, rn) disproportionality(a, b, c, d, rule_of_n = rn,
                                              conf_level = CONF_LEVEL)
)

subgroup_results <- bind_cols(subgroup_results, stats) %>%
  mutate(
    sdr_evans = !is.na(prr) & prr >= PRR_THRESHOLD &
                a >= rule_n & !is.na(chi2_yates) & chi2_yates >= CHI2_THRESHOLD,
    sdr_ror   = !is.na(ror_lower) & ror_lower > 1,
    sdr_ic    = !is.na(ic025) & ic025 > 0,
    sdr_any   = sdr_evans | sdr_ror | sdr_ic
  )

# ---- Masking check -----------------------------------------------------------
# Compare each subgroup against the whole-database result for the same event.
# A pair flagged in a subgroup but not overall is the case Addendum I warns
# about: whole-database screening would have missed it.
overall <- readr::read_csv("data/processed/results.csv", show_col_types = FALSE)

# 03_analysis.R already decided these, so reuse its columns rather than
# re-deriving the thresholds here and risking the two drifting apart.
overall_flags <- overall %>%
  transmute(event = toupper(trimws(event)),
            overall_sdr = signals_fired > 0)

masking <- subgroup_results %>%
  mutate(event = toupper(trimws(event))) %>%
  left_join(overall_flags, by = "event") %>%
  mutate(
    overall_sdr = coalesce(overall_sdr, FALSE),
    masked = sdr_any & !overall_sdr,
    lost   = !sdr_any & overall_sdr
  )

dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
readr::write_csv(masking, "data/processed/subgroup_results.csv")

# ---- Report ------------------------------------------------------------------
masked_rows <- masking %>% filter(masked)

message("\n", strrep("-", 70))
if (nrow(masked_rows) == 0) {
  message("No masking found: nothing crossed threshold in a subgroup that did ",
          "not also cross it overall.")
  message("That is a result, not an absence of one. Report it.")
} else {
  message("MASKED pairs (flag in subgroup, not overall): ", nrow(masked_rows))
  for (i in seq_len(nrow(masked_rows))) {
    r <- masked_rows[i, ]
    message(sprintf("  %-22s %-34s a=%d  PRR=%.2f  ROR025=%.2f",
                    r$subgroup, r$event, as.integer(r$a),
                    r$prr %||% NA_real_, r$ror_lower %||% NA_real_))
  }
  message("\nEach needs clinical review before it means anything. A subgroup ",
          "SDR on a handful of reports is still a handful of reports.")
}
message(strrep("-", 70))
message("Written: data/processed/subgroup_results.csv")
