# Case example [NN]

> Processed from a public FAERS record as an exercise in ICSR handling.
> This is **not** a confidential case and was **not** processed for an employer.
> Source: openFDA, safetyreportid as stated below.

---

## 1. Case identifiers

| Field | Value |
| --- | --- |
| FAERS safetyreportid | |
| Date report received by FDA | |
| Reporter country | |
| Reporter qualification | Health professional / Consumer / Lawyer / Unknown |
| Report type | Initial / Follow-up |

## 2. Patient

| Field | Value |
| --- | --- |
| Age at onset | |
| Sex | |
| Relevant medical history | As reported / Not reported |

> Note any missing fields explicitly. "Not reported" is information; a blank is
> an unanswered question.

## 3. Suspect and concomitant drugs

| Drug | Role | Indication | Dose | Route |
| --- | --- | --- | --- | --- |
| | Suspect | | | |
| | Concomitant | | | |

> Role is taken from `drugcharacterization`: 1 = suspect, 2 = concomitant,
> 3 = interacting. Getting this wrong is the most common error in case
> processing, because it decides what the event is attributed to.

## 4. Reaction terms, coded in MedDRA

| Verbatim term as reported | MedDRA PT | MedDRA SOC | Outcome |
| --- | --- | --- | --- |
| | | | |

> Code the verbatim term, do not interpret it. If the reporter wrote
> "stomach stopped working", the PT is chosen from what that maps to, and the
> verbatim text stays in the record so the coding can be audited.
>
> MedDRA access: through your university's subscription, retrieved with your
> institutional email. Do not commit MedDRA dictionary files to this
> repository; the licence is for non-commercial educational use and does not
> permit redistribution. Publish the codes, not the dictionary.

## 5. Seriousness assessment

Assessed against the ICH E2A criteria. An event is serious if it meets **any**
of the following:

| Criterion | Met? | Basis |
| --- | --- | --- |
| Death | | |
| Life-threatening | | |
| Required or prolonged hospitalisation | | |
| Persistent or significant disability or incapacity | | |
| Congenital anomaly or birth defect | | |
| Other medically significant event | | |

**Seriousness conclusion:** Serious / Non-serious

**Reporting clock, if this were a live case:** a serious, unexpected,
drug-related reaction is expeditable within 15 calendar days of first receipt.
Non-serious cases go into periodic reporting. State which applies and why.

> "Severe" and "serious" are not synonyms, and confusing them is a standard
> interview trap. A severe headache is non-serious. A brief hospitalisation for
> a mild event is serious.

## 6. Causality assessment

Method: WHO-UMC causality categories.

| Element | Assessment |
| --- | --- |
| Temporal relationship plausible? | |
| Alternative explanation (disease, other drug)? | |
| Dechallenge | Positive / Negative / Not done / Unknown |
| Rechallenge | Positive / Negative / Not done / Unknown |
| Known class effect or labelled reaction? | |

**Category:** Certain / Probable / Possible / Unlikely / Conditional / Unassessable

**Justification:** two or three sentences. Say what drove the category and what
information, if present, would have changed it.

> Most FAERS records land on *Possible* because dechallenge and rechallenge are
> rarely documented. Saying so is correct. Reaching for *Probable* on thin
> information is the error.

## 7. Case narrative

Write chronologically, in continuous prose, in the past tense. No bullet points.
Target 150 to 250 words.

Order: patient description → relevant history → drug started, with dose and date
→ event onset with its interval from start → clinical course and any treatment
→ dechallenge and rechallenge if recorded → outcome → reporter's assessment.

Do not interpret in the narrative. Do not speculate about mechanism. State only
what the record contains, and say plainly where it is silent.

[Narrative here]

## 8. Company assessment / follow-up

What is missing, and the specific questions a follow-up letter would ask:

- [ ] Date of onset relative to the first dose
- [ ] Dose and formulation
- [ ] Whether the drug was stopped, and what happened
- [ ] Concomitant medication with dates
- [ ] Relevant investigations and results
- [ ] Outcome at last contact

---

## Reviewer notes

What was difficult about this case, and where the ambiguity was. These notes
are for your own learning, so keep them. They are what you will draw on in an
interview when asked to talk through a case you have handled.
