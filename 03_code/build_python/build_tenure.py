#!/usr/bin/env python3
"""Tenure-filled inventor headcount, firm x year.

An inventor is observed only in years in which they file a patent, so a headcount built from
this year's patents falls whenever the firm files less, even if nobody leaves. To break that
link, an inventor counts at the firm in every year of their spell there: from the first to the
last patent in a run of consecutive observations at the same permno, whether or not they patent
in a given year. A-B-A gives two A spells; years between spells at different firms are not
assigned to either firm.

    ten        inventors at the firm (tenure-filled)
    ten_new    new arrivals, the first year of a spell
    ten_exist  existing inventors, the later years of a spell      ten = ten_new + ten_exist

Input:  processed/inventor_panel.dta   (inv_num year permno)
Output: processed/tenure_firmyear.dta  (permno year ten ten_new ten_exist)
Manos 2026-10-27: replaces the patent-year headcount in the TRAP mechanism table.
"""
import sys, pathlib
import numpy as np
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC

d = pd.read_stata(PROC / "inventor_panel.dta", columns=["inv_num", "year", "permno"])
d = d.sort_values(["inv_num", "year"]).reset_index(drop=True)
d["spell"] = ((d.inv_num != d.inv_num.shift()) | (d.permno != d.permno.shift())).cumsum()
sp = d.groupby("spell").agg(permno=("permno", "first"), start=("year", "min"), end=("year", "max"))

length = (sp.end - sp.start + 1).values
ex = pd.DataFrame({"permno": np.repeat(sp.permno.values, length),
                   "start": np.repeat(sp.start.values, length)})
ex["year"] = ex.start + np.concatenate([np.arange(n) for n in length])
ex["ten"] = 1
ex["ten_new"] = (ex.year == ex.start).astype(int)
ex["ten_exist"] = (ex.year > ex.start).astype(int)

out = ex.groupby(["permno", "year"], as_index=False)[["ten", "ten_new", "ten_exist"]].sum()
out["permno"] = out.permno.astype("int64")
out["year"] = out.year.astype("int64")
out.to_stata(PROC / "tenure_firmyear.dta", write_index=False, version=117)
print(f"{len(sp):,} spells, {len(ex):,} inventor-years, {len(out):,} firm-years")
