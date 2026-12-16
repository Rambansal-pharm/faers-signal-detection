# disproportionality.R
# Disproportionality measures for spontaneous report data.
#
# Every function here takes the four cells of the standard 2x2 table:
#
#                    event present   event absent
#   drug present           a              b
#   drug absent            c              d
#
# a = reports naming both the drug and the event
# b = reports naming the drug but not the event
# c = reports naming the event but not the drug
# d = all other reports in the database
#
# These formulas are implemented from first principles so the numbers can be
# checked by hand in an interview. The pvda package is used alongside them in
# 03_analysis.R as an independent cross-check; if the two disagree, stop and
# find out why before trusting either.

# ---- Proportional Reporting Ratio -------------------------------------------
# PRR compares the PROPORTION of reports mentioning the event among drug
# reports against the same proportion among all other drugs.
#
# Reference: Evans, Waller & Davis (2001), Pharmacoepidemiol Drug Saf.
# Conventional signal threshold: PRR >= 2, a >= 3, and chi-squared >= 4.
prr <- function(a, b, c, d, conf_level = 0.95) {
  # Counts arrive as integers from read.csv. Products of FAERS-scale counts
  # exceed R's integer limit (2,147,483,647) and become NA with a warning, so
  # every function here works in double precision.
  a <- as.numeric(a); b <- as.numeric(b); c <- as.numeric(c); d <- as.numeric(d)
  n_drug  <- a + b
  n_other <- c + d

  estimate <- (a / n_drug) / (c / n_other)

  # Standard error of log(PRR)
  se_log <- sqrt(1 / a - 1 / n_drug + 1 / c - 1 / n_other)
  z      <- stats::qnorm(1 - (1 - conf_level) / 2)

  list(
    estimate = estimate,
    lower    = exp(log(estimate) - z * se_log),
    upper    = exp(log(estimate) + z * se_log)
  )
}

# ---- Reporting Odds Ratio ----------------------------------------------------
# ROR compares the ODDS of the event among drug reports against the odds among
# all other drugs. For rare events ROR is slightly larger than PRR; for common
# events the two diverge more.
#
# Reference: van Puijenbroek et al. (2002), Pharmacoepidemiol Drug Saf.
ror <- function(a, b, c, d, conf_level = 0.95) {
  a <- as.numeric(a); b <- as.numeric(b); c <- as.numeric(c); d <- as.numeric(d)
  estimate <- (a / b) / (c / d)

  se_log <- sqrt(1 / a + 1 / b + 1 / c + 1 / d)
  z      <- stats::qnorm(1 - (1 - conf_level) / 2)

  list(
    estimate = estimate,
    lower    = exp(log(estimate) - z * se_log),
    upper    = exp(log(estimate) + z * se_log)
  )
}

# ---- Information Component ---------------------------------------------------
# The IC is the log2 ratio of observed to expected counts, with shrinkage that
# pulls small counts towards zero. This is what stops two reports out of two
# looking like an enormous signal. IC025 is the lower bound; the WHO-UMC
# convention is that IC025 > 0 flags a signal.
#
# Reference: Noren, Hopstadius & Bate (2013), Stat Methods Med Res.
information_component <- function(a, b, c, d) {
  a <- as.numeric(a); b <- as.numeric(b); c <- as.numeric(c); d <- as.numeric(d)
  n_drug  <- a + b
  n_event <- a + c
  n_total <- a + b + c + d

  # Expected count if drug and event were reported independently
  expected <- n_drug * n_event / n_total

  ic <- log2((a + 0.5) / (expected + 0.5))

  # Approximate 2.5th percentile of the posterior
  ic025 <- ic - 3.3 * (a + 0.5)^(-0.5) - 2 * (a + 0.5)^(-1.5)

  list(
    expected = expected,
    estimate = ic,
    ic025    = ic025
  )
}

# ---- Chi-squared with Yates' correction --------------------------------------
# Part of the original Evans signal criteria. Reported alongside PRR.
chi_squared_yates <- function(a, b, c, d) {
  a <- as.numeric(a); b <- as.numeric(b); c <- as.numeric(c); d <- as.numeric(d)
  n <- a + b + c + d
  numerator   <- n * (abs(a * d - b * c) - n / 2)^2
  denominator <- (a + b) * (c + d) * (a + c) * (b + d)
  numerator / denominator
}

# ---- Rule of N ---------------------------------------------------------------
# Disproportionality on one or two reports is noise. The convention is to
# suppress estimates below a minimum observed count: 3 is the usual default,
# 5 is the more conservative choice.
apply_rule_of_n <- function(value, observed, n = 3) {
  ifelse(observed < n, NA_real_, value)
}

# ---- One call that returns everything ----------------------------------------
# Returns a one-row data frame per drug-event pair, with the rule of N already
# applied to PRR and ROR. IC is kept because its shrinkage already handles
# small counts.
disproportionality <- function(a, b, c, d, rule_of_n = 3, conf_level = 0.95) {
  a <- as.numeric(a); b <- as.numeric(b); c <- as.numeric(c); d <- as.numeric(d)
  stopifnot("counts must be non-negative" = all(c(a, b, c, d) >= 0))

  # Zero co-reported cases is a legitimate finding, not a failure: it is the
  # expected result for a true negative control. Return the row with the ratios
  # missing rather than stopping the run, which would mean one empty cell
  # aborts the whole analysis.
  if (a == 0) {
    n_drug  <- a + b
    n_event <- a + c
    n_total <- a + b + c + d
    return(data.frame(
      observed = 0L,
      expected = round(n_drug * n_event / n_total, 2),
      prr = NA_real_, prr_lower = NA_real_, prr_upper = NA_real_,
      ror = NA_real_, ror_lower = NA_real_, ror_upper = NA_real_,
      ic = NA_real_, ic025 = NA_real_, chi2_yates = NA_real_,
      stringsAsFactors = FALSE
    ))
  }

  p  <- prr(a, b, c, d, conf_level)
  r  <- ror(a, b, c, d, conf_level)
  ic <- information_component(a, b, c, d)

  data.frame(
    observed  = a,
    expected  = round(ic$expected, 2),
    prr       = apply_rule_of_n(round(p$estimate, 3), a, rule_of_n),
    prr_lower = apply_rule_of_n(round(p$lower, 3), a, rule_of_n),
    prr_upper = apply_rule_of_n(round(p$upper, 3), a, rule_of_n),
    ror       = apply_rule_of_n(round(r$estimate, 3), a, rule_of_n),
    ror_lower = apply_rule_of_n(round(r$lower, 3), a, rule_of_n),
    ror_upper = apply_rule_of_n(round(r$upper, 3), a, rule_of_n),
    ic        = round(ic$estimate, 3),
    ic025     = round(ic$ic025, 3),
    chi2_yates = round(chi_squared_yates(a, b, c, d), 2),
    stringsAsFactors = FALSE
  )
}

# ---- Self-test ---------------------------------------------------------------
# Run this file directly to confirm the formulas still behave:
#   Rscript R/disproportionality.R
if (sys.nframe() == 0) {
  res <- disproportionality(a = 120, b = 1880, c = 4000, d = 494000)
  print(res)

  # Regression test for integer overflow: these are real FAERS-scale counts
  # whose products exceed R's integer limit. Before the as.numeric() coercion,
  # expected, ic and chi2 all came back NA here.
  big <- disproportionality(868L, 72335L, 78420L, 20549418L)
  stopifnot(
    "expected must not be NA at FAERS scale" = !is.na(big$expected),
    "IC must not be NA at FAERS scale" = !is.na(big$ic025),
    "chi-squared must not be NA at FAERS scale" = !is.na(big$chi2_yates)
  )

  stopifnot(
    "PRR should be about 7.47" = abs(res$prr - 7.470) < 0.01,
    "ROR should be about 7.88" = abs(res$ror - 7.883) < 0.01,
    "IC025 should be about 2.53" = abs(res$ic025 - 2.525) < 0.01,
    "PRR lower bound should exclude 1" = res$prr_lower > 1,
    "rule of N should suppress 2 observed" =
      is.na(disproportionality(2, 1998, 4000, 494000)$prr)
  )
  cat("\nAll self-tests passed.\n")
}
