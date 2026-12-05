# Card Offer Clarity: KPI Reporting and Discrepancy Review

**Decision:** fund the explainer video with a recap and remove taglines that add no information; use one message for all income groups.  
**Evidence:** the recap video raised correct choices from 42.5% to 65.0%; taglines lowered correct choices overall (p = 0.0001); income showed no relationship (p = 0.97).  
**Validation:** four errors in the 2024 analysis were verified against the original SAS code and traced to their causes, including a wrong income recommendation.

Portfolio case study for Mamkon Mercy Oyeleke, Data Analytics & Business Intelligence Consultant.

First analyzed in a 2024 George Brown College group project; rebuilt independently in 2026.

## Illustrative scenario

**Fictional scenario:** a regional bank's Personal & Business Banking card team needs clearer offer pages. The decision is whether to fund a recap video, remove uninformative taglines, and tailor its message by income. The study participants are not customers of this fictional bank.

## Situation

The 2024 course analysis needed a reporting-quality review before the fictional card team could use its conclusions. The workbook contains 1,603 respondents and 68 variables, with three missing ages and one age recorded as 200. The review focused on how denominator errors changed the business recommendation.

## Task

Give the card team a defensible decision: define the KPIs, correct misleading comparisons, reconcile the results, and prepare reporting inputs. Demonstrate SAS processing on five million synthetic rows while keeping the real experimental evidence separate.

## Action

- Defined reporting populations and denominators before coding; retained every respondent and flagged age issues.
- Automated five grouped KPI tables in SAS and stopped processing if exact counts failed to reconcile.
- Tested the video and tagline results, including their interaction, and independently checked the analysis in Python.
- Rebuilt four survey shares using explicit numerators and denominators; verified the discrepancies against the 2024 SAS code and analysis notes and traced four error types to their decision effects.
- Processed five million synthetic rows with seed 2026 using KEEP=, indexes with WHERE, PROC SUMMARY NWAY, a hash lookup, and FULLSTIMER. Required all compared rates to stay within one percentage point of the real rates.
- Exported 15 aggregate CSVs and built a seven-page Power BI report whose DAX measures recompute the same KPIs and reconcile to 783 of 1,603.

## Result

| Measure | Validated result |
| --- | --- |
| Source population | 1,603 rows; 1,603 unique IDs; 68 source variables |
| Age quality | 3 missing ages; 1 age over 100; all respondents retained |
| Overall correct-choice rate | 783/1603 = 48.8% |
| Card holding rate | 1193/1603 = 74.4% |
| Plain video (Baseline), no taglines | 173/407 = 42.5% |
| Plain video, superfluous taglines | 145/394 = 36.8% |
| Recap video (Implemental), no taglines | 258/397 = 65.0% |
| Recap video, superfluous taglines | 207/405 = 51.1% |
| Video association | Pearson chi-square p = 2.4673e-13 |
| Overall tagline association | Pearson chi-square p = 0.0001306 |
| Income association | Pearson chi-square p = 0.9697; no evidence of an overall relationship |
| Card holding and choice | Holders 46.4%; nonholders 55.9%; Pearson chi-square p = 0.0010; association only |
| Both survey scores low | 128/1603 = 8.0% |
| Low confidence given low easiness | 128/419 = 30.5% |
| Low easiness given low confidence | 128/140 = 91.4% |
| High easiness given neutral confidence | 23/226 = 10.2% |
| Synthetic processing check | 5,000,000 rows; all compared rates within one percentage point; no new evidence |

Taglines reduced correct choices overall (p = 0.0001); within the plain-video group alone the effect was not significant (p = 0.099).

The overall p-value is Pearson; the plain-video p-value is a logistic Wald test. The interaction p-value is approximately 0.101, so a difference in tagline effects between video groups was not established. See [methods and provenance](docs/methods_and_provenance.md).

The final SAS run had no execution errors or warnings. FULLSTIMER recorded 1.42 seconds for synthetic-table creation and 2.77 seconds for index construction. [Execution evidence](docs/sas_run_evidence.md) records the environment and measurement limits.

## Power BI dashboard

A seven-page report for the credit card team, saved as a Power BI project in [`powerbi/CardOfferClarity`](powerbi/CardOfferClarity). [Open the full report as a PDF](powerbi/export/card-offer-clarity-report.pdf). An [interactive web version](https://mamkon.github.io/card-offer-clarity/dashboard/) mirrors it with the same aggregate numbers.

| Page | The question it answers |
| --- | --- |
| 1. Executive Summary | Does the recap video help customers pick the best credit card, and what should we do? Includes a short case analysis of how customers choose a credit card. |
| 2. Why Customers Pick the Wrong Credit Card | Which card terms do people miss? Key takeaways explain APR and fees in plain words. |
| 3. Business Impact (What-If) | Under our own assumptions, is the video worth its cost? |
| 4. Who Chooses Well | Do some customer groups need extra help? |
| 5. Who the Video Helps | Does the recap video work for every customer group, or only some? |
| 6. Data Quality | Can we trust these numbers? |
| 7. Decision and Next Steps | What exactly are leaders approving, how will success be measured, and what is still unknown? |

Every chart title states the finding, so a reader can skim the titles alone and get the story.

### What executives will want to know before approving

The analysis shows what happened in the experiment; page 7 answers what leaders will ask next.

| Question | Status | Answer, or how the pilot answers it |
| --- | --- | --- |
| Does it work? | Answered | In the experiment, correct choices rose from 42.5% to 65.0%. |
| Who needs it most? | Answered | Current cardholders (46.4% vs 55.9%). Start with customers switching cards. |
| What does it cost, and when does it pay back? | Partly | Break-even is $22.24 per right-fit customer at planning values; finance must confirm real costs and value. |
| What happens if we do nothing? | Partly | Wrong choosers feel confident, which can surface later as complaints, early closures and questions about fair disclosure. |
| Will it work for our customers? | Open | Participants were US online respondents. A pilot tests real applicants. |
| Will clearer offers reduce sign-ups? | Open | Not measured. The pilot tracks applications weekly, with a stop rule. |
| Does the effect last? | Open | One choice moment only. The pilot tracks 90-day outcomes. |
| Is it compliant and accessible? | Open | Legal review of the video wording, plus captions, a transcript and a French version. |

**The ask on page 7:** a 90-day live test of the recap video on the online credit card application page (half of applicants see it), with a scorecard for right-fit choices, completed applications, complaints and early closures, and calls about rates and fees. Targets are proposals for finance and product to confirm.

### How to read the visuals

Each chart type was chosen for the question it answers, not for decoration.

| Visual | Where | What it shows | Why this visual |
| --- | --- | --- | --- |
| **KPI cards** | Pages 1, 3, 5 | One headline number each: 48.8% picked the best card, 65.0% in the best group, +22.5 points from the recap video | Executives get the answer in seconds, before reading any chart. |
| **Bar chart with a dashed line** | Page 1 | The four test groups side by side on the same 0–100% scale | Bars make group comparisons easy. The fixed scale stops small gaps looking dramatic. The dashed line marks today's approach (the control), so anything to its right is an improvement. |
| **100% stacked column chart** | Page 2 | Each bar is one group split into the four cards people picked | It shows *which mistake* people made, not just how many. Every bar is the same height, so groups compare fairly whatever their size. |
| **What-if sliders and cards** | Page 3 | Applicants, video cost and value per customer, with the results updating as you change them | Finance can test its own assumptions without a new analysis. Assumptions stay separate from the experiment's results. |
| **Two-bar column chart** | Page 3 | Value created vs the video's cost | One comparison, one answer: does the value beat the cost? |
| **Column charts with a colour rule** | Page 4 | Correct-choice rate by card holding, gender and education | Teal means above the overall rate, red means below, grey means about the same. Read the colour first; the numbers confirm it. The dashed line marks the overall 48.8%. |
| **Line chart** | Page 4 | Correct-choice rate across income bands, lowest to highest | Income has a natural order, and a line shows the trend across it. A flat line says income makes no real difference. |
| **Histogram (age bands)** | Page 5 | How many respondents fall in each age band | Shows who is in the sample at a glance (mostly people in their 20s and 30s), so readers know whom the results describe. |
| **Tables** | Page 5 | The 2024 figure vs the corrected figure, and why each error happened | Used only where exact values matter more than patterns. |
| **Slicers (filters)** | Pages 2–4 | Card holding, income and gender | Let a reader check whether a finding holds for one group. |

**Colour rule across the report:** orange and red bars on page 1 show the tagline groups (red = extra taglines). On page 4, teal = above average, red = below and grey = about average. Net value on page 3 turns green when positive and red when negative.

**Data model:** one fact table (one row per respondent) and seven dimension tables (video, tagline, card chosen, income, education, card holding, gender), linked many-to-one with single-direction filters. All 26 measures sit in a dedicated measures table, grouped into folders. To open the report, update the `DataFile` parameter to your copy of the workbook.

## Who the recap video helps

A follow-up analysis in Python (`python/segment_analysis.py`) asked whether the video works for every customer group. It recomputes the source totals (783 of 1,603) and the card-holding test (p = 0.0010) before reporting new results.

| Group | Correct choices, plain video | Correct choices, recap video | Gain (points) |
| --- | --- | --- | --- |
| All respondents | 39.7% | 58.0% | +18.3 |
| Has a card / No card | 38.0% / 45.2% | 55.4% / 64.7% | +17.3 / +19.6 |
| Female / Male | 40.4% / 39.1% | 60.2% / 56.0% | +19.8 / +16.9 |
| Under 25 / 25-34 / 35-44 / 45-54 / 55+ | 31.4% / 41.0% / 46.0% / 44.2% / 35.5% | 55.3% / 59.1% / 61.9% / 59.7% / 49.0% | +23.9 / +18.1 / +15.9 / +15.6 / +13.5 |
| High school / Some college or associate / Bachelor / Graduate or professional | 36.6% / 38.6% / 37.9% / 51.0% | 53.5% / 57.6% / 59.5% / 60.0% | +16.9 / +19.0 / +21.6 / +9.0 |

- **The video works for every group.** Gains range from 9.0 to 23.9 points; no group gains significantly more (video × group interaction, likelihood-ratio tests: card holding p = 0.75, gender p = 0.54, education p = 0.56, age p = 0.75).
- **It does not close the cardholder gap.** Both groups rise by similar amounts, so cardholders still need clearer side-by-side comparisons.
- **Age is weakly associated with choosing well** (p = 0.043): 35-44 highest (53.8%); under-25s (43.8%) and over-55s (41.6%) lowest.
- **Gender is not significantly associated with choosing well** (50.5% vs 47.4%, p = 0.22).

Rates pool both tagline versions. Age, gender, education and card holding were not randomized, so these are associations. Four respondents with missing or invalid ages are excluded from age results only. Education is grouped into four bands for testing, so its p-value (0.24) differs from the seven-category test in Stage 2.

## Discrepancies

The [discrepancy review](docs/discrepancy_review.md) traces the reported errors to denominator and interpretation problems:

- Gender percentages described the composition of best-card choosers rather than accuracy within each gender.
- Income percentages were suppressed, and the analysis notes nevertheless claimed an income advantage. The recommendation to target lower-income customers was unsupported by these data.
- The reported 30.6% joint survey share used a conditional denominator. The joint share is 8.0%. The 30.6% versus 30.5% difference is resolved as double rounding: 128/419 is approximately 30.549%, which rounds directly to 30.5%; first rounding to 30.55% and then to one decimal gives 30.6%.
- Filtering on both survey conditions produced a mechanical 100%; the intended conditional share is 23/226 = 10.2%.
- Treatment bars used a grand-total share rather than success within each treatment cell.

## Recommendation

Fund the recap video, remove taglines that add no information, and use one message across income groups. Re-test with real customers, confirm costs and customer outcomes, and track the correct-choice rate after launch before claiming a commercial return.

Existing cardholders' lower observed accuracy is an association. Clearer side-by-side comparisons for customers switching cards are a hypothesis to test; neither switching status nor that mechanism was measured.

## Limitations

- US online participants, not bank customers.
- A single choice moment, with no long-term usage, fees paid, retention, or conversion outcomes.
- Both video groups watched a video; this does not test video versus no video.
- Self-reported survey items.
- Card holding, gender (recorded as binary in the source survey), and income were not randomized; associations do not establish causes.
- No significant income association does not prove equivalence or exclude every subgroup interaction.
- Source review verifies code and analysis notes; the historical rendered report was not inspected. See [provenance details](docs/methods_and_provenance.md).
- Synthetic resampling adds no evidence and does not reproduce a multi-source enterprise warehouse.
- The Power BI report runs locally in Power BI Desktop and is not published to the Power BI service. Its dollar figures are planning assumptions, not results.

## How to run in SAS Studio

1. Use SAS OnDemand for Academics and open SAS Studio.
2. Upload the supplied workbook to your SAS home folder as `credit card project.xlsx`, preserving spaces.
3. Open `sas/run_stage_03_studio.sas`. Replace the placeholder in `%let project_root=/home/your_sas_user_id; /* change before running */` with your SAS home directory in your private execution copy. Keep the repository version generic.
4. Run the entire program. It reruns Stages 1-2 before the Stage 3 survey, synthetic test, and exports. Allow enough WORK disk space for five million rows and indexes.
5. Review the log for source PASS, reconciliation, survey PASS, synthetic performance PASS, synthetic survey PASS, convergence, and no execution errors. Do not infer success solely from an export note.
6. Save results and log as HTML. Download the 15 aggregate CSV files from the SAS server's outputs folder into this repository's outputs folder. This checkout includes the saved HTML evidence and all 15 downloaded, validated SAS CSVs.
7. For independent verification, install `requirements.txt` in your Python environment, then run `python python/verify_kpis.py` from the repository root. For the segment analysis (age, gender test, and the video's effect by group), run `python python/segment_analysis.py`.
8. Open `powerbi/CardOfferClarity/CardOfferClarity.pbip` in Power BI Desktop and set the `DataFile` parameter to your workbook, or rebuild from `powerbi/page_plan.md` and `powerbi/measures.dax`. Build decision pages from whitelisted aggregate CSVs only. The supplied discrepancy CSV contains review metadata; exclude synthetic CSVs from decision visuals.

Raw data belong in ignored `data/raw/credit_card_project.xlsx` for Python and the separate-file SAS import workflow. For separate SAS programs, set the repository root in `sas/01_import_quality.sas` and run `01` through `07` in order in one session. Never commit the raw workbook, respondent-level datasets, real account paths, or SAS project files.

## Workflow and files

```mermaid
flowchart TD
    A[docs/kpi_definitions.md] --> B[sas/01_import_quality.sas]
    B --> C[sas/02_kpis.sas]
    C --> D[sas/03_reconcile.sas]
    D --> E[sas/04_significance.sas]
    D --> F[sas/05_survey_items.sas]
    E --> G[sas/06_enterprise_scale.sas: SYNTHETIC]
    F --> G
    G --> H[sas/07_export.sas: aggregate CSVs]
    H --> I[powerbi/page_plan.md and measures.dax]
    J[python/verify_kpis.py] --> K[Independent real-data checks]
    K --> L[docs/discrepancy_review.md]
    E --> L
    F --> L
    L --> M[Recommendation and limitations]
    N[docs/sas_run_evidence.md] --> M
```

| File or directory | Purpose |
| --- | --- |
| docs/kpi_definitions.md | Population, denominators, tests, synthetic tolerance, and export rules |
| sas/01_import_quality.sas through 07_export.sas | Modular SAS pipeline |
| sas/run_stage_01_02_studio.sas | Combined Stages 1-2 program |
| sas/run_stage_03_studio.sas | Combined program through Stage 3 |
| python/verify_kpis.py | Independent counts, grouped KPIs, tests, logistic model, and survey checks |
| python/segment_analysis.py | Age and gender tests, and the recap video's effect within each customer group (interaction tests) |
| python/build_dashboard_data.py | Builds the aggregate data file for the [interactive web dashboard](https://mamkon.github.io/card-offer-clarity/dashboard/); one customer group at a time, totals must reconcile to 783 of 1,603 |
| docs/sas_run_evidence.md | Execution evidence and measured timings |
| docs/discrepancy_review.md | Existing-report validation and decision effects |
| docs/methods_and_provenance.md | Statistical interpretation, source attribution, and environment limits |
| outputs/stage_03_sas_results.html | Saved SAS results |
| outputs/stage_03_sas_log.html | Shared execution log with generic account placeholders |
| outputs/discrepancy_review.csv | Aggregate review metadata for the discrepancy page |
| powerbi/measures.dax | Measures with denominator and filter safeguards |
| powerbi/page_plan.md | CSV model, pages, and required Power BI checks |
| requirements.txt | Python dependencies |

## Tools

SAS Studio in SAS OnDemand for Academics; SAS DATA steps, PROC SQL, PROC FREQ, PROC LOGISTIC, PROC SUMMARY, indexes, hash objects, and FULLSTIMER; Python with pandas, NumPy, SciPy, statsmodels, and openpyxl for independent verification and segment testing (chi-square, logistic regression with interaction terms); Power BI Desktop (PBIP) with DAX. SAS Enterprise Guide is not claimed.

## Reference

Carlin, Jiang, and Spiller (2017). *Millennial-Style Learning: Search Intensity, Decision Making, and Information Sharing*. Management Science. https://doi.org/10.1287/mnsc.2016.2689.

Workbook supplied through a George Brown College course. Raw-data redistribution rights have not been established; the workbook is excluded from Git. No real bank is named. No deployment, commercial impact, or stakeholder adoption is claimed.
