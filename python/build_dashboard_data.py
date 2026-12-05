"""Build the aggregate data file for the Card Offer Clarity web dashboard.

Writes group-level counts and rates only (no respondent rows). One customer
group is analysed at a time, so no cell crosses two demographic filters.

Run: python python/build_dashboard_data.py [path/to/credit_card_project.xlsx] [out.json]
"""

from pathlib import Path
import json
import sys

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from segment_analysis import load, association, interaction_p, DEFAULT_SOURCE  # noqa: E402

CARDS = [
    ("Dominant card", "Best card"),
    ("APR can change card", "APR can change"),
    ("High APR & variable limit card", "High APR, variable limit"),
    ("High activation fee card", "High activation fee"),
]
TREATMENTS = [
    ("Baseline", "No taglines", "Plain video, no taglines"),
    ("Baseline", "Superfluous taglines", "Plain video, extra taglines"),
    ("Implemental", "No taglines", "Recap video, no taglines"),
    ("Implemental", "Superfluous taglines", "Recap video, extra taglines"),
]
INCOME_ORDER = ["Under $25,000", "$25,000 - $49,999", "$50,000 - $74,999",
                "$75,000 - $99,999", "$100,000 - $149,999", "$150,000 or over"]
INCOME_LABELS = ["Under $25k", "$25k-$49k", "$50k-$74k", "$75k-$99k", "$100k-$149k", "$150k+"]


def summarise(d: pd.DataFrame) -> dict:
    out = {"n": int(len(d)), "best": int(d.best.sum()), "treatments": []}
    for video, tag, label in TREATMENTS:
        t = d[(d.video == video) & (d.tagline == tag)]
        mix = {short: int((t.chosen_terms == code).sum()) for code, short in CARDS}
        out["treatments"].append({"label": label, "n": int(len(t)), "best": int(t.best.sum()), "mix": mix})
    right = d[d.best == 1].confidence.mean()
    wrong = d[d.best == 0].confidence.mean()
    out["confidence"] = {"right": round(float(right), 2), "wrong": round(float(wrong), 2)}
    return out


def segment(data: pd.DataFrame, col: str, order: list[str], labels: list[str] | None = None) -> dict:
    rows = []
    for i, value in enumerate(order):
        d = data[data[col] == value]
        plain, recap = d[d.recap == 0], d[d.recap == 1]
        rows.append({
            "label": (labels or order)[i], "n": int(len(d)), "best": int(d.best.sum()),
            "plain_n": int(len(plain)), "plain_best": int(plain.best.sum()),
            "recap_n": int(len(recap)), "recap_best": int(recap.best.sum()),
        })
    return {"rows": rows, "p": round(association(data, col), 4)}


def main() -> None:
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_SOURCE
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("dashboard_data.json")
    data = load(source)
    require_codes = set(data.chosen_terms.unique()) - {c for c, _ in CARDS}
    if require_codes:
        raise AssertionError(f"Unmapped card codes: {require_codes}")
    groups = {"All respondents": data}
    for col in ("card_holding", "gender", "age_group", "education"):
        for v in data[col].dropna().unique():
            groups[str(v)] = data[data[col] == v]
    result = {
        "source": "Carlin, Jiang & Spiller (2017) randomized credit card choice experiment; aggregates only",
        "groups": {k: summarise(v) for k, v in groups.items()},
        "group_menu": [
            ["All respondents", ["All respondents"]],
            ["Card holding", ["Has a card", "No card"]],
            ["Gender (binary, as recorded)", ["Female", "Male"]],
            ["Age", ["Under 25", "25-34", "35-44", "45-54", "55+"]],
            ["Education", ["High school", "Some college or associate", "Bachelor", "Graduate or professional"]],
        ],
        "segments": {
            "Card holding": segment(data, "card_holding", ["Has a card", "No card"]),
            "Gender": segment(data, "gender", ["Female", "Male"]),
            "Age": segment(data, "age_group", ["Under 25", "25-34", "35-44", "45-54", "55+"]),
            "Education": segment(data, "education", ["High school", "Some college or associate", "Bachelor", "Graduate or professional"]),
            "Income": segment(data, "hh_inc", INCOME_ORDER, INCOME_LABELS),
        },
        "interaction_p": {k: round(interaction_p(data, c), 2) for k, c in
                          [("Card holding", "card_holding"), ("Gender", "gender"), ("Education", "education"), ("Age", "age_group")]},
        "tests": {"tagline_overall_p": 0.0001, "tagline_within_plain_p": 0.099, "video_p": 2.5e-13},
    }
    require_total = result["groups"]["All respondents"]
    if (require_total["n"], require_total["best"]) != (1603, 783):
        raise AssertionError("Totals do not reconcile")
    out.write_text(json.dumps(result, indent=1))
    print(f"Wrote {out}: {len(result['groups'])} groups; totals 783/1603 PASS")


if __name__ == "__main__":
    main()
