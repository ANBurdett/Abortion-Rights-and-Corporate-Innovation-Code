#!/usr/bin/env python3
"""Placebo TRAP law dates for the randomization inference in Table 5 / Figure 2.

Each draw reassigns the Austin-Harper adoption years across states and recomputes, for
EVERY firm, the inventor share over [g-3, g-1] in the states that adopt at g -- exactly
focal_near in build_focal_exposure.py. b03_trap_randomization.do then rebuilds the whole
design from these shares (treatment, matching, stacks) and re-estimates Table 4.

    timing   the 16 adopting states keep a law, but the years are shuffled among them:
             do the real dates matter, given the states that adopted?
    all42    the years (and "never") are shuffled across the 42 states that are not
             always-treated: could laws in any states, at any dates, produce the result?
    region   as all42, but the years (and "never") are shuffled only among the states of the
             same Census region, the region used in the exact match (14 Nov 2026)
    size     as all42, but the years (and "never") are shuffled only among states of similar
             inventor size: terciles of the 42 states by the sample firms' average annual
             US inventors over 1990-1995 (sample start to the year before the first law,
             SC 1996), 14 states each; stratified permutation (15 Nov 2026)

Rep 0 is the real law table and must reproduce focal_exposure.dta exactly.

Usage:  python3 build_ri_draws.py <timing|all42|region|size> [reps, default 1000]
Output: processed/trap_ri/placebo_<mode>.dta   (rep permno cohort focal_near; shares > 0)
        processed/trap_ri/placebo_<mode>_dates.csv   (rep state g, the draws themselves)
Was: the fixed-sample builder build_ri_states.py (archived 28 Oct 2026): it kept the Table 4
     stacks, which are built around the real laws, so the placebo could reach only the firms
     already in each stack. Then scratch ri_timing/make_draws.py (28 Oct).
Manos 2026-10-28: rebuild the design in every draw.
"""
import sys, pathlib
import numpy as np
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM, TREAT

MODE = sys.argv[1]
REPS = int(sys.argv[2]) if len(sys.argv) > 2 else 1000
NONSTATE = {"PR", "VI", "MH", "GU", "AS", "MP"}

fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs[~fs.state.isin(NONSTATE)].copy()
fs["year"] = fs.year.astype(int)
fs = fs.groupby(["permno", "state", "year"], as_index=False).n_inv.sum()

t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev": "state", "Treatment Classification": "cls", "Earliest AH Year": "g"})
t = t[t.state.notna() & (t.cls != "Always treated")][["state", "g"]]
if MODE == "timing":
    t = t[t.g.notna()]
t = t.reset_index(drop=True)
states, years = t.state.to_numpy(), t.g.to_numpy(dtype=float)
cohorts = sorted(int(g) for g in set(years[~np.isnan(years)]))

# firm x cohort x state inventor shares over [g-3, g-1]; the denominator is all the firm's inventors
sh = []
for g in cohorts:
    w = fs[fs.year.between(g - 3, g - 1)].groupby(["permno", "state"], as_index=False).n_inv.sum()
    w["share"] = w.n_inv / w.groupby("permno").n_inv.transform("sum")
    w["cohort"] = g
    sh.append(w[w.state.isin(states)][["permno", "cohort", "state", "share"]])
sh = pd.concat(sh)

REGION = {**{s: 1 for s in "CT ME MA NH RI VT NJ NY PA".split()},
          **{s: 2 for s in "IL IN MI OH WI IA KS MN MO NE ND SD".split()},
          **{s: 3 for s in "DE DC FL GA MD NC SC VA WV AL KY MS TN AR LA OK TX".split()},
          **{s: 4 for s in "AZ CO ID MT NV NM UT WY AK CA HI OR WA".split()}}
reg = np.array([REGION[s] for s in states])
pre = fs[fs.year.between(1990, 1995)].groupby(["state", "year"]).n_inv.sum().groupby("state").mean()
inv = pd.Series(states).map(pre).fillna(0).to_numpy()
terc = pd.qcut(pd.Series(inv).rank(method="first"), 3, labels=False).to_numpy() + 1
STRATA = {"region": reg, "size": terc}

def draw(rng):
    if MODE not in STRATA:
        return rng.permutation(years)
    g, z = years.copy(), STRATA[MODE]
    for r_ in np.unique(z):
        i = np.flatnonzero(z == r_)
        g[i] = rng.permutation(years[i])
    return g

rng = np.random.default_rng(12345)
out, dates = [], []
for r in range(REPS + 1):
    g_r = years if r == 0 else draw(rng)
    law = dict(zip(states, g_r))
    dates.append(pd.DataFrame({"rep": r, "state": states, "g": g_r}))
    a = sh[sh.state.map(law) == sh.cohort]
    d = a.groupby(["permno", "cohort"], as_index=False).share.sum().rename(columns={"share": "focal_near"})
    d["rep"] = r
    out.append(d)
out = pd.concat(out, ignore_index=True)

fe = pd.read_stata(PROC / "focal_exposure.dta", columns=["permno", "cohort", "focal_near"])
fe = fe[fe.focal_near > 0]
c = fe.merge(out[out.rep == 0], on=["permno", "cohort"], how="outer", suffixes=("_x", "_y")).fillna(0)
gap = (c.focal_near_x - c.focal_near_y).abs().max()
print(f"{MODE}: {len(states)} states in the shuffle, {REPS} draws; rep 0 max gap vs focal_exposure {gap:.1e}")
assert gap < 1e-9, "rep 0 does not reproduce focal_exposure.dta"

(PROC / "trap_ri").mkdir(exist_ok=True)
out = out.astype({"rep": "int16", "permno": "int32", "cohort": "int16", "focal_near": "float64"})
out[["rep", "permno", "cohort", "focal_near"]].to_stata(PROC / "trap_ri" / f"placebo_{MODE}.dta",
                                                        write_index=False, version=117)
pd.concat(dates).to_csv(PROC / "trap_ri" / f"placebo_{MODE}_dates.csv", index=False)
print("wrote placebo_{0}.dta, placebo_{0}_dates.csv".format(MODE))
