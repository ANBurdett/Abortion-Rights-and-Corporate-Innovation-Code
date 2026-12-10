#!/usr/bin/env python3
"""Firm x cohort -> dominant inventor state, measured in the 5 years BEFORE that
cohort's treatment year.

Replaces a broken construction that used each firm's first three OBSERVED years.
For old firms those years are decades before the sample and contain one or two
inventors: Ford's state was set by a single inventor in 1957 (NJ, versus 47,234
inventor-years in MI over 1990-2017); AMD by one inventor in 1970 (OH vs CA).

Measuring in [g-5, g-1] keeps the assignment strictly pre-treatment -- the
reason for fixing it before the event in the first place -- while using the
period that actually describes where the firm's research workforce is.

Output: processed/firm_cohort_state.dta  (permno, cohort, dom_state, n_inv_pre)
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM, TREAT

NONSTATE = {"PR","VI","MH","GU","AS","MP"}
MIN_INV = 5          # need a real workforce to locate the firm

fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs[~fs.state.isin(NONSTATE)].copy()
fs["year"] = fs.year.astype(int)
fs = fs.groupby(["permno", "state", "year"], as_index=False).n_inv.sum()

trap = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
trap = trap.rename(columns={"State Abbrev": "state",
                            "Treatment Classification": "cls",
                            "Earliest AH Year": "g_ah"})
cohorts = sorted(int(g) for g in trap.loc[trap.cls != "Always treated", "g_ah"].dropna().unique())
print("cohorts:", cohorts)

out = []
for g in cohorts:
    w = fs[fs.year.between(g - 5, g - 1)]
    tot = w.groupby("permno").n_inv.sum().rename("n_inv_pre")
    dom = (w.groupby(["permno", "state"], as_index=False).n_inv.sum()
             .sort_values(["permno", "n_inv"], ascending=[True, False])
             .drop_duplicates("permno")[["permno", "state"]]
             .rename(columns={"state": "dom_state"}))
    d = dom.merge(tot, on="permno")
    d["cohort"] = g
    out.append(d)

d = pd.concat(out, ignore_index=True)
print("firm-cohort rows: %d" % len(d))
print("with >= %d pre-period inventors: %d (%.1f%%)"
      % (MIN_INV, (d.n_inv_pre >= MIN_INV).sum(), 100*(d.n_inv_pre >= MIN_INV).mean()))
d.to_stata(PROC / "firm_cohort_state.dta", write_index=False, version=117)
print("wrote firm_cohort_state.dta")

# did the fix work?
names = {25785:"FORD", 53613:"MICRON", 19561:"BOEING", 61241:"AMD",
         17830:"RTX", 12490:"IBM", 10107:"MICROSOFT"}
print("\ncheck -- dominant state by cohort for firms the old method got wrong:")
for p, nm in names.items():
    s = d[d.permno == p].sort_values("cohort")
    if len(s):
        print("  %-10s %s" % (nm, ", ".join(f"{int(r.cohort)}:{r.dom_state}({int(r.n_inv_pre)})"
                                            for r in s.itertuples())))
