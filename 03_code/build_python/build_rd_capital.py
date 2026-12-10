#!/usr/bin/env python3
"""R&D capital (Hirshleifer, Hsu & Li 2013 JFE) and the pre-law R&D-intensity split (Sections 5.1 and 5.2).

R&D capital ending in year t-k:  RDC_k(t) = xrd(t-k) + 0.8 xrd(t-k-1) + 0.6 xrd(t-k-2) + 0.4 xrd(t-k-3) + 0.2 xrd(t-k-4),
k = 0, 1, 2. Missing if xrd(t-k) is missing; older missing years count as zero. Our patents are dated by FILING
year, so the matching denominator ends in t (k = 0, main); HHL date patents by grant year and use k = 2.
Split (5.2): rd_sale = RDC_0(g-1) / sale(g-1), above the cohort median among the stack's firm-cohorts with the measure.
Compustat screens INDL / STD / consolidated; fiscal year = datadate year if month >= 6, else year - 1; permno via
processed/permno_gvkey_xw.dta.
Input:  raw crsp_compustat/compustat_full.dta, compustat_extra.dta; processed/permno_gvkey_xw.dta, trap_stack.dta
Output: processed/rd_capital_firmyear.dta (permno year rdc0 rdc1 rdc2)
        processed/rd_split_cohort.dta      (permno _cohort rd_sale hi_rd)
Was:    scratch rerun_8nov/audit_11nov/d1, d3, d9 (11 Nov 2026); audited from raw 12 Nov (audit_b/z6).
Manos 2026-11-11: 5.1 efficiency = ln(1 + patents / RDC), OLS; 5.2 split = R&D capital / sales.
Manos 2026-11-12: 5.2 on the full stack.
"""
import sys, pathlib
import numpy as np, pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, COMPUSTAT
c = pd.read_stata(COMPUSTAT / "compustat_full.dta", columns=["gvkey", "datadate", "indfmt", "datafmt", "consol", "xrd"])
c = c[(c.indfmt == "INDL") & (c.datafmt == "STD") & (c.consol == "C")]
c["year"] = c.datadate.dt.year - (c.datadate.dt.month < 6)
c = c.sort_values("datadate").groupby(["gvkey", "year"]).tail(1)
e = pd.read_stata(COMPUSTAT / "compustat_extra.dta", columns=["gvkey", "fyear", "indfmt", "datafmt", "consol", "sale"])
e = e[(e.indfmt == "INDL") & (e.datafmt == "STD") & (e.consol == "C")]
e["year"] = pd.to_numeric(e.fyear, errors="coerce"); e = e.dropna(subset=["year"]).drop_duplicates(["gvkey", "year"], keep="last")
xw = pd.read_stata(PROC / "permno_gvkey_xw.dta", columns=["permno", "gvkey"]); xw["permno"] = xw.permno.astype(int)
c = c.merge(xw, on="gvkey").drop_duplicates(["permno", "year"])
e = e.merge(xw, on="gvkey").drop_duplicates(["permno", "year"])[["permno", "year", "sale"]]
x = c.set_index(["permno", "year"]).xrd
def lag(k):
    t = x.reset_index(); t["year"] = t.year + k; return t.set_index(["permno", "year"]).xrd
idx = pd.MultiIndex.from_frame(c[["permno", "year"]].drop_duplicates())
w = [1, .8, .6, .4, .2]
out = pd.DataFrame(index=idx)
for k0 in (0, 1, 2):
    L = [lag(k).reindex(idx) for k in range(k0, k0 + 5)]
    r = sum(wi * l.fillna(0) for wi, l in zip(w, L))
    out[f"rdc{k0}"] = r.where(L[0].notna())
out = out.reset_index().astype({"permno": "int32", "year": "int16"})
out.to_stata(PROC / "rd_capital_firmyear.dta", write_index=False, version=117)
s = pd.read_stata(PROC / "trap_stack.dta", columns=["permno", "_cohort"]).drop_duplicates().astype(int)
s["year"] = s._cohort - 1
s = s.merge(out[["permno", "year", "rdc0"]].astype({"permno": int, "year": int}), on=["permno", "year"], how="left").merge(e, on=["permno", "year"], how="left")
s["rd_sale"] = s.rdc0 / s.sale.where(s.sale > 0)
s = s.dropna(subset=["rd_sale"])
s["hi_rd"] = (s.rd_sale > s.groupby("_cohort").rd_sale.transform("median")).astype("int8")
s[["permno", "_cohort", "rd_sale", "hi_rd"]].astype({"permno": "int32", "_cohort": "int16"}).to_stata(PROC / "rd_split_cohort.dta", write_index=False, version=117)
print("wrote rd_capital_firmyear.dta", len(out), "and rd_split_cohort.dta", len(s), "hi share", round(s.hi_rd.mean(), 3))
