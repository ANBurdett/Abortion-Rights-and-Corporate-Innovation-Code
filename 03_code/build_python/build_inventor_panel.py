#!/usr/bin/env python3
"""Firm-level inventor panel, inventor x year, one public firm per inventor-year (20 Nov 2026).

Replaces the 13 Sep 2026 inventor_panel.dta, whose builder was not on disk (older PatentsView vintage,
not reproducible). Built from the same file and with the same rule as Table 8 (build_within_firm.py),
so the firm-level (T7) and within-firm (T8) inventor measures come from one source:
    inventors with a US-state address on a KPSS-linked (permno) patent, by filing year;
    one firm per inventor-year: the firm with most patents that year, located in that firm's main state
    that year (ties: lowest permno, then state alphabetically).

Input:  interim/inventor_firm_year.parquet (build_inventor_employer.py)
Output: processed/inventor_panel.dta (inv_num year permno state)
Run after: build_inventor_employer.py. Read by build_tenure.py and build_inventors_2yr.py.
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM

STATES = set("AL AK AZ AR CA CO CT DE DC FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO MT NE "
             "NV NH NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY".split())

f = pd.read_parquet(INTERIM / "inventor_firm_year.parquet", columns=["inventor_id", "app_year", "permno", "state", "n_patents"])
f = f[f.state.isin(STATES)].rename(columns={"app_year": "year"})
f = f.groupby(["inventor_id", "year", "permno", "state"], as_index=False).n_patents.sum()
f["firm_pat"] = f.groupby(["inventor_id", "year", "permno"]).n_patents.transform("sum")
f = f.sort_values(["inventor_id", "year", "firm_pat", "permno", "n_patents", "state"],
                  ascending=[True, True, False, True, False, True])
f = f.drop_duplicates(["inventor_id", "year"])[["inventor_id", "year", "permno", "state"]]
f = f.sort_values(["inventor_id", "year"]).reset_index(drop=True)
f["inv_num"] = pd.factorize(f.inventor_id)[0]
out = f[["inv_num", "year", "permno", "state"]].copy()
for c in ["inv_num", "year", "permno"]:
    out[c] = out[c].astype("int64")
out.to_stata(PROC / "inventor_panel.dta", write_index=False, version=117)
print(f"inventor_panel: {len(out):,} inventor-years, {out.inv_num.nunique():,} inventors, {out.permno.nunique():,} firms, "
      f"years {out.year.min()}-{out.year.max()}")
