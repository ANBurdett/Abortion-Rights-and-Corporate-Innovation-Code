#!/usr/bin/env python3
"""
build_grant_value.py -- firm x GRANT-year real patent value from KPSS.
KPSS market value realizes at grant (market reaction at grant), so value is
dated by grant/issue year (Hu & Ma JCF 2026). Used to build lnvalue_grant.

INPUT:  01_data/Patent_data/KPSS_data_2024.dta
OUTPUT: 00_final_new_version/01_data/processed/grant_value_firmyear.dta  (permno, year, xival_grant)
"""
import pyreadstat, pandas as pd
ROOT = "/Users/epyrgiotakis/Desktop/Additional_papers/Paper_with_Alejandro"
OUT  = f"{ROOT}/00_final_new_version/01_data/processed/grant_value_firmyear.dta"

k, _ = pyreadstat.read_dta(f"{ROOT}/00_final_new_version/01_data/raw/Patent_data/KPSS_data_2024.dta",
                           usecols=["permno", "issue_date", "xi_real"])
k = k.dropna(subset=["permno", "issue_date"]).copy()
k["permno"] = k["permno"].astype("int64")
k["year"] = (k["issue_date"].astype("int64") // 10000).astype(int)          # grant year
g = (k.groupby(["permno", "year"], as_index=False)["xi_real"].sum()
       .rename(columns={"xi_real": "xival_grant"}))
pyreadstat.write_dta(g, OUT)
print(f"wrote {OUT}: {len(g):,} firm-years")
