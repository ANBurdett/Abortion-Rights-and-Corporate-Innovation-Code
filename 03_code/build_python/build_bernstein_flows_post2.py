#!/usr/bin/env python3
"""Newcomers, stayers and leavers with a SECOND POST BLOCK g+3..g+5, firm level and by group (28 Nov 2026, Figure B5).
As build_bernstein_flows.py, plus block p = 1 (r = g+3) whose existing inventors are fixed at g-3..g-1, so inventors
who join after the law are not counted as existing inventors (Bernstein 2015 follows the pre-event inventors).
Output: FLOWS/bernstein_flows_post2_firm.dta, FLOWS/bernstein_flows_post2_wf.dta (the kept flows files are untouched).
Was: scratch ~/abortion_build/post2 (blocks -2..0 reproduce bernstein_flows_firm/_wf.dta exactly).

Original header:

Question: after a TRAP law, do fewer inventors join the firm, or do its existing inventors leave?
Design (Bernstein 2015 JF p.1388; three-year blocks as Brav, Jiang, Ma and Tian 2018 JFE App. A1):
  For each stack cohort g, three blocks starting in r = g-6, g-3, g (p = -2, -1, 0; p = -1 is the base).
  Existing inventors of firm A for block r: a patent at A in r-3..r-1, with their last patent in r-3..r-1 at A.
    Stayer  = patents in r..r+2 only at A.   Leaver = a patent at another firm in r..r+2 (Bernstein fn 21).
    No patent in r..r+2: dropped, since we cannot tell whether they stayed (Bernstein; Brav fn 20).
  Newcomer (all)       = first patent at A in r..r+2 (never patented at A before).
  Newcomer (Bernstein) = also patented at another public firm before (new_b).
  Adoption year: a newcomer whose first patent at A in g was filed before the law's effective date is not counted
  (one date per cohort: the first effective date inside g among the states adopting in g; 1 Jan if none).
  Types of all newcomers: stars (national top 5% by patents over the ten years before joining, Moretti-Wilson 2017),
  experienced non-stars (an earlier patent), first-time (none); they add up to all newcomers.
  Gender (Bernstein newcomers): PatentsView gender, known only.
  Group (within firm): the state of the inventor's last patent at A in r-3..r-1 (existing) or first patent at A (newcomers);
  trap_lab = 1 if that state adopts a TRAP law in g. Sample as Table 8 (within_firm.dta firm-cohorts).
Was: scratch ~/abortion_build/full_o2/t9/brav5/build_flowD.py (audited 23 Nov: independent recount of 240 firm-blocks, 0 mismatches).
Manos 2026-11-23: Bernstein newcomers in T7/T8, all newcomers in Table B9, two pre blocks, exact law dates.

Input:  processed/inventor_panel.dta, trap_stack.dta, within_firm.dta, treat/TRAP_states_dataset_final.xlsx,
        interim/pv_inventor_year.parquet, interim/inventor_firm_year.parquet, FLOWS/inventor_firm_filing_date.parquet
Output: FLOWS/bernstein_flows_firm.dta (permno _cohort p + counts), FLOWS/bernstein_flows_wf.dta (+ trap_lab)
Run after: build_inventor_panel.py, build_within_firm.py, build_filing_dates.py
"""
import sys, pathlib
import numpy as np
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, TREAT, INTERIM, FLOWS

STATES = set("AL AK AZ AR CA CO CT DE DC FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO MT NE "
             "NV NH NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY".split())
# effective dates: SC Reg 61-12; UT R432-600; AZ HB 2706 rules; MS SB 2883; ND SB 2305 binding after the 14 Mar 2014 settlement; FL HB 1411.
# 1999 (MI 1999 PA 206 effective Mar 2000; OH no 1999 instrument), 2001 (NE), 2004 (TX HB 15 applies from 1 Jan 2004)
# and 2012 (VA rules in force Dec 2011) start on 1 Jan.
LAWDATE = {1996: "1996-06-28", 1998: "1998-02-24", 1999: "1999-01-01", 2000: "2000-04-01", 2001: "2001-01-01",
           2004: "2004-01-01", 2005: "2005-07-01", 2012: "2012-01-01", 2014: "2014-03-14", 2016: "2016-07-01"}

d = pd.read_stata(PROC / "inventor_panel.dta", columns=["inv_num", "year", "permno", "state"])
d["permno"] = d.permno.astype("int64")
t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev": "state", "Treatment Classification": "cls", "Earliest AH Year": "g"})
law = t[t.cls != "Always treated"].set_index("state").g.to_dict()

# inv_num is the rank of inventor_id among US-state rows of inventor_firm_year (as build_inventor_panel.py)
f0 = pd.read_parquet(INTERIM / "inventor_firm_year.parquet", columns=["inventor_id", "state"])
ids = pd.Index(sorted(f0[f0.state.isin(STATES)].inventor_id.unique()))
del f0
assert len(ids) == d.inv_num.max() + 1
pv = pd.read_parquet(INTERIM / "pv_inventor_year.parquet", columns=["inventor_id", "app_year", "n_patents", "female", "known_gender"])
pv["inv_num"] = ids.get_indexer(pv.inventor_id)
g0 = pv[pv.known_gender == 1].groupby("inv_num").female.max()
FEM = g0[g0.index >= 0]
pv = pv.groupby(["inv_num", "app_year"]).n_patents.sum().reset_index()
fdt = pd.read_parquet(FLOWS / "inventor_firm_filing_date.parquet")
fdt["inv_num"] = ids.get_indexer(fdt.inventor_id)
FD = fdt[fdt.inv_num >= 0].set_index(["inv_num", "permno", "year"]).fd

# stars: top 5% nationally by patents over the ten years before joining
CUT, P10 = {}, {}
for yr in range(1980, 2026):
    w = pv[(pv.app_year >= yr - 10) & (pv.app_year < yr)].groupby("inv_num").n_patents.sum()
    CUT[yr], P10[yr] = w[w > 0].quantile(0.95), w

first_at = d.groupby(["inv_num", "permno"]).year.min().rename("fy").reset_index()
first_any = d.groupby("inv_num").year.min().rename("fa")
stack = pd.read_stata(PROC / "trap_stack.dta", columns=["permno", "_cohort"]).drop_duplicates()
wfc = pd.read_stata(PROC / "within_firm.dta", columns=["permno", "_cohort"]).drop_duplicates()
COLS = ["stay", "leave", "new", "new_b", "new_star", "new_expns", "new_first", "new_fem", "new_male"]


def build(g, firms, within):
    firms = set(int(x) for x in firms)
    out = []
    for p, r in ((-2, g - 6), (-1, g - 3), (0, g), (1, g + 3)):
        # existing inventors: patent at A in q-3..q-1 and last patent in q-3..q-1 at A, where q = r,
        # except the second post block (p = 1, g+3..g+5): pool fixed at g-3..g-1 (SCRATCH 28 Nov, Manos)
        q = g if p == 1 else r
        pw = d[d.permno.isin(firms) & d.year.between(q - 3, q - 1)].sort_values("year")
        pre = pw.groupby(["inv_num", "permno"]).state.last().reset_index()
        lastp = d[d.year.between(q - 3, q - 1)].sort_values("year").groupby("inv_num").permno.last()
        pre = pre[pre.inv_num.map(lastp) == pre.permno]
        fol = d[d.year.between(r, r + 2)].merge(pre[["inv_num", "permno"]].rename(columns={"permno": "A"}), on="inv_num")
        fol["other"] = fol.permno != fol.A
        left = fol.groupby(["inv_num", "A"]).other.max().rename("left").reset_index()
        c = pre.merge(left, left_on=["inv_num", "permno"], right_on=["inv_num", "A"])   # drops no patent in r..r+2
        c["stay"], c["leave"] = (~c.left).astype(int), c.left.astype(int)
        # newcomers: first patent at A in r..r+2
        nh = first_at[first_at.permno.isin(firms) & first_at.fy.between(r, r + 2)].merge(first_any, left_on="inv_num", right_index=True)
        nh = nh.merge(d, left_on=["inv_num", "permno", "fy"], right_on=["inv_num", "permno", "year"])
        if p == 0:
            fd = pd.Series(FD.reindex(pd.MultiIndex.from_arrays([nh.inv_num, nh.permno, nh.fy])).values, index=nh.index)
            nh = nh[~((nh.fy == g) & (fd < pd.Timestamp(LAWDATE[g])))]
        nh["new"] = 1
        nh["new_b"] = (nh.fa < nh.fy).astype(int)
        star = np.array([P10[y].get(i, 0) > 0 and P10[y].get(i, 0) >= CUT[y] for i, y in zip(nh.inv_num, nh.fy)])
        nh["new_star"] = (star & (nh.new_b == 1)).astype(int)
        nh["new_expns"] = nh.new_b - nh.new_star
        nh["new_first"] = 1 - nh.new_b
        fz = nh.inv_num.map(FEM)
        nh["new_fem"] = ((fz == 1) & (nh.new_b == 1)).astype(int)
        nh["new_male"] = ((fz == 0) & (nh.new_b == 1)).astype(int)
        keys = ["permno"]
        if within:
            c["trap_lab"] = c.state.map(lambda z: law.get(z) == g).astype(int)
            nh["trap_lab"] = nh.state.map(lambda z: law.get(z) == g).astype(int)
            keys = ["permno", "trap_lab"]
        x = c.groupby(keys)[["stay", "leave"]].sum().join(nh.groupby(keys)[COLS[2:]].sum(), how="outer")
        base = (pd.MultiIndex.from_product([sorted(firms), [0, 1]], names=keys) if within
                else pd.Index(sorted(firms), name="permno"))
        out.append(x.reindex(base).fillna(0).reset_index().assign(p=p, _cohort=g))
    return pd.concat(out)


fl = pd.concat([build(g, P, False) for g, P in stack.groupby("_cohort").permno]).astype("int64")
fl[["permno", "_cohort", "p"] + COLS].to_stata(FLOWS / "bernstein_flows_post2_firm.dta", write_index=False, version=117)
wl = pd.concat([build(g, P, True) for g, P in wfc.groupby("_cohort").permno]).astype("int64")
wl[["permno", "_cohort", "trap_lab", "p"] + COLS].to_stata(FLOWS / "bernstein_flows_post2_wf.dta", write_index=False, version=117)
print(fl.groupby("p")[COLS].sum())
