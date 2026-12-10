"""Inputs for the per-law matched stacks of the joint other-laws table (B8, Section 4.3).
For each of the five other laws (CSPP 2.6, other_laws_state_year.dta), built exactly as the TRAP inputs:
  law_focal.dta   permno law cohort focal_near   share of inventors over [g-3,g-1] in states adopting L at g
  law_always.dta  permno law share_always        share of 1985-2018 inventor-years in states with L before the sample
  law_elig.dta    permno law _cohort nc_share    clean-control rule, as build_clean_controls.py (-5/+5) but for L:
                                                 summed share over [g-3,g-1] in states adopting L in [g-5,g+5]
  law_ncstate.dta hq_state law _cohort hq_nc     same rule for firms with no inventors (HQ state)
Output folder: processed/law_stacks/. Was: scratch audit_12nov/b8/h1_law_inputs.py (12 Nov 2026).
Manos 2026-11-12: B8 = matched joint stack, each law with its own clean controls.
TRAP itself is NOT rebuilt here: its inputs are the kept rerun files (focal_exposure, elig_cw, nc_state_cw, masterfile).
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM
D = str(PROC) + "/"
O = str(PROC / "law_stacks") + "/"
pathlib.Path(O).mkdir(exist_ok=True)
NONSTATE = {"PR","VI","MH","GU","AS","MP"}
fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs[~fs.state.isin(NONSTATE)].copy(); fs["year"] = fs.year.astype(int)
fs = fs.groupby(["permno","state","year"], as_index=False).n_inv.sum()
pvd = pd.read_stata(D + "pv_firm_state_year.dta", columns=["permno","state","year","n_inv"])
pvd = pvd[~pvd.state.isin(NONSTATE)]   # 13 Nov audit: territories out of the always-treated share too (as focal/clean)
laws = pd.read_stata(D + "other_laws_state_year.dta")
rows, alw, el, st = [], [], [], []
for L in ["rtw","rfra","syg","carry","voterid"]:
    f = laws[laws[L] == 1].groupby("state").year.min()
    pre = set(f[f == 1985].index)
    adopt = {s: int(y) for s, y in f[f > 1985].items()}
    print(L, "pre-sample:", sorted(pre), " adoptions:", dict(sorted(adopt.items(), key=lambda t: t[1])))
    for g in sorted(set(adopt.values())):
        sh = fs[fs.year.between(g - 3, g - 1)].groupby(["permno","state"], as_index=False).n_inv.sum()
        sh["share"] = sh.n_inv / sh.groupby("permno").n_inv.transform("sum")
        allp = pd.DataFrame({"permno": sh.permno.unique()})
        foc = sh[sh.state.map(adopt) == g].groupby("permno").share.sum().rename("focal_near").reset_index()
        d = allp.merge(foc, how="left").fillna({"focal_near": 0}); d["cohort"], d["law"] = g, L; rows.append(d)
        nc = {s for s, y in adopt.items() if g - 5 <= y <= g + 5}
        e = sh[sh.state.isin(nc)].groupby("permno").share.sum().rename("nc_share").reset_index()
        e = allp.merge(e, how="left").fillna({"nc_share": 0}); e["_cohort"], e["law"] = g, L; el.append(e)
        st.append(pd.DataFrame({"hq_state": sorted(nc), "_cohort": g, "hq_nc": 1, "law": L}))
    a = pvd[pvd.year.between(1985, 2018)].assign(at=lambda z: z.state.isin(pre))
    a = a.assign(n_at=a.n_inv * a["at"]).groupby("permno")[["n_at","n_inv"]].sum()
    alw.append(pd.DataFrame({"permno": a.index, "law": L, "share_always": (a.n_at / a.n_inv).values}))
d = pd.concat(rows, ignore_index=True).astype({"permno": "int32", "cohort": "int16"})
d.to_stata(O + "law_focal.dta", write_index=False, version=117)
pd.concat(alw).to_stata(O + "law_always.dta", write_index=False, version=117)
e = pd.concat(el, ignore_index=True).astype({"permno": "int32", "_cohort": "int16"})
e.to_stata(O + "law_elig.dta", write_index=False, version=117)
s = pd.concat(st, ignore_index=True).astype({"_cohort": "int16", "hq_nc": "int8"})
s.to_stata(O + "law_ncstate.dta", write_index=False, version=117)
