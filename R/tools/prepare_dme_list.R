# prepare_dme_list.R
# Convert EMA's Designated Medical Event list from the published .xlsx into the
# one-column CSV the pipeline reads.
#
#   Rscript R/tools/prepare_dme_list.R <path to designated-medical-event-dme-list_en.xlsx>
#
# Source:
#   https://www.ema.europa.eu/en/documents/other/designated-medical-event-dme-list_en.xlsx
#
# The file is not a plain table. In the version dated 2020-06-15
# (EMA/326038/2020) the first fifteen rows are a title block and an explanatory
# note, and the column header "PTs" sits at row 16 with the terms beneath it.
# Reading it with the default header row therefore yields nothing usable, so
# this script finds the header cell by its contents rather than its position.
# The layout has changed between revisions before and will again; if it changes
# past what this handles the script stops and says so rather than writing a
# file that is silently wrong.
#
# The resulting list is not committed to the repository. It is maintained and
# revised upstream, and MedDRA terminology is separately licensed, so each user
# generates it locally from EMA's published file.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 1) stop("Give the path to the EMA DME .xlsx file.")
src <- args[[1]]
if (!file.exists(src)) stop("File not found: ", src)

if (!requireNamespace("readxl", quietly = TRUE)) {
  install.packages("readxl", repos = "https://cloud.r-project.org")
}

# Read with no header at all, so row positions are preserved and nothing is
# consumed as column names.
raw <- readxl::read_excel(src, sheet = 1, col_names = FALSE,
                          .name_repair = "minimal")

if (ncol(raw) < 1 || nrow(raw) < 2) stop("Sheet looks empty: ", src)

col1 <- trimws(as.character(raw[[1]]))

# Find the header. "PTs" is what the 2020 revision uses; accept the obvious
# variants in case a later revision renames it.
hdr <- which(grepl("^(pts?|preferred terms?|meddra (pt|terms?))$", col1,
                   ignore.case = TRUE))

if (length(hdr) == 0) {
  stop("No header cell matching PTs / Preferred Terms found in column 1.\n",
       "First 20 non-empty values were:\n  ",
       paste(utils::head(col1[nzchar(col1) & !is.na(col1)], 20),
             collapse = "\n  "),
       "\nOpen the file, find the header, and update this script.")
}
hdr <- hdr[[1]]

terms <- col1[(hdr + 1):length(col1)]
terms <- toupper(terms[!is.na(terms) & nzchar(terms)])
terms <- unique(terms)

# A sanity floor. The published list has run to roughly 60-110 terms across
# revisions; a handful means the layout moved and we picked up stray cells.
if (length(terms) < 20) {
  stop("Only ", length(terms), " terms found below the header, which is too ",
       "few for this list. Check the sheet layout before using the output.")
}

dir.create("data/reference", recursive = TRUE, showWarnings = FALSE)
writeLines(c("term", terms), "data/reference/dme_list.csv")

message("Wrote data/reference/dme_list.csv")
message("  header found at row: ", hdr)
message("  terms:               ", length(terms))
message("  source file dated:   ", format(file.mtime(src), "%Y-%m-%d"))
message("\nRecord the list's own revision date (inside the spreadsheet, not the")
message("file timestamp) in docs/report.md. The list is revised upstream.")
