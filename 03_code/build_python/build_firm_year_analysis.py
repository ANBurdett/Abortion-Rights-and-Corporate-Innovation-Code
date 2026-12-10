#!/usr/bin/env python3
"""Firm-year analysis panel for the stacked DiD.

Each firm gets ONE dominant state, measured over its first three observed years,
so the assignment is fixed and pre-treatment by construction (Fix moderators
before the event -- docs/04_pitfalls_and_decisions.md). Its TRAP cohort is that
state's Austin-Harper adoption year.

Output: processed/firm_year_analysis.dta
        permno year patents patents_any patents_frac n_inv n_female dom_state
"""
import sys, pathlib
import pandas as pd, numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM, KPSS

NONSTATE = {"PR","VI","MH","GU","AS","MP"}

fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs[~fs.state.isin(NONSTATE)].copy()
fs["year"] = fs.year.astype(int)

# ---- dominant state from the firm's first three observed years -----------
first3 = (fs.groupby("permno").year.min().rename("y0").reset_index())
fs = fs.merge(first3, on="permno")
early = fs[fs.year < fs.y0 + 3]
dom = (early.groupby(["permno", "state"], as_index=False).n_inv.sum()
            .sort_values(["permno", "n_inv"], ascending=[True, False])
            .drop_duplicates("permno")[["permno", "state"]]
            .rename(columns={"state": "dom_state"}))
print("firms with a dominant state: %d" % len(dom))

fy = (fs.groupby(["permno", "year"], as_index=False)
        .agg(patents_any=("n_pat_any", "sum"), patents_frac=("n_pat_frac", "sum"),
             n_inv=("n_inv", "sum"), n_female=("n_female", "sum"),
             n_states=("state", "nunique")))
# Manos 2026-11-04: patents = number of DISTINCT patents the firm files in the year. Summing
# n_pat_any over the firm x state x county cells counted a patent once per inventor county
# (1.65 times the true count in the TRAP stack); patents_any keeps that sum for reconciliation.
# Same filters as build_pv_firm.py: utility, filing year 1926-2024, US states only, KPSS permno.
pat = pd.read_parquet(INTERIM / "pv_patent_state.parquet", columns=["patent_id", "state", "app_year"])
pat = pat[pat.patent_id.str.isdigit() & ~pat.state.isin(NONSTATE)]
pat["year"] = pat.app_year.astype(int)
pat = pat[pat.year.between(1926, 2024)]
k = pd.read_stata(KPSS, columns=["patent_num", "permno"]).dropna(subset=["permno"])
k["patent_id"] = k.patent_num.astype("int64").astype(str)
k["permno"] = k.permno.astype(int)
k = k[["patent_id", "permno"]].drop_duplicates()
pu = (pat[["patent_id", "year"]].drop_duplicates().merge(k, on="patent_id")
        .groupby(["permno", "year"], as_index=False).patent_id.nunique()
        .rename(columns={"patent_id": "patents"}))
fy = fy.merge(pu, on=["permno", "year"], how="left")
fy["patents"] = fy.patents.fillna(0).astype(int)
print("patents (distinct) %d | patents_any (summed over counties) %d | ratio %.3f"
      % (fy.patents.sum(), fy.patents_any.sum(), fy.patents_any.sum() / fy.patents.sum()))
fy = fy.merge(dom, on="permno", how="inner")
print("firm-years: %d, firms: %d, years %d-%d"
      % (len(fy), fy.permno.nunique(), fy.year.min(), fy.year.max()))

fy["patents_frac"] = fy.patents_frac.round().astype(int)
fy.to_stata(PROC / "firm_year_analysis.dta", write_index=False, version=117)
print("wrote firm_year_analysis.dta")
print("\ndominant-state concentration: share of firm-years where dom_state is")
print("the firm's only state: %.3f" % (fy.n_states == 1).mean())
