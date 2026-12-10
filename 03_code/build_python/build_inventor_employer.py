#!/usr/bin/env python3
"""Inventor x year x EMPLOYER, by joining the person to the patent's owner.

We never observe employment directly. What a patent records is: this person
invented it, and this company owns it. Ownership at filing is the standard
proxy for employer in the literature, and it is what lets us follow an inventor
across firms.

Chain:  g_inventor_disambiguated  (patent -> person, address)
        KPSS_data_2024            (patent -> permno)
        g_application             (patent -> filing year)

Output: processed/interim/inventor_firm_year.parquet
        inventor_id, app_year, permno, state, county_fips, n_patents, female
"""
import sys, pathlib, zipfile, time
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import USPTO, INTERIM, KPSS

t0=time.time()
def log(m): print("[%5.1fs] %s" % (time.time()-t0, m), flush=True)

def tsv(name, **kw):
    z = zipfile.ZipFile(USPTO / (name + ".tsv.zip"))
    return pd.read_csv(z.open(z.namelist()[0]), sep="\t", quotechar='"', low_memory=False, **kw)

# patent -> permno
k = pd.read_stata(KPSS, columns=["patent_num","permno"]).dropna(subset=["permno"])
k["patent_id"] = k.patent_num.astype("int64").astype(str)
k["permno"] = k.permno.astype(int)
k = k[["patent_id","permno"]]
log("KPSS: %d patent-permno pairs" % len(k))

# patent -> filing year
app = tsv("g_application", usecols=["patent_id","filing_date"], dtype=str)
app["app_year"] = pd.to_numeric(app.filing_date.str.slice(0,4), errors="coerce")
app = app[app.app_year.between(1926,2024)]
app["app_year"] = app.app_year.astype("int16")
app = app[["patent_id","app_year"]].drop_duplicates("patent_id")
log("applications with a valid year: %d" % len(app))

# locations
loc = tsv("g_location_disambiguated",
          usecols=["location_id","disambig_state","disambig_country","county_fips","state_fips"],
          dtype=str)
loc = loc[loc.disambig_country.eq("US") & loc.disambig_state.notna()].copy()
loc["county_fips"] = loc.state_fips.str.zfill(2).fillna("") + loc.county_fips.str.zfill(3).fillna("")
loc.loc[loc.county_fips.str.len() != 5, "county_fips"] = None
loc = loc.rename(columns={"disambig_state":"state"})[["location_id","state","county_fips"]]
log("US locations: %d" % len(loc))

z = zipfile.ZipFile(USPTO / "g_inventor_disambiguated.tsv.zip")
reader = pd.read_csv(z.open(z.namelist()[0]), sep="\t", quotechar='"',
                     usecols=["patent_id","inventor_id","gender_code","location_id"],
                     dtype=str, chunksize=2_000_000, low_memory=False)
parts=[]
for i,ch in enumerate(reader):
    ch = ch.merge(loc, on="location_id", how="inner")
    ch = ch.merge(app, on="patent_id", how="inner")
    ch = ch.merge(k,   on="patent_id", how="inner")      # firm-linked only
    ch["female"] = ch.gender_code.eq("F").astype("int8")
    ch["known_gender"] = ch.gender_code.isin(["F","M"]).astype("int8")
    parts.append(ch.groupby(["inventor_id","app_year","permno","state","county_fips"],
                            dropna=False, as_index=False)
                   .agg(n_patents=("patent_id","nunique"), female=("female","max"),
                        known_gender=("known_gender","max")))
    if i % 4 == 0: log("chunk %d" % i)

d = pd.concat(parts, ignore_index=True)
d = (d.groupby(["inventor_id","app_year","permno","state","county_fips"],
               dropna=False, as_index=False)
       .agg(n_patents=("n_patents","sum"), female=("female","max"),
            known_gender=("known_gender","max")))
log("inventor-year-firm rows: %d" % len(d))
log("unique inventors with an employer: %d" % d.inventor_id.nunique())
d.to_parquet(INTERIM / "inventor_firm_year.parquet", index=False)
log("wrote inventor_firm_year.parquet")

iy = d.groupby(["inventor_id","app_year"]).permno.nunique()
log("inventor-years with >1 employer in the same year: %.2f%%" % (100*(iy>1).mean()))
ever = d.groupby("inventor_id").permno.nunique()
log("inventors who EVER appear at >1 firm: %d (%.1f%%)" % ((ever>1).sum(), 100*(ever>1).mean()))
