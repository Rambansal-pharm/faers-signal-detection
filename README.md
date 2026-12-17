# Pharmacovigilance signal detection in FAERS

Disproportionality analysis of spontaneous adverse event reports for a single
drug, built on the FDA Adverse Event Reporting System (FAERS) through the
public openFDA API.

Ram Bansal, December 2026. MSc Pharmacology and Drug Discovery, Coventry
University. I built this for myself rather than for an employer, to get
hands-on with the statistics behind signal detection instead of only reading
about them. Everything here is public data; no confidential case data appears
anywhere in the repository.

## What it does

The pipeline asks openFDA for the four counts behind a 2×2 contingency table
for each drug–event pair, computes PRR, ROR and IC with confidence intervals,
and reports which of three published signal criteria fired for each pair. It
also pulls a sample of record-level reports to demonstrate cleaning, and draws
a forest plot and a time series.

I compute each measure twice, through two independent code paths, because the
whole project is worthless if the arithmetic is wrong and a single
implementation has nothing to disagree with.

## Why these measures

| Measure | Compares | Signal convention |
| --- | --- | --- |
| PRR | Proportion of the event among this drug's reports vs all other drugs | PRR ≥ 2, observed ≥ 3, χ² ≥ 4 (Evans criteria) |
| ROR | Odds of the event among this drug's reports vs all other drugs | Lower bound of 95% CI > 1 |
| IC | log₂(observed / expected), with shrinkage towards zero for small counts | IC025 > 0 (WHO-UMC) |

The three disagree on borderline pairs. That disagreement is informative, so
I report all three rather than picking one: a pair flagged by a single
criterion is weaker evidence than a pair flagged by all three, and the report
names which fired in each case. Section 3.2 of the report shows what this
looks like when it matters, on a negative control that two criteria flagged
and the third correctly rejected.

## Running it

```r
# From the repository root
Rscript run_all.R
```

First run queries the API and takes a few minutes. Every response is cached to
`data/raw/`, so later runs are instant and the results stay reproducible as
FAERS is updated.

To analyse a different drug or different events, edit `R/config.R` and delete
`data/raw/` before re-running.

## Repository layout

```
R/config.R               Every study parameter in one place
R/disproportionality.R   PRR, ROR, IC and χ² from first principles, with self-tests
R/01_fetch.R             openFDA queries, caching, 2×2 assembly
R/02_clean.R             Deduplication, suspect-drug filter, decision logging
R/03_analysis.R          Disproportionality, cross-check, signal criteria
R/04_figures.R           Forest plot, time series
docs/report.md           The write-up
docs/cleaning-decisions.md   What was done to the data and why
docs/case-examples/      Ten public reports processed as ICSRs
data/raw/                Cached API responses (not committed)
data/processed/          Derived tables (committed; they are small)
figures/                 Generated figures
```

## Design decisions worth knowing about

My first instinct was to download reports and count them myself. That was
wrong: the statistics need four numbers, not four million records, and openFDA
returns them directly through `count=` queries and `meta.results.total`. The
whole analysis now runs on a handful of requests. I pull record-level data only
for the cleaning demonstration and the case narratives.

Which field identifies the drug turned out to matter more than anything else I
decided. `patient.drug.medicinalproduct` is free text as the reporter typed it,
mixing brand names, generics and misspellings; `openfda.generic_name` is
normalised by FDA against the drug label. Query the free-text field and your
denominator is wrong, with nothing in the output to tell you. It cost a tenfold
error when I measured it, and `docs/cleaning-decisions.md` has the counts.

I analyse events with no plausible mechanism alongside the events of interest,
as negative controls. They are there to fail. If one of them flags, my
denominator is wrong and nothing else in the output can be trusted.

The formulas are hand-written and checked against an independent
implementation. `R/disproportionality.R` codes each measure from the published
formula, so it can be checked on paper.
`tests/test_against_pvda.R` compares it against the `pvda` package, maintained
at the WHO Uppsala Monitoring Centre, on a synthetic dataset with known cell
counts. The three measures agree to within 0.003:

| Measure | This implementation | pvda |
| --- | --- | --- |
| PRR | 4.909 | 4.910 |
| ROR | 8.107 | 8.110 |
| IC | 1.638 | 1.640 |

The validation uses synthetic data rather than the study data for a reason.
pvda derives the background from the other drugs in the dataset it is given,
and the pipeline's counts come from `count=` queries over the whole of FAERS,
so there is no report-level table of the other 20.6 million reports to hand it.
An earlier attempt passed pvda the semaglutide records alone; with a single
drug there is no background, and every comparison returned NA. That empty
output is kept at `data/processed/crosscheck.csv` as a record of the failure.

## Limitations

These decide what the output can mean, so they belong with the method rather
than after it.

FAERS records reports, not exposure. With no denominator there is no incidence
to calculate, and a drug prescribed to millions collects more reports than one
prescribed to thousands whatever the risk. Reporting is voluntary for
consumers and clinicians alike, and submission rates shift with the drug, the
indication, how serious the event is, how long the product has been on the
market and how much litigation is running. Media coverage, a label change or a
legal advertisement can produce a step change in reports while the underlying
risk holds steady; figure 2 is there to make that visible.

Confounding by indication cuts across all of it, because the condition being
treated causes events of its own and disproportionality cannot separate drug
from disease. Deduplication by report ID catches exact duplicates and
follow-ups but not distinct report IDs describing one event, which would need
probabilistic matching that is not implemented here. Recent quarters are
incomplete, since openFDA trails the quarterly FAERS extract by three months
or more.

FDA states plainly that a FAERS report carries no certainty that the product
caused the event. Disproportionality raises a hypothesis for clinical review
and settles nothing by itself.

## Sources

- [openFDA drug adverse event API](https://open.fda.gov/apis/drug/event/)
- [pvda: disproportionality functions for pharmacovigilance (CRAN)](https://cran.r-project.org/web/packages/pvda/index.html)
- Evans SJW, Waller PC, Davis S. Use of proportional reporting ratios for signal
  generation from spontaneous adverse drug reaction reports.
  *Pharmacoepidemiol Drug Saf* 2001;10:483–486.
- van Puijenbroek EP, Bate A, Leufkens HGM, et al. A comparison of measures of
  disproportionality for signal detection in spontaneous reporting systems.
  *Pharmacoepidemiol Drug Saf* 2002;11:3–10.
- Norén GN, Hopstadius J, Bate A. Shrinkage observed-to-expected ratios for
  robust and transparent large-scale pattern discovery.
  *Stat Methods Med Res* 2013;22:57–69.

## Licence

MIT. See `LICENSE`.
