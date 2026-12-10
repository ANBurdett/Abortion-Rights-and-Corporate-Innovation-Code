#!/usr/bin/env python3
"""State politics, each firm's exposure by inventor location (Table B9).

Politics confound, test 2: is the TRAP effect the abortion law, or a general rightward shift in
the same states at the same time? Three measures, all from CSPP 2.6:
    x_rleg     Republican control of BOTH legislative chambers (WHO governs).
               1985-1999: Republican share of seats > 0.5 in both chambers (Klarner,
               sen_rep_prop_all / hs_rep_prop_all); 2000-2017: repcont; 2018 = 2017.
               The two sources agree in every state-year of 2000-2011. Nebraska (unicameral,
               non-partisan) and DC are 0. No governor: CSPP's governor party stops in 2011.
    cons_econ  conservative economic policy index (WHAT the state passes): Caughey & Warshaw
               economic policy liberalism (policyeconlib_est) x -1, in SDs of the 1990-2014
               state-year distribution; ends 2014, carried forward. Economic, not overall or
               social: those are built partly from abortion policy and would absorb the treatment.
    cons_citi  citizen conservatism (what VOTERS believe): Berry et al. citizen ideology
               (citi6013) x -1, in SDs of 1990-2013; ends 2013, carried forward.
Exposure: w_is = share of firm i's inventors living in state s over [g-3, g-1];
x(i,g,t) = sum_s w_is * measure(s,t). red = 1 if x_rleg >= 0.5 in g-1 (used for
Red x Year x Cohort FE). A firm with no inventors in [g-3, g-1] gets 0: constant in the window,
absorbed by Firm x Cohort FE.

Input:  raw/07_state_laws/cspp/correlates2-6.csv, processed/interim/pv_firm_state_year.parquet,
        processed/trap_stack.dta
    x_rtri     Republican trifecta: Republican governor and both chambers (Panel A of B9 since 12 Nov).
Output: processed/politics_exposure.dta (permno year _cohort x_rleg x_rtri red cons_econ cons_citi)
Was:    scratch politics/build_party.py (7 Nov), build_econlib.py and build_extra.py (8 Nov).
Manos 2026-11-12: Panel A = Republican trifecta (was Republican legislature).
Manos 2026-11-08: Table B9 = party control (A), conservative economic policy index (B),
        citizen ideology (C).
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import RAW, PROC, INTERIM

V = ["sen_rep_prop_all", "hs_rep_prop_all", "repcont", "govparty_a", "policyeconlib_est", "citi6013"]
c = pd.read_csv(RAW / "07_state_laws" / "cspp" / "correlates2-6.csv", encoding="latin1",
                usecols=["st", "year", *V], low_memory=False)
c = c[c.st.str.len() == 2].rename(columns={"st": "state"})

full = pd.MultiIndex.from_product([sorted(c.state.unique()), range(1980, 2024)],
                                  names=["state", "year"]).to_frame(index=False)
p = full.merge(c, on=["state", "year"], how="left").sort_values(["state", "year"])

klarner = ((p.sen_rep_prop_all > 0.5) & (p.hs_rep_prop_all > 0.5)).astype(float)
p["rleg"] = p.repcont.where(p.year >= 2000, klarner)
p["rleg"] = p.groupby("state").rleg.ffill().fillna(0)          # 2018 = 2017; NE, DC = 0

# Republican governor: CSPP govparty_a (Klarner; 0 = Republican) to 2011. CSPP stops in 2011, so 2012-2018 are
# hand-coded from the 2011 governor plus every party change (party holding office for most of the calendar year;
# National Governors Association lists). Checked against published tallies: R trifectas 23 (2013, 2015), 24 (2017),
# 25 (2018), the published counts less Nebraska (non-partisan legislature, counted Republican by Ballotpedia).
p["rgov"] = (p.govparty_a == 0).astype(float).where(p.govparty_a.notna())
cur = p[p.year == 2011].set_index("state").rgov.to_dict()
CHANGES = {2013: {"NC": 1, "RI": 0}, 2014: {"VA": 0},
           2015: {"AR": 1, "IL": 1, "MD": 1, "MA": 1, "PA": 0, "AK": 0},     # AK Walker independent
           2016: {"LA": 0, "KY": 1}, 2017: {"MO": 1, "NH": 1, "VT": 1, "NC": 0},
           2018: {"NJ": 0, "WV": 1}}                                         # WV Justice switched to R Aug 2017
for y in range(2012, 2024):
    cur.update(CHANGES.get(y, {}))
    for st_, v in cur.items():
        p.loc[(p.state == st_) & (p.year == y), "rgov"] = v
p["rgov"] = p.rgov.fillna(0)                                             # DC
p["rtri"] = p.rgov * p.rleg                                              # Republican trifecta
p[["policyeconlib_est", "citi6013"]] = p.groupby("state")[["policyeconlib_est", "citi6013"]].ffill()
s = p.loc[p.year.between(1990, 2014), "policyeconlib_est"]
p["econ"] = -(p.policyeconlib_est - s.mean()) / s.std()
s = p.loc[p.year.between(1990, 2013), "citi6013"]
p["citi"] = -(p.citi6013 - s.mean()) / s.std()

fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs.groupby(["permno", "state", "year"], as_index=False).n_inv.sum()
stk = pd.read_stata(PROC / "trap_stack.dta", columns=["permno", "year", "_cohort"])
out = []
for g in sorted(stk._cohort.unique()):
    sh = fs[fs.year.between(g - 3, g - 1)].groupby(["permno", "state"], as_index=False).n_inv.sum()
    sh["w"] = sh.n_inv / sh.groupby("permno").n_inv.transform("sum")
    m = (sh.merge(pd.DataFrame({"year": range(g - 5, g + 6)}), how="cross")
           .merge(p[["state", "year", "rleg", "rtri", "econ", "citi"]], on=["state", "year"], how="left"))
    m["x_rleg"] = m.w * m.rleg
    m["x_rtri"] = m.w * m.rtri
    m["cons_econ"] = m.w * m.econ
    m["cons_citi"] = m.w * m.citi
    e = m.groupby(["permno", "year"], as_index=False)[["x_rleg", "x_rtri", "cons_econ", "cons_citi"]].sum()
    red = e[e.year == g - 1].assign(red=lambda d: (d.x_rleg >= 0.5).astype(int))[["permno", "red"]]
    e = e.merge(red, on="permno", how="left")
    e["_cohort"] = g
    out.append(e)
e = stk.merge(pd.concat(out), on=["permno", "year", "_cohort"], how="left").fillna(0)
for col in ["permno", "year", "_cohort", "red"]:
    e[col] = e[col].astype("int32")
e.to_stata(PROC / "politics_exposure.dta", write_index=False, version=117)
