# KPI definitions

Definitions established before the Stage 1 implementation.

## Context and grain

Card Offer Clarity: KPI Reporting and Discrepancy Review.
The regional-bank application is a fictional scenario. The source is an online experiment, not bank customer data. One row represents one respondent; `resp_id` is the unique identifier. Expected source: 1,603 respondents and 68 variables on sheet `cred_card`.

## Metrics

- Population: all 1,603 respondents unless a denominator is explicitly stated.
- Correct-choice count: number of respondents with `chosedom = 1`.
- Correct-choice rate: correct-choice count divided by all respondents in the group. Missing outcomes remain in the denominator and are reported separately.
- Card holding rate: number with `havecard = 1` divided by all respondents.
- Treatment groups: joint values of `video` and `tagline`; each cell uses its own respondent denominator.
- Demographic groups: within-group denominators for `male`, `hh_inc`, `havecard`, and `highest_ed`. Missing group values must be included explicitly.
- Rates are fractions; present percentages to one decimal place. Lift in percentage points is 100 times the difference between rates.

## Stage 2 reporting and statistical methods

- Grouped output columns: `respondents` is the count of all rows in the group; `chose_best` is the count with `chosedom = 1`; `choice_rate = chose_best / respondents`, formatted `percent8.1` in SAS.
- Each of the five grouped KPI tables must reconcile to source totals: 1,603 respondents and 783 best-card choices. Source totals are computed directly, not inferred from rounded rates.
- Chi-square tests: Pearson independence tests for `video`, `tagline`, and `hh_inc`, each against `chosedom`. Use no Yates continuity correction, matching SAS PROC FREQ's Pearson Chi-Square statistic. Tests exclude missing values in either variable; print the analysis population. All 1,603 current records are complete for these test fields.
- The earlier target p-values (video approximately 3.6e-13; tagline approximately 0.00016) correspond to Yates-corrected 2x2 tests. Uncorrected Pearson p-values are 2.46734553e-13 and 0.000130592069, respectively. Keep these test variants distinct; do not change the data to force agreement.
- Logistic regression: unweighted maximum likelihood, with `chosedom = 1` as the event. Include video, tagline, and their interaction. Reference categories are `Baseline` and `No taglines`, using reference indicator coding.
- The intercept is the baseline/no-taglines log odds. The video coefficient compares Implemental with Baseline when there are no taglines. The tagline coefficient compares Superfluous taglines with No taglines under Baseline. The interaction is the additional change in log odds when both nonreference categories occur. Coefficients are not percentage-point changes.
- Logistic analysis uses complete cases for outcome, video, and tagline. Print rows used/excluded, convergence, coefficients, standard errors, and two-sided Wald p-values. Python uses statsmodels; SAS uses PROC LOGISTIC. Mathematical models and reference coding match; no SAS/Python execution comparison is claimed until the new SAS files are run.
- Treat income and sex comparisons as associations, not causal effects. A nonsignificant income result does not prove equivalence or that every possible income-specific treatment effect is absent.
- Added in Stage 3: Pearson chi-square for `havecard` versus `chosedom`, without continuity correction. Card holding was not randomized; report an association, never a causal effect.

## Quality rules

- Count all rows, distinct nonmissing IDs, missing IDs, duplicated IDs, and source variables.
- Missing age: blank or missing numeric `age`.
- Age over 100: nonmissing numeric age strictly greater than 100.
- `age_quality_flag`: age is missing or above 100. Expected: three missing ages and one age above 100 (recorded as 200).
- Never delete flagged respondents. Exclude their ages from age statistics only by setting derived `age_for_stats` to missing. Do not overwrite the original age.
- Expected correct-choice count: 783. Verification must stop with a failure if expected source counts differ.

## Survey definitions for later stages

- Both low: nonmissing `easy_choice <= 2` and nonmissing `confidence <= 2`, divided by all respondents.
- Low confidence given low easiness: both-low count divided by the low-easiness count.
- Low easiness given low confidence: both-low count divided by the low-confidence count.
- High easiness given neutral confidence: count with `easy_choice >= 5` and `confidence = 4`, divided by count with `confidence = 4`.
- Missing values never qualify as low scores. Zero denominators produce missing rates.
- Exact survey checks: 128/1603, 128/419, 128/140, and 23/226, respectively. SAS and Python retain numerator, denominator, and fractional share together.

## Synthetic performance test and exports

- Five million rows are independently resampled with replacement from the 1,603 source respondents using SAS seed 2026. The synthetic row identifier is new; no respondent ID is exported.
- Keep only fields used by the grouped choice and survey KPIs. Build indexes and demonstrate WHERE filtering; use PROC SUMMARY NWAY and a hash lookup against the real treatment reference table. FULLSTIMER logs resource usage when SAS executes.
- Every synthetic grouped choice rate (treatment, sex, income, card holding, education), the overall correct-choice rate, and the overall card-holding rate must differ from the corresponding real rate by at most 0.01, or one percentage point. Missing rates or a row total other than five million cause failure.
- Sampling variation is expected. Do not change seeds to conceal a failed tolerance check. Indexes are demonstrated without claiming they improve runtime; the runtime and WORK space are environment-dependent.
- All four synthetic survey shares must also be within one percentage point of the real shares; a missing conditional share fails the check.
- Only aggregate tables are exported. CSV rates are numeric fractions for Power BI. Synthetic outputs carry an explicit synthetic label and never count as new evidence.

## Provenance and scope

Workbook supplied through a George Brown College course. Reference supplied in the project request: Carlin, Jiang & Spiller (2017), Millennial-style learning, https://doi.org/10.1287/mnsc.2016.2689.

First analyzed in a 2024 George Brown College group project; rebuilt independently in 2026.

Raw data remain local in ignored `data/raw/`. Only aggregate results may be committed. Stages 0 and 1 do not establish large-data performance or business outcomes. US online participants are not bank customers; this is one choice moment without long-term usage or retention evidence; survey items are self-reported. Any later synthetic table adds no evidence.
