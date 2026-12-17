# prepare_dme_list.R
# Convert EMA's Designated Medical Event list from the published .xlsx into the
# one-column CSV the pipeline reads.
#
#   Rscript R/tools/prepare_dme_list.R <path to designated-medical-event-dme-list_en.xlsx>
#
# Source:
#   https://www.ema.europa.eu/en/documents/other/designated-medical-event-dme-list_en.xlsx
#
# The list is maintained and revised by EMA, so it is not committed here. Record
# the date you downloaded it; the report should say which version was used.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 1) stop("Give the path to the EMA DME .xlsx file.")
src <- args[[1]]
if (!file.exists(src)) stop("File not found: ", src)

if (!requireNamespace("readxl", quietly = TRUE)) {
  install.packages("readxl", repos = "https://cloud.r-project.org")
}

raw <- readxl::read_excel(src)

# The sheet layout has changed between revisions, so find the column holding
# MedDRA terms rather than assuming a position. Fail loudly instead of guessing.
cand <- names(raw)[vapply(names(raw), function(n) {
  any(grepl("meddra|term|pt|event", n, ignore.case = TRUE))
}, logical(1))]

if (length(cand) == 0) {
  stop("No column matching MedDRA/term/PT/event found. Columns present: ",
       paste(names(raw), collapse = ", "),
       "\nOpen the file and pass the right column manually.")
}

terms <- toupper(trimws(as.character(raw[[cand[[1]]]])))
terms <- terms[!is.na(terms) & nzchar(terms)]
terms <- unique(terms)

dir.create("data/reference", recursive = TRUE, showWarnings = FALSE)
writeLines(c("term", terms), "data/reference/dme_list.csv")

message("Wrote data/reference/dme_list.csv")
message("  source column: ", cand[[1]])
message("  terms:         ", length(terms))
message("  downloaded:    ", format(file.mtime(src), "%Y-%m-%d"))
message("\nRecord that date in docs/report.md; the list is revised upstream.")
