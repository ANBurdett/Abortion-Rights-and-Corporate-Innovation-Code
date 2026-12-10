#!/usr/bin/env python3
"""Spillover exposure of each firm-cohort to the TRAP states' tech labour market (Berg, Reisinger & Streitz 2021 JFE, eq. 10).

Unit: inventor x patent pairs in US states, primary CPC class (cpc_sequence 0), filing year in [g-3, g-1], all
patents (any assignee). For firm i, class c and cohort g, leave-own-out:
    S_c = TRAP-state share of the OTHER firms' pairs in class c;   R_c = S_c / (1 - S_c)
          (other firms' TRAP-state pairs / their non-TRAP pairs; 0 when undefined)
    treated firms:  E = sum_c wA_ic R_c,  wA = share of the firm's US pairs in class c
    control firms:  E = sum_c wN_ic R_c,  wN = share of the firm's NON-TRAP-state pairs in class c
                    (absorption: how much of the TRAP states' labour market a control firm's own labs face)
Input:  raw patentsview g_location_disambiguated, g_inventor_disambiguated, g_cpc_current; raw KPSS;
        interim/pv_patent_state.parquet (filing year), processed/trap_stack.dta
Output: processed/berg_exposure.dta (permno _cohort E_abs)
Was:    scratch rerun_8nov/audit_10nov/a30_berg_absorb_exposure.py (11 Nov 2026); audited from raw 12 Nov (audit_b/z3).
Manos 2026-11-11: absorption exposure, controls weighted by non-TRAP labs, field term S/(1-S).
"""
import sys, pathlib, zipfile
import numpy as np, pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM, USPTO, KPSS
LAW = {"SC":1996,"KY":1998,"UT":1998,"MI":1999,"OH":1999,"AZ":2000,"NE":2001,"TX":2004,"MS":2005,
       "MD":2012,"PA":2012,"TN":2012,"VA":2012,"LA":2014,"ND":2014,"FL":2016}
def rd(f, cols):
    z = zipfile.ZipFile(USPTO / f); return pd.read_csv(z.open(z.namelist()[0]), sep="\t", dtype=str, usecols=cols)
stk = pd.read_stata(PROC / "trap_stack.dta", columns=["permno", "_cohort", "trap"]).astype(int)
tr = stk.groupby(["permno", "_cohort"]).trap.max().rename("tr").reset_index()
cohorts = sorted(tr._cohort.unique())
assert set(cohorts) == set(LAW.values()), "cohorts in trap_stack differ from the law table"
loc = rd("g_location_disambiguated.tsv.zip", ["location_id", "disambig_state", "disambig_country"])
loc = loc[loc.disambig_country == "US"][["location_id", "disambig_state"]].rename(columns={"disambig_state": "state"})
inv = rd("g_inventor_disambiguated.tsv.zip", ["patent_id", "inventor_id", "location_id"]).merge(loc, on="location_id").drop_duplicates(["patent_id", "inventor_id"])
yr = pd.read_parquet(INTERIM / "pv_patent_state.parquet", columns=["patent_id", "app_year"]).drop_duplicates("patent_id")
inv = inv.merge(yr, on="patent_id"); inv["app_year"] = inv.app_year.astype(int)
inv = inv[inv.app_year.between(min(cohorts) - 3, max(cohorts) - 1)]
keep = set(inv.patent_id); parts = []
z = zipfile.ZipFile(USPTO / "g_cpc_current.tsv.zip")
for ch in pd.read_csv(z.open(z.namelist()[0]), sep="\t", dtype=str, chunksize=5_000_000, usecols=["patent_id", "cpc_sequence", "cpc_class"]):
    parts.append(ch[ch.patent_id.isin(keep) & (ch.cpc_sequence == "0")])
prim = pd.concat(parts).drop_duplicates("patent_id")[["patent_id", "cpc_class"]]
k = pd.read_stata(KPSS, columns=["patent_num", "permno"]).dropna()
k["patent_id"] = k.patent_num.astype("int64").astype(str); k["permno"] = k.permno.astype(int)
inv = inv.merge(k[["patent_id", "permno"]].drop_duplicates("patent_id"), on="patent_id", how="left").merge(prim, on="patent_id")
out = []
for g in cohorts:
    T = {s for s, y in LAW.items() if y == g}
    W = inv[inv.app_year.between(g - 3, g - 1)].assign(t=lambda d: d.state.isin(T).astype(int))
    cls = W.groupby("cpc_class").t.agg(N="size", NT="sum")
    f = W[W.permno.notna()].groupby(["permno", "cpc_class"]).t.agg(n="size", nt="sum").reset_index().join(cls, on="cpc_class")
    oT = f.NT - f.nt; oN = (f.N - f.n) - oT
    f["R"] = (oT / oN).where(oN > 0, 0.0)
    f["nn"] = f.n - f.nt
    f["wA"] = f.n / f.groupby("permno").n.transform("sum")
    den = f.groupby("permno").nn.transform("sum"); f["wN"] = (f.nn / den).where(den > 0, 0.0)
    e = pd.DataFrame({"EA": (f.wA * f.R).groupby(f.permno).sum(), "EN": (f.wN * f.R).groupby(f.permno).sum()}).reset_index(); e["_cohort"] = g
    out.append(e)
E = tr.merge(pd.concat(out).astype({"permno": int}), on=["permno", "_cohort"], how="left").fillna(0)
E["E_abs"] = np.where(E.tr == 1, E.EA, E.EN)
E[["permno", "_cohort", "E_abs"]].astype({"permno": "int32", "_cohort": "int16"}).to_stata(PROC / "berg_exposure.dta", write_index=False, version=117)
print("wrote berg_exposure.dta", len(E), E.groupby("tr").E_abs.mean().round(4).to_dict())
