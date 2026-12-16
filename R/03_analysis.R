# 03_analysis.R
# Compute disproportionality for each drug-event pair, two independent ways,
# and apply the signal criteria.
#
# The two ways are deliberate. The hand-written formulas in disproportionality.R
# can be checked on paper. The pvda package is maintained by people at the
# WHO-UMC. If they disagree by more than rounding, something is wrong and you
# should find out what before putting a number in a report.

library(dplyr)
library(tidyr)

source("R/config.R")
source("R/disproportionality.R")

contingency <- read.csv("data/processed/contingency.csv", stringsAsFactors = FALSE)

# ---- Path 1: the hand-written formulas ---------------------------------------
results <- contingency |>
  rowwise() |>
  mutate(
    stats = list(disproportionality(a, b, c, d,
                                    rule_of_n = RULE_OF_N,
                                    conf_level = CONF_LEVEL))
  ) |>
  ungroup() |>
  unnest(stats, names_sep = "_") |>
  rename_with(~ sub("^stats_", "", .x))

# ---- Signal criteria ---------------------------------------------------------
# Three conventions, reported side by side. They disagree on borderline pairs,
# which is the point: a signal flagged by one and not the others is weaker than
# one flagged by all three, and the report should say which fired.
results <- results |>
  mutate(
    signal_evans = !is.na(prr) & prr >= PRR_THRESHOLD &
                   observed >= 3 & chi2_yates >= CHI2_THRESHOLD,
    signal_ror   = !is.na(ror_lower) & ror_lower > 1,
    signal_who   = ic025 > 0,
    signals_fired = signal_evans + signal_ror + signal_who
  ) |>
  arrange(desc(signals_fired), desc(ic025))

# ---- Path 2: cross-check with pvda -------------------------------------------
# pvda expects report-level drug-event rows rather than a 2x2, so this rebuilds
# the input from the cleaned long table. It covers only the events present in
# the record-level sample, so treat it as a check on the method, not as the
# headline result.
crosscheck <- NULL
if (requireNamespace("pvda", quietly = TRUE) &&
    file.exists("data/processed/reports_long.rds")) {

  library(pvda)
  reports_long <- readRDS("data/processed/reports_long.rds")

  pvda_input <- reports_long |>
    transmute(
      report_id = safetyreportid,
      drug      = DRUG,
      event     = event
    )

  crosscheck <- tryCatch({
    da_result <- pvda::da(pvda_input)
    da_result$da_df |>
      filter(event %in% EVENTS_OF_INTEREST) |>
      select(event, pvda_prr = matches("^prr"), pvda_ror = matches("^ror")) |>
      distinct()
  }, error = function(e) {
    message("pvda cross-check failed: ", conditionMessage(e))
    message("This does not invalidate Path 1. Note it in the report and move on.")
    NULL
  })

  if (!is.null(crosscheck)) {
    comparison <- results |>
      select(event, prr_manual = prr, ror_manual = ror) |>
      left_join(crosscheck, by = "event")
    write.csv(comparison, "data/processed/crosscheck.csv", row.names = FALSE)
    message("Cross-check written to data/processed/crosscheck.csv. Inspect it.")
  }
} else {
  message("pvda not installed, or no record-level data. Skipping cross-check.")
  message("Install with: install.packages('pvda')")
}

# ---- Sensitivity analysis: professional reporters only -----------------------
# Does the signal survive when consumer reports are excluded? If it collapses,
# that belongs in the report. Computed from the record-level sample, so it is
# indicative rather than definitive, and the report must say which it is.
if (file.exists("data/processed/reports_long.rds")) {
  reports_long <- readRDS("data/processed/reports_long.rds")

  sensitivity <- reports_long |>
    filter(event %in% EVENTS_OF_INTEREST) |>
    count(event, reporter_type) |>
    pivot_wider(names_from = reporter_type, values_from = n, values_fill = 0)

  write.csv(sensitivity, "data/processed/sensitivity_reporter.csv", row.names = FALSE)
}

# ---- Save and report ---------------------------------------------------------
write.csv(results, "data/processed/results.csv", row.names = FALSE)

message("\n=== Disproportionality results: ", DRUG, " ===")
message("Window: ", DATE_FROM, " to ", DATE_TO,
        " | rule of N = ", RULE_OF_N,
        " | database total = ", format(results$n_total[1], big.mark = ","))
message("")

print(results |>
  select(event, observed, expected, prr, prr_lower, prr_upper,
         ror, ror_lower, ror_upper, ic025, signals_fired) |>
  as.data.frame(), row.names = FALSE)

message("\nPairs flagged by all three conventions:")
flagged <- results |> filter(signals_fired == 3) |> pull(event)
if (length(flagged) == 0) {
  message("  none")
} else {
  message("  ", paste(flagged, collapse = "\n  "))
}

message("\nREAD THIS BEFORE WRITING ANYTHING UP:")
message("A flagged pair is a hypothesis for review. It is not evidence of causation.")
message("Check your negative controls: if HEADACHE or ROAD TRAFFIC ACCIDENT")
message("flagged, your denominator is wrong. Fix that before interpreting anything.")
