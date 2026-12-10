#!/usr/bin/env python3
"""Firm x year Dobbs outcomes from pre-grant applications (PatentsView pg_ files), each application once.

    apps     distinct utility applications filed in year t with at least one US inventor
    n_inv    distinct US inventors on them
    n_new    of these, inventors whose first application with this firm (any year since 2001) is in t
    n_fem    distinct female US inventors (PatentsView gender_code F); n_male the same for M
    n_new_f, n_new_m   new arrivals by gender

Applications are kept if published within 12 months of filing, so every filing year through
2024 is observed over the same publication window (the data run to Dec 2025). Firms are linked
to permnos through the dated assignee link (interim/assignee_permno_xw.parquet) and kept within
their Compustat years.

Input:  PatentsView pg_published_application, pg_assignee_disambiguated, pg_inventor_disambiguated,
        pg_location_disambiguated; interim/assignee_permno_xw.parquet; compustat_full;
        processed/permno_gvkey_xw.dta
Output: processed/dobbs_inventors_firm_year.dta (permno year apps n_inv n_new n_fem n_male n_new_f n_new_m)
Was:    03_code/scratch_dobbs_nov/build_dobbs_inventors.py (5 Nov 2026), 12-month rule only.
Manos 2026-11-06: outcomes of the Dobbs table and figure.
"""
import os, sys, zipfile, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import USPTO, PROC, INTERIM, COMPUSTAT


def tsv(n, **kw):
    z = zipfile.ZipFile(os.path.join(str(USPTO), n + ".tsv.zip"))
    return pd.read_csv(z.open(z.namelist()[0]), sep="\t", quotechar='"', low_memory=False, **kw)


pp = tsv("pg_published_application", usecols=["pgpub_id", "filing_date", "published_date", "patent_type"], dtype=str)
pp = pp[pp.patent_type.eq("utility")]
pp["fd"] = pd.to_datetime(pp.filing_date, errors="coerce")
pp["pd"] = pd.to_datetime(pp.published_date, errors="coerce")
pp = pp.dropna(subset=["fd", "pd"])
pp = pp[(pp.fd >= "2001-01-01") & ((pp["pd"] - pp["fd"]).dt.days <= 365)][["pgpub_id", "fd"]]

# firm link, dated, within the firm's Compustat years
xw = pd.read_parquet(f"{INTERIM}/assignee_permno_xw.parquet")
pa = tsv("pg_assignee_disambiguated", usecols=["pgpub_id", "assignee_id"], dtype=str)
pa = pa.merge(xw[["assignee_id", "permno"]], on="assignee_id").drop_duplicates(["pgpub_id", "permno"])
f = pp.merge(pa[["pgpub_id", "permno"]], on="pgpub_id")
f["year"] = f.fd.dt.year
cs = pd.read_stata(COMPUSTAT / "compustat_full.dta", columns=["gvkey", "datadate", "indfmt", "datafmt", "consol"])
cs = cs[(cs.indfmt == "INDL") & (cs.datafmt == "STD") & (cs.consol == "C")]
cs["fyear"] = cs.datadate.dt.year - (cs.datadate.dt.month < 6).astype(int)
gv = pd.read_stata(PROC / "permno_gvkey_xw.dta", columns=["permno", "gvkey"])
span = cs.merge(gv, on="gvkey").groupby("permno").fyear.agg(["min", "max"]).reset_index()
f = f.merge(span, on="permno")
f = f[(f.year >= f["min"]) & (f.year <= f["max"])].drop(columns=["min", "max"])

# US inventors on each application
iv = tsv("pg_inventor_disambiguated", usecols=["pgpub_id", "inventor_id", "gender_code", "location_id"], dtype=str)
loc = tsv("pg_location_disambiguated", usecols=["location_id", "disambig_country"], dtype=str)
iv = iv.merge(loc[loc.disambig_country.eq("US")][["location_id"]], on="location_id")
iv = iv[iv.pgpub_id.isin(set(f.pgpub_id))][["pgpub_id", "inventor_id", "gender_code"]].drop_duplicates(["pgpub_id", "inventor_id"])
fi = f.merge(iv, on="pgpub_id")
# first year each inventor appears with each firm, over every published application since 2001
first = fi.groupby(["permno", "inventor_id"]).year.min().rename("y0").reset_index()
fi = fi.merge(first, on=["permno", "inventor_id"])

a = f[f.year.between(2016, 2024)]
g = fi[fi.year.between(2016, 2024)]
a = a[a.pgpub_id.isin(set(g.pgpub_id))]          # applications with at least one US inventor
r = a.groupby(["permno", "year"]).pgpub_id.nunique().rename("apps").to_frame()
r["n_inv"] = g.groupby(["permno", "year"]).inventor_id.nunique()
r["n_new"] = g[g.y0 == g.year].groupby(["permno", "year"]).inventor_id.nunique()
r["n_fem"] = g[g.gender_code.eq("F")].groupby(["permno", "year"]).inventor_id.nunique()
r["n_male"] = g[g.gender_code.eq("M")].groupby(["permno", "year"]).inventor_id.nunique()
r["n_new_f"] = g[(g.y0 == g.year) & g.gender_code.eq("F")].groupby(["permno", "year"]).inventor_id.nunique()
r["n_new_m"] = g[(g.y0 == g.year) & g.gender_code.eq("M")].groupby(["permno", "year"]).inventor_id.nunique()
r = r.fillna(0).astype(int).reset_index()
r.to_stata(PROC / "dobbs_inventors_firm_year.dta", write_index=False, version=117)
print(r.groupby("year")[["apps", "n_inv", "n_fem", "n_male"]].sum().to_string())
