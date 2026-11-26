# Methods and provenance

## Source verification status

The supplied workbook was analyzed independently in Python and SAS. The four discrepancy categories were verified against the 2024 SAS code and analysis notes on 2026-11-26. The source remains in ignored raw data and must not be committed. The discrepancy review records original-source line references without reproducing code excerpts.

Verification distinguishes the code from its comments: Q9's chart calculation is appropriate while the notes mislabel percentages and already reject male superiority; Q12's comments list approximately correct treatment rates while the chart response uses the wrong denominator. Q10's suppressed percentages and lower-income recommendation are both present, but not every stated historical percentage can be reconstructed. The historical rendered report was not inspected and the original script was not rerun end to end. The earlier PDF is an assignment brief.

## Resolved rounding arithmetic

The 2024 notes explicitly round 128/419 to 30.55%, then round again to one decimal to obtain 30.6% (source lines 386-392). Independently, 100*128/419 = 30.5489260143%, approximately 30.549%, which rounds directly to 30.5%. The 0.1-percentage-point rounding gap is verified and resolved as double rounding. The separate denominator error remains: both-low among all respondents is 128/1603 = 8.0%, not a conditional percentage.

## Statistical interpretation

The overall tagline p-value is an unadjusted Pearson test (0.0001306, displayed as 0.0001). The plain-video subgroup p-value (approximately 0.099) is the two-sided Wald test of the tagline coefficient in the interaction logistic model, not a separate Pearson subgroup test. The interaction p-value is approximately 0.101; do not claim established differences between the two video groups' tagline effects.

The 42.5% to 65.0% video comparison holds taglines absent. Both groups watched a video. It does not demonstrate video versus no video. Income p = 0.9697 (0.97 in the summary) provides no evidence of an overall association, rather than proof that all income groups are equivalent.

Card holding was not randomized. The lower correct-choice rate among holders is an association; a switching/comparison mechanism remains a hypothesis because it was not measured.

## Execution environment

SAS execution was in SAS OnDemand for Academics, using SAS Studio. The final run completed without execution errors or warnings. FULLSTIMER recorded 1.42 seconds to create the synthetic table and 2.77 seconds to build indexes. These describe one run's environment and cache/resource conditions, not a performance guarantee or proof that indexing improves runtime.

Five million resampled rows add no research evidence and do not recreate the complexity of an enterprise warehouse. The exercise demonstrates actual SAS execution of the listed techniques. SAS Enterprise Guide execution, Power BI Desktop execution, production deployment, stakeholder adoption, and commercial impact are not claimed.
