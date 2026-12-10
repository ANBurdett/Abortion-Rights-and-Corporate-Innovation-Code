#!/usr/bin/env python3
"""Link pre-grant applications to firms, and rebuild panels utility-only.

assignee_id is shared between the granted and pre-grant PatentsView
disambiguation, so: granted patent -> assignee_id (PV) and granted patent ->
permno (KPSS) gives assignee_id -> permno, which then applies to applications.
"""
import pandas as pd, numpy as np, zipfile, os, time
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from paths import USPTO, PROC, INTERIM, KPSS, COMPUSTAT
D = str(USPTO)              # the PatentsView zips (read-only)
W = str(INTERIM) + "/"      # parquet intermediates
P = str(PROC) + "/"         # analysis-ready .dta

t0=time.time()
def log(m): print("[%5.1fs] %s" % (time.time()-t0, m), flush=True)

def tsv(name, **kw):
    z = zipfile.ZipFile(os.path.join(D, name + ".tsv.zip"))
    return pd.read_csv(z.open(z.namelist()[0]), sep="\t", quotechar='"',
                       low_memory=False, **kw)

# ---- 1. assignee_id -> permno, learned from granted patents -------------
ga = tsv("g_assignee_disambiguated", usecols=["patent_id","assignee_id"], dtype=str)
ga = ga[ga.patent_id.str.isdigit() & ga.assignee_id.notna()]
k = pd.read_stata(KPSS, columns=["patent_num","permno","issue_date"]).dropna(subset=["permno"])
k["patent_id"] = k.patent_num.astype("int64").astype(str)
k["permno"] = k.permno.astype(int)
mm = ga.merge(k[["patent_id","permno","issue_date"]], on="patent_id", how="inner")
log("granted assignee-permno pairs: %d" % len(mm))
# modal permno per assignee_id. Ties (equal counts; 322 assignees, usually a predecessor and a successor
# permno of one firm) go to the permno with the most recent granted patent, then the lowest permno.
# 12 Nov 2026 fix: the old sort was unstable, so tied assignees could switch permno between runs.
xw = (mm.groupby(["assignee_id","permno"]).agg(n=("patent_id","size"), last=("issue_date","max")).reset_index()
        .sort_values(["assignee_id","n","last","permno"], ascending=[True,False,False,True], kind="mergesort")
        .drop_duplicates("assignee_id"))
log("tied assignees (equal top count): %d" % int(mm.groupby(["assignee_id","permno"]).size().rename("n").reset_index()
        .assign(top=lambda d: d.n == d.groupby("assignee_id").n.transform("max")).groupby("assignee_id").top.sum().gt(1).sum()))
log("assignee_id -> permno crosswalk: %d assignees" % len(xw))
xw[["assignee_id","permno","n"]].to_parquet(W + "assignee_permno_xw.parquet", index=False)

# ---- 2. apply to pre-grant applications ---------------------------------
pa = tsv("pg_assignee_disambiguated", usecols=["pgpub_id","assignee_id"], dtype=str)
pa = pa.merge(xw[["assignee_id","permno"]], on="assignee_id", how="inner")
pa = pa.drop_duplicates(["pgpub_id","permno"])
log("pre-grant pubs linked to a permno: %d" % pa.pgpub_id.nunique())

# ---- 3. utility filter for pre-grant ------------------------------------
pp = tsv("pg_published_application", usecols=["pgpub_id","patent_type"], dtype=str)
util = set(pp.loc[pp.patent_type.eq("utility"), "pgpub_id"])
log("pre-grant utility pubs: %d of %d" % (len(util), len(pp)))

pg = pd.read_parquet(W + "pg12_pub_state.parquet")
pg = pg[pg.pgpub_id.isin(util)]
log("pg_pub_state after utility filter: %d rows" % len(pg))

cy = pd.read_parquet(W + "myers_county_year.parquet")
pg["year"] = pg.app_year.astype(int)
pg = pg.merge(cy[["county_fips","year","dist"]], on=["county_fips","year"], how="left")

# county-year (utility only) — replaces earlier contaminated version
sy = (pg[pg.year.between(2009,2025)]
        .groupby(["state","county_fips","year"], dropna=False)
        .agg(n_pubs=("pgpub_id","nunique"), n_inv=("n_inv","sum"),
             n_female=("n_female","sum"), dist=("dist","first")).reset_index())
sy.to_stata(P+"pg12_county_year.dta", write_index=False, version=117)
log("pg_county_year.dta (utility only): %d rows" % len(sy))

# firm x state x year applications
fs = pg.merge(pa[["pgpub_id","permno"]], on="pgpub_id", how="inner")
# The assignee_id -> permno crosswalk is undated: an assignee once linked to permno X keeps
# being credited to X after X is acquired or goes private (26 Oct 2026: 141 of 149 firms
# leaving Compustat in 2015-20 still had applications after their exit). Keep an
# application only if its filing year lies inside the permno's Compustat span.
cs = pd.read_stata(COMPUSTAT / "compustat_full.dta",
                   columns=["gvkey","datadate","indfmt","datafmt","consol"])
cs = cs[(cs.indfmt == "INDL") & (cs.datafmt == "STD") & (cs.consol == "C")]
cs["fyear"] = cs.datadate.dt.year - (cs.datadate.dt.month < 6).astype(int)
gv = pd.read_stata(PROC / "permno_gvkey_xw.dta", columns=["permno","gvkey"])
span = (cs.merge(gv, on="gvkey").groupby("permno").fyear.agg(["min","max"])
          .rename(columns={"min":"cs_first","max":"cs_last"}).reset_index())
n0 = len(fs)
fs = fs.merge(span, on="permno", how="inner")
fs = fs[fs.year.between(fs.cs_first, fs.cs_last)].drop(columns=["cs_first","cs_last"])
log("dated link: kept %d of %d application-firm rows" % (len(fs), n0))
fsy = (fs.groupby(["permno","state","county_fips","year"], dropna=False)
         .agg(n_pubs=("pgpub_id","nunique"), n_inv=("n_inv","sum"),
              n_female=("n_female","sum"), dist=("dist","first")).reset_index())
fsy.to_parquet(W + "pg12_firm_state_year.parquet", index=False)
fsy.to_stata(P+"pg12_firm_state_year.dta", write_index=False, version=117)
log("pg_firm_state_year: %d rows, %d permnos" % (len(fsy), fsy.permno.nunique()))

log("skipping the granted-patent rebuild -- unchanged by the 12m filter")
log("DONE")
