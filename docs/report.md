# Disproportionality analysis of semaglutide in FAERS

**Ram Bansal** · MSc Pharmacology and Drug Discovery, Coventry University
Self-directed project, December 2026

---

## Summary

Gastrointestinal events are reported disproportionately with semaglutide in
FAERS. Across 73,203 semaglutide reports in a database of 20,701,041, intestinal
obstruction showed a reporting odds ratio of 7.60 (95% CI 7.19–8.03) and
pancreatitis 6.43 (6.13–6.74), both flagged by all three signal criteria
applied. These associations are already on the label, so the finding validates
the method rather than discovering anything. The methodological result is
more useful: headache was flagged by the ROR and IC criteria on 3,150 reports
at an ROR of only 1.44 and rejected by Evans, whose PRR threshold of 2 it falls
under. Headache is a labelled common reaction for this drug, so Evans missed a
real one. Section 3.2 sets out how I got that backwards at first.

---

## 1. Background

Semaglutide is a glucagon-like peptide-1 receptor agonist licensed for type 2
diabetes and for weight management, marketed as Ozempic, Rybelsus and Wegovy.
GLP-1 receptor agonists slow gastric emptying as part of their mechanism, which
makes gastrointestinal adverse events biologically expected rather than
surprising. Nausea and vomiting are labelled, very common reactions.

Gastroparesis and intestinal obstruction have attracted regulatory and media
attention as the class has moved from diabetes into much larger weight-management
populations. A plausible mechanism, a fast-growing exposed population and heavy publicity
together make semaglutide a useful test case, because they exercise every bias
spontaneous reporting data is prone to.

**Objective.** To assess whether selected gastrointestinal events are reported
disproportionately with semaglutide in FAERS between 2004 and June 2026, and to
test whether a disproportionality pipeline behaves correctly on events chosen in
advance as positive and negative controls.

## 2. Methods

### 2.1 Data source

FAERS, accessed through the public openFDA API. Query window 1 January 2004 to
30 June 2026. openFDA trails the quarterly FAERS extract by three months or
more, so the final quarters of the window are incomplete.

Database total in window: 20,701,041 reports.

### 2.2 Drug and event definitions

Semaglutide was identified by `patient.drug.openfda.generic_name`, which FDA
normalises against the drug label, giving 73,203 reports. The free-text
`patient.drug.medicinalproduct` field was also queried for comparison and
returned 7,616, or 10.4% of the normalised count, because reporters write
brand names rather than the molecule. Had the free-text field been used as the
denominator, 89.6% of reports would have been missed and every estimate below
would have been inflated roughly tenfold. Full comparison in
[`cleaning-decisions.md`](cleaning-decisions.md).

Events are MedDRA preferred terms. Eight were specified before the analysis ran:

| Event | Role in the design |
| --- | --- |
| Nausea, vomiting | Positive controls: labelled, very common |
| Pancreatitis | Labelled, serious |
| Gastroparesis, intestinal obstruction, gastrooesophageal reflux | Mechanistically plausible, under regulatory attention |
| Headache | Negative control: common but no plausible mechanism |
| Road traffic accident | Negative control: no plausible mechanism at all |

### 2.3 Case selection and cleaning

The contingency counts come from `count=` queries against the whole database. A
separate 300-report sample was pulled for the cleaning demonstration and case
narratives; 54 of those (18.0%) were removed because semaglutide was coded as a
concomitant rather than a suspect drug. Age was missing in 31.3% of sampled
records and sex in 1.2%; both were retained and flagged rather than dropped.
Every decision and its cost is logged in
[`cleaning-decisions.md`](cleaning-decisions.md).

### 2.4 Statistical methods

PRR, ROR and the information component, each with 95% confidence intervals,
computed from the 2×2 contingency table. Estimates suppressed below three
observed reports. Formulas implemented from the published papers in
`R/disproportionality.R` and validated against the `pvda` package on a
synthetic dataset with known cell counts, agreeing to within 0.003 on PRR,
ROR and IC (`tests/test_against_pvda.R`).

Three signal criteria applied side by side:

- **Evans:** PRR ≥ 2, observed ≥ 3, χ² ≥ 4
- **ROR:** lower bound of the 95% CI > 1
- **WHO-UMC:** IC025 > 0

## 3. Results

### 3.1 Disproportionality

| Event | Observed | Expected | ROR (95% CI) | IC025 | χ² | Criteria fired |
| --- | --- | --- | --- | --- | --- | --- |
| Intestinal obstruction | 1,323 | 180.9 | 7.60 (7.19–8.03) | 2.78 | 7,246 | 3 |
| Pancreatitis | 1,767 | 286.0 | 6.43 (6.13–6.74) | 2.55 | 7,722 | 3 |
| Vomiting | 7,511 | 1,657.2 | 5.00 (4.88–5.12) | 2.14 | 21,228 | 3 |
| Nausea | 10,785 | 2,759.8 | 4.46 (4.37–4.55) | 1.93 | 24,333 | 3 |
| Gastrooesophageal reflux | 868 | 280.4 | 3.14 (2.94–3.36) | 1.52 | 1,239 | 3 |
| Gastroparesis | 6 | 1.3 | 4.54 (2.03–10.18) | 0.41 | 13.0 | 3 |
| Headache | 3,150 | 2,228.0 | 1.44 (1.38–1.49) | 0.44 | 394 | 2 |
| Road traffic accident | 168 | 146.3 | 1.15 (0.99–1.34) | −0.06 | 3.1 | 0 |

![Forest plot of reporting odds ratios](../figures/fig1_forest_ror.png)

All six gastrointestinal events were flagged by all three criteria. The ordering
is coherent with the mechanism: the strongest disproportionality is for the
obstructive and inflammatory events, with the common symptomatic events below
them.

Gastroparesis is the weakest result in the table despite firing all three
criteria. Six observed reports against 1.3 expected produces a confidence
interval spanning 2.03 to 10.18, wide enough that the estimate carries little
information. The IC025 of 0.41 shows the shrinkage working as intended. Treat it as a pair
to watch.

### 3.2 Control events

Road traffic accident behaved as a negative control should: 168 observed
against 146.3 expected, an ROR confidence interval of 0.99 to 1.34 crossing 1,
IC025 below zero, and a χ² of 3.1 under the threshold. No criterion fired. That
is the evidence the denominator is sound, and without it nothing else in the
table could be trusted.

Headache fired two of three criteria on an ROR of just 1.44, with 3,150
observed reports narrowing the confidence interval to 1.38–1.49 so that it
excludes 1 comfortably. Evans rejected it, because a PRR of 1.42 sits below the
threshold of 2 however precisely it is estimated.

An earlier version of this report called headache a negative control and read
that rejection as Evans working correctly. That was wrong, and the error was
mine: I chose headache as a control by reasoning that it has no plausible
mechanism and a high background rate, without checking the label. The Ozempic
SmPC lists headache in section 4.8 as a common adverse reaction. It is a
labelled reaction, so the two criteria that flagged it were right and Evans
missed it.

The corrected reading is the opposite of the original one. A PRR threshold of 2
is a blunt instrument against a real reaction whose effect size is genuinely
modest, and GVP Module IX Addendum I says as much when it advises raising the
threshold on the ICSR count rather than on the statistic. Evans buys its
specificity by missing reactions like this one.

Road traffic accident is now the only negative control left in the study, which
is too few to say anything about specificity. Section 3.2 of a future version
should use controls chosen by checking the label first.

### 3.3 Reporting over time

![Quarterly report counts](../figures/fig2_reports_over_time.png)

The timeline plots gastrooesophageal reflux rather than gastroparesis, the
event of primary interest. Gastroparesis has only 6 co-reported cases in the
whole window, which cannot support a trend line; reflux, at 868 reports
spanning June 2018 to June 2026, shows the class-wide reporting pattern that
the gastroparesis count is embedded in.

Reports of reflux with semaglutide are negligible before 2019, rise steadily
from 2021 and accelerate sharply from 2023. The trajectory tracks the drug's
move into weight management and the publicity that followed, not a change in the
product. The final quarters are incomplete because of the openFDA data lag.

This matters directly for interpreting the table above. A substantial part of
the disproportionality may reflect how intensively this drug class has been
reported on, rather than how often these events occur in treated patients.

### 3.5 Reporter type

In the 300-report sample, consumers outnumbered health professionals roughly
three to one across every event:

| Event | Consumer | Health professional | Consumer share |
| --- | --- | --- | --- |
| Gastrooesophageal reflux | 184 | 62 | 75% |
| Nausea | 78 | 27 | 74% |
| Vomiting | 50 | 15 | 77% |
| Headache | 16 | 7 | 70% |
| Pancreatitis | 2 | 0 | 100% |

The ratio holds steady across events. Had consumer reporting been inflating
one event in particular, that event's share would stand out, and none does.
The consumer predominance still affects diagnostic certainty across the board,
and it fits a drug that reached a very large self-identifying patient
population through weight management.

This is computed from the sample, not the full database, so it is indicative
rather than definitive. Pancreatitis has too few sampled reports to support
any reading at all.

## 4. Discussion

The gastrointestinal findings agree with the product label and with the known
pharmacology, since slowed gastric emptying is part of how the drug class
works. Finding them checks the method rather than discovering anything. The
strongest signals are the mechanistically coherent ones and the negative
control is null, which is the main reassurance that the pipeline behaves.

Nothing here can distinguish a drug effect from a reporting effect. Semaglutide
over this period is close to a worst case for notoriety bias: rapid growth in
exposure, heavy media coverage, and active litigation advertising, all of which
raise reporting independently of risk. Figure 2 shows the shape that produces.
Confounding by indication runs the same way, since obesity and type 2 diabetes
themselves cause gastrointestinal disorders.

Testing any of this properly requires a denominator. A cohort study in a
database with exposed patients and person-time, such as CPRD, could estimate
incidence and compare it against an active comparator. Disproportionality
analysis indicates where to point that study; it cannot substitute for it.

## 5. Limitations

FAERS records reports, not exposure, so incidence cannot be calculated and no
estimate here describes risk to a patient. Reporting is voluntary and varies
with publicity, litigation, time since launch and seriousness; for this drug
over this window, every one of those pushes in the same direction. Deduplication
by report ID catches exact duplicates and follow-ups but not distinct report IDs
describing the same event, so counts are an upper bound. Restricting to suspect
drugs removes 18% of reports and makes the counts conservative in the other
direction. Recent quarters are incomplete. Confounding by indication cannot be
separated from drug effect. FDA states plainly that a FAERS report carries no
certainty that the product caused the event.

Disproportionality generates a hypothesis for clinical review. It does not
establish causation, and it cannot be used to compare risk between drugs.

## 6. Conclusion

Gastrointestinal events, including intestinal obstruction and pancreatitis, are
reported substantially more often with semaglutide than with other drugs in
FAERS, consistent with the labelled profile and the known mechanism. The
negative controls behaved as designed, supporting the validity of the pipeline.
The headache result, flagged by the ROR criterion at an ROR of 1.44, illustrates
why a single criterion is insufficient for signal detection at large sample
sizes. None of these results establishes causation.

---

## Declarations

**Data.** All data is public, obtained from the openFDA API on 16 December 2026.
No confidential or patient-identifiable information was used.

**Scope.** Self-directed project undertaken to develop pharmacovigilance
analytical skills. Not conducted for or on behalf of any organisation, and not a
regulatory assessment.

**Code.** Available in this repository. Every number and figure above can be
reproduced by running `run_all.R`.

## References

1. Evans SJW, Waller PC, Davis S. Use of proportional reporting ratios for
   signal generation from spontaneous adverse drug reaction reports.
   *Pharmacoepidemiol Drug Saf* 2001;10:483–486.
2. van Puijenbroek EP, Bate A, Leufkens HGM, et al. A comparison of measures of
   disproportionality for signal detection in spontaneous reporting systems.
   *Pharmacoepidemiol Drug Saf* 2002;11:3–10.
3. Norén GN, Hopstadius J, Bate A. Shrinkage observed-to-expected ratios for
   robust and transparent large-scale pattern discovery. *Stat Methods Med Res*
   2013;22:57–69.
4. openFDA drug adverse event API. https://open.fda.gov/apis/drug/event/
5. pvda: disproportionality functions for pharmacovigilance.
   https://cran.r-project.org/web/packages/pvda/
