"""Stages 1-3 source, KPI, statistical, and survey verification. No raw exports.

Run: python python/verify_kpis.py
Requires requirements.txt. Paths resolve relative to this script, not the shell.
"""

from pathlib import Path
import sys

import pandas as pd
import numpy as np
from scipy.stats import chi2_contingency
import statsmodels.api as sm


def require(condition: bool, message: str) -> None:
    """Always-active assertion, including when Python is run with -O."""
    if not condition:
        raise AssertionError(message)


def choice_rate(data: pd.DataFrame, by: list[str]) -> pd.DataFrame:
    return (
        data.assign(_chose_best=data["chosedom"].eq(1).astype(int))
        .groupby(by, dropna=False, sort=True)
        .agg(respondents=("chosedom", "size"), chose_best=("_chose_best", "sum"))
        .assign(choice_rate=lambda table: table.chose_best / table.respondents)
        .reset_index()
    )


def stage2(data: pd.DataFrame) -> None:
    source_n = len(data)
    source_best = int(data.chosedom.eq(1).sum())
    require((source_n, source_best) == (1603, 783), "Unexpected source totals")
    groups = [
        ("treatment", ["video", "tagline"]),
        ("sex", ["male"]),
        ("income", ["hh_inc"]),
        ("card_holding", ["havecard"]),
        ("education", ["highest_ed"]),
    ]
    tables = {}
    print("\nStage 2 grouped KPIs | denominator=all respondents within each group")
    for label, by in groups:
        table = choice_rate(data, by)
        tables[label] = table
        require(int(table.respondents.sum()) == source_n, f"{label}: respondent mismatch")
        require(int(table.chose_best.sum()) == source_best, f"{label}: best-choice mismatch")
        print(f"\n[{label}]")
        print(table.to_string(index=False, formatters={"choice_rate": "{:.1%}".format}))
        print(f"Totals: respondents={source_n}, chose_best={source_best}; PASS")

    expected_treatments = {
        ("Baseline", "No taglines"): (407, 173),
        ("Baseline", "Superfluous taglines"): (394, 145),
        ("Implemental", "No taglines"): (397, 258),
        ("Implemental", "Superfluous taglines"): (405, 207),
    }
    actual_treatments = {
        (row.video, row.tagline): (row.respondents, row.chose_best)
        for row in tables["treatment"].itertuples(index=False)
    }
    require(actual_treatments == expected_treatments, "Treatment counts differ from supplied targets")
    actual_sex = {
        row.male: (row.respondents, row.chose_best)
        for row in tables["sex"].itertuples(index=False)
    }
    require(actual_sex == {0: (753, 380), 1: (850, 403)}, "Sex counts differ from supplied targets")
    print("\nPASS: treatment and sex counts match supplied targets.")
    print("NOTE: Reconciled. 783 of 1603 respondents chose the best card.")

    print("\nPearson chi-square | correction=False | complete cases per test")
    for field in ["video", "tagline", "hh_inc", "havecard"]:
        complete = data[[field, "chosedom"]].dropna()
        contingency = pd.crosstab(complete[field], complete.chosedom)
        chi2, pvalue, dof, expected = chi2_contingency(contingency, correction=False)
        print(
            f"{field}: n={len(complete)}, excluded={len(data)-len(complete)}, "
            f"chi2={chi2:.9f}, df={dof}, p={pvalue:.9g}, "
            f"min_expected={expected.min():.3f}"
        )
        if field == "havecard":
            print("Interpretation: card holding and correct choice are associated; this is not evidence of causation.")

    complete = data[["chosedom", "video", "tagline"]].dropna()
    require(set(complete.video) == {"Baseline", "Implemental"}, "Unexpected video categories")
    require(set(complete.tagline) == {"No taglines", "Superfluous taglines"}, "Unexpected tagline categories")
    # Explicit indicators reproduce SAS CLASS / PARAM=REF without formula-name ambiguity.
    video = complete.video.eq("Implemental").astype(float)
    tagline = complete.tagline.eq("Superfluous taglines").astype(float)
    design = pd.DataFrame({
        "Intercept": np.ones(len(complete)),
        "video_Implemental": video,
        "tagline_Superfluous": tagline,
        "video_x_tagline": video * tagline,
    }, index=complete.index)
    fit = sm.Logit(complete.chosedom.astype(float), design).fit(
        method="newton", maxiter=100, tol=1e-10, disp=False
    )
    converged = bool(fit.mle_retvals["converged"])
    require(converged, "Logistic regression did not converge")
    require(bool(np.isfinite(fit.params).all()), "Nonfinite logistic estimates")
    # This saturated 2x2 model must reproduce every empirical treatment-cell rate.
    predicted = fit.predict(design)
    errors = []
    for (v, t), (n, best) in expected_treatments.items():
        mask = complete.video.eq(v) & complete.tagline.eq(t)
        errors.append(abs(float(predicted[mask].mean()) - best / n))
    require(max(errors) < 1e-10, "Logistic fitted treatment rates do not match cell rates")
    estimates = pd.DataFrame({
        "coefficient": fit.params, "std_error": fit.bse,
        "z": fit.tvalues, "wald_p": fit.pvalues,
    })
    print("\nLogistic MLE | event=chosedom=1 | references: Baseline; No taglines")
    print(f"n={len(complete)}, excluded={len(data)-len(complete)}, converged={converged}")
    print(estimates.to_string(float_format=lambda value: f"{value:.9g}"))
    print(f"log_likelihood={fit.llf:.9f}")
    print("PASS: fitted treatment-cell rates equal observed rates (tolerance 1e-10).")
    print("PASS: all Stage 2 KPI totals reconcile. No files exported; raw workbook unchanged.")


def survey_shares(data: pd.DataFrame) -> pd.DataFrame:
    easy = pd.to_numeric(data.easy_choice, errors="raise")
    confidence = pd.to_numeric(data.confidence, errors="raise")
    low_easy = easy.notna() & easy.le(2)
    low_conf = confidence.notna() & confidence.le(2)
    both = int((low_easy & low_conf).sum())
    neutral = confidence.eq(4)
    rows = [
        ("both_low_all", both, len(data)),
        ("low_conf_given_low_easy", both, int(low_easy.sum())),
        ("low_easy_given_low_conf", both, int(low_conf.sum())),
        ("high_easy_given_neutral_conf", int((easy.notna() & easy.ge(5) & neutral).sum()), int(neutral.sum())),
    ]
    table = pd.DataFrame(rows, columns=["metric", "numerator", "denominator"])
    table["share"] = table.numerator / table.denominator.replace(0, np.nan)
    return table


def stage3(data: pd.DataFrame) -> None:
    table = survey_shares(data)
    expected = [(128, 1603), (128, 419), (128, 140), (23, 226)]
    actual = list(zip(table.numerator, table.denominator))
    require(actual == expected, f"Survey numerator/denominator mismatch: {actual}")
    require(bool(np.isfinite(table.share).all()), "Missing survey share")
    expected_display = ["8.0%", "30.5%", "91.4%", "10.2%"]
    require([f"{value:.1%}" for value in table.share] == expected_display, "Survey rounded targets mismatch")
    print("\nStage 3 survey checks | explicit denominators | missing scores never qualify")
    print(table.to_string(index=False, formatters={"share": "{:.1%}".format}))
    print("PASS: all four survey numerators, denominators, and rounded targets match.")
    print(f"Survey missing values: easy_choice={int(data.easy_choice.isna().sum())}, confidence={int(data.confidence.isna().sum())}")
    print("Synthetic SAS performance test: NOT RUN by this Python verifier; no performance claims.")
    print("PASS: Stages 1-3 Python checks completed. No files exported; raw workbook unchanged.")


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    source = root / "data" / "raw" / "credit_card_project.xlsx"
    if not source.is_file():
        print(f"FAIL: missing source workbook: {source}", file=sys.stderr)
        return 1

    data = pd.read_excel(source, sheet_name="cred_card", engine="openpyxl")
    required = {"resp_id", "age", "chosedom", "video", "tagline", "male", "hh_inc", "havecard", "highest_ed", "easy_choice", "confidence"}
    absent = required.difference(data.columns)
    if absent:
        print(f"FAIL: required columns absent: {sorted(absent)}", file=sys.stderr)
        return 1

    # Refuse silently coercing invalid text into missing numeric values.
    age = pd.to_numeric(data["age"], errors="raise")
    outcome = pd.to_numeric(data["chosedom"], errors="raise")
    ids = data["resp_id"].astype("string")
    missing_id = ids.isna() | ids.str.strip().eq("").fillna(False)
    nonmissing_ids = ids[~missing_id]
    age_flag = age.isna() | age.gt(100)
    age_for_stats = age.mask(age_flag)  # Original workbook and rows stay intact.

    observed = {
        "row_count": len(data),
        "source_variables": len(data.columns),
        "unique_resp_id": nonmissing_ids.nunique(),
        "missing_resp_id": int(missing_id.sum()),
        "duplicate_resp_id_rows": int(nonmissing_ids.duplicated().sum()),
        "missing_ages": int(age.isna().sum()),
        "ages_over_100": int(age.gt(100).sum()),
        "flagged_ages": int(age_flag.sum()),
        "valid_ages_for_statistics": int(age_for_stats.notna().sum()),
        "overall_chosedom_count": int(outcome.eq(1).sum()),
        "missing_chosedom": int(outcome.isna().sum()),
        "invalid_nonmissing_chosedom": int((outcome.notna() & ~outcome.isin([0, 1])).sum()),
    }
    expected = {
        "row_count": 1603,
        "source_variables": 68,
        "unique_resp_id": 1603,
        "missing_resp_id": 0,
        "duplicate_resp_id_rows": 0,
        "missing_ages": 3,
        "ages_over_100": 1,
        "flagged_ages": 4,
        "valid_ages_for_statistics": 1599,
        "overall_chosedom_count": 783,
        "missing_chosedom": 0,
        "invalid_nonmissing_chosedom": 0,
    }
    print("Stage 1 verification | sheet=cred_card | engine=Python/pandas")
    for name, value in observed.items():
        print(f"{name}: {value}")
    mismatches = [
        f"{name}: expected {target}, observed {observed[name]}"
        for name, target in expected.items() if observed[name] != target
    ]
    if mismatches:
        print("FAIL: " + "; ".join(mismatches), file=sys.stderr)
        return 1
    print("PASS: all Stage 1 source checks match expected values.")
    print("Raw rows retained: 1603; flagged ages excluded from age statistics only.")
    stage2(data)
    stage3(data)
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (AssertionError, ValueError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        raise SystemExit(1)
