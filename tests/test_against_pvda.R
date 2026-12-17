# test_against_pvda.R
# Validate the hand-written formulas in R/disproportionality.R against the pvda
# package, which is maintained at the WHO Uppsala Monitoring Centre.
#
# Why this is a separate test rather than part of the pipeline:
#
# pvda works on report-level drug-event pairs and derives the background from
# the other drugs in the dataset. The pipeline's contingency counts come from
# openFDA `count=` queries over the whole of FAERS, so there is no report-level
# table containing the other 20.6 million reports to hand it. An earlier
# attempt passed pvda only the semaglutide records; with a single drug in the
# dataset there is no background, and every comparison came back NA.
#
# The fix is to validate on a synthetic dataset small enough to hold in memory
# but with known cell counts. If both implementations agree there, the formulas
# are right, and the pipeline's figures are then a matter of the counts being
# right rather than the arithmetic.

source("R/disproportionality.R")

suppressMessages({
  library(dplyr); library(tidyr)
})

if (!requireNamespace("pvda", quietly = TRUE)) {
  stop("pvda is not installed: install.packages('pvda')")
}

set.seed(42)

# ---- Build a synthetic report-level dataset with known cell counts -----------
# Three drugs and three events, with deliberately uneven co-reporting so the
# disproportionality measures have something to find.
cells <- tribble(
  ~drug,     ~event,    ~n,
  "drugA",   "eventX",   90,   # the association under test
  "drugA",   "eventY",   40,
  "drugA",   "eventZ",   70,
  "drugB",   "eventX",   60,
  "drugB",   "eventY",  300,
  "drugB",   "eventZ",  240,
  "drugC",   "eventX",   50,
  "drugC",   "eventY",  260,
  "drugC",   "eventZ",  290
)

reports <- cells |>
  mutate(rows = map2(drug, event, ~ tibble(drug = .x, event = .y))) |>
  select(n, rows) |>
  mutate(rep = map2(rows, n, ~ .x[rep(1, .y), ])) |>
  pull(rep) |> bind_rows() |>
  mutate(report_id = as.character(row_number()))

cat("synthetic dataset:", nrow(reports), "report-drug-event rows\n\n")

# ---- Cell counts for the pair under test ------------------------------------
a <- sum(reports$drug == "drugA" & reports$event == "eventX")
b <- sum(reports$drug == "drugA" & reports$event != "eventX")
c_ <- sum(reports$drug != "drugA" & reports$event == "eventX")
d <- sum(reports$drug != "drugA" & reports$event != "eventX")
cat(sprintf("drugA / eventX  a=%d b=%d c=%d d=%d  (N=%d)\n\n", a, b, c_, d, a+b+c_+d))

mine <- disproportionality(a, b, c_, d)

# ---- pvda on the same data ---------------------------------------------------
theirs <- pvda::da(reports |> select(report_id, drug, event))$da_df |>
  filter(drug == "drugA", event == "eventX")

cat("hand-written implementation:\n")
cat(sprintf("  PRR %.4f   ROR %.4f   IC %.4f\n", mine$prr, mine$ror, mine$ic))

num <- function(x) suppressWarnings(as.numeric(x[1]))
p_prr <- num(theirs[[grep("^prr$|^prr_", names(theirs))[1]]])
p_ror <- num(theirs[[grep("^ror$|^ror_", names(theirs))[1]]])
p_ic  <- num(theirs[[grep("^ic$|^ic_",  names(theirs))[1]]])

cat("pvda:\n")
cat(sprintf("  PRR %.4f   ROR %.4f   IC %.4f\n\n", p_prr, p_ror, p_ic))

tol <- 0.01
pass <- TRUE
chk <- function(label, x, y) {
  ok <- !is.na(x) && !is.na(y) && abs(x - y) < tol
  cat(sprintf("  %-6s mine %8.4f  pvda %8.4f  diff %7.4f  %s\n",
              label, x, y, abs(x - y), if (ok) "AGREE" else "DISAGREE"))
  ok
}
cat("comparison (tolerance", tol, "):\n")
pass <- chk("PRR", mine$prr, p_prr) && pass
pass <- chk("ROR", mine$ror, p_ror) && pass
if (!is.na(p_ic)) pass <- chk("IC", mine$ic, p_ic) && pass

cat("\n", if (pass) "PASS: implementations agree" else
          "FAIL: implementations disagree, investigate before trusting either", "\n", sep = "")

write.csv(
  data.frame(measure = c("PRR","ROR","IC"),
             manual  = c(mine$prr, mine$ror, mine$ic),
             pvda    = c(p_prr, p_ror, p_ic)),
  "data/processed/pvda_validation.csv", row.names = FALSE)
cat("written to data/processed/pvda_validation.csv\n")
if (!pass) quit(status = 1)
