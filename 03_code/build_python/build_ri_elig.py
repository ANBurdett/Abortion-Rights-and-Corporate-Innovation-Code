"""8 Nov: clean-control eligibility for each RI draw, -5/+5 rule, using the draw's placebo dates.
Usage: build_ri_elig.py [timing|all42] (default timing). In all42 a state drawn "never" gets no placebo law
(JPT dates kept, as in timing, so rep 0 reproduces the real clean controls) (14 Nov).
Output in trap_ri/elig/ (timing) or trap_ri/elig_all42/ (all42): bad_<rep>.dta (permno _cohort bad_inv), nc_<rep>.dta (hq_state _cohort hq_nc), hasinv.dta (permno _cohort has_inv)."""
import pandas as pd, numpy as np, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM
MODE = sys.argv[1] if len(sys.argv) > 1 else "timing"
E_ = PROC/"trap_ri"/("elig" if MODE == "timing" else f"elig_{MODE}"); E_.mkdir(parents=True, exist_ok=True)
dates = pd.read_csv(PROC/"trap_ri"/f"placebo_{MODE}_dates.csv")
jpt = {"AL":1997,"OK":1998,"AR":1999,"KS":2011,"SD":2006,"NC":1976,"ID":1973}
cohorts = sorted(int(x) for x in dates.g.dropna().unique())
fs = pd.read_parquet(INTERIM/"pv_firm_state_year.parquet")
fs = fs[~fs.state.isin({"PR","VI","MH","GU","AS","MP"})].copy(); fs["year"]=fs.year.astype(int)
fs = fs.groupby(["permno","state","year"],as_index=False).n_inv.sum()
allst = sorted(set(fs.state)|set(dates.state)|set(jpt)); idx={s:i for i,s in enumerate(allst)}
tab={}; has=[]
for g in cohorts:
    w=fs[fs.year.between(g-3,g-1)].groupby(["permno","state"],as_index=False).n_inv.sum()
    w["share"]=w.n_inv/w.groupby("permno").n_inv.transform("sum")
    p,pi=np.unique(w.permno.values,return_inverse=True)
    tab[g]=(p,pi,w.state.map(idx).values,w.share.values)
    has.append(pd.DataFrame({"permno":p.astype("int32"),"_cohort":np.int16(g),"has_inv":np.int8(1)}))
pd.concat(has).to_stata(E_/"hasinv.dta",write_index=False,version=117)
for r,d in dates.groupby("rep"):
    first=dict(jpt); first.update({s:int(g) for s,g in zip(d.state,d.g) if pd.notna(g)})
    bad=[]; nc=[]
    for g in cohorts:
        m=np.zeros(len(allst),bool); ncs=sorted({s for s,y in first.items() if g-5<=y<=g+5}|{"AL","AR","ID","KS","NC","OK","SD"})   # OPTION 2
        m[[idx[s] for s in ncs]]=True
        p,pi,si,sh=tab[g]; v=np.bincount(pi,weights=sh*m[si],minlength=len(p))
        q=p[v>0.25]; bad.append(pd.DataFrame({"permno":q.astype("int32"),"_cohort":np.int16(g),"bad_inv":np.int8(1)}))
        nc.append(pd.DataFrame({"hq_state":ncs,"_cohort":np.int16(g),"hq_nc":np.int8(1)}))
    pd.concat(bad).to_stata(E_/f"bad_{r}.dta",write_index=False,version=117)
    pd.concat(nc).to_stata(E_/f"nc_{r}.dta",write_index=False,version=117)
print("elig done",dates.rep.nunique())
