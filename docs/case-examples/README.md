# Case examples

Ten public FAERS records processed as individual case safety reports: MedDRA
terms reviewed, ICH E2A seriousness criteria applied, WHO-UMC causality
assigned, and a chronological narrative written for each.

**These are public records.** They are not confidential cases, were not
processed for an employer, and carry no patient-identifiable information. Each
is traceable to its `safetyreportid` in openFDA.

**Attribution.** As stated in the repository README, these case write-ups were
produced with AI assistance as a learning exercise. They are not evidence of
professional case-processing experience.

---

## The ten cases

| File | Report ID | Reporter | Serious | Causality | Why it is here |
| --- | --- | --- | --- | --- | --- |
| [case-01](case-01.md) | 15739360 | Pharmacist | Hospitalisation | Possible | Rechallenge marked positive with no recorded outcome |
| [case-02](case-02.md) | 15038048 | Consumer | No | Possible | Coherent class effect with one term that does not fit |
| [case-03](case-03.md) | 15038150 | Consumer | No | **Probable** | Clean positive dechallenge, all four events resolved |
| [case-04](case-04.md) | 15732003 | Other HP | No | Possible | Positive dechallenge in an otherwise empty record |
| [case-05](case-05.md) | 15732082 | Consumer | No | Possible | Same drug entered three times; partial dechallenge |
| [case-06](case-06.md) | 16277568 | **Lawyer** | Other medically significant | **Unlikely** | PPI litigation report; semaglutide is concomitant |
| [case-07](case-07.md) | 16312739 | Consumer | Other medically significant | **Unassessable** | Second litigation report, demographics absent |
| [case-08](case-08.md) | 19645666 | Consumer | No | Possible | Ten reaction terms on one report |
| [case-09](case-09.md) | 15038291 | Consumer | No | Possible | Duplicate drug entries, conflicting outcomes |
| [case-10](case-10.md) | 15441195 | Other HP | No | **Unassessable** | Too incomplete to judge, and saying so |

## What the set is designed to show

**Seriousness is not severity.** Cases 6 and 7 are serious on the "other
medically significant" criterion while cases 2, 5 and 8, with far more symptoms,
are non-serious. The criteria are regulatory, not clinical impressions.

**Dechallenge is only as good as its record.** Cases 3 and 4 both have a
positive dechallenge. Case 3 supports *Probable*; case 4 does not, because
nothing else in the record is filled in. Case 1 has a positive rechallenge that
supports nothing, because the outcome of readministration was never recorded.

**The suspect-drug distinction decides what a report means.** Cases 6 and 7 are
proton-pump inhibitor litigation reports. Semaglutide is a concomitant drug,
the suspect drugs are PPIs, the events are renal, and "gastrooesophageal reflux
disease" appears because it is the PPI *indication*. Both reports are returned
by a query for semaglutide and reflux. Counting them would be wrong in every
respect, and the filter in `02_clean.R` exists because of reports like these.

**Unlikely and Unassessable are different judgements.** Case 6 records enough to
say semaglutide probably did not cause the renal events. Case 7 records so
little that no judgement is possible, including a negative one. Case 10 is the
same conclusion reached from a near-empty record. Forcing *Possible* onto these
would be the error.

## A caveat on MedDRA coding

Reaction terms in FAERS are already MedDRA preferred terms. The openFDA extract
does not expose the reporter's verbatim text, so **no verbatim-to-PT coding was
performed on these cases**. Coding a verbatim description into the MedDRA
hierarchy is a distinct skill and this exercise did not practise it.

What these cases do demonstrate is reading a coded reaction set, applying the
seriousness criteria, assessing causality against the available evidence, and
identifying what follow-up would be needed.
