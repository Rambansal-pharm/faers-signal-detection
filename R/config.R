# config.R
# Every choice that defines the study, in one place. Change these, re-run, and
# the whole analysis follows. Keeping them here rather than scattered through
# the scripts is what makes the work reproducible.

# ---- Small helper ------------------------------------------------------------
# `x %||% y` returns y when x is NULL. Base R gained this in 4.4.0; defined here
# so the scripts run on older versions too.
if (!exists("%||%")) {
  `%||%` <- function(x, y) if (is.null(x)) y else x
}

# ---- The drug under investigation -------------------------------------------
# Use the generic name in lower case. If you change this, delete data/raw/
# first or you will analyse cached results for the previous drug.
DRUG <- "semaglutide"

# Which field identifies the drug.
#   patient.drug.openfda.generic_name    normalised by FDA against the label
#   patient.drug.openfda.substance_name  the active moiety
#   patient.drug.medicinalproduct        free text as the reporter typed it
#
# Use a normalised field. The free-text field mixes brand names, generics and
# misspellings, and your denominator will be wrong in a way that is invisible
# in the output. Section 3 of docs/cleaning-decisions.md shows the size of the
# difference, which is worth quantifying and reporting.
DRUG_FIELD <- "patient.drug.openfda.generic_name"

# ---- The events under investigation ------------------------------------------
# MedDRA preferred terms, exactly as FAERS stores them (upper case).
# The first entry drives the timeline figure and the case examples.
#
# Start with one event where the association is already label-confirmed, so you
# have a known answer to validate the method against, then add comparators you
# expect to show no signal. A method that flags everything is worth nothing.
EVENTS_OF_INTEREST <- c(
  "GASTROOESOPHAGEAL REFLUX DISEASE",  # plausible, GI class effect
  "GASTRIC EMPTYING DISORDER",         # the signal of interest
  "VOMITING",                          # strongly expected, positive control
  "NAUSEA",                            # strongly expected, positive control
  "PANCREATITIS",                      # labelled, worth checking
  "INTESTINAL OBSTRUCTION",            # the serious end of the same mechanism
  "HEADACHE",                          # expected null, negative control
  "ROAD TRAFFIC ACCIDENT"              # expected null, sanity check
)

# ---- Study window ------------------------------------------------------------
# Fix the window explicitly. FAERS grows continuously, so an unbounded query
# gives a different answer every quarter and nobody can reproduce your numbers.
#
# openFDA data lags the quarterly FAERS extract by three months or more, so do
# not set DATE_TO to today and expect the last quarter to be complete.
DATE_FROM <- "20040101"
DATE_TO   <- "20260630"

# ---- Analysis settings --------------------------------------------------------
# Minimum observed reports before PRR and ROR are reported. 3 is conventional,
# 5 is the conservative choice. State which you used in the report.
RULE_OF_N <- 3

CONF_LEVEL <- 0.95

# How many record-level reports to pull for the cleaning demonstration and the
# case narratives. 300 is plenty; you only write up ten.
MAX_RECORDS <- 300

# ---- Signal thresholds ---------------------------------------------------------
# Applied in 03_analysis.R. These are conventions, not laws, and the report
# should say so.
#   Evans criteria:  PRR >= 2 AND a >= 3 AND chi-squared >= 4
#   WHO-UMC:         IC025 > 0
#   ROR convention:  lower bound of the 95% CI > 1
PRR_THRESHOLD  <- 2
CHI2_THRESHOLD <- 4
