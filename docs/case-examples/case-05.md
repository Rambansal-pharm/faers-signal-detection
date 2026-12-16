# Case example 05 — Same drug entered three times, mixed outcomes

> Processed from a public FAERS record as an exercise in ICSR handling.
> **Not a confidential case and not processed for an employer.**
> Source: openFDA, safetyreportid 15732082.

## 1. Case identifiers

| Field | Value |
| --- | --- |
| FAERS safetyreportid | 15732082 |
| Date received by FDA | 17 December 2018 |
| Reporter country | United States |
| Reporter qualification | Consumer |
| Report type | Spontaneous |

## 2. Patient

| Field | Value |
| --- | --- |
| Age at onset | 53 years |
| Sex | Female |
| Relevant medical history | Type 2 diabetes mellitus (recorded on one of the three entries) |

## 3. Drugs

| Drug | Role | Indication | Dose |
| --- | --- | --- | --- |
| Ozempic (semaglutide) | Suspect | Type 2 diabetes mellitus | 0.25 mg weekly |
| Ozempic (semaglutide) | Suspect | Not reported | 0.5 mg weekly |
| Ozempic (semaglutide) | Suspect | Not reported | 1 mg weekly |


## 4. Reaction terms

| MedDRA PT | Outcome |
| --- | --- |
| Nausea | Recovered/resolved |
| Gastrooesophageal reflux disease | Not recovered |
| Dyspepsia | Not recovered |
| Eructation | Not recovered |
| Flatulence | Not recovered |


> Reaction terms are the MedDRA preferred terms **as recorded in FAERS**. The
> openFDA extract does not expose the reporter's verbatim text, so no
> verbatim-to-PT coding was performed on these cases.

## 5. Seriousness assessment

| Criterion | Met | Basis |
| --- | --- | --- |
| Death | No |  |
| Life-threatening | No |  |
| Hospitalisation | No |  |
| Disabling | No |  |
| Congenital anomaly | No |  |
| Other medically significant | No |  |


**Conclusion: Non-serious**

Non-serious: periodic reporting.

## 6. Causality assessment

WHO-UMC categories.

| Element | Assessment |
| --- | --- |
| Temporal relationship plausible | Plausible; the three dose entries are consistent with the standard escalation schedule |
| Alternative explanation | None apparent |
| Dechallenge | **Positive, partial** — drug withdrawn; nausea resolved, four events did not |
| Rechallenge | Unknown |
| Labelled or known class effect | All five terms are labelled or consistent with the class |

**Category: Possible**

The partial dechallenge is what holds this at *Possible*. One of five events resolved after withdrawal and four did not, which is weaker evidence than a clean resolution. Persistence after withdrawal does not exclude the drug, but it does not support it either.

## 7. Case narrative

A 53-year-old woman received Ozempic (semaglutide) for type 2 diabetes mellitus. The report records three separate drug entries at 0.25 mg, 0.5 mg and 1 mg weekly, consistent with the standard dose-escalation schedule rather than three distinct products. She experienced nausea, gastrooesophageal reflux disease, dyspepsia, eructation and flatulence. The dates of administration and of onset were not recorded. The drug was withdrawn. The nausea resolved; the reflux, dyspepsia, eructation and flatulence had not resolved at the time of reporting. Whether the drug was readministered is recorded as unknown. No concomitant medication was listed and no further medical history was provided. The case was reported by the patient and was not classified as serious.

## 8. Follow-up required

- [ ] Confirmation that the three entries are one course of escalating treatment
- [ ] Dates for each dose step, and onset dates for each event
- [ ] How long after withdrawal the assessment of non-resolution was made
- [ ] Concomitant medication

---

**Reviewer note.** The three Ozempic entries matter for counting as well as for clinical reading. A pipeline that counts drug entries rather than reports would treat this one patient as three exposures. It is also a reminder that persistence after withdrawal is weak evidence in both directions, not evidence against.
