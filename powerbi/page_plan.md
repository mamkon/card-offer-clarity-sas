# Power BI page plan

Status: DAX and implementation plan authored; no PBIX or live dashboard has been built or executed. The regional-bank application is a fictional scenario. Every page must display that label. All data inputs must be aggregate CSVs in outputs/, never the raw workbook or respondent-level tables.

## Obtain the CSVs

Stage 3 exported 15 aggregate CSVs to the SAS server's outputs folder. All 15 have now been downloaded into this repository's outputs folder and validated against source counts, real rates, and synthetic tolerances. The saved SAS HTML evidence is also present. Use the CSVs as model inputs; HTML files are supporting evidence only.

## Model and Power Query

Use a folder parameter selected by the report builder, not a hard-coded personal path. Whitelist these real-data files:

- kpi_treatment.csv
- kpi_sex.csv
- kpi_income.csv
- kpi_havecard.csv
- kpi_education.csv
- kpi_overall.csv
- kpi_survey.csv
- quality_summary.csv
- discrepancy_review.csv (authored aggregate review metadata supplied with this stage)

Exclude every filename beginning synthetic_ from the decision pages. If later added to a separate performance page, label it SYNTHETIC and do not connect it to the real-data measures.

Append the first five files into choice_kpis. Add a breakdown value before appending: treatment, sex, income, card_holding, or education. Retain video and tagline for treatment; male for sex; hh_inc for income; havecard for card holding; highest_ed for education. Power Query append supplies nulls for inapplicable fields. Do not create a group-key column that filters individual treatment cells independently of video/tagline.

Set respondents and chose_best to whole numbers. Rates from CSVs are numeric fractions, not formatted percent strings. Retain choice_rate for QA; measures recompute from counts. Load kpi_overall, kpi_survey, quality_summary, and discrepancy_review separately, without relationships to choice_kpis or each other. The aggregate tables cannot support combined demographic/treatment slicers.

Keep exactly one breakdown selected through a locked page filter. Hide inapplicable group fields and do not sync demographic slicers across pages. Card Holding Rate is an overall measure from kpi_overall; label its card 'Card holding, all respondents' and disable interactions implying a subgroup rate.

## Pages

| Page | Data and locked filter | Visuals and intended reading |
| --- | --- | --- |
| 1. KPI overview | choice_kpis, breakdown=treatment; kpi_overall; quality_summary | Cards: 1,603 respondents, 783 best choices, 48.8% correct-choice rate, 74.4% overall card holding. Quality note: 3 missing ages and 1 age over 100, all rows retained. |
| 2. Treatment comparison | choice_kpis, breakdown=treatment | A 2x2 matrix or small-multiple column chart: video on rows/axis, tagline on columns/panels. Fixed 0%-100% axis; show 42.5%, 36.8%, 65.0%, 51.1%. Tooltip: numerator, denominator, and lift versus Baseline within the same tagline. No-tagline implemental lift is about 22.5 pp; superfluous-tagline implemental lift is about 14.3 pp. |
| 3. Income | choice_kpis, breakdown=income | Income categories sorted by explicit order: Under 25k, 25-49k, 50-74k, 75-99k, 100-149k, 150k+. Line with markers on a fixed 0%-100% axis and labels/count tooltips. This 'flat-line' page must show actual values, not force identical heights: 48.3%, 48.9%, 47.4%, 50.8%, 51.1%, 48.9%. Annotation: Pearson p=0.9697, no evidence of an overall association; not proof of equivalence. |
| 4. Card-holder comparison | choice_kpis, breakdown=card_holding | Two bars: havecard=0 'No card', 55.9% (229/410); havecard=1 'Has card', 46.4% (554/1193). Fixed 0%-100% axis. Annotation: Pearson p=0.0010, association only. Switcher-comparison mechanism is a hypothesis, not an observed finding. |
| 5. Discrepancy review | discrepancy_review; optional separate survey table | Table: item, 2024 value, validated value, root cause, effect on the decision. Include provenance_status to distinguish original code-and-notes verification from historical rendered-output verification. Optional survey table uses one row per metric with numerator, denominator, and Survey Share. |

The significance annotations are documented text from verified SAS/Python results, not new DAX tests. No individual data are available for recalculating tests under arbitrary slicers.

## Statistical wording

Taglines reduced correct choices overall (p = 0.0001); within the plain-video group alone the effect was not significant (p = 0.099).

Plain video means Baseline. The first p-value is Pearson; the second is the logistic coefficient's Wald test within Baseline. Interaction p is approximately 0.101; do not claim established heterogeneity between video groups.

## Required checks in Power BI Desktop

1. Each breakdown totals 1,603 respondents and 783 best choices. Without exactly one breakdown, rate/count measures return blank.
2. Treatment cells reproduce the four validated fractions. Lift is zero for Baseline and preserves tagline when switching video. Do not average displayed rates.
3. Income ordering is numeric, not alphabetic. No demographic selection changes treatment results through an invented relationship.
4. Overall card holding is 1193/1603; demographic card-holding rates are not available from these exports.
5. Survey shares use denominators 1603, 419, 140, and 226. A missing or zero denominator yields blank.
6. Only whitelisted real-data CSVs feed decision visuals. Verify refresh and measures in Power BI Desktop before calling the dashboard complete.
