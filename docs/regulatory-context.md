# Where this analysis sits in the regulatory framework

How the pipeline maps onto GVP Module IX and its Addendum I, which terms it
uses, and what it does not do.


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
