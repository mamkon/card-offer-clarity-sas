# SAS run evidence

Date recorded: 2026-11-26.

Environment: SAS OnDemand for Academics.

Scope: Stages 1-2. User confirmed successful execution and supplied these log lines:

```text
NOTE: Stage 1 source checks PASS.
NOTE: Reconciled. 783 of 1603 respondents chose the best card.
NOTE: Convergence criterion (GCONV=1E-8) satisfied.
```

## Stage 3 execution

Executed and reviewed on 2026-11-26 in SAS OnDemand for Academics.
The final run contains no execution errors or warnings. Fifteen aggregate CSV exports completed successfully.

```text
NOTE: Survey checks PASS: 128/1603, 128/419, 128/140, 23/226.
NOTE: SYNTHETIC performance checks PASS: 5000000 rows; all compared rates within 1 percentage point.
NOTE: SYNTHETIC survey checks PASS: all four shares within 1 percentage point.
```

The card-holding Pearson chi-square statistic is 10.8274, with p = 0.0010. This is an association, not a causal effect.

Synthetic treatment rates are 42.6%, 36.9%, 64.9%, and 51.2%, compared with real rates of 42.5%, 36.8%, 65.0%, and 51.1%. Each treatment gap is below 0.074 percentage points. All grouped, overall, and survey tolerance checks passed.

Selected FULLSTIMER measurements from the final run:

| Step | Real time, seconds | SAS-reported memory, k |
| --- | ---: | ---: |
| Create five-million-row synthetic table | 1.42 | 2134.25 |
| Build indexes | 2.77 | 533504.76 |
| Indexed WHERE summary | 0.38 | 9018.32 |
| Full treatment summary | 0.21 | 9738.84 |

Measurements describe this execution environment, not a general performance guarantee. The synthetic table is a performance exercise and adds no evidence.

Before the final run, an incorrect interactive path edit was corrected, a stale ODS destination was closed, and an export libref exceeding SAS's eight-character limit was shortened to aggout. The shared evidence represents the subsequent complete run. Shared log account paths are replaced with placeholders; timings and execution messages are unchanged.

## Downloaded aggregate verification

All 15 SAS-generated CSVs were downloaded and checked locally on 2026-11-26: eight real-data aggregate tables and seven synthetic checks. The separately authored discrepancy-review CSV is not counted among these 15 exports.

All five grouped real KPI tables match independent workbook counts and reconcile to 1,603 respondents and 783 best choices. Overall counts, the quality summary, and all four survey fractions match. Rate fields are numeric fractions; no respondent-level identifiers appear in the CSV schemas.

Every synthetic grouped population totals five million. All synthetic labels, fractions, reference rates, and one-percentage-point tolerances pass. The maximum observed gap across the compared grouped, overall, and survey rates is 0.123520 percentage points. These checks validate the downloaded artifacts; synthetic resampling remains a performance exercise, not new evidence.
