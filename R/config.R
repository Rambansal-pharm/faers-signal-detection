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
  "GASTROPARESIS",                     # the signal of interest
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

# ---- Subgroup analysis (GVP Module IX Addendum I) ----------------------------
# Addendum I reports that subgroup analysis consistently outperformed
# stratification, and names age and reporting region as the most promising
# variables. Whole-database screening alone allows masking: an SDR that exists
# in a subgroup but is diluted below threshold overall.
#
# Age bands use patient.patientonsetage with patientonsetageunit 801 (years).
# Reports without a usable age are excluded from the age subgroups rather than
# assigned to one, so the age bands do not sum to the whole database.
AGE_SUBGROUPS <- list(
  paediatric = c(0, 17),
  adult      = c(18, 64),
  geriatric  = c(65, 120)
)

# Reporting region, as ISO country codes in occurcountry. Chosen because they
# are the largest reporting blocs in FAERS, not because of any prior hypothesis.
REGION_SUBGROUPS <- list(
  US    = "US",
  EU_EEA = c("DE", "FR", "IT", "ES", "NL", "SE", "DK", "BE", "PL", "IE"),
  JP    = "JP"
)

# Addendum I recommends a lower count threshold for paediatric subgroups, where
# fewer reports are expected. Applied only to the paediatric band.
RULE_OF_N_PAEDIATRIC <- 2

# ---- Designated medical events ------------------------------------------------
# Addendum I expects designated medical events to be flagged for clinical review
# irrespective of any statistical method. EMA publishes the list as an Excel
# file; it is not redistributed here because it is maintained upstream and
# revised. Download it and convert it once:
#
#   https://www.ema.europa.eu/en/documents/other/designated-medical-event-dme-list_en.xlsx
#   Rscript R/tools/prepare_dme_list.R path/to/designated-medical-event-dme-list_en.xlsx
#
# If the file is absent the pipeline still runs and says so; DME flagging is
# simply skipped, and the report must then not claim DME screening was done.
DME_LIST_PATH <- "data/reference/dme_list.csv"

# ---- Reference set for performance evaluation ---------------------------------
# Addendum I measures a detection system by sensitivity, positive predictive
# value and time to SDR against a reference set of known adverse reactions,
# assessed on the database actually in use.
#
# Populate data/reference/reference_set.csv with columns: event, status, source.
#   status = "positive"  labelled or otherwise established for this drug
#   status = "negative"  no plausible mechanism, expected not to flag
#   anything else         excluded from the metrics
#
# The event under investigation must NOT be given a status. Scoring the method
# against the answer you are trying to find is circular, and it is the reason
# GASTROPARESIS and INTESTINAL OBSTRUCTION are left unclassified.
REFERENCE_SET_PATH <- "data/reference/reference_set.csv"
