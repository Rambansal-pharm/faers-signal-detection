# 01_fetch.R
# Pull adverse event data from the openFDA FAERS API and cache it locally.
#
# Design note, and this is the part worth understanding:
#
# FAERS holds tens of millions of reports. You do NOT download them to compute
# disproportionality. The four cells of the 2x2 table are four COUNTS, and the
# API will return counts directly through `count=` queries and the
# `meta.results.total` field. So the statistics need only a handful of requests.
#
# Record-level data is pulled separately, and only a sample of it, for two
# purposes: demonstrating the cleaning decisions, and writing the case
# narratives in docs/case-examples/.
#
# The API needs no key and allows 240 requests per minute without one. This
# script stays far below that, but it sleeps between calls anyway.

library(httr2)
library(jsonlite)
library(dplyr)
library(purrr)

source("R/config.R")

dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)

BASE_URL <- "https://api.fda.gov/drug/event.json"

# ---- A single, polite, cached request ---------------------------------------
# Every response is written to data/raw/ keyed by the query, so re-running the
# script costs nothing and your results stay reproducible even as FAERS updates.
fda_get <- function(search, count = NULL, limit = NULL, skip = NULL,
                    cache_name = NULL, refresh = FALSE) {

  cache_file <- file.path("data/raw", paste0(cache_name, ".json"))

  if (!refresh && !is.null(cache_name) && file.exists(cache_file)) {
    message("  cached: ", cache_name)
    return(fromJSON(cache_file, simplifyVector = FALSE))
  }

  req <- request(BASE_URL) |>
    req_url_query(search = search) |>
    req_user_agent("faers-signal-detection (student project)") |>
    req_timeout(60) |>
    # openFDA returns 404 when a query legitimately matches nothing.
    # Treat that as data, not as a failure.
    req_error(is_error = function(resp) resp_status(resp) >= 500)

  if (!is.null(count)) req <- req_url_query(req, count = count)
  if (!is.null(limit)) req <- req_url_query(req, limit = limit)
  if (!is.null(skip))  req <- req_url_query(req, skip  = skip)

  message("  fetching: ", cache_name %||% search)
  resp <- req_perform(req)
  Sys.sleep(0.5)

  if (resp_status(resp) == 404) {
    return(list(meta = list(results = list(total = 0)), results = list()))
  }

  body <- resp_body_string(resp)
  if (!is.null(cache_name)) writeLines(body, cache_file)
  fromJSON(body, simplifyVector = FALSE)
}

# ---- How many reports match a query? ----------------------------------------
# meta.results.total is the count of matching reports. This one field gives you
# three of the four cells of the 2x2 table.
count_reports <- function(search, cache_name, refresh = FALSE) {
  res <- fda_get(search, limit = 1, cache_name = cache_name, refresh = refresh)
  total <- res$meta$results$total
  if (is.null(total)) 0L else as.integer(total)
}

# ---- Query fragments ---------------------------------------------------------
# IMPORTANT: patient.drug.medicinalproduct is free text as the reporter typed
# it, so it carries brand names, generics and misspellings. openfda.generic_name
# and openfda.substance_name are normalised by FDA against the drug label, so
# they are far better denominators. config.R sets which field is used.
drug_query <- function(drug) {
  sprintf('%s:"%s"', DRUG_FIELD, drug)
}

event_query <- function(event) {
  sprintf('patient.reaction.reactionmeddrapt:"%s"', event)
}

date_filter <- function() {
  sprintf('receivedate:[%s TO %s]', DATE_FROM, DATE_TO)
}

# NOTE: the separator must be a real space, not "+AND+". httr2's req_url_query
# percent-encodes the value it is given, so a literal "+" is sent as %2B and
# openFDA sees a plus sign rather than a term separator. Every multi-condition
# query then matches nothing and returns zero, silently. Spaces encode to %20,
# which openFDA decodes back to spaces and parses correctly.
and_all <- function(...) paste(c(...), collapse = " AND ")

# ---- Step 1: the four counts -------------------------------------------------
message("Step 1: contingency counts")

# N = every report in the window. This is the denominator for everything.
n_total <- count_reports(
  and_all(date_filter()),
  cache_name = "count_total"
)

# n_drug = all reports naming the drug
n_drug <- count_reports(
  and_all(drug_query(DRUG), date_filter()),
  cache_name = "count_drug"
)

# A zero here means every downstream count is zero and the whole analysis is
# vacuous. Fail now, loudly, rather than writing a table of zeros that looks
# like a finding.
if (n_drug == 0) {
  stop("No reports found for '", DRUG, "' in field ", DRUG_FIELD, ".\n",
       "  Either the drug name is wrong, the field is wrong, or the query is ",
       "being mis-encoded.\n",
       "  Check one query by hand in a browser before going further.")
}
if (n_total == 0) {
  stop("Database total came back as zero. The date filter is not parsing.")
}

# ---- Step 2: which events are reported with this drug? -----------------------
# One count query returns the frequency of every MedDRA preferred term among
# this drug's reports. That single call gives you cell `a` for every candidate
# event at once, which is how you pick what to investigate.
message("Step 2: reaction terms reported with ", DRUG)

reactions_raw <- fda_get(
  and_all(drug_query(DRUG), date_filter()),
  count      = "patient.reaction.reactionmeddrapt.exact",
  cache_name = "count_drug_reactions"
)

drug_reactions <- tibble(
  event = map_chr(reactions_raw$results, "term"),
  a     = map_int(reactions_raw$results, ~ as.integer(.x$count))
)

# ---- Step 3: database-wide totals for the events under investigation ---------
# n_event = reports of the event across ALL drugs. Needed for cell c.
message("Step 3: database-wide totals for ", length(EVENTS_OF_INTEREST), " events")

event_totals <- tibble(event = EVENTS_OF_INTEREST) |>
  mutate(
    n_event = map_int(event, function(e) {
      count_reports(
        and_all(event_query(e), date_filter()),
        cache_name = paste0("count_event_", janitor::make_clean_names(e))
      )
    }),
    # a = reports naming BOTH this drug and this event
    a = map_int(event, function(e) {
      count_reports(
        and_all(drug_query(DRUG), event_query(e), date_filter()),
        cache_name = paste0("count_drug_event_", janitor::make_clean_names(e))
      )
    })
  )

# A term with zero reports across the WHOLE database is almost certainly not a
# real MedDRA preferred term, rather than a genuinely rare event. Say so, because
# otherwise it looks like a null result instead of a typo.
bad_terms <- event_totals$event[event_totals$n_event == 0]
if (length(bad_terms) > 0) {
  warning("These terms matched no reports anywhere in FAERS, so they are ",
          "probably not valid MedDRA preferred terms:\n  ",
          paste(bad_terms, collapse = "\n  "),
          "\n  Check the spelling against the MedDRA browser before trusting ",
          "a null result for them.", call. = FALSE, immediate. = TRUE)
}

# ---- Step 4: assemble the 2x2 cells -----------------------------------------
# This is the table everything else is computed from. Derive b, c and d by
# subtraction rather than querying for them: it is faster and it guarantees
# the four cells sum to N.
contingency <- event_totals |>
  mutate(
    n_drug  = n_drug,
    n_total = n_total,
    b = n_drug - a,                      # drug, not this event
    c = n_event - a,                     # this event, not this drug
    d = n_total - a - b - c              # neither
  ) |>
  select(event, a, b, c, d, n_drug, n_event, n_total)

stopifnot(
  "cells must sum to the database total" =
    all(contingency$a + contingency$b + contingency$c + contingency$d ==
          contingency$n_total),
  "no negative cells" = all(contingency[, c("a", "b", "c", "d")] >= 0)
)

dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
write.csv(contingency, "data/processed/contingency.csv", row.names = FALSE)
write.csv(drug_reactions, "data/processed/drug_reactions_all.csv", row.names = FALSE)

# ---- Step 5: reports over time ----------------------------------------------
# For the time series figure, and for spotting the step change that usually
# follows media coverage or a label update.
message("Step 5: report counts over time")

timeline_raw <- fda_get(
  and_all(drug_query(DRUG), event_query(EVENTS_OF_INTEREST[1]), date_filter()),
  count      = "receivedate",
  cache_name = "count_timeline"
)

if (length(timeline_raw$results) > 0) {
  timeline <- tibble(
    date  = as.Date(map_chr(timeline_raw$results, "time"), format = "%Y%m%d"),
    count = map_int(timeline_raw$results, ~ as.integer(.x$count))
  )
  write.csv(timeline, "data/processed/timeline.csv", row.names = FALSE)
}

# ---- Step 6: a sample of record-level reports --------------------------------
# Only for the cleaning demonstration and the case narratives. 100 records per
# page, capped by MAX_RECORDS in config.R. Note the skip ceiling: without an
# API key openFDA will not paginate beyond 25,000 records.
message("Step 6: record-level sample")

fetch_records <- function(search, max_records = 300) {
  pages <- seq(0, max_records - 100, by = 100)
  map(pages, function(sk) {
    res <- fda_get(search, limit = 100, skip = sk,
                   cache_name = paste0("records_skip_", sk))
    res$results
  }) |> list_flatten()
}

records <- fetch_records(
  and_all(drug_query(DRUG), event_query(EVENTS_OF_INTEREST[1]), date_filter()),
  max_records = MAX_RECORDS
)

saveRDS(records, "data/raw/records.rds")

message("\nDone. ", nrow(contingency), " drug-event pairs, ",
        length(records), " sample records.")
message("Database total in window: ", format(n_total, big.mark = ","))
message("Reports naming ", DRUG, ": ", format(n_drug, big.mark = ","))
