#!/usr/bin/env python3
"""Patent value by filing year, firm x year, for exactly the patents counted in `patents`.

Each patent is valued at its grant date as in Kogan, Papanikolaou, Seru and Stoffman (2017): the
firm's idiosyncratic stock return around the grant, times its market capitalization, net of
noise (KPSS xi_real, $ million, real). The value is assigned to the patent's FILING year and
summed by firm and year over the US-inventor utility patents of Table 4 (same patent rows as
build_cites_us.py), so value, patents and citations cover the same patents.

Input:  interim/pv_patent_state.parquet, raw/03_patents/kpss/KPSS_data_2024.dta
Output: processed/value_filing_firmyear.dta (permno year val_f npat_k)
Was:    all KPSS patents of the firm, incl. foreign-inventor patents (dropped/build_value_filing_allkpss_20nov.py).
Manos 2026-11-06: Table B6 and Figure B3, patent value.
Manos 2026-11-20: US-inventor patents only, as patents and citations (binary leads t-5/t-4 were 3.22/3.27).
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import KPSS, PROC

NONSTATE = {"PR", "VI", "MH", "GU", "AS", "MP"}
pat = pd.read_parquet(PROC / "interim/pv_patent_state.parquet", columns=["patent_id", "state", "app_year"])
pat = pat[pat.patent_id.str.isdigit() & ~pat.state.isin(NONSTATE)]
pat["year"] = pat.app_year.astype(int)
pat = pat[pat.year.between(1926, 2024)]
k = pd.read_stata(KPSS, columns=["patent_num", "permno", "xi_real"]).dropna(subset=["permno"])
k["patent_id"] = k.patent_num.astype("int64").astype(str)
k["permno"] = k.permno.astype(int)
k = k[["patent_id", "permno", "xi_real"]].drop_duplicates(["patent_id", "permno"])
p = pat[["patent_id", "year"]].drop_duplicates().merge(k, on="patent_id")
v = p.groupby(["permno", "year"], as_index=False).agg(val_f=("xi_real", "sum"), npat_k=("patent_id", "nunique"))
v.to_stata(PROC / "value_filing_firmyear.dta", write_index=False, version=117)
a = pd.read_stata(PROC / "firm_year_analysis.dta", columns=["permno", "year", "patents"]).merge(
    v, on=["permno", "year"], how="left").fillna(0)
assert (a.patents == a.npat_k).all(), "value patents != patents"
print("wrote", PROC / "value_filing_firmyear.dta", len(v), "firm-years; patent counts identical to `patents`")
