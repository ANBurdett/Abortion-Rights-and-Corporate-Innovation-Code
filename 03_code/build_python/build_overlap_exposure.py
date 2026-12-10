#!/usr/bin/env python3
"""Exposure of the TRAP-stack firms to the five other conservative laws, by year (Table B9, 28 Nov 2026).

Question: each law in Table 10 is estimated on its own stacks, so the TRAP stacks do not account for
the other laws coming into force during a firm's window. This builds, for every TRAP-stack firm-cohort-year,
x_L = share of the firm's inventors over [g-3, g-1] (the window of the TRAP treatment, focal_near) living in
states where law L is in force in year t, and o_L = 1(x_L > 0.25), for L = rtw rfra syg carry voterid.
Firms with no inventors over [g-3, g-1] get zero.
Input:  processed/trap_stack.dta, interim/pv_firm_state_year.parquet, processed/other_laws_state_year.dta
Output: processed/overlap_exposure.dta (permno _cohort year x_* o_*)
Was:    scratch ~/abortion_build/overlap/build.py (28 Nov 2026).
Manos 2026-11-28: appendix table, TRAP stacks with exposure to the other laws.
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM
s = pd.read_stata(PROC / "trap_stack.dta", columns=["permno", "_cohort", "year"])
fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet"); fs["year"] = fs.year.astype(int)
fs = fs[~fs.state.isin({"PR", "VI", "MH", "GU", "AS", "MP"})].groupby(["permno", "state", "year"], as_index=False).n_inv.sum()
o = pd.read_stata(PROC / "other_laws_state_year.dta")
L = ["rtw", "rfra", "syg", "carry", "voterid"]
out = []
for g, G in s.groupby("_cohort"):
    w = fs[fs.permno.isin(G.permno.unique()) & fs.year.between(g - 3, g - 1)].groupby(["permno", "state"], as_index=False).n_inv.sum()
    w["sh"] = w.n_inv / w.groupby("permno").n_inv.transform("sum")
    m = G[["permno", "year"]].drop_duplicates().merge(w[["permno", "state", "sh"]], on="permno").merge(o, on=["state", "year"], how="left").fillna({l: 0 for l in L})
    for l in L:
        m["x_" + l] = m.sh * m[l]
    e = m.groupby(["permno", "year"])[["x_" + l for l in L]].sum().reset_index(); e["_cohort"] = g
    out.append(e)
e = pd.concat(out)
e = s.drop_duplicates().merge(e, on=["permno", "_cohort", "year"], how="left").fillna(0)
for l in L:
    e["o_" + l] = (e["x_" + l] > 0.25).astype("int8")
e = e.astype({"permno": "int32", "year": "int16", "_cohort": "int16"})
e.to_stata(PROC / "overlap_exposure.dta", write_index=False, version=117)
print("wrote overlap_exposure.dta", len(e), e[["o_" + l for l in L]].mean().round(3).to_dict())
