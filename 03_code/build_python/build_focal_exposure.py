#!/usr/bin/env python3
"""FOCAL shift-share exposure: dose to THIS cohort's law only.

Previous versions summed shares over every state treated by year t, so a firm
with inventors in a 1996-adopting state carried exposure at t-5 inside the 2004
sub-experiment. The pre-period coefficients were then measuring other cohorts'
laws. Mean exposure ran 0.077 at t-5 rising to 0.141 at t+5 when it should have
been exactly 0 before the focal adoption.

Here:
    focal_i,g   = share of firm i's inventors living in states adopting AT g
    exposure    = focal_i,g * 1(t >= g)          -- exactly 0 before g
    other_i,g,t = share in states already treated before g   (a control)

Shares are measured over a window ending before g, and are also reported for a
non-overlapping window so the reference year can sit outside the measurement
period.

Output: processed/focal_exposure.dta
"""
import sys, pathlib
import pandas as pd, numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM, TREAT

NONSTATE = {"PR","VI","MH","GU","AS","MP"}
fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs[~fs.state.isin(NONSTATE)].copy(); fs["year"] = fs.year.astype(int)
fs = fs.groupby(["permno","state","year"], as_index=False).n_inv.sum()

t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev":"state","Treatment Classification":"cls","Earliest AH Year":"g"})
t = t[t.cls != "Always treated"][["state","g"]]
cohorts = sorted(int(g) for g in t.g.dropna().unique())
law = t.set_index("state").g.to_dict()

WINDOWS = {"near": (3, 1), "far": (8, 6)}      # (lo, hi) -> window [g-lo, g-hi]
out = []
for g in cohorts:
    for tag, (lo, hi) in WINDOWS.items():
        w = fs[fs.year.between(g - lo, g - hi)]
        if not len(w): continue
        sh = w.groupby(["permno","state"], as_index=False).n_inv.sum()
        sh["share"] = sh.n_inv / sh.groupby("permno").n_inv.transform("sum")
        sh["adopts"] = sh.state.map(lambda s: law.get(s, np.nan))
        focal = (sh[sh.adopts == g].groupby("permno").share.sum()
                   .rename("focal_" + tag))
        other = (sh[sh.adopts.notna() & (sh.adopts < g)].groupby("permno").share.sum()
                   .rename("other_" + tag))
        nb = sh.groupby("permno").n_inv.sum().rename("nbase_" + tag)
        d = pd.concat([focal, other, nb], axis=1).reset_index()
        d["cohort"] = g
        out.append(d)

d = pd.concat(out, ignore_index=True).groupby(["permno","cohort"], as_index=False).first()
for c in d.columns:
    if c.startswith(("focal_","other_")): d[c] = d[c].fillna(0)
print("firm-cohort rows: {:,}  firms: {:,}".format(len(d), d.permno.nunique()))
for tag in WINDOWS:
    f = d["focal_"+tag]
    print("  focal_{:<5} mean {:.4f}   share of firms with focal>0: {:.1%}   >25%: {:.1%}"
          .format(tag, f.mean(), (f>0).mean(), (f>0.25).mean()))
d.to_stata(PROC / "focal_exposure.dta", write_index=False, version=117)
print("wrote focal_exposure.dta")
