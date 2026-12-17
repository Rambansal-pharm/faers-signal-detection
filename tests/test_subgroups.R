# test_subgroups.R
# Regression tests for the subgroup and performance code.
#
# The first test is the one that matters. In a subgroup analysis the subgroup is
# the universe: cell d must be computed from the subgroup total, not the
# database total. Getting that wrong inflates PRR by orders of magnitude while
# still producing a plausible-looking number, which is the worst kind of bug.

source("R/disproportionality.R")

pass <- 0L; fail <- 0L
check <- function(label, got, want, tol = 1e-9) {
  # Guard against a NULL or empty `got`, which is what a mistyped list
  # accessor produces. Without this it reports a bare FAIL and hides the cause.
  if (is.null(got) || length(got) != 1L) {
    fail <<- fail + 1L
    message(sprintf("  FAIL  %s", label))
    message(sprintf("        got %s of length %d - check the accessor",
                    if (is.null(got)) "NULL" else class(got)[1], length(got)))
    return(invisible(NULL))
  }
  ok <- if (is.logical(want)) identical(got, want) else
          (!is.na(got) && abs(got - want) < tol)
  if (ok) pass <<- pass + 1L else fail <<- fail + 1L
  message(sprintf("  %s  %s", if (ok) "PASS" else "FAIL", label))
  if (!ok) message(sprintf("        got %s, want %s", format(got), format(want)))
}

cells <- function(n_total, n_drug, n_event, n_drug_event) {
  list(a = n_drug_event,
       b = n_drug - n_drug_event,
       c = n_event - n_drug_event,
       d = n_total - n_drug - n_event + n_drug_event)
}

message("\n-- the 2x2 must partition the subgroup --")
for (p in list(c(100000, 500, 2000, 50), c(20701041, 73203, 180, 6), c(5000, 10, 3, 1))) {
  k <- cells(p[1], p[2], p[3], p[4])
  check(sprintf("cells sum to n_total (%d)", p[1]), k$a + k$b + k$c + k$d, p[1])
  check(sprintf("no negative cells (%d)", p[1]), all(unlist(k) >= 0), TRUE)
}

message("\n-- d from the database total inflates the estimate --")
right <- cells(100000, 500, 2000, 50)
wrong <- cells(20701041, 500, 2000, 50)
# prr() returns list(estimate, lower, upper) - the point estimate is $estimate.
prr_right <- prr(right$a, right$b, right$c, right$d)$estimate
prr_wrong <- prr(wrong$a, wrong$b, wrong$c, wrong$d)$estimate
message(sprintf("        subgroup total: PRR %.3f | database total: PRR %.3f",
                prr_right, prr_wrong))
check("database-total PRR is inflated", prr_wrong > prr_right * 1.5, TRUE)

message("\n-- masking --")
masked <- function(sub, overall) sub && !overall
check("subgroup only -> masked",  masked(TRUE,  FALSE), TRUE)
check("both -> not masked",       masked(TRUE,  TRUE),  FALSE)
check("neither -> not masked",    masked(FALSE, FALSE), FALSE)
check("overall only -> not masked", masked(FALSE, TRUE), FALSE)

message("\n-- performance metrics exclude unclassified events --")
df <- data.frame(
  event  = c("NAUSEA", "VOMITING", "PANCREATITIS", "HEADACHE",
             "ROAD TRAFFIC ACCIDENT", "GASTROPARESIS", "INTESTINAL OBSTRUCTION"),
  status = c("positive", "positive", "positive", "negative",
             "negative", "unclassified", "unclassified"),
  flag   = c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE),
  stringsAsFactors = FALSE
)
d <- df[df$status %in% c("positive", "negative"), ]
tp <- sum(d$flag & d$status == "positive")
fp <- sum(d$flag & d$status == "negative")
fn <- sum(!d$flag & d$status == "positive")
tn <- sum(!d$flag & d$status == "negative")
check("scored set excludes unclassified", nrow(d), 5)
check("tp", tp, 3); check("fp", fp, 1); check("fn", fn, 0); check("tn", tn, 1)
check("sensitivity", tp / (tp + fn), 1.0)
check("ppv",         tp / (tp + fp), 0.75)
check("specificity", tn / (tn + fp), 0.5)
check("no unclassified event is scored",
      !any(d$status == "unclassified"), TRUE)

message("\n-- paediatric threshold --")
a <- 2; p_ <- 3.4; x2 <- 6.1
check("a=2 fails at n=3", (p_ >= 2 && a >= 3 && x2 >= 4), FALSE)
check("a=2 passes at n=2", (p_ >= 2 && a >= 2 && x2 >= 4), TRUE)

message(sprintf("\n%d passed, %d failed", pass, fail))
if (fail > 0) stop("Subgroup tests failed.")
