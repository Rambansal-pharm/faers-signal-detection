# Pharmacovigilance signal detection in FAERS

**In one sentence:** when patients and doctors report side effects to the US
regulator, this code works out which side effects are reported unusually often
for one particular drug, and how far that finding can be trusted.

The drug here is semaglutide, better known as Ozempic and Wegovy. The reports
come from the FDA Adverse Event Reporting System (FAERS), which holds about
20.7 million of them and is public. The method is called disproportionality
analysis, and it is the standard first step in drug safety monitoring.

What it is not: proof that the drug caused anything. A report means somebody
suspected a link, not that one exists. The whole design of this project is
built around that limit.

Ram Bansal, December 2026. MSc Pharmacology and Drug Discovery, Coventry
University. Built for my own learning rather than for an employer, to get
hands-on with the statistics behind signal detection instead of only reading
about them. All public data; no confidential case data anywhere in the
repository.

## What it found

Gastrointestinal events are reported far more often with semaglutide than with
other drugs. Intestinal obstruction came out highest, reported about 7.5 times
more than expected, with pancreatitis close behind. These are already on the
product label, so finding them is a sign the method works rather than news.

Two findings about the method itself turned out to be more interesting, and
both came from things that went wrong:

- I used headache as a control event, expecting it not to flag. It did. When I
  finally checked the label, headache is listed there as a common side effect,
  so my control was never a control. Correcting that reversed which statistical
  criterion looked best.
- Running the analysis separately by age and country, one control event flagged
  in US reports alone. Not because the drug causes car accidents, but because
  with enough reports the statistics will call almost any small difference real.

Both are written up below, including what I got wrong and how I found out.

## Contents

- [What it found](#what-it-found)
- [How to run it](#how-to-run-it)
- [Which measures are used, and why](#why-these-measures)
- [Decisions that shaped the result](#design-decisions-worth-knowing-about)
- [Where this sits in the regulatory framework](#where-this-sits-in-the-regulatory-framework)
- [What the subgroup analysis found](#what-the-subgroup-analysis-found)
- [Measured detection performance](#measured-detection-performance)
- [How this compares with published work](#how-this-compares-with-published-work)
- [What this project is for](#what-this-project-is-for)
- [Future work](#future-work)
- [Limitations](#limitations)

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

All three answer the same question in different ways: is this event reported
more often for this drug than you would expect, given how often it is reported
for every other drug in the database? Expected here means what the rest of
FAERS would predict, not what happens in untreated patients.

The three disagree on borderline cases, which is why the pipeline runs all
three rather than picking one.

| Measure | Compares | Signal convention |
| --- | --- | --- |
| PRR | Proportion of the event among this drug's reports vs all other drugs | PRR ≥ 2, observed ≥ 3, χ² ≥ 4 (Evans criteria) |
| ROR | Odds of the event among this drug's reports vs all other drugs | Lower bound of 95% CI > 1 |
| IC | log₂(observed / expected), with shrinkage towards zero for small counts | IC025 > 0 (WHO-UMC) |

The three disagree on borderline pairs. That disagreement is informative, so
I report all three rather than picking one (the Addendum I guidance below says
the same): a pair flagged by a single
criterion is weaker evidence than a pair flagged by all three, and the report
names which fired in each case. Section 3.2 of the report shows what this
looks like when it matters, on a negative control that two criteria flagged
and the third correctly rejected.

## How to run it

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
run_all.R                 The whole pipeline in order
R/config.R                Every study parameter in one place
R/disproportionality.R    PRR, ROR, IC and χ² from first principles, with self-tests
R/01_fetch.R              openFDA queries, caching, 2×2 assembly
R/02_clean.R              Deduplication, suspect-drug filter, decision logging
R/03_analysis.R           Disproportionality, cross-check, signal criteria
R/04_figures.R            Forest plot, time series
R/05_field_comparison.R   How far the drug-identifying field moves the denominator
R/06_subgroups.R          SDRs by age band and region, and the masking check
R/07_performance.R        Sensitivity and PPV against the reference set; DME flagging
R/08_validation.R         An evidence worksheet per SDR, verdicts left blank
R/tools/prepare_dme_list.R  Convert EMA's DME spreadsheet into the CSV the pipeline reads

tests/test_disproportionality.R  The formulas against hand-worked values
tests/test_against_pvda.R        The formulas against the pvda package
tests/test_subgroups.R           The subgroup 2×2 and the performance metrics

docs/report.md            The write-up
docs/cleaning-decisions.md   What was done to the data and why
docs/case-examples/       Ten public reports processed as ICSRs
docs/signal-validation/   Generated worksheets, one per SDR

data/raw/                 Cached API responses (not committed)
data/reference/           Reference set, and EMA's DME list once downloaded
data/processed/           Derived tables (committed; they are small)
figures/                  Generated figures
```

The tests run inside `run_all.R`, and `tests/test_subgroups.R` runs before the
subgroup step so a broken 2×2 stops the pipeline rather than producing numbers.
On the run of 17 December 2026 all 22 of its assertions passed.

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

## Where this sits in the regulatory framework

The EU framework for this work is GVP Module IX (Signal management), with the
statistics in its Addendum I, *Methodological aspects of signal detection from
spontaneous reports of suspected adverse reactions*. FAERS is a US database
and GVP is the European guidance, so the regulatory route differs, but the
methods are common to both. The disproportionality measure EudraVigilance
itself implements is the PRR.

One piece of terminology matters more than the rest. What this pipeline
produces are not signals. Addendum I calls them **signals of disproportionate
reporting (SDRs)**: a drug–event combination whose statistic has crossed a
threshold set by a signal detection algorithm. The regulatory vocabulary keeps
SDR separate from *signal* precisely because a disproportionality result may
reflect reporting behaviour rather than a safety issue, and becoming a signal
requires validation against the clinical evidence. Every "flagged" pair in this
repository is an SDR. None of them is a validated signal, and nothing here
performs signal validation.

The thresholds in `R/config.R` are the ones EU practice uses. Evans criteria,
N ≥ 3 with PRR ≥ 2 and χ² ≥ 4, are a signal detection algorithm in Addendum I's
sense, and the ROR and IC criteria apply the lower confidence bound instead of
the point estimate, which the guideline notes is the usual approach. Reporting
all three side by side follows its recommendation that a system integrate
several methods rather than rely on one.

Addendum I also names several things this project runs into. Changes in
reporting frequency can come from duplicated ICSRs, from stimulated reporting,
or from publicity around unfounded safety concerns, none of which reflect a new
safety issue; figure 2 and the deduplication step exist because of the first
two, and the reflux timeline is a picture of the third.

### What this does not do

Against Addendum I, the gaps are specific rather than general:

- Subgroup analysis by age and reporting region is in `R/06_subgroups.R`,
  with the lower paediatric count threshold and a masking check against the
  whole-database result. Run on 17 December 2026; what it found is below.
- Designated medical events are flagged by `R/07_performance.R` against EMA's
  published list. Of the eight events studied, one is a designated medical
  event: **pancreatitis**. Addendum I expects it prioritised for clinical
  review irrespective of any statistical method, which here it does not depend
  on, since it also crosses all three thresholds. The list is generated locally
  by `R/tools/prepare_dme_list.R` rather than committed, because EMA revises it
  and MedDRA terminology is separately licensed. Without it the step is skipped
  and says so.
- Time to SDR is not computed. Addendum I measures a detection system by
  sensitivity, positive predictive value and time to SDR; the first two are now
  in `R/07_performance.R` and the third is not, because it needs cumulative
  counts quarter by quarter.
- Signal validation remains a human step, which is the correct outcome rather
  than a gap to close in code. `R/08_validation.R` assembles the evidence for
  each SDR into a worksheet under `docs/signal-validation/` and leaves every
  judgement field blank. Nothing in this repository is a validated signal.

### What the subgroup analysis found

Six subgroups across eight events, 48 tests, of which 32 crossed at least one
threshold. Exactly one pair was masked, meaning it crossed a threshold in a
subgroup while staying below it in the whole database. It is road traffic
accident in the US, and it is one of the two negative controls.

| | |
| --- | --- |
| Observed / expected | 130 / 105.91 |
| PRR (95% CI) | 1.229 (1.034 to 1.460) |
| ROR (95% CI) | 1.229 (1.034 to 1.461) |
| IC025 | 0.004 |
| Chi-squared (Yates) | 5.29 |
| Evans | not met |
| ROR lower bound > 1 | met |
| IC025 > 0 | met |

This is not a finding about semaglutide and road traffic accidents. It is the
negative control doing the job it was put there to do, and what it exposes is a
property of the criteria rather than of the drug.

The effect size is 1.23. Evans rejected it, because 1.23 is nowhere near the
PRR threshold of 2. The two confidence-bound criteria accepted it, because in a
subgroup holding 58,749 semaglutide reports the interval is narrow enough that
a lower bound of 1.034 clears 1. IC025 came in at 0.004, about as close to the
threshold as a number can be while still being on the wrong side of it.

That is the same failure mode as headache in section 3.2 of the report, and the
same one the performance table measures as a specificity of 0.50 for both
confidence-bound criteria against Evans's 1.00. Two independent routes to one
conclusion: at large sample sizes, asking whether disproportionality is
statistically distinguishable from none stops being a useful question.

Addendum I warns that subgrouping gains sensitivity, and this is the cost side
of that trade. One false positive in 48 tests at a nominal 5% error rate is
unremarkable by itself; what makes it worth reporting is which pair it landed
on, and why.

Two caveats on the control itself. Hypoglycaemia impairing driving is a
recognised concern for antidiabetic drugs as a class, so road traffic accident
is not as mechanism-free a control as I treated it when I chose it, even though
semaglutide alone rarely causes hypoglycaemia. And US reporting is heavily
shaped by litigation activity, which is a reporting explanation available for
almost anything in that subgroup. Neither rescues the pair as a signal; both
are reasons the control was imperfect.

One thing this changes. This README used to say that if a negative control
flags, the denominator is wrong and nothing else can be trusted. That is too
blunt. A control firing on effect size would mean exactly that. A control
firing at PRR 1.23 on a confidence bound alone, with Evans rejecting it, means
the criterion is behaving as designed at large n. The rule should be: a
negative control that flags on Evans invalidates the run; one that flags only
on a lower bound, at trivial effect size, is evidence about the criterion.

### Measured detection performance

Run against the reference set in `data/reference/reference_set.csv`, whose
classifications were checked against the Ozempic SmPC (section 4.8, Table 1) on
17 December 2026.

| Algorithm | TP | FP | FN | TN | Sensitivity | PPV | Specificity |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Evans (PRR>=2, a>=3, chi2>=4) | 4 | 0 | 1 | 1 | 0.80 | 1.00 | 1.00 |
| ROR lower bound > 1 | 5 | 0 | 0 | 1 | 1.00 | 1.00 | 1.00 |
| IC025 > 0 | 5 | 0 | 0 | 1 | 1.00 | 1.00 | 1.00 |

Evans misses one labelled reaction. Headache is listed in the SmPC as a common
adverse reaction, and at a PRR of 1.42 it falls below the threshold of 2, so
Evans rejects it while both confidence-bound criteria catch it. That is a false
negative on a real reaction, not a success.

Addendum I anticipates this. It advises raising the threshold on the ICSR count
rather than on the statistic when you want to limit false positives, which is
exactly the distinction here: Evans raises the statistic to PRR >= 2 and pays
for it by missing reactions with modest effect sizes.

### These numbers replaced an earlier set that was wrong

The first version of this reference set classified headache as a negative
control, on the reasoning that headache has no plausible mechanism and a high
background rate. The SmPC says otherwise, and checking it changed the result
completely.

| | Evans | ROR | IC025 |
| --- | --- | --- | --- |
| Specificity, headache as a negative control | 1.00 | 0.50 | 0.50 |
| Specificity, headache verified as labelled | 1.00 | 1.00 | 1.00 |
| Sensitivity, after correction | 0.80 | 1.00 | 1.00 |

On the first set Evans looked like the best of the three, the only one to
reject both controls. On the corrected set it is the only one that misses a
labelled reaction, and the conclusion inverts. Gastro-oesophageal reflux
disease moved too, from unclassified to a labelled common reaction.

The lesson is about the reference set rather than the statistics. Every
performance figure a detection system reports is a statement about its
reference set first, and an unverified reference set produces confident numbers
that point the wrong way. I had marked these entries VERIFY and had not
verified them.

### What these numbers still cannot tell you

One negative control is left, so specificity is computed on a single event and
all three criteria score 1.00 for want of anything to get wrong. That figure
carries no information, and the comparison above between 0.50 and 1.00 is
really a comparison between two reference sets rather than a measurement of
specificity.

Addendum I is explicit that sensitivity and PPV are relative measures for
comparing competing methods on the database in use, not absolute performance.
With six scored events they rank the three thresholds here and do no more than
that. Making this a real evaluation needs a reference set an order of magnitude
larger, with negative controls chosen by checking the label first rather than
by reasoning about mechanism, which is the mistake documented above.

## How this compares with published work

Honestly: the findings are not new, and the drug-event question has been asked
several times already in the peer-reviewed literature using this same database.
Shu and colleagues published a FAERS disproportionality study of
semaglutide-associated gastrointestinal adverse events in *Frontiers in Public
Health* in 2022. Liu and colleagues compared gastrointestinal reactions across
GLP-1 receptor agonists in *Frontiers in Endocrinology* the same year. Others
have examined impaired gastric emptying across the class. Anyone presenting the
gastrointestinal results here as a discovery would be misrepresenting them, and
the events concerned are on the label.

What this project does differently is not the finding but the reporting around
it, and that is worth something specific. Disproportionality analyses have
become easy to publish and the quality has been widely criticised. The
READUS-PV reporting guideline was developed in 2024 for exactly this reason,
and its authors note that close to three quarters of published disproportionality
studies contain some form of spin: inadequate reporting, overstatement of the
findings, or interpretation that implies causality the design cannot support.

Measured against that, this repository does several things routinely missing
from published analyses of the same kind:

- **Negative controls built into the design.** Events expected not to flag are
  analysed alongside the events of interest, so a broken denominator announces
  itself. Most published analyses report only the events they went looking for.
- **The SDR / signal distinction kept throughout.** What the pipeline produces
  are signals of disproportionate reporting. Nothing here is called a signal,
  and nothing is validated.
- **Detection performance actually measured**, against a declared reference
  set, rather than asserted.
- **Every cleaning decision recorded with what it cost in records**, including
  one that would have changed the denominator tenfold.
- **The code published and the whole thing reproducible** from a clean checkout.
- **Mistakes left in.** A failed cross-check, a failed protocol assumption, and
  a reference-set error that inverted a conclusion are all documented rather
  than quietly corrected.

That last one is the real difference. A published paper reports the analysis
that worked. This repository shows the three that did not, which is more useful
to anybody learning the method and more honest about how the result was reached.

## What this project is for

Its value is as a worked example and as evidence of competence, not as a
contribution to knowledge about semaglutide. Nothing here should change
anyone's prescribing, and nothing here would survive peer review as a novel
finding.

For somebody learning pharmacovigilance, it is a complete and runnable example
of the signal detection step of GVP Module IX, with the statistics implemented
from the published formulas rather than called from a package, and with the
reasoning behind each decision written down next to the decision.

For an employer, it demonstrates that I can implement disproportionality
measures from first principles and validate them against an independent
package, work with a regulatory framework rather than just a method, recognise
when a result is an artefact of my own design choices, and report a finding
against my own earlier conclusion when the evidence changed.

## Future work

In rough order of how much each would improve the work:

1. **More negative controls, chosen by checking the label first.** Only one
   survives, so specificity currently rests on a single event and means
   nothing. This is also the direct lesson of the headache error: pick controls
   by evidence, not by reasoning about mechanism.
2. **Time to SDR**, the third performance measure in Addendum I, which needs
   cumulative counts quarter by quarter. Sensitivity and PPV are implemented;
   this is not.
3. **A comparator drug.** Running the same pipeline against another GLP-1
   receptor agonist would separate what belongs to semaglutide from what
   belongs to the class, which this design cannot currently distinguish.
4. **Subgroup analysis across the full MedDRA hierarchy** rather than eight
   chosen terms, which is where masking would actually be worth hunting for.
5. **A study with a denominator.** Disproportionality cannot estimate risk. A
   cohort study in a database with person-time, such as CPRD, could, and this
   analysis is the kind of thing that says where to point one.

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

- [GVP Module IX – Signal management](https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-good-pharmacovigilance-practices-gvp-module-ix-signal-management-rev-1_en.pdf)
  (Rev 2 came into force 26 November 2026; check for the current revision)
- Fusaroli M, Salvo F, Begaud B, et al. The REporting of A Disproportionality
  Analysis for DrUg Safety Signal Detection Using Individual Case Safety
  Reports in PharmacoVigilance (READUS-PV): development and statement.
  *Drug Saf* 2024. doi:10.1007/s40264-024-01421-9
- Shu Y, He X, Wu P, Liu Y, Ding Y, Zhang Q. Gastrointestinal adverse events
  associated with semaglutide: a pharmacovigilance study based on FDA adverse
  event reporting system. *Front Public Health* 2022;10:996179.
- Liu L, Chen J, Wang L, Chen C, Chen L. Association between different GLP-1
  receptor agonists and gastrointestinal adverse reactions: a real-world
  disproportionality study based on FDA adverse event reporting system
  database. *Front Endocrinol* 2022;13:1043789.
- [Ozempic Summary of Product Characteristics](https://www.medicines.org.uk/emc/product/9750/smpc)
  (used to verify the reference set; updated 28 July 2026)
- [EMA Designated Medical Event (DME) list](https://www.ema.europa.eu/en/documents/other/designated-medical-event-dme-list_en.xlsx)
  (EMA/326038/2020, dated 15 June 2020; 62 preferred terms)
- [GVP Module IX Addendum I – Methodological aspects of signal detection from
  spontaneous reports of suspected adverse reactions](https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-good-pharmacovigilance-practices-gvp-module-ix-addendum-i-methodological-aspects-signal-detection-spontaneous-reports-suspected-adverse-reactions_en.pdf)
- CIOMS Working Group VIII. *Practical aspects of signal detection in
  pharmacovigilance.* Geneva: CIOMS, 2010.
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
