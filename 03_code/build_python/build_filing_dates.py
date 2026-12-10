#!/usr/bin/env python3
"""Earliest filing DATE of each inventor at each firm in each year (23 Nov 2026).

Why: Table 7 columns (3)-(6), Table 8 and Table B10 count newcomers in the adoption year only if
their first patent at the firm was filed on or after the law's effective date (Manos 2026-11-23).
Same chain as build_inventor_employer.py (PatentsView inventor -> patent, KPSS patent -> permno,
g_application filing date), kept at the day instead of the year.

Input:  raw PatentsView g_application, g_inventor_disambiguated; KPSS_data_2024.dta
Output: FLOWS/inventor_firm_filing_date.parquet (inventor_id permno year fd)
Run before: build_bernstein_flows.py
"""
import sys, pathlib, zipfile
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import USPTO, KPSS, FLOWS


def tsv(name, **kw):
    z = zipfile.ZipFile(USPTO / (name + ".tsv.zip"))
    return pd.read_csv(z.open(z.namelist()[0]), sep="\t", quotechar='"', low_memory=False, **kw)


k = pd.read_stata(KPSS, columns=["patent_num", "permno"]).dropna(subset=["permno"])
k["patent_id"] = k.patent_num.astype("int64").astype(str)
k["permno"] = k.permno.astype(int)
app = tsv("g_application", usecols=["patent_id", "filing_date"], dtype=str)
app["fd"] = pd.to_datetime(app.filing_date, errors="coerce")
app = app.dropna(subset=["fd"])
app = app[app.fd.dt.year.between(1980, 2024)][["patent_id", "fd"]].drop_duplicates("patent_id")
app = app.merge(k[["patent_id", "permno"]], on="patent_id")

z = zipfile.ZipFile(USPTO / "g_inventor_disambiguated.tsv.zip")
parts = []
for ch in pd.read_csv(z.open(z.namelist()[0]), sep="\t", quotechar='"', usecols=["patent_id", "inventor_id"],
                      dtype=str, chunksize=3_000_000):
    ch = ch.merge(app, on="patent_id")
    ch["year"] = ch.fd.dt.year
    parts.append(ch.groupby(["inventor_id", "permno", "year"]).fd.min().reset_index())
d = pd.concat(parts).groupby(["inventor_id", "permno", "year"]).fd.min().reset_index()
FLOWS.mkdir(parents=True, exist_ok=True)
d.to_parquet(FLOWS / "inventor_firm_filing_date.parquet", index=False)
print(f"inventor_firm_filing_date: {len(d):,} inventor-firm-years")
