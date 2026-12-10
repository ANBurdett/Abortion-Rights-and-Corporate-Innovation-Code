#!/usr/bin/env python3
"""PatentsView -> inventor-year and patent-state panels.

Inputs  (raw/USPTO_raw_Data): pg_location_disambiguated, g_application,
                                 pg_inventor_disambiguated  (.tsv.zip)
Outputs (processed/interim, parquet):
  pg_pub_state.parquet   pgpub_id x state: n_inv, n_female, county_fips  (firm exposure)
  pg_inventor_year.parquet  inventor_id x app_year: state, county_fips, gender, n_patents (mobility)
"""
import pandas as pd, numpy as np, zipfile, os, sys, time
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from paths import USPTO, PROC, INTERIM, KPSS
D = str(USPTO)              # the PatentsView zips (read-only)
W = str(INTERIM) + "/"      # parquet intermediates
P = str(PROC) + "/"         # analysis-ready .dta

CH = 2_000_000

def opentsv(name, **kw):
    z = zipfile.ZipFile(os.path.join(D, name + ".tsv.zip"))
    return pd.read_csv(z.open(z.namelist()[0]), sep="\t", quotechar='"',
                       low_memory=False, **kw)

t0 = time.time()
def log(m): print("[%5.1fs] %s" % (time.time()-t0, m), flush=True)

# ---- locations (small) -------------------------------------------------
loc = opentsv("pg_location_disambiguated",
              usecols=["location_id","disambig_state","disambig_country",
                       "county_fips","state_fips"],
              dtype=str)
loc = loc[loc.disambig_country.eq("US") & loc.disambig_state.notna()].copy()
loc["county_fips"] = (loc.state_fips.str.zfill(2).fillna("") +
                      loc.county_fips.str.zfill(3).fillna(""))
loc.loc[loc.county_fips.str.len() != 5, "county_fips"] = np.nan
loc = loc.rename(columns={"disambig_state":"state"})[["location_id","state","county_fips"]]
log("locations: %d US" % len(loc))

# ---- application filing year ------------------------------------------
app = opentsv("pg_published_application", usecols=["pgpub_id","filing_date"],
              dtype={"pgpub_id":str,"filing_date":str})
# TRUNCATION FIX: keep only applications published within 12 months of filing,
# so every filing year is observed over an identical horizon (same logic as
# cites5yr). Raw counts fall to 67% of normal by filing year 2024 from pure
# censoring, and the censoring is worse in ban states, which would manufacture
# a Dobbs effect.
_ok = set(pd.read_parquet(W + "pgpub_within12m.parquet").pgpub_id.astype(str))
_n0 = len(app)
app = app[app.pgpub_id.isin(_ok)]
log("12-month window: kept %d of %d applications (%.1f%%)" % (len(app), _n0, 100*len(app)/_n0))
app["app_year"] = pd.to_numeric(app.filing_date.str.slice(0,4), errors="coerce")
app = app[app.app_year.between(1900, 2026)]
app["app_year"] = app.app_year.astype("int16")
app = app[["pgpub_id","app_year"]].drop_duplicates("pgpub_id").set_index("pgpub_id")
log("applications: %d with valid year" % len(app))

# ---- stream inventors --------------------------------------------------
z = zipfile.ZipFile(os.path.join(D, "pg_inventor_disambiguated.tsv.zip"))
reader = pd.read_csv(z.open(z.namelist()[0]), sep="\t", quotechar='"',
                     usecols=["pgpub_id","inventor_id","gender_code","location_id"],
                     dtype=str, chunksize=CH, low_memory=False)

pat_parts, inv_parts = [], []
nrows = 0
for i, ch in enumerate(reader):
    nrows += len(ch)
    ch = ch.merge(loc, on="location_id", how="inner")          # US only
    ch = ch.join(app, on="pgpub_id", how="inner")             # valid filing year
    ch["female"] = ch.gender_code.eq("F").astype("int8")
    ch["known_gender"] = ch.gender_code.isin(["F","M"]).astype("int8")

    p = (ch.groupby(["pgpub_id","state","county_fips","app_year"], dropna=False)
           .agg(n_inv=("inventor_id","size"), n_female=("female","sum"),
                n_gender=("known_gender","sum")).reset_index())
    pat_parts.append(p)

    v = (ch.groupby(["inventor_id","app_year","state","county_fips"], dropna=False)
           .agg(n_patents=("pgpub_id","size"), female=("female","max"),
                known_gender=("known_gender","max")).reset_index())
    inv_parts.append(v)
    log("chunk %d  rows=%d  kept=%d" % (i, nrows, len(ch)))

log("read %d inventor-patent rows" % nrows)

pat = pd.concat(pat_parts, ignore_index=True)
pat = (pat.groupby(["pgpub_id","state","county_fips","app_year"], dropna=False)
          .agg(n_inv=("n_inv","sum"), n_female=("n_female","sum"),
               n_gender=("n_gender","sum")).reset_index())
pat.to_parquet(W + "pg12_pub_state.parquet", index=False)
log("pg_pub_state: %d rows" % len(pat))

inv = pd.concat(inv_parts, ignore_index=True)
inv = (inv.groupby(["inventor_id","app_year","state","county_fips"], dropna=False)
          .agg(n_patents=("n_patents","sum"), female=("female","max"),
               known_gender=("known_gender","max")).reset_index())
inv.to_parquet(W + "pg12_inventor_year.parquet", index=False)
log("pg_inventor_year: %d rows" % len(inv))
log("DONE")
