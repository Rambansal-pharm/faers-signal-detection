# 07_performance.R
# How good is this detection system? Sensitivity, positive predictive value and
# specificity against a declared reference set, plus DME flagging.
#
# GVP Module IX Addendum I evaluates a signal detection system by sensitivity,
# positive predictive value and time to SDR, measured against a reference set of
# known adverse reactions, and says this should be assessed on the database
# actually in use rather than assumed from the literature.
#
# Two honest caveats, stated here because they decide what the numbers mean.
# First, a reference set of five events gives estimates with intervals so wide
# they can only rank competing thresholds, which is what Addendum I says these
# measures are for. Second, the events under investigation are deliberately
# unclassified: scoring a method against the answer you are looking for tells
# you nothing.

source("R/config.R")

library(dplyr)
library(readr)

results <- read_csv("data/processed/results.csv", show_col_types = FALSE)

# ---- Reference set -----------------------------------------------------------
if (!file.exists(REFERENCE_SET_PATH)) {
  stop("No reference set at ", REFERENCE_SET_PATH,
       ". Performance cannot be evaluated without one.")
}
reference <- read_csv(REFERENCE_SET_PATH, show_col_types = FALSE) %>%
  mutate(event = toupper(trimws(event)), status = tolower(trimws(status)))

scored <- results %>%
  mutate(event = toupper(trimws(event))) %>%
  left_join(reference, by = "event") %>%
  mutate(
    status = coalesce(status, "unclassified"),
    # Reuse the flags 03_analysis.R already set, so performance is measured on
    # exactly the decisions the pipeline made, not on a second implementation.
    flag_evans = signal_evans %in% TRUE,
    flag_ror   = signal_ror   %in% TRUE,
    flag_ic    = signal_who   %in% TRUE
  )

# ---- Metrics per algorithm ----------------------------------------------------
# Computed only over classified events. Unclassified events are excluded rather
# than counted as negatives, which would silently reward a method for not
# flagging the thing we are investigating.
metrics_for <- function(df, flag_col) {
  d <- df %>% filter(status %in% c("positive", "negative"))
  f <- d[[flag_col]]
  tp <- sum(f & d$status == "positive")
  fp <- sum(f & d$status == "negative")
  fn <- sum(!f & d$status == "positive")
  tn <- sum(!f & d$status == "negative")
  tibble(
    algorithm   = flag_col,
    tp = tp, fp = fp, fn = fn, tn = tn,
    n_scored    = nrow(d),
    sensitivity = if (tp + fn > 0) tp / (tp + fn) else NA_real_,
    ppv         = if (tp + fp > 0) tp / (tp + fp) else NA_real_,
    specificity = if (tn + fp > 0) tn / (tn + fp) else NA_real_
  )
}

performance <- bind_rows(
  metrics_for(scored, "flag_evans"),
  metrics_for(scored, "flag_ror"),
  metrics_for(scored, "flag_ic")
) %>%
  mutate(algorithm = recode(algorithm,
    flag_evans = "Evans (PRR>=2, a>=3, chi2>=4)",
    flag_ror   = "ROR lower bound > 1",
    flag_ic    = "IC025 > 0"
  ))

write_csv(performance, "data/processed/performance.csv")

# ---- Designated medical events ------------------------------------------------
# Addendum I expects these flagged for clinical review irrespective of any
# statistical method. If the list is absent the step is skipped and said to be
# skipped; the report must not then claim DME screening happened.
dme_flagged <- tibble(event = character(), dme = logical())

if (file.exists(DME_LIST_PATH)) {
  dme_terms <- read_csv(DME_LIST_PATH, show_col_types = FALSE)$term
  dme_terms <- toupper(trimws(dme_terms))
  dme_flagged <- scored %>%
    transmute(event, dme = event %in% dme_terms)
  n_dme <- sum(dme_flagged$dme)
  message("DME list loaded: ", length(dme_terms), " terms; ",
          n_dme, " of this study's events are designated medical events.")
  if (n_dme > 0) {
    message("  Flagged for clinical review irrespective of statistics:")
    for (e in dme_flagged$event[dme_flagged$dme]) message("    ", e)
  }
  write_csv(dme_flagged, "data/processed/dme_flags.csv")
} else {
  message("No DME list at ", DME_LIST_PATH, " - DME screening SKIPPED.")
  message("  Download the EMA list and run R/tools/prepare_dme_list.R.")
  message("  Until then the report must not claim DME screening was performed.")
}

# ---- Report --------------------------------------------------------------------
message("\n", strrep("-", 70))
message("Detection performance against the reference set")
message(strrep("-", 70))
print(as.data.frame(performance), row.names = FALSE)

n_pos <- sum(scored$status == "positive")
n_neg <- sum(scored$status == "negative")
message("\nReference set: ", n_pos, " positive, ", n_neg, " negative, ",
        sum(scored$status == "unclassified"), " unclassified and excluded.")
message("With ", n_pos + n_neg, " scored events these are relative measures for ",
        "comparing thresholds, not absolute performance figures.")
message("Written: data/processed/performance.csv")
