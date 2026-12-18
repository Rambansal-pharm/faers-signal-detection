# Pharmacovigilance signal detection in FAERS

**In one sentence:** when patients and doctors report side effects to the US
regulator, this code works out which side effects are reported unusually often
for one drug, and how far that finding can be trusted.

The drug is semaglutide, better known as Ozempic and Wegovy. The reports come
from the FDA Adverse Event Reporting System (FAERS), which holds about 20.7
million of them and is public. The method, disproportionality analysis, is the
standard first step in drug safety monitoring. It cannot show that a drug
caused anything: a report means somebody suspected a link, not that one exists,
and the whole design is built around that limit.

Ram Bansal, December 2026. MSc Pharmacology and Drug Discovery, Coventry
University. Built for my own learning rather than for an employer. All public
data, no confidential case data anywhere.

## What it found

Gastrointestinal events are reported far more often with semaglutide than with
other drugs. Intestinal obstruction came out highest at about 7.5 times the
expected rate, pancreatitis close behind. Both are already on the label, so
finding them says the method works rather than saying anything new.

Two findings about the method itself were more interesting, and both came out
of mistakes:

- I used headache as a control event, expecting it not to flag. It did. When I
  checked the label, headache is listed there as a common side effect, so it was
  never a control. Correcting that reversed which criterion looked best.
- Analysing by age and country separately, one control event flagged in US
  reports alone. Not because the drug causes car accidents, but because with
  enough reports the statistics call almost any small difference real.

Both are written up in [docs/results-and-performance.md](docs/results-and-performance.md),
including what I got wrong and how I found out.

## Results & Skills

- Disproportionality analysis of semaglutide reports in FAERS (about 20.7 million reports) using openFDA, applying PRR (Evans criteria), ROR and IC measures.
- Gastrointestinal events were reported far more often with semaglutide than other drugs; intestinal obstruction was highest at about 7.5 times the expected rate, with pancreatitis close behind — both already labelled, supporting that the method works.
- Used negative-control events and subgroup analysis to test false positives, including identifying that headache was not a valid control because it is a labelled common side effect.
- Hand-implemented PRR, ROR and IC formulas in R and validated them against the pvda package (WHO Uppsala Monitoring Centre), agreeing within 0.003.
- Skills demonstrated: R programming, openFDA API integration with response caching, data cleaning with documented decisions, pharmacovigilance signal detection, validation, and a reproducible single-command pipeline (`Rscript run_all.R`).

## Running it

```r
Rscript run_all.R
```

The first run queries the API and takes a few minutes. Every response is cached
to `data/raw/`, so later runs are instant and the numbers stay reproducible as
FAERS grows. To analyse a different drug, edit `R/config.R` and delete
`data/raw/`.

## The measures

All three answer one question in different ways: is this event reported more
often for this drug than the rest of FAERS would predict?

| Measure | Signal convention |
| --- | --- |
| PRR, proportional reporting ratio | PRR ≥ 2, observed ≥ 3, χ² ≥ 4 (Evans criteria) |
| ROR, reporting odds ratio | Lower bound of the 95% CI > 1 |
| IC, information component | IC025 > 0 (WHO-UMC) |

They disagree on borderline cases, so the pipeline reports all three and says
which fired. What it produces are signals of disproportionate reporting, not
signals: see [docs/regulatory-context.md](docs/regulatory-context.md) for why
that distinction matters.

## What is in here

```
R/01_fetch.R … R/08_validation.R   The pipeline, in order
R/disproportionality.R             PRR, ROR, IC and χ² from the published formulas
R/config.R                         Every study parameter in one place
tests/                             Formulas against hand-worked values and against pvda
docs/                              The write-ups below
data/, figures/                    Cached queries, derived tables, generated figures
```

| Document | What it covers |
| --- | --- |
| [report.md](docs/report.md) | The full write-up: background, results, discussion |
| [cleaning-decisions.md](docs/cleaning-decisions.md) | Every decision on the data and what it cost in records |
| [results-and-performance.md](docs/results-and-performance.md) | Subgroup results, measured performance, the error that reversed it |
| [regulatory-context.md](docs/regulatory-context.md) | How this maps onto GVP Module IX and Addendum I |
| [research-context.md](docs/research-context.md) | How it compares with published work, and what is left to do |
| [case-examples/](docs/case-examples/) | Ten public reports processed as ICSRs |

## Decisions that shaped the result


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
as negative controls. They are there to fail. If one of them flags on effect
size, my denominator is wrong and nothing else in the output can be trusted.
One of them does flag in the US subgroup, on a confidence bound at a PRR of
1.23, which is a different and less alarming thing; the subgroup section below
works through the distinction.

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
- [GVP Module IX Addendum I – Methodological aspects of signal detection](https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-good-pharmacovigilance-practices-gvp-module-ix-addendum-i-methodological-aspects-signal-detection-spontaneous-reports-suspected-adverse-reactions_en.pdf)
- [Ozempic Summary of Product Characteristics](https://www.medicines.org.uk/emc/product/9750/smpc) (used to verify the reference set)
- Evans SJW, Waller PC, Davis S. Use of proportional reporting ratios for
  signal generation from spontaneous adverse drug reaction reports.
  *Pharmacoepidemiol Drug Saf* 2001;10:483–486.

The rest, including the methodological literature this project leans on, is in
[docs/research-context.md](docs/research-context.md).

## Licence


MIT. See `LICENSE`.
