# Cleaning decisions

Every decision taken on the raw data, why it was taken, and what it cost in
records. Fill the counts in from `data/processed/cleaning_log.csv` after
running the pipeline.

This file exists because in an interview the question is not "what is a PRR".
It is "what did you do about duplicates", and a candidate who can answer that
from memory, with numbers, is a different proposition from one who cannot.

---

## Summary

| Step | Decision | Records before | Records after | Removed |
| --- | --- | --- | --- | --- |
| Load | Flattened nested JSON to one row per report | | | |
| Deduplicate | Kept latest record per `safetyreportid` | | | |
| Primary suspect | Kept reports where the study drug is suspect or interacting | | | |
| Demographics | Retained missing values, flagged them | | | |
| Unnest reactions | Expanded to one row per report–reaction pair | | | |

---

## 1. Duplicate reports

**The problem.** The same clinical event reaches FDA by several routes. A
patient reports to the manufacturer, the manufacturer submits under its
regulatory obligation, the patient also submits directly through MedWatch, and
a follow-up arrives weeks later carrying new information. Each of these becomes
a record. Counting all of them inflates cell *a* and manufactures
disproportionality out of reporting behaviour.

**What was done.** Records were sorted by `safetyreportid` and receipt date, and
the latest version of each ID retained.

**What this does not solve.** Genuinely distinct report IDs describing the same
underlying event. Resolving those needs probabilistic matching on age, sex,
country, onset date and reaction set, which is not implemented here. The
residual duplication rate is therefore unknown and the counts should be read as
an upper bound.

> Record the number removed, and say whether it was higher than you expected.

## 2. Primary suspect drug

**The problem.** `drugcharacterization` marks each drug on a report as
1 (suspect), 2 (concomitant) or 3 (interacting). A patient on eight medicines
generates one report in which seven drugs are bystanders. Counting concomitant
mentions makes every commonly co-prescribed medicine look associated with
everything, and it is the single most common error in naive FAERS analyses.

**What was done.** Reports retained only where the study drug is recorded as
suspect or interacting.

**Trade-off.** This is the conservative choice. It discards reports where the
study drug may genuinely have contributed but was coded as concomitant, so the
counts are an underestimate in that direction. State which way you would rather
be wrong and why.

## 3. Drug name identification

**The problem.** `patient.drug.medicinalproduct` is free text exactly as the
reporter typed it. One drug appears under its brand names, its generic name,
combination product names and misspellings. Querying that field gives a
denominator that is wrong by an unknown margin, and nothing in the output
reveals it.

**What was done.** `patient.drug.openfda.generic_name` was used, which FDA
normalises against the drug label.

> **Worth quantifying.** Run the same count query against both fields and record
> the difference here. One number, and it demonstrates you understood the
> problem rather than read about it.

| Field | Reports matched |
| --- | --- |
| `patient.drug.openfda.generic_name` | |
| `patient.drug.medicinalproduct` | |

## 4. Missing demographics

**The problem.** Age and sex are absent from a large share of reports, and the
temptation is to drop incomplete records. That is wrong here, because
missingness in FAERS is not random: consumer reports carry less detail than
clinician reports, so dropping incomplete records biases the sample towards
professionally reported cases, which differ systematically in seriousness and
diagnostic certainty.

**What was done.** Incomplete records were retained and flagged. Ages above 120
or below 0 were set to missing as data entry errors. Only the stratified
sub-analyses exclude missing values, and they say so.

**Missingness observed:** age [__]%, sex [__]%.

## 5. Reporter qualification

**The problem.** Consumer reports are not worthless, but they carry lower
diagnostic certainty than clinician reports, and their share varies by drug and
over time, particularly where litigation advertising is active.

**What was done.** All reports retained and tagged by reporter type. A
sensitivity analysis restricted to health professional reports tests whether the
finding survives.

**Result of that sensitivity analysis:** [state it, including if the signal
weakened or disappeared].

## 6. One row per reaction

**The problem, which is not really a problem.** Reports carry several reaction
terms. Expanding to one row per report–reaction pair means a report listing six
reactions contributes to six event counts.

**Why that is correct.** Disproportionality counts reports *mentioning* an
event, and a report genuinely does mention all six. The consequence is that the
cell counts do not sum to the report total, which is expected and should not be
"fixed".

---

## What I would do differently with more time

Written honestly. Candidates for this list: probabilistic deduplication across
report IDs; restricting to the drug's approved indication to reduce confounding;
comparing against an active comparator within the same class rather than against
all other drugs, which is a much stronger design; and stratifying by time period
around the label change.
