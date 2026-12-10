#!/usr/bin/env python3
"""Placebo exposure for the TRAP falsification test (Table 5, Panel B), firm x cohort.

For each TRAP cohort g, the placebo states are the neighbours of the states adopting at g that
never have a TRAP law: no Austin-Harper law, not always treated, and not treated under Jones &
Pineda-Torres either (AL AR NE NC SD). A firm's placebo exposure is the share of its inventors
living in those states, measured over [g-3, g-1] exactly as focal_near in focal_exposure.dta.
If the main effect were a regional shock rather than the law, firms exposed to the adopting
state's neighbours would fall as well.

Input:  processed/interim/pv_firm_state_year.parquet, raw/Treatment_Dummies/TRAP_states_dataset_final.xlsx
Output: processed/placebo_nbr_exposure.dta   (permno cohort plc)
Manos 2026-10-27: falsification tests for Table 4.
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM, TREAT
from state_adjacency import NBR

JPT_ONLY = {"AL", "AR", "NC", "SD", "KS", "OK", "ID"}

t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev": "state", "Treatment Classification": "cls", "Earliest AH Year": "g"})
ever = set(t[(t.cls == "Always treated") | t.g.notna()].state) | JPT_ONLY
law = t[t.cls != "Always treated"].dropna(subset=["g"]).set_index("state").g.astype(int).to_dict()

fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs["year"] = fs.year.astype(int)
fs = fs.groupby(["permno", "state", "year"], as_index=False).n_inv.sum()

out = []
for g in sorted(set(law.values())):
    adopters = [s for s, y in law.items() if y == g]
    placebo = sorted({n for s in adopters for n in NBR[s] if n not in ever})
    print(g, adopters, "placebo states:", placebo)
    w = fs[fs.year.between(g - 3, g - 1)]
    sh = w.groupby(["permno", "state"], as_index=False).n_inv.sum()
    sh["share"] = sh.n_inv / sh.groupby("permno").n_inv.transform("sum")
    d = sh[sh.state.isin(placebo)].groupby("permno").share.sum().rename("plc").reset_index()
    d["cohort"] = g
    out.append(d)

d = pd.concat(out, ignore_index=True)
d["permno"] = d.permno.astype("int64")
d["cohort"] = d.cohort.astype("int64")
d.to_stata(PROC / "placebo_nbr_exposure.dta", write_index=False, version=117)
print(f"{len(d):,} firm-cohort rows with placebo exposure")
