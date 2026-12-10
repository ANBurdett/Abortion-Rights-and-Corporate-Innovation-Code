#!/usr/bin/env python3
"""Stayers' productivity within firms, Table B9 (27 Nov 2026).

Question: do the inventors who stay at a treated firm become less productive in the adopting
states, relative to the stayers in the same firm's other states?
Design: Brav, Jiang, Ma and Tian (2018 JFE) Table 7 Panel B, in the three-year blocks of Table 7 and the
within-firm sample of Table 8 (within_firm.dta firm-cohorts, treated firms).
  Two cross sections per cohort g:  post = 0: before block g-6..g-4, after block g-3..g-1
                                    post = 1: before block g-3..g-1, after block g..g+2
  Stayer (as build_bernstein_flows.py): a patent at firm A in the before block, the last patent in that block at A,
    and patents in the after block only at A.
  Group: the state of the stayer's last patent at A in the before block; trap_lab = 1 if that state adopts in g.
  Outcomes, at A, in each block: pat = patents (distinct, filing year), cit = their citations within five years
    of grant (cites5yr, as Table 4).
  Inventor controls: pre-block patents (ln(1 + pat0)) and experience (years since the inventor's first patent).
Was: scratch ~/abortion_build/stayers (build_stay.py, check.py, build_alt.py, build_wf.py), 27 Nov 2026.
Manos 2026-11-27: appendix table after Table 8; Poisson patents and citations, and Brav's changes.

Input:  processed/inventor_panel.dta, processed/within_firm.dta, interim/inventor_firm_year.parquet,
        treat/TRAP_states_dataset_final.xlsx, raw PatentsView g_inventor_disambiguated, g_application,
        raw KPSS_data_2024.dta, raw bigquery/cites5yr_20260724.csv
Output: processed/stayers_wf.dta (inv_num permno _cohort post trap_lab exper pat0 pat1 cit0 cit1)
Run after: build_inventor_panel.py, build_within_firm.py
"""
import sys, pathlib
import numpy as np
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, TREAT, INTERIM, RAW

STATES = set("AL AK AZ AR CA CO CT DE DC FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO MT NE "
             "NV NH NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY".split())
PV = RAW / "03_patents" / "patentsview"

d = pd.read_stata(PROC / "inventor_panel.dta", columns=["inv_num", "year", "permno", "state"])
d["permno"] = d.permno.astype("int64")
t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev": "state", "Treatment Classification": "cls", "Earliest AH Year": "g"})
law = t[t.cls != "Always treated"].set_index("state").g.to_dict()
first_any = d.groupby("inv_num").year.min()

# inv_num is the rank of inventor_id among US-state rows of inventor_firm_year (as build_inventor_panel.py)
f0 = pd.read_parquet(INTERIM / "inventor_firm_year.parquet", columns=["inventor_id", "state"])
ids = pd.Index(sorted(f0[f0.state.isin(STATES)].inventor_id.unique()))
del f0

# patent level: inventor x patent x firm (KPSS permno) x filing year x five-year citations
inv = pd.read_csv(PV / "g_inventor_disambiguated.tsv.zip", sep="\t", usecols=["patent_id", "inventor_id"], dtype=str)
inv["inv_num"] = ids.get_indexer(inv.inventor_id)
inv = inv[inv.inv_num >= 0][["patent_id", "inv_num"]].drop_duplicates()   # 2,141 duplicate inventor-patent rows in PatentsView (audit 30 Nov)
app = pd.read_csv(PV / "g_application.tsv.zip", sep="\t", usecols=["patent_id", "filing_date"], dtype=str)
app["year"] = pd.to_numeric(app.filing_date.str[:4], errors="coerce")
k = pd.read_stata(RAW / "03_patents" / "kpss" / "KPSS_data_2024.dta", columns=["patent_num", "permno"]).dropna()
k["patent_id"] = k.patent_num.astype("int64").astype(str)
k["permno"] = k.permno.astype("int64")
k = k[["patent_id", "permno"]].drop_duplicates("patent_id")
c = pd.read_csv(RAW / "03_patents" / "bigquery" / "cites5yr_20260724.csv")
c["patent_id"] = c.patent_number.astype(str)
p = inv.merge(app[["patent_id", "year"]], on="patent_id").merge(k, on="patent_id")
p = p.merge(c[["patent_id", "cites5yr"]], on="patent_id", how="left").fillna({"cites5yr": 0})
p = p.dropna(subset=["year"])
p["year"] = p.year.astype(int)

wf = pd.read_stata(PROC / "within_firm.dta", columns=["permno", "_cohort"]).drop_duplicates()
out = []
for g, P in wf.groupby("_cohort").permno:
    g = int(g)
    firms = set(int(x) for x in P)
    for post, r in ((0, g - 3), (1, g)):
        # stayers: last patent in r-3..r-1 at A, patents in r..r+2 only at A
        pw = d[d.permno.isin(firms) & d.year.between(r - 3, r - 1)].sort_values("year")
        pre = pw.groupby(["inv_num", "permno"]).state.last().rename("grp_state").reset_index()
        lastp = d[d.year.between(r - 3, r - 1)].sort_values("year").groupby("inv_num").permno.last()
        pre = pre[pre.inv_num.map(lastp) == pre.permno]
        fol = d[d.year.between(r, r + 2)].merge(pre[["inv_num", "permno"]].rename(columns={"permno": "A"}), on="inv_num")
        fol["other"] = fol.permno != fol.A
        ok = fol.groupby(["inv_num", "A"]).other.max().reset_index()
        ok = ok[~ok.other].rename(columns={"A": "permno"})[["inv_num", "permno"]]
        s = pre.merge(ok, on=["inv_num", "permno"])
        # patents and citations at A, before and after
        q = p[p.permno.isin(firms) & p.year.between(r - 3, r + 2)].copy()
        q["after"] = (q.year >= r).astype(int)
        a = q.groupby(["inv_num", "permno", "after"]).agg(pat=("patent_id", "nunique"), cit=("cites5yr", "sum"))
        a = a.unstack("after").fillna(0)
        a.columns = [f"{v}{w}" for v, w in a.columns]
        s = s.merge(a.reset_index(), on=["inv_num", "permno"], how="left").fillna(0)
        s["trap_lab"] = s.grp_state.map(lambda z: law.get(z) == g).astype(int)
        s["exper"] = r - s.inv_num.map(first_any)
        out.append(s.assign(_cohort=g, post=post))
o = pd.concat(out, ignore_index=True)
o = o[(o.pat0 > 0) & (o.pat1 > 0)]
o = o.astype({"inv_num": "int64", "permno": "int64", "_cohort": "int16", "post": "int8", "trap_lab": "int8",
              "exper": "int16", "pat0": "int32", "pat1": "int32", "cit0": "float64", "cit1": "float64"})
o[["inv_num", "permno", "_cohort", "post", "trap_lab", "exper", "pat0", "pat1", "cit0", "cit1"]].to_stata(
    PROC / "stayers_wf.dta", write_index=False, version=117)
print("stayers", len(o), "| in TRAP-state inventors", int(o.trap_lab.sum()), "| firms", o.permno.nunique())
