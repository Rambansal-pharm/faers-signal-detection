# Subgroup results and detection performance

What came out of the subgroup analysis, how well the three criteria actually
performed against a reference set, and the reference-set error that reversed
the answer.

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
