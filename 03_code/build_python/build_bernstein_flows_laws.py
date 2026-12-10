#!/usr/bin/env python3
"""Bernstein newcomers in three-year blocks for every law stack of Table 10 (27 Nov 2026).

build_bernstein_flows.py line for line (same definitions, same blocks), run on the matched stacks of the six
laws in Table 10 (law_stacks/stack_<law>.dta, build/b09_law_stacks.do) instead of trap_stack.dta.
TRAP keeps its exact effective dates (LAWDATE); the other five laws start on 1 January of the adoption year.
The TRAP output reproduces bernstein_flows_firm.dta exactly (checked 27 Nov 2026).
Manos 2026-11-27: Table 10 column (3) = Bernstein newcomers (was new arrivals).

Input:  as build_bernstein_flows.py, plus processed/law_stacks/stack_<law>.dta
Output: processed/law_stacks/flows_<law>.dta (permno _cohort p law + counts)
Run after: build_bernstein_flows.py inputs, build/b09_law_stacks.do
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
COLS = ["stay", "leave", "new", "new_b", "new_star", "new_expns", "new_first", "new_fem", "new_male"]


def build(g, firms, within):
    firms = set(int(x) for x in firms)
    out = []
    for p, r in ((-2, g - 6), (-1, g - 3), (0, g)):
        # existing inventors: patent at A in r-3..r-1 and last patent in r-3..r-1 at A
        pw = d[d.permno.isin(firms) & d.year.between(r - 3, r - 1)].sort_values("year")
        pre = pw.groupby(["inv_num", "permno"]).state.last().reset_index()
        lastp = d[d.year.between(r - 3, r - 1)].sort_values("year").groupby("inv_num").permno.last()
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


TRAPDATE = dict(LAWDATE)
for L in ["trap", "rtw", "rfra", "syg", "carry", "voterid"]:
    st = pd.read_stata(PROC / "law_stacks" / f"stack_{L}.dta", columns=["permno", "_cohort"]).drop_duplicates()
    LAWDATE.clear()
    LAWDATE.update({int(g): (TRAPDATE[int(g)] if L == "trap" else f"{int(g)}-01-01") for g in st._cohort.unique()})
    fl = pd.concat([build(int(g), P, False) for g, P in st.groupby("_cohort").permno]).astype("int64")
    fl["law"] = L
    fl[["permno", "_cohort", "p", "law"] + COLS].to_stata(PROC / "law_stacks" / f"flows_{L}.dta", write_index=False, version=117)
    print(L, len(fl), fl.groupby("p").new_b.sum().to_dict())
