#!/usr/bin/env python3
"""Incumbent inventors by TRAP cohort, firm x year x cohort.

Manos 2026-11-16: incumbents are the inventors at the firm in g-1, the year before adoption, following
Yalcinkaya and Ding (2026 SMJ), who define their sample in the year before the law and follow it after.
An incumbent counts at the firm from the first year of their spell there until the year before they are
first seen patenting at another firm (never seen elsewhere: counted through g+5). Presence therefore ends
when the inventor leaves, not at their last patent, so an incumbent who stays but patents less still counts.

    ten_inc   inventors at the firm in g-1 (spell covers g-1), counted in t if they had joined by t and
              had not yet patented at another firm.

Spells as build_tenure.py (first to last patent in a run of consecutive observations at a permno).
Only the t-5..t+5 window of each cohort is kept.

Input:  processed/inventor_panel.dta (inv_num year permno), processed/trap_stack.dta (cohorts)
Output: processed/incumbents_cohort.dta (permno year _cohort ten_inc)
Was:    6 Nov 2026 version (joined before g, counted to last patent): ~/abortion_build/full_o2/t9/build_incumbents_OLD.py
"""
import sys, pathlib
import numpy as np
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC

d = pd.read_stata(PROC / "inventor_panel.dta", columns=["inv_num", "year", "permno"])
d = d.sort_values(["inv_num", "year"]).reset_index(drop=True)
d["spell"] = ((d.inv_num != d.inv_num.shift()) | (d.permno != d.permno.shift())).cumsum()
sp = d.groupby("spell").agg(inv=("inv_num", "first"), permno=("permno", "first"),
                            start=("year", "min"), end=("year", "max")).reset_index()
# first year the inventor is seen at another firm = start of their next spell (none -> never)
nxt = sp.inv.shift(-1) == sp.inv
sp["leave"] = np.where(nxt, sp.start.shift(-1).fillna(9999), 9999).astype(int)

cohorts = sorted(pd.read_stata(PROC / "trap_stack.dta", columns=["_cohort"])._cohort.unique())
out = []
for g in cohorts:
    inc = sp[(sp.start <= g - 1) & (sp.end >= g - 1)]          # at the firm in g-1
    for t in range(g - 5, g + 6):
        c = inc[(inc.start <= t) & (inc.leave > t)].groupby("permno").size().rename("ten_inc").reset_index()
        out.append(c.assign(year=t, _cohort=g))
o = pd.concat(out)
for c in ["permno", "year", "_cohort", "ten_inc"]:
    o[c] = o[c].astype("int64")
o.to_stata(PROC / "incumbents_cohort.dta", write_index=False, version=117)
print("wrote", PROC / "incumbents_cohort.dta", len(o))
