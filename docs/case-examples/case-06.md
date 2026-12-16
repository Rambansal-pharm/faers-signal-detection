# Case example 06 — Litigation report — semaglutide is concomitant, not suspect

> Processed from a public FAERS record as an exercise in ICSR handling.
> **Not a confidential case and not processed for an employer.**
> Source: openFDA, safetyreportid 16277568.

## 1. Case identifiers

| Field | Value |
| --- | --- |
| FAERS safetyreportid | 16277568 |
| Date received by FDA | 6 May 2019 |
| Reporter country | United States |
| Reporter qualification | **Lawyer** |
| Report type | Spontaneous |

## 2. Patient

| Field | Value |
| --- | --- |
| Age at onset | 60 years |
| Sex | Male |
| Relevant medical history | Hypertension, renal disorder, type 2 diabetes mellitus; 25 drugs recorded in total |

## 3. Drugs

| Drug | Role | Indication | Dose |
| --- | --- | --- | --- |
| Nexium / Nexium 24HR (esomeprazole) | **Suspect** | Gastrooesophageal reflux disease | 20 mg daily |
| Omeprazole | **Suspect** | Gastrooesophageal reflux disease | 20 mg daily |
| Pantoprazole | **Suspect** | Gastrooesophageal reflux disease | 40 mg daily |
| Ozempic (semaglutide) | *Concomitant* | Diabetes mellitus | Not reported |
| Lisinopril | *Concomitant* | Hypertension | Not reported |
| Carvedilol | *Concomitant* | Hypertension | Not reported |
| Tamsulosin | *Concomitant* | Renal disorder | Not reported |
| (17 further concomitant drugs) | *Concomitant* | — | — |


## 4. Reaction terms

| MedDRA PT | Outcome |
| --- | --- |
| Acute kidney injury | Not recovered |
| Chronic kidney disease | Not recovered |
| Gastrooesophageal reflux disease | Not recovered |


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
| Other medically significant | **Yes** | Acute kidney injury and chronic kidney disease |


**Conclusion: Serious (other medically significant)**

Serious, but not attributable to semaglutide. Any expedited obligation falls to the marketing authorisation holders of the suspect proton-pump inhibitors.

## 6. Causality assessment

WHO-UMC categories.

| Element | Assessment |
| --- | --- |
| Temporal relationship plausible | Not assessable for semaglutide; no dates, and the drug is not implicated by the reporter |
| Alternative explanation | **Extensive.** Eight suspect proton-pump inhibitors, pre-existing renal disorder, hypertension, diabetes, and 17 further concomitant medicines |
| Dechallenge | Not recorded |
| Rechallenge | Not recorded |
| Labelled or known class effect | Acute kidney injury is not a labelled reaction to semaglutide; it is the subject of PPI litigation |

**Category: Unlikely (for semaglutide)**

Semaglutide is recorded as a **concomitant** drug. The reporter, a lawyer, implicates eight proton-pump inhibitors as suspect, and the reported events are renal. Reflux appears in this report as the *indication* for the PPIs, not as a reaction to semaglutide. There is no basis for attributing anything here to semaglutide, and this report should not contribute to a semaglutide signal.

## 7. Case narrative

A 60-year-old man with hypertension, a pre-existing renal disorder and type 2 diabetes mellitus was taking 25 medicines, of which eight proton-pump inhibitors were named as suspect drugs by the reporter. The suspect drugs comprised esomeprazole, omeprazole and pantoprazole across several products, all taken for gastrooesophageal reflux disease. He developed acute kidney injury and chronic kidney disease, neither of which had resolved at the time of reporting. Ozempic (semaglutide) was recorded as a concomitant medicine taken for diabetes mellitus, as were lisinopril, carvedilol, tamsulosin and seventeen further products. No dates of administration or onset were recorded for any drug. The report was submitted by a lawyer. Gastrooesophageal reflux disease appears in the reaction list as well as the indication list, which is how the report enters a query for semaglutide and reflux.

## 8. Follow-up required

- [ ] Not pursued for semaglutide: the drug is concomitant and the events are renal
- [ ] Would be pursued by the PPI marketing authorisation holders as the suspect-drug reports

---

**Reviewer note.** This is the most instructive case in the set, and it is the concrete justification for the suspect-drug filter in `02_clean.R`.

A query for "semaglutide AND gastrooesophageal reflux disease" returns this report. Semaglutide is one of 25 drugs, recorded as concomitant. The events are renal. The reflux term is the PPI indication. Counting this report towards a semaglutide reflux signal would be wrong in every respect.

It also shows what litigation-sourced reporting looks like in FAERS: a lawyer-submitted report naming eight suspect products of the same class, filed as part of mass tort activity. These arrive in waves and they distort disproportionality for whichever drug class is being litigated.
