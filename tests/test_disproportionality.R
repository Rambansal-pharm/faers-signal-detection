# test_disproportionality.R
# Run with:  Rscript tests/test_disproportionality.R
#
# Checks the measures behave correctly, including on the cases that catch
# naive implementations: under-reported events, sparse counts, and the
# direction of the ROR-PRR relationship.

source("R/disproportionality.R")

passed <- 0L
failed <- 0L

expect <- function(label, condition) {
  if (isTRUE(condition)) {
    cat("  PASS  ", label, "\n", sep = "")
    passed <<- passed + 1L
  } else {
    cat("  FAIL  ", label, "\n", sep = "")
    failed <<- failed + 1L
  }
}

cat("Disproportionality tests\n")
cat(strrep("-", 60), "\n")

# ---- Known worked example ----------------------------------------------------
# a=120, b=1880, c=4000, d=494000, verified by hand.
r <- disproportionality(120, 1880, 4000, 494000)

expect("PRR is 7.47",                abs(r$prr - 7.470) < 0.01)
expect("ROR is 7.88",                abs(r$ror - 7.883) < 0.01)
expect("IC025 is 2.53",              abs(r$ic025 - 2.525) < 0.01)
expect("expected count is 16.48",    abs(r$expected - 16.48) < 0.01)
expect("PRR CI brackets the estimate",
       r$prr_lower <= r$prr && r$prr <= r$prr_upper)
expect("PRR CI excludes 1",          r$prr_lower > 1)

# ---- Rule of N ---------------------------------------------------------------
sparse <- disproportionality(2, 1998, 4000, 494000)
expect("rule of N suppresses PRR at 2 observed", is.na(sparse$prr))
expect("rule of N suppresses ROR at 2 observed", is.na(sparse$ror))
expect("IC survives the rule of N",             !is.na(sparse$ic025))
expect("IC025 is negative for a sparse, under-reported pair", sparse$ic025 < 0)

at_threshold <- disproportionality(3, 1997, 4000, 494000)
expect("rule of N keeps PRR at exactly 3 observed", !is.na(at_threshold$prr))

# ---- Direction, including under-reporting -------------------------------------
# This is the case that catches a wrong assertion. When an event is reported
# LESS than expected, both PRR and ROR fall below 1, and the ROR falls further.
# "ROR >= PRR" is therefore false in general; the correct invariant is that the
# ROR is more extreme on the log scale.
under <- disproportionality(38, 1962, 47962, 450038)
expect("under-reported event gives PRR below 1",  under$prr < 1)
expect("under-reported event gives ROR below PRR", under$ror < under$prr)
expect("ROR is at least as extreme as PRR on the log scale",
       abs(log(under$ror)) >= abs(log(under$prr)) - 1e-9)

over <- disproportionality(420, 1580, 29580, 468420)
expect("over-reported event gives ROR above PRR", over$ror > over$prr)

# ---- No-association case -------------------------------------------------------
# Construct cells where observed equals expected: every measure should sit at
# its null value.
n_total <- 1e6; n_drug <- 10000; n_event <- 10000
a <- n_drug * n_event / n_total          # exactly the expected count
null_case <- disproportionality(a, n_drug - a, n_event - a,
                                n_total - n_drug - n_event + a)
expect("PRR is 1 under independence",   abs(null_case$prr - 1) < 0.01)
expect("ROR is 1 under independence",   abs(null_case$ror - 1) < 0.01)
expect("IC is 0 under independence",    abs(null_case$ic) < 0.01)
expect("IC025 is negative under independence, so no signal fires",
       null_case$ic025 < 0)

# ---- Input validation -----------------------------------------------------------
expect("zero observed reports is rejected",
       inherits(try(disproportionality(0, 2000, 4000, 494000), silent = TRUE),
                "try-error"))
expect("negative counts are rejected",
       inherits(try(disproportionality(10, -5, 4000, 494000), silent = TRUE),
                "try-error"))

# ---- Chi-squared ------------------------------------------------------------------
expect("chi-squared exceeds the Evans threshold for a strong signal",
       r$chi2_yates >= 4)
expect("chi-squared is near zero under independence",
       null_case$chi2_yates < 4)

cat(strrep("-", 60), "\n")
cat(passed, " passed, ", failed, " failed\n", sep = "")
if (failed > 0) quit(status = 1)
