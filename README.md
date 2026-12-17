# Pharmacovigilance signal detection in FAERS

Disproportionality analysis of spontaneous adverse event reports for a single
drug, built from the FDA Adverse Event Reporting System (FAERS) via the public
openFDA API.

Self-directed project, December 2026, not undertaken for an employer. All
data is public, and no confidential case data appears anywhere in this
repository.

## What this does

1. Queries openFDA for the counts needed to build a 2×2 contingency table for
   each drug–event pair under investigation.
2. Pulls a sample of record-level reports and cleans them, logging every
   decision and how many records it removed.
3. Computes the proportional reporting ratio (PRR), reporting odds ratio (ROR)
   and information component (IC) with confidence intervals, two independent
   ways.
4. Applies three published signal criteria side by side and reports which fired.
5. Produces a forest plot and a time series.

## Why these measures

| Measure | Compares | Signal convention |
| --- | --- | --- |
| PRR | Proportion of the event among this drug's reports vs all other drugs | PRR ≥ 2, observed ≥ 3, χ² ≥ 4 (Evans criteria) |
| ROR | Odds of the event among this drug's reports vs all other drugs | Lower bound of 95% CI > 1 |
| IC | log₂(observed / expected), with shrinkage towards zero for small counts | IC025 > 0 (WHO-UMC) |

The three disagree on borderline pairs, which is why all three are reported.
A pair flagged by one criterion is weaker evidence than a pair flagged by all
three, and the report says which fired in each case.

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

The statistics run on four counts rather than four million records. openFDA
returns counts directly through `count=` queries and `meta.results.total`, so
the whole analysis takes a handful of requests. Record-level data is pulled
only for the cleaning demonstration and the case narratives.

The drug is identified by a normalised field. `patient.drug.medicinalproduct`
is free text as the reporter typed it, mixing brand names, generics and
misspellings, while `openfda.generic_name` is normalised by FDA against the
drug label. Query the free-text field and the denominator comes out wrong in a
way nothing in the output reveals.

Events with no plausible mechanism are analysed alongside the events of
interest, as negative controls. If one of those flags, the denominator is
wrong and nothing else in the output can be trusted.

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
