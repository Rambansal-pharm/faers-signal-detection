# 05_field_comparison.R
# How much does the choice of drug-identifying field change the denominator?
#
# patient.drug.medicinalproduct is free text as the reporter typed it: brand
# names, generics, combinations and misspellings all appear. openfda.generic_name
# is normalised by FDA against the drug label. Querying the wrong one gives a
# denominator that is wrong by an unknown margin, and nothing in the output
# shows it.
#
# This script quantifies the gap for the study drug, so the report can state a
# number rather than a principle.

library(httr2)
library(jsonlite)

source("R/config.R")

BASE_URL <- "https://api.fda.gov/drug/event.json"

count_for <- function(search) {
  resp <- request(BASE_URL) |>
    req_url_query(search = search, limit = 1) |>
    req_user_agent("faers-signal-detection (student project)") |>
    req_timeout(60) |>
    req_error(is_error = function(resp) resp_status(resp) >= 500) |>
    req_perform()
  Sys.sleep(0.5)
  if (resp_status(resp) == 404) return(0L)
  total <- fromJSON(resp_body_string(resp), simplifyVector = FALSE)$meta$results$total
  if (is.null(total)) 0L else as.integer(total)
}

window <- sprintf('receivedate:[%s TO %s]', DATE_FROM, DATE_TO)

fields <- c(
  "patient.drug.openfda.generic_name",
  "patient.drug.openfda.substance_name",
  "patient.drug.medicinalproduct"
)

cat("\nReports matching '", DRUG, "' by identifying field\n", sep = "")
cat(strrep("-", 62), "\n")

counts <- setNames(integer(length(fields)), fields)
for (f in fields) {
  n <- count_for(paste0(sprintf('%s:"%s"', f, DRUG), " AND ", window))
  counts[f] <- n
  cat(sprintf("%-40s %10s\n", f, format(n, big.mark = ",")))
}

# Brand names are the main thing the free-text field catches and the generic
# name does not, so count them too.
brands <- c("ozempic", "wegovy", "rybelsus")
cat("\nBrand names in the free-text field\n")
cat(strrep("-", 62), "\n")
brand_total <- 0L
for (b in brands) {
  n <- count_for(paste0(sprintf('patient.drug.medicinalproduct:"%s"', b), " AND ", window))
  brand_total <- brand_total + n
  cat(sprintf("%-40s %10s\n", b, format(n, big.mark = ",")))
}
cat(sprintf("%-40s %10s\n", "brands combined", format(brand_total, big.mark = ",")))

generic <- counts[["patient.drug.openfda.generic_name"]]
free    <- counts[["patient.drug.medicinalproduct"]]

cat("\nInterpretation\n")
cat(strrep("-", 62), "\n")
cat(sprintf("Normalised field:  %s reports\n", format(generic, big.mark = ",")))
cat(sprintf("Free-text field:   %s reports (%.1f%% of the normalised count)\n",
            format(free, big.mark = ","), 100 * free / generic))
cat(sprintf("Free text alone would have missed %s reports, %.1f%% of the total.\n",
            format(generic - free, big.mark = ","),
            100 * (generic - free) / generic))
cat("\nThe free-text field is what a reporter typed. Using it as the denominator\n")
cat("understates exposure and inflates every disproportionality estimate.\n")

out <- data.frame(field = names(counts), reports = as.integer(counts))
write.csv(out, "data/processed/field_comparison.csv", row.names = FALSE)
cat("\nWritten to data/processed/field_comparison.csv\n")
