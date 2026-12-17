# Research context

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

## Where the open questions are

These are gaps the field states for itself, not ones I have inferred.

Fusaroli and colleagues at the Uppsala Monitoring Centre close their review of
the pitfalls of disproportionality analysis by saying that further development
of tools to detect and mitigate biases in these analyses, and to assess their
risk of bias, is needed (*Drug Saf* 2026;49:147-162,
doi:10.1007/s40264-025-01604-y). The same paper warns that subgrouping reduces
sample size and may introduce or amplify biases, and so needs care. The road
traffic accident result in this repository is a small worked example of that
warning: a control event that crossed threshold in one subgroup and nowhere
else.

An earlier review from the same group calls for methods to communicate
disproportionality results more transparently, and to map and address
pharmacovigilance biases (*Expert Opin Drug Saf* 2024;23:981-994,
doi:10.1080/14740338.2024.2368817).

Masking is unsettled and moving. Three 2026 papers attack it differently: a
hierarchical Bayesian method called MCSG that estimates background rates
robust to masking (*Drug Saf* 2026;49:481-491, doi:10.1007/s40264-025-01632-8);
a comparison of two unmasking strategies for COVID-19 vaccine reports across
the Dutch and Spanish national databases (*Drug Saf* 2026;49:581-590,
doi:10.1007/s40264-025-01644-4); and an outlier-based unmasking algorithm
applied to the Spanish FEDRA database, where removing 0.4% of drug-event
combinations shifted the lower confidence bound for between 14.6% and 48.1% of
the rest (*Eur J Clin Pharmacol* 2026;82(10),
doi:10.1007/s00228-026-04185-6).

This pipeline detects masking by subgroup. It does not unmask. Implementing
outlier removal and counting how many SDRs it reveals is the most concrete
extension available here, and it is the one I would do next.

References above were located through PubMed.

## Full reference list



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
