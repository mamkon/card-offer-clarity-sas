"""Stage 4: who chooses well, and who the recap video helps most.

Answers three questions the card team asked after the KPI review:
  1. Is age associated with choosing the best (dominant) card?
  2. Is the gender gap (50.5% vs 47.4%) statistically meaningful?
  3. Does the recap video help some customer groups more than others?

Method
- Denominator: all respondents in each group (the same rule as Stages 1-3).
- Association tests: Pearson chi-square on group x chose-best tables.
- Video effect by segment: recap ("Implemental") minus plain ("Baseline") video
  correct-choice rate within each segment, pooled across tagline conditions.
- Differential effect: logistic regression of chose-best on video, tagline,
  the segment and a video x segment interaction; the likelihood-ratio test
  compares models with and without the interaction.
- Ages that are missing or above 100 are flagged and excluded from age analyses
  only; every respondent stays in every other analysis.
- Gender is the source survey's binary `male` field.

Run: python python/segment_analysis.py [path/to/credit_card_project.xlsx]
Prints aggregates only. No respondent-level data are written.
"""

from pathlib import Path
import sys

import numpy as np
import pandas as pd
from scipy.stats import chi2, chi2_contingency
import statsmodels.formula.api as smf


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = ROOT / "data" / "raw" / "credit_card_project.xlsx"

ED_GROUPS = {
    "High School/GED": "High school",
    "Some College": "Some college or associate",
    "2-year Degree (AA/AS)": "Some college or associate",
    "4-year Degree (BA/BS)": "Bachelor",
    "Master's Degree (MA/MS)": "Graduate or professional",
    "Professional Degree (MD, JD)": "Graduate or professional",
    "Doctoral Degree (PhD)": "Graduate or professional",
}
AGE_BINS = [0, 24, 34, 44, 54, 200]
AGE_LABELS = ["Under 25", "25-34", "35-44", "45-54", "55+"]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise AssertionError(message)


def load(source: Path) -> pd.DataFrame:
    data = pd.read_excel(source, sheet_name="cred_card", engine="openpyxl")
    require(len(data) == 1603 and int(data.chosedom.eq(1).sum()) == 783, "Source totals changed")
    age = pd.to_numeric(data["age"], errors="coerce")
    data["age_group"] = pd.cut(age.mask(age.isna() | age.gt(100)), AGE_BINS, labels=AGE_LABELS)
    data["gender"] = data["male"].map({0: "Female", 1: "Male"})
    data["card_holding"] = data["havecard"].map({0: "No card", 1: "Has a card"})
    data["education"] = data["highest_ed"].map(ED_GROUPS)
    data["recap"] = data["video"].eq("Implemental").astype(int)
    data["taglines"] = data["tagline"].eq("Superfluous taglines").astype(int)
    data["best"] = data["chosedom"].eq(1).astype(int)
    require(data["education"].notna().all(), "Unmapped education value")
    return data


def rate_table(data: pd.DataFrame, by: str) -> pd.DataFrame:
    t = data.groupby(by, observed=True).agg(n=("best", "size"), best=("best", "sum"))
    t["rate"] = t.best / t.n
    return t


def association(data: pd.DataFrame, by: str) -> float:
    sub = data.dropna(subset=[by])
    table = pd.crosstab(sub[by], sub["best"])
    return chi2_contingency(table, correction=False)[1]


def video_effect(data: pd.DataFrame, by: str) -> pd.DataFrame:
    sub = data.dropna(subset=[by])
    t = sub.groupby([by, "recap"], observed=True).agg(n=("best", "size"), best=("best", "sum")).unstack()
    out = pd.DataFrame({
        "n_plain": t[("n", 0)], "plain": t[("best", 0)] / t[("n", 0)],
        "n_recap": t[("n", 1)], "recap": t[("best", 1)] / t[("n", 1)],
    })
    out["lift_pts"] = 100 * (out.recap - out.plain)
    return out


def interaction_p(data: pd.DataFrame, by: str) -> float:
    sub = data.dropna(subset=[by]).copy()
    sub["seg"] = sub[by].astype(str)
    full = smf.logit("best ~ recap * C(seg) + taglines", data=sub).fit(disp=0)
    reduced = smf.logit("best ~ recap + C(seg) + taglines", data=sub).fit(disp=0)
    lr = 2 * (full.llf - reduced.llf)
    dof = full.df_model - reduced.df_model
    return float(chi2.sf(lr, dof))


def main() -> None:
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_SOURCE
    data = load(source)
    pct = "{:.1%}".format
    print(f"Respondents: {len(data)}; chose best: {data.best.sum()} ({data.best.mean():.1%})")
    print(f"Ages excluded from age analyses (missing or over 100): {int(data.age_group.isna().sum())}")

    for by, label in [("age_group", "Age"), ("gender", "Gender"), ("card_holding", "Card holding"), ("education", "Education")]:
        print(f"\n== {label}: correct-choice rate (association p = {association(data, by):.4f})")
        print(rate_table(data, by).to_string(formatters={"rate": pct}))

    print("\n== Recap video effect by segment (recap minus plain, pooled across taglines)")
    overall = video_effect(data.assign(all="All respondents"), "all")
    print(overall.to_string(formatters={"plain": pct, "recap": pct, "lift_pts": "{:+.1f}".format}))
    for by, label in [("card_holding", "Card holding"), ("gender", "Gender"), ("education", "Education"), ("age_group", "Age")]:
        print(f"\n-- {label} (video x segment interaction p = {interaction_p(data, by):.4f})")
        print(video_effect(data, by).to_string(formatters={"plain": pct, "recap": pct, "lift_pts": "{:+.1f}".format}))
    print("\nPASS: aggregates only; raw workbook unchanged.")


if __name__ == "__main__":
    main()
