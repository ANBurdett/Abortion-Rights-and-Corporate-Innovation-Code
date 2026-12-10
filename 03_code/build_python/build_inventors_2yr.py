#!/usr/bin/env python3
"""Total inventors, incumbents and strict new arrivals by TRAP cohort, one 2-year rule (Manos 19 Nov 2026).

Spells: a run of consecutive inventor-years at the same permno (inventor_panel.dta, one firm per inventor-year).
Presence: an inventor is at firm A in year t from the first year of the spell until the year before their first
patent at another firm (never seen elsewhere: present through g+5).

    ten_tot   TOTAL inventors at A in t: present in t AND a patent at A in t-1 or t.
    ten_inc   INCUMBENTS of cohort g: a patent at A in g-2 or g-1 and not yet seen at another firm by g-1;
              counted in t (g-5..g+5) from the start of that spell until the year before leaving.
              At t = g-1, ten_inc == ten_tot exactly (checked below).
    pda1      STRICT new arrivals: first year of a spell at A in t whose previous spell, at another public firm,
              ended in t-1; a one-year A-B-A interruption does not count (Manos 18 Nov).
New arrivals (all) stay ten_new from build_tenure.py (first year of a spell).

Within firm (Table 8): the same three measures by firm x hub (trap_lab) x year, hub = state of the spell's first
year, added to within_firm.dta as inc (replaces the 16 Nov definition), tot and pda1.

Input:  processed/inventor_panel.dta, processed/trap_stack.dta, processed/within_firm.dta, TRAP law table
Output: processed/incumbents_cohort.dta (permno year _cohort ten_inc ten_tot), processed/pda_firm.dta
        (permno year pda1), processed/within_firm.dta (inc, tot, pda1 replaced/added)
Run after: build_within_firm.py (and b01).
Was: scratch t9/tot/build_totw.py, build_incw2.py, build_wf_w2.py; t9/ictl/build_pda.py (18-19 Nov 2026).
"""
import sys, pathlib
import numpy as np
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, TREAT

d = pd.read_stata(PROC / "inventor_panel.dta", columns=["inv_num", "year", "permno", "state"])
d = d.sort_values(["inv_num", "year"]).reset_index(drop=True)
d["spell"] = ((d.inv_num != d.inv_num.shift()) | (d.permno != d.permno.shift())).cumsum()
sp = d.groupby("spell").agg(inv=("inv_num", "first"), permno=("permno", "first"), start=("year", "min"),
                            end=("year", "max"), state=("state", "first")).reset_index()
nxt = sp.inv.shift(-1) == sp.inv
sp["leave"] = np.where(nxt, sp.start.shift(-1).fillna(9999), 9999).astype(int)
prv = sp.inv.shift() == sp.inv
sp["prev_end"] = np.where(prv, sp.end.shift(), np.nan)
sp["prev_len"] = np.where(prv, (sp.end - sp.start + 1).shift(), np.nan)
sp["prev2_permno"] = np.where(prv & (sp.inv.shift(2) == sp.inv), sp.permno.shift(2), np.nan)
aba = (sp.prev2_permno == sp.permno) & (sp.prev_len == 1)
sp["pda1"] = ((sp.prev_end == sp.start - 1) & ~aba).astype(int)
sp = sp.set_index("spell", drop=False)

t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev": "state", "Treatment Classification": "cls", "Earliest AH Year": "g"})
law = t[t.cls != "Always treated"].set_index("state").g.to_dict()

stack = pd.read_stata(PROC / "trap_stack.dta", columns=["permno", "_cohort"]).drop_duplicates()
wf = pd.read_stata(PROC / "within_firm.dta")
wfc = wf[["permno", "_cohort"]].drop_duplicates()


def cohort_counts(g, P, by_hub):
    s = sp[sp.permno.isin(P)]
    py = d[d.spell.isin(s.spell)][["spell", "year", "permno", "inv_num"]]
    # incumbents: spell holding the latest patent at A in g-2..g-1, not yet seen elsewhere by g-1
    w = py[py.year.between(g - 2, g - 1)]
    inc = s.loc[s.spell.isin(w.groupby(["inv_num", "permno"]).spell.max().values)]
    inc = inc[inc.leave > g - 1]
    keys = ["permno", "trap_lab"] if by_hub else ["permno"]
    if by_hub:
        s = s.assign(trap_lab=s.state.map(lambda z: law.get(z) == g).astype(int))
        inc = inc.assign(trap_lab=inc.state.map(lambda z: law.get(z) == g).astype(int))
    out = []
    for y in range(g - 5, g + 6):
        pres = s[(s.start <= y) & (s.leave > y)]
        live = set(py.loc[py.year.between(y - 1, y), "spell"])
        a = pres[pres.spell.isin(live)].groupby(keys).size().rename("tot")
        b = inc[(inc.start <= y) & (inc.leave > y)].groupby(keys).size().rename("inc")
        c = s[(s.start == y) & (s.pda1 == 1)].groupby(keys).size().rename("pda1")
        out.append(pd.concat([a, b, c], axis=1).fillna(0).reset_index().assign(year=y, _cohort=g))
    return pd.concat(out)


# firm level (Table 7)
fl = pd.concat([cohort_counts(g, set(P), False) for g, P in stack.groupby("_cohort").permno])
for c in fl.columns:
    fl[c] = fl[c].astype("int64")
x = fl[fl.year == fl._cohort - 1]
assert (x.tot == x.inc).all(), "total != incumbents at g-1"
fl.rename(columns={"inc": "ten_inc", "tot": "ten_tot"})[["permno", "year", "_cohort", "ten_inc", "ten_tot"]].to_stata(
    PROC / "incumbents_cohort.dta", write_index=False, version=117)
# strict arrivals are a firm-year count (not cohort-specific)
pf = sp[sp.pda1 == 1].groupby(["permno", "start"]).size().rename("pda1").reset_index().rename(columns={"start": "year"})
pf.astype("int64").to_stata(PROC / "pda_firm.dta", write_index=False, version=117)

# within firm (Table 8)
wl = pd.concat([cohort_counts(g, set(P), True) for g, P in wfc.groupby("_cohort").permno])
x = wl[wl.year == wl._cohort - 1]
assert (x.tot == x.inc).all(), "within-firm total != incumbents at g-1"
wf = wf.drop(columns=[c for c in ["inc", "tot", "pda1"] if c in wf.columns]).merge(
    wl, on=["permno", "_cohort", "year", "trap_lab"], how="left")
for c in ["inc", "tot", "pda1"]:
    wf[c] = wf[c].fillna(0).astype("int64")
wf.to_stata(PROC / "within_firm.dta", write_index=False, version=117)

g1 = fl[fl.year == fl._cohort - 1]
print(f"firm level at g-1: incumbents = total = {int(g1.inc.sum()):,}; strict arrivals firm-years {len(pf):,}, "
      f"total {int(pf.pda1.sum()):,}")
w1 = wf[wf.year == wf._cohort - 1]
print(f"within firm at g-1: incumbents = total = {int(w1.inc.sum()):,}; strict arrivals in T8 sample {int(wf.pda1.sum()):,}")
