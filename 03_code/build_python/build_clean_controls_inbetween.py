#!/usr/bin/env python3
"""Clean controls with five of the in-between states put back (appendix Table B5, Manos 20 Nov 2026).

Same -5/+5 rule as build_clean_controls.py, but the 7 in-between states (TRAP law in Jones and
Pineda-Torres, not in Austin-Harper) are no longer excluded from the control pool in every cohort.
They are non-clean only when their Jones and Pineda-Torres law falls in [g-5, g+5]:
    ib5  AL AR KS OK SD back in their clean cohorts; NC and ID (laws of 1976 and 1973, in force
         over the whole sample, like the always-treated states) never controls   -> Table B5
Manos 2026-11-20: 5 states only (all 7 tested in scratch appx_20nov: cites t-4 lead 1.99; NC ID have
no untreated year in the sample, like the always-treated states).
Output: elig_cw_ib5.dta, nc_state_cw_ib5.dta
"""
import pandas as pd
from paths import PROC, INTERIM, TREAT
t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev":"state","Treatment Classification":"cls","Earliest AH Year":"g"})
law = t[t.cls != "Always treated"].dropna(subset=["g"]).set_index("state").g.astype(int).to_dict()
first = {**law, "AL":1997,"OK":1998,"AR":1999,"KS":2011,"SD":2006,"NC":1976,"ID":1973}
NONSTATE = {"PR","VI","MH","GU","AS","MP"}
fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs[~fs.state.isin(NONSTATE)].copy(); fs["year"] = fs.year.astype(int)
fs = fs.groupby(["permno","state","year"], as_index=False).n_inv.sum()
for v, never in [("ib5", {"NC","ID"})]:
    el, st = [], []
    for g in sorted(set(law.values())):
        nc = {s for s,y in first.items() if g-5 <= y <= g+5} | never
        sh = fs[fs.year.between(g-3,g-1)].groupby(["permno","state"], as_index=False).n_inv.sum()
        sh["share"] = sh.n_inv / sh.groupby("permno").n_inv.transform("sum")
        e = sh[sh.state.isin(nc)].groupby("permno").share.sum().rename("nc_share").reset_index()
        e = pd.DataFrame({"permno":sh.permno.unique()}).merge(e,how="left").fillna({"nc_share":0})
        e["_cohort"] = g; el.append(e)
        st.append(pd.DataFrame({"hq_state":sorted(nc),"_cohort":g,"hq_nc":1}))
    e = pd.concat(el,ignore_index=True); e["permno"]=e.permno.astype("int32"); e["_cohort"]=e._cohort.astype("int16")
    e.to_stata(PROC/f"elig_cw_{v}.dta",write_index=False,version=117)
    s = pd.concat(st,ignore_index=True); s["_cohort"]=s._cohort.astype("int16"); s["hq_nc"]=s.hq_nc.astype("int8")
    s.to_stata(PROC/f"nc_state_cw_{v}.dta",write_index=False,version=117)
    print(v, "done")
