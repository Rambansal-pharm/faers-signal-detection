# Disproportionality analysis of [DRUG] in FAERS

**Ram Bansal** · MSc Pharmacology and Drug Discovery, Coventry University
Self-directed project, [MONTH YEAR]

---

## Summary

> Write this last, in three or four sentences. State what you analysed, over
> what window, what the headline finding was with its number, and what it does
> and does not support. A reader who stops here should still know the answer.

---

## 1. Background

Two or three paragraphs.

- What the drug is, its class and mechanism, and its approved indications.
- Why this event is worth examining: known class effect, biological plausibility,
  recent label change, published case series, or regulatory interest.
- What is already established. Cite the label, EMA or MHRA communications, and
  any published pharmacoepidemiology. If the association is already labelled,
  say so: this analysis then validates the method rather than discovering
  anything, and that is a legitimate aim stated honestly.

**Objective.** One sentence. For example: to assess whether [event] is reported
disproportionately with [drug] in FAERS between [dates], and to characterise the
reports that drive any disproportionality.

## 2. Methods

### 2.1 Data source

FAERS, accessed through the public openFDA API. State the exact query window and
note that openFDA trails the quarterly FAERS extract by three months or more, so
the final quarters are incomplete.

### 2.2 Drug and event definitions

State the field used to identify the drug and why. Quantify the difference
between the normalised field and the free-text field if you measured it, because
that number demonstrates you understood the problem rather than just read about
it.

Events are MedDRA preferred terms. List the events analysed, including the
positive and negative controls, and say what each is there for.

### 2.3 Case selection and cleaning

Summarise the decisions, then refer the reader to
[`cleaning-decisions.md`](cleaning-decisions.md) for the full log with counts.
Give the headline numbers here: records retrieved, records retained,
missingness in age and sex.

### 2.4 Statistical methods

PRR, ROR and IC, each with 95% confidence intervals, computed from the 2×2
contingency table. State the rule of N applied and why. State the three signal
criteria and cite them. Note that the formulas were implemented from first
principles and cross-checked against the `pvda` package.

### 2.5 Sensitivity analysis

Restriction to health professional reporters, and anything else you varied.

## 3. Results

### 3.1 Cohort

Reports retrieved, retained, and their characteristics: age distribution, sex
split, reporter type, country, seriousness. One small table. Do not repeat the
same numbers in prose underneath it.

### 3.2 Disproportionality

Insert the results table from `data/processed/results.csv`, trimmed to the
columns a reader needs: event, observed, expected, PRR with CI, ROR with CI,
IC025, and how many criteria fired.

![Forest plot of reporting odds ratios](../figures/fig1_forest_ror.png)

One or two sentences reading the figure. Name the pairs that flagged under all
three criteria and the ones where the criteria disagreed.

### 3.3 Control events

State explicitly what the negative controls did. If they did not flag, say so:
it is evidence your denominator is sound, and it is the first thing a careful
reader checks.

### 3.4 Reporting over time

![Quarterly report counts](../figures/fig2_reports_over_time.png)

Describe the trajectory. If there is a step change, look for what happened at
that date: a label update, an FDA communication, media coverage, or litigation
advertising. If you find one, say so plainly, because it bears directly on how
the disproportionality should be read.

## 4. Discussion

Three or four paragraphs.

- What the finding is, stated carefully. "X was reported Y times more often than
  expected relative to all other drugs in FAERS" — not "X causes Y".
- Whether it agrees with the label and with published literature.
- What the plausible mechanism would be, if there is one, flagged as hypothesis.
- What would be needed to test it properly: a cohort or case-control study in a
  database with a denominator, such as CPRD, with the exposed population and
  person-time that FAERS cannot provide.

## 5. Limitations

Write these as prose, not a list, and do not soften them. The limitations
section is the part of a safety analysis that a hiring manager reads most
closely, because it shows whether you understand what the data can carry.

Cover: absent denominator and the impossibility of incidence; voluntary
reporting and its variation by drug, indication and time since launch;
notoriety bias and what Figure 2 shows about it; confounding by indication;
unresolved cross-ID duplicates; the incompleteness of recent quarters; and the
fact that FDA states a report carries no certainty of causation.

Close with the point directly: disproportionality generates a hypothesis for
review. It does not establish causation, and it cannot be used to compare risk
between drugs.

## 6. Conclusion

Two or three sentences. What you found, what it means, what it does not mean.

---

## Declarations

**Data.** All data is public, obtained from the openFDA API. No confidential or
patient-identifiable information was used.

**Scope.** Self-directed project undertaken to develop pharmacovigilance
analytical skills. Not conducted for or on behalf of any organisation, and not
a regulatory assessment.

**Code.** Available in this repository. Every figure and number can be
reproduced by running `run_all.R`.

## References

Number them and include the three methodological papers listed in the README,
the drug's current label, and any regulatory communications you cite.
