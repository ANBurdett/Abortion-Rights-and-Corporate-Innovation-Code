"""8 Nov: clean-control eligibility, -5/+5 rule. Non-clean state at g = first law in [g-5,g+5].
AH-treated states at the main-coding dates; JPT-only states at JPT dates; always-treated 8 handled by always_trt.
Output: elig_cw.dta (permno _cohort nc_share), nc_state_cw.dta (hq_state _cohort hq_nc)."""
import pandas as pd
from paths import PROC, INTERIM, TREAT
t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev":"state","Treatment Classification":"cls","Earliest AH Year":"g"})
law = t[t.cls != "Always treated"].dropna(subset=["g"]).set_index("state").g.astype(int).to_dict()
first = {**law, "AL":1997,"OK":1998,"AR":1999,"KS":2011,"SD":2006,"NC":1976,"ID":1973}
IN_BETWEEN = {"AL","AR","ID","KS","NC","OK","SD"}
NONSTATE = {"PR","VI","MH","GU","AS","MP"}
fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs[~fs.state.isin(NONSTATE)].copy(); fs["year"] = fs.year.astype(int)
fs = fs.groupby(["permno","state","year"], as_index=False).n_inv.sum()
el, st = [], []
for g in sorted(set(law.values())):
    nc = {s for s,y in first.items() if g-5 <= y <= g+5} | IN_BETWEEN   # OPTION 2 (16 Nov): the 7 never controls
    sh = fs[fs.year.between(g-3,g-1)].groupby(["permno","state"], as_index=False).n_inv.sum()
    sh["share"] = sh.n_inv / sh.groupby("permno").n_inv.transform("sum")
    e = sh[sh.state.isin(nc)].groupby("permno").share.sum().rename("nc_share").reset_index()
    e = pd.DataFrame({"permno":sh.permno.unique()}).merge(e,how="left").fillna({"nc_share":0})
    e["_cohort"] = g; el.append(e)
    st.append(pd.DataFrame({"hq_state":sorted(nc),"_cohort":g,"hq_nc":1}))
e = pd.concat(el,ignore_index=True); e["permno"]=e.permno.astype("int32"); e["_cohort"]=e._cohort.astype("int16")
e.to_stata(PROC/"elig_cw.dta",write_index=False,version=117)
s = pd.concat(st,ignore_index=True); s["_cohort"]=s._cohort.astype("int16"); s["hq_nc"]=s.hq_nc.astype("int8")
s.to_stata(PROC/"nc_state_cw.dta",write_index=False,version=117)
print("cohorts",sorted(set(law.values())))
