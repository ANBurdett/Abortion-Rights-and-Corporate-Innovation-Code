#!/usr/bin/env python3
"""Other conservative state laws, state x year, and each firm's exposure to them (Table B8).

Politics confound, test 1: is the TRAP effect the abortion law, or the conservative policy
bundle passed by the same states at the same time? Five laws, assigned by inventor location
exactly as TRAP:
    rtw      right-to-work                    CSPP grtw (Sorens, Muedini & Ruger)
    rfra     state Religious Freedom Restoration Act   CSPP regulation_rfra (Caughey & Warshaw), + drfra
    syg      stand-your-ground                CSPP standground (Mallinson)
    carry    permitless concealed carry       CSPP bccpir == 2 (Sorens, Muedini & Ruger)
    voterid  voter photo ID requirement       CSPP anyphotoid2 (Biggers & Hanmer)
A law's first year = first year the source codes it 1. A state already coded 1 in the
source's first year has a law that predates the source -> pre-sample (1900).
Corrections and extensions are listed under FIX; the ones marked UNVERIFIED are hand-coded
after the source ends and must be checked before the table enters the paper.

Exposure, as focal_near in focal_exposure.dta: w_is = share of firm i's inventors living in
state s over [g-3, g-1]; x_L(i,g,t) = sum_s w_is * 1[law L in force in s in year t].
Firm x Cohort FE absorb a law already in force before the window, so each coefficient comes
from adoptions inside the cohort's window.

Input:  raw/07_state_laws/cspp/correlates2-6.csv (Correlates of State Policy Project 2.6,
        downloaded 7 Nov 2026 from ippsr.msu.edu), processed/interim/pv_firm_state_year.parquet,
        processed/trap_stack.dta
Output: processed/other_laws_state_year.dta (state year rtw rfra syg carry voterid)
        processed/other_laws_exposure.dta   (permno year _cohort x_*)
Manos 2026-11-07: horse race of TRAP against the other conservative laws (todos.md test 1).
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import RAW, PROC, INTERIM, TREAT

SRC = {"rtw": "grtw", "rfra": "regulation_rfra", "syg": "standground",
       "carry": "bccpir", "voterid": "anyphotoid2"}
c = pd.read_csv(RAW / "07_state_laws" / "cspp" / "correlates2-6.csv", encoding="latin1",
                usecols=["st", "year", *SRC.values(), "drfra"], low_memory=False)
c = c[c.st.str.len() == 2]
c["bccpir"] = (c.bccpir == 2).where(c.bccpir.notna())   # 2 = no permit needed to carry concealed

first = {}
for law, v in SRC.items():
    s = c[["st", "year", v]].dropna()
    on = s[s[v] >= 0.5].groupby("st").year.min()
    on[on == s.year.min()] = 1900
    first[law] = on.astype(int).to_dict()

# FIX
first["rtw"].update({"TX": 1900, "KY": 2017})   # TX law 1947 (source codes 1993); KY passed Jan 2017
first["rtw"].pop("MO", None)                     # MO 2017 suspended by referendum, repealed 2018: never in force
first["rfra"].update({"AR": 2015, "IN": 2015, "MS": 2014})   # after regulation_rfra ends (2014), from drfra
first["syg"]["AK"] = 2013                        # public SYG 2013 (Caughey & Warshaw); 2006 was castle doctrine
first["syg"].update({"MO": 2016, "IA": 2017, "ID": 2018, "WY": 2018})   # UNVERIFIED, after the source ends
first["carry"].update({"NH": 2017, "ND": 2017})  # source ends 2016; NH SB 12 (22 Feb 2017), ND HB 1169 (1 Aug 2017)

# 30 Nov 2026 audit: first year IN FORCE (TRAP rule: first year in force, never switched off,
# never enforced = untreated). Sources in ~/abortion_build/voterid30nov/law_dates_check_30nov.md
first["rtw"]["MI"] = 2013     # PA 348/349 of 2012 took effect 28 Mar 2013
first["carry"].update({"WY": 2011,   # SF 47, effective 1 Jul 2011
                       "MO": 2017,   # SB 656, permitless carry effective 1 Jan 2017
                       "ID": 2016})  # SB 1389, statewide effective 1 Jul 2016 (2015 law: outside cities only)
first["voterid"].update({
    "AL": 2014,   # 2011 law took effect 2014 (Brennan Center)
    "AR": 2014,   # Act 595 of 2013 effective 1 Jan 2014 (struck Oct 2014; never switched off)
    "KS": 2012,   # effective 1 Jan 2012
    "TN": 2012,   # effective 1 Jan 2012
    "RI": 2014,   # photo ID phase effective 1 Jan 2014 (non-photo 2012)
    "SC": 2013,   # precleared by DC court 10 Oct 2012, enforced from 1 Jan 2013
    "TX": 2013,   # SB 14 enforced after Shelby County (25 Jun 2013)
    "WI": 2012,   # used in the Feb 2012 primary, then enjoined to 2016
    "NH": 2013,   # photo ID phase from 15 Sep 2013
    "NC": 2016,   # effective 1 Jan 2016 (struck Jul 2016)
    "VA": 2014,   # effective 1 Jul 2014
    "MS": 2014,   # missing in source; first enforced 3 Jun 2014 primary
    "GA": 2007,   # 2005 law enjoined 2005-06, upheld and enforced Sep 2007
    "MI": 2007,   # 2005 PA 71; enforced after MI Supreme Court upheld it, 18 Jul 2007
    "MO": 2017})  # 2006 law struck before use; HB 1631 effective 1 Jun 2017
first["voterid"].pop("PA", None)   # 2012 law never enforced (struck 17 Jan 2014)

STATES = sorted(c.st.unique())
panel = pd.DataFrame([(s, y, *[int(first[l].get(s, 9999) <= y) for l in SRC])
                      for s in STATES for y in range(1985, 2020)], columns=["state", "year", *SRC])
panel.to_stata(PROC / "other_laws_state_year.dta", write_index=False, version=117)

# which other laws fall inside each TRAP cohort's window, in the adopting states
t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev": "state", "Treatment Classification": "cls", "Earliest AH Year": "g"})
t = t[t.cls != "Always treated"].dropna(subset=["g"])
print("Other laws adopted in the TRAP-adopting states inside [g-5, g+5]:")
for g, grp in t.groupby("g"):
    g = int(g)
    hits = [f"{s}:{l}{first[l][s]}" for s in grp.state for l in SRC
            if s in first[l] and g - 5 <= first[l][s] <= g + 5]
    print(f"  {g}  {sorted(grp.state)}  ->  {', '.join(hits) or 'none'}")

# exposure, one row per stack firm-year
fs = pd.read_parquet(INTERIM / "pv_firm_state_year.parquet")
fs = fs.groupby(["permno", "state", "year"], as_index=False).n_inv.sum()
stk = pd.read_stata(PROC / "trap_stack.dta", columns=["permno", "year", "_cohort"])
out = []
for g in sorted(stk._cohort.unique()):
    sh = fs[fs.year.between(g - 3, g - 1)].groupby(["permno", "state"], as_index=False).n_inv.sum()
    sh["w"] = sh.n_inv / sh.groupby("permno").n_inv.transform("sum")
    m = (sh.merge(pd.DataFrame({"year": range(g - 5, g + 6)}), how="cross")
           .merge(panel, on=["state", "year"], how="left").fillna(0))
    for l in SRC:
        m["x_" + l] = m.w * m[l]
    e = m.groupby(["permno", "year"], as_index=False)[["x_" + l for l in SRC]].sum()
    e["_cohort"] = g
    out.append(e)
e = stk.merge(pd.concat(out), on=["permno", "year", "_cohort"], how="left").fillna(0)
for col in ["permno", "year", "_cohort"]:
    e[col] = e[col].astype("int32")
e.to_stata(PROC / "other_laws_exposure.dta", write_index=False, version=117)

print("Share of firm-cohorts whose exposure changes inside the window (all / by more than 25%):")
for l in SRC:
    ch = e.groupby(["permno", "_cohort"])["x_" + l].agg(lambda z: z.max() - z.min())
    print(f"  {l:8s} {(ch > 0).mean():6.1%}  {(ch > 0.25).mean():6.1%}")
