# 04_figures.R
# Two figures. Resist making more: a report with eight charts and no argument
# reads worse than one with two charts that each make a point.
#
#   1. Forest plot of ROR with confidence intervals, one row per event.
#      This is the standard way safety findings are presented, and it shows
#      precision as well as magnitude, which a bar chart hides.
#   2. Reports over time, to show whether a step change follows media coverage
#      or a label update, which is what notoriety bias looks like.

library(ggplot2)
library(dplyr)
library(scales)

source("R/config.R")

dir.create("figures", showWarnings = FALSE)

results <- read.csv("data/processed/results.csv", stringsAsFactors = FALSE)

# A plain theme. Default ggplot grey panels read as unfinished.
theme_pv <- function() {
  theme_minimal(base_size = 11) +
    theme(
      panel.grid.minor   = element_blank(),
      panel.grid.major.y = element_blank(),
      axis.title         = element_text(size = 10),
      plot.title         = element_text(size = 12, face = "bold"),
      plot.subtitle      = element_text(size = 9.5, colour = "grey30"),
      plot.caption       = element_text(size = 8, colour = "grey40", hjust = 0)
    )
}

# ---- Figure 1: forest plot ---------------------------------------------------
# Log scale, because a ratio of 0.5 and a ratio of 2 are equal and opposite and
# a linear axis hides that. Reference line at 1 = no disproportionality.
forest_data <- results |>
  filter(!is.na(ror)) |>
  mutate(
    event = factor(event, levels = rev(event[order(ror)])),
    flagged = signals_fired == 3
  )

p1 <- ggplot(forest_data, aes(x = ror, y = event, colour = flagged)) +
  geom_vline(xintercept = 1, linetype = "dashed", colour = "grey50") +
  geom_errorbar(aes(xmin = ror_lower, xmax = ror_upper),
                orientation = "y", width = 0.2) +
  geom_point(size = 2.4) +
  scale_x_log10(labels = label_number(accuracy = 0.1)) +
  scale_colour_manual(
    values = c(`TRUE` = "#9c3d1f", `FALSE` = "#44617b"),
    labels = c(`TRUE` = "All three criteria", `FALSE` = "Not flagged"),
    name = NULL
  ) +
  labs(
    title    = paste0("Reporting odds ratio: ", tools::toTitleCase(DRUG)),
    subtitle = paste0("FAERS, ", substr(DATE_FROM, 1, 4), " to ",
                      substr(DATE_TO, 1, 4),
                      ". Points right of the dashed line are reported more often than expected."),
    x        = "Reporting odds ratio (log scale, 95% CI)",
    y        = NULL,
    # Keep each caption line short: a long single line is silently clipped at
    # the plot edge, and the clipped words are the ones that matter most here.
    caption  = paste0(
      "Disproportionality indicates a reporting pattern, not causation.\n",
      "FAERS has no denominator of exposed patients, so incidence cannot be calculated.\n",
      "Estimates suppressed where observed reports < ", RULE_OF_N, "."
    )
  ) +
  theme_pv() +
  theme(legend.position = "top")

ggsave("figures/fig1_forest_ror.png", p1, width = 9, height = 5.4, dpi = 200)

# ---- Figure 2: reports over time ---------------------------------------------
if (file.exists("data/processed/timeline.csv")) {
  timeline <- read.csv("data/processed/timeline.csv", stringsAsFactors = FALSE) |>
    mutate(date = as.Date(date)) |>
    filter(!is.na(date))

  # Daily counts are noise. Quarterly is the natural grain, because FAERS is
  # released quarterly.
  quarterly <- timeline |>
    mutate(quarter = as.Date(cut(date, "quarter"))) |>
    group_by(quarter) |>
    summarise(reports = sum(count), .groups = "drop")

  p2 <- ggplot(quarterly, aes(x = quarter, y = reports)) +
    geom_line(colour = "#44617b", linewidth = 0.6) +
    geom_point(colour = "#44617b", size = 1.1) +
    scale_x_date(date_labels = "%Y", date_breaks = "2 years") +
    scale_y_continuous(labels = label_comma()) +
    labs(
      title    = paste0("Reports of ", tools::toTitleCase(tolower(EVENTS_OF_INTEREST[1])),
                        " with ", tools::toTitleCase(DRUG)),
      subtitle = "Quarterly report counts. A step change usually follows media coverage or a label update, not a change in risk.",
      x = NULL, y = "Reports received",
      caption  = "Counts reflect reporting behaviour. The final quarters are incomplete: openFDA lags the FAERS extract by three months or more."
    ) +
    theme_pv()

  ggsave("figures/fig2_reports_over_time.png", p2, width = 8, height = 4.2, dpi = 200)
  message("Wrote figures/fig2_reports_over_time.png")
} else {
  message("No timeline data. Run 01_fetch.R first.")
}

message("Wrote figures/fig1_forest_ror.png")
message("\nLook at both before using them. A figure you have not looked at is a liability.")
