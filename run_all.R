# run_all.R
# The whole pipeline, in order. From a clean checkout:
#
#   Rscript run_all.R
#
# Or open the project in RStudio and run this file. First run takes a few
# minutes because it queries the API; after that everything is cached in
# data/raw/ and re-runs in seconds.

# ---- Packages ----------------------------------------------------------------
required <- c(
  "httr2",     # API requests
  "jsonlite",  # JSON parsing
  "dplyr",     # data manipulation
  "tidyr",     # reshaping
  "purrr",     # mapping over lists
  "stringr",   # string handling
  "readr",     # read_csv / write_csv for the processed tables
  "ggplot2",   # figures
  "scales",    # axis formatting
  "janitor"    # clean_names for cache filenames
)

missing <- required[!required %in% rownames(installed.packages())]
if (length(missing) > 0) {
  message("Installing: ", paste(missing, collapse = ", "))
  install.packages(missing, repos = "https://cloud.r-project.org")
}

# pvda is optional: it provides the independent cross-check in 03_analysis.R.
if (!requireNamespace("pvda", quietly = TRUE)) {
  message("Installing pvda for the cross-check (optional)")
  try(install.packages("pvda", repos = "https://cloud.r-project.org"))
}

# ---- Pipeline ----------------------------------------------------------------
steps <- c(
  "R/01_fetch.R",    # query openFDA, build the 2x2 counts
  "R/02_clean.R",    # flatten records, apply and log cleaning decisions
  "R/03_analysis.R", # disproportionality, two ways, plus signal criteria
  "R/04_figures.R",  # forest plot and time series
  "R/05_field_comparison.R",  # how much the drug-identifying field changes the denominator
  "tests/test_subgroups.R",  # check the subgroup 2x2 and metrics before using them
  "R/06_subgroups.R",   # subgroup SDRs by age and region, and the masking check
  "R/07_performance.R", # sensitivity/PPV against the reference set, DME flagging
  "R/08_validation.R",  # assemble a validation worksheet per SDR
  "tests/test_against_pvda.R" # validate the formulas against the pvda package
)

for (step in steps) {
  message("\n", strrep("=", 70))
  message("Running ", step)
  message(strrep("=", 70))
  source(step, echo = FALSE)
}

message("\n", strrep("=", 70))
message("Pipeline complete.")
message(strrep("=", 70))
message("Results:   data/processed/results.csv")
message("Subgroups: data/processed/subgroup_results.csv")
message("Perf:      data/processed/performance.csv")
message("Worksheets: docs/signal-validation/")
message("Figures:   figures/")
message("Log:       data/processed/cleaning_log.csv")
message("")
message("Next: look at both figures, then write docs/report.md.")
message("Check your negative control events did NOT flag before interpreting anything.")
message("The validation worksheets are blank by design. Nothing here is a")
message("validated signal until you have worked through one and signed it.")
