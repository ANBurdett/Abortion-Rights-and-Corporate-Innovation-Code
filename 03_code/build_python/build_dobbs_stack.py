#!/usr/bin/env python3
"""Dobbs stacked sample: each firm on the year the bans in its inventors' states take effect.

Treated states: the fourteen with a near-total ban (AL AR ID IN KY LA MS MO ND OK SD TN TX WV) and the two
six-week bans in force by 2023 and through 2024 (GA, SC; Manos 20 Nov 2026: SC treated as GA). Excluded states:
Wisconsin (ban in force only July 2022 - September 2023), the six-week bans that start in 2024, after the last
cohort (FL, IA), the other partial bans (NE NC) and the bans blocked by the courts (AZ OH UT WY). Every other state
is a control state. A state's ban year is the first month in which a ban is in force and stays in force: the start
of its last spell in raw/01_trap_laws/dobbs_ban_calendar.csv (Indiana's SB 1 was in force only 15-22 Sep 2022, so
IN = 2023; South Carolina's first 6-week ban held only Jun-Aug 2022, so SC = 2023): TX from 2021 (SB 8, 1 Sep 2021);
AL AR GA ID KY LA MO MS OK SD TN WV from 2022; IN ND SC from 2023.

Firm exposure: inventor shares by state over 2019-21 (pg12_firm_state_year.dta).
  sh      share of the firm's inventors in the treated states (the continuous treatment)
  coh     the first year in which the share in states already banned exceeds 25% (2021, 2022, 2023)
Firms with more than 25% of their inventors in the excluded states are dropped. Control firms
(never above 25%) enter every cohort. Window: calendar 2018-2024, event time coh-3 .. coh+2, base
coh-1 (2020 for the Texas cohort, so the SB 8 months of 2021 are post). Firm controls are frozen at
coh-1 (as in the TRAP stack): 2020 for the Texas cohort, 2021 and 2022 for the others.

Input:  processed/dobbs_panel.dta (build/b08_dobbs_panel.do), processed/pg12_firm_state_year.dta,
        processed/dobbs_inventors_firm_year.dta (build_dobbs_inventors.py), dobbs_ban_calendar.csv
Output: processed/dobbs_stack.dta (permno year coh et treated sh sic3 state st region f_* + outcomes)
Was:    03_code/scratch_dobbs_nov/build_dobbs_cohort_stack.py, rule w12, variant base (5 Nov 2026).
Manos 2026-11-06: the Dobbs design of the paper; window -3..+3.
Manos 2026-11-14: window -3..+2 (+3 exists only for the Texas 2021 cohort, in 2024).
"""
import sys, pathlib
import numpy as np
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, TREAT as LAWS

TREAT = set("AL AR KY LA MO OK SD MS ID TN WV TX ND IN GA SC".split())
OUT = set("WI FL IA NC NE UT WY AZ OH".split())

cal = pd.read_csv(LAWS / "dobbs_ban_calendar.csv")
cal = cal[cal.state.isin(TREAT)]
first = cal.sort_values(["state", "start"]).groupby("state").start.last().str[:4].astype(int)   # start of the last spell: in force and stays

pg = pd.read_stata(PROC / "pg12_firm_state_year.dta", columns=["permno", "state", "year", "n_inv"])
pg = pg[pg.year.between(2019, 2021)]
sh = pg.groupby(["permno", "state"]).n_inv.sum().reset_index()
sh["sh"] = sh.n_inv / sh.groupby("permno").n_inv.transform("sum")
fs = pd.DataFrame({"sh": sh[sh.state.isin(TREAT)].groupby("permno").sh.sum(),
                   "sh_out": sh[sh.state.isin(OUT)].groupby("permno").sh.sum()}).fillna(0)
cum = {y: sh[sh.state.isin(set(first[first <= y].index))].groupby("permno").sh.sum() for y in (2021, 2022, 2023, 2024)}
c = pd.DataFrame(cum).reindex(fs.index).fillna(0)
fs["g"] = np.select([c[2021] > .25, c[2022] > .25, c[2023] > .25, c[2024] > .25], [2021, 2022, 2023, 2024], np.nan)

panel = pd.read_stata(PROC / "dobbs_panel.dta")
fs = fs.reindex(panel.permno.unique()).fillna({"sh": 0, "sh_out": 0})
fs = fs[fs.sh_out <= 0.25]

FC = ["f_logta", "f_tobin_q", "f_roa", "f_cash_ta", "f_lev_ta", "f_capex_ta", "f_ppe_ta", "f_intan_ta"]
# firm attributes from the first panel year from 2018 on; firms without 2021 controls or SIC are dropped
attr = panel[panel.year >= 2018].sort_values("year").groupby("permno")[["sic3", "region", "state", "st"] + FC].first()
attr = attr.dropna(subset=["sic3"] + FC)
fs = fs[fs.index.isin(attr.index)]
attr = attr.drop(columns=FC)
RC = ["logta", "tobin_q", "roa", "cash_ta", "lev_ta", "capex_ta", "ppe_ta", "intan_ta"]
base = panel[["permno", "year"] + RC]
yrs = panel[["permno", "year"]].copy()
o = pd.read_stata(PROC / "dobbs_inventors_firm_year.dta")
OUTC = ["apps", "n_inv", "n_new", "n_fem", "n_male", "n_new_f", "n_new_m"]

rows = []
ctrl = set(fs[fs.g.isna()].index)
for g in sorted(fs.g.dropna().unique().astype(int)):
    x = yrs[yrs.permno.isin(set(fs[fs.g == g].index) | ctrl)].copy()
    x["coh"] = g
    x["et"] = x.year - g
    x = x[x.et.between(-3, 2) & x.year.between(2018, 2024)]
    fc = base[base.year == g - 1].drop(columns="year").rename(columns={v: "f_" + v for v in RC})
    rows.append(x.merge(fc, on="permno", how="left"))
st = pd.concat(rows).merge(o, on=["permno", "year"], how="left")
st[OUTC] = st[OUTC].fillna(0)
st["treated"] = (st.permno.map(fs.g) == st.coh).astype(int)
st["sh"] = st.permno.map(fs.sh)
st = st.join(attr, on="permno")
for v in ["permno", "year", "coh", "et", "treated"] + OUTC:
    st[v] = st[v].astype(int)
st.to_stata(PROC / "dobbs_stack.dta", write_index=False, version=117)
print("rows %d; treated firms %d by cohort %s" % (len(st), st[st.treated == 1].permno.nunique(),
      st[st.treated == 1].drop_duplicates("permno").coh.value_counts().sort_index().to_dict()))
