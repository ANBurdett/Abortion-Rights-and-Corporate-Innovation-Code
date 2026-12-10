#!/usr/bin/env python3
"""New arrivals and existing inventors by firm x lab location x year, for Table 8 / Figure 5.

Question: within the same firm and year, do the firm's labs in the adopting state take in
fewer new inventors than its labs elsewhere after a TRAP law? And does this hold for star
inventors, other experienced inventors and first-time inventors alike?

Inventors are tenure-filled as in build_tenure.py: an inventor counts at the firm in every
year of a spell (first to last patent in a run at the same permno). A spell is located in the
state of its first year, so a new arrival is counted where they joined. Spells are built from
interim/inventor_firm_year.parquet, which carries the PatentsView inventor_id, so that each new
arrival can be linked to their full patenting history at any assignee (interim/pv_inventor_year).

Type of new arrival, from patents filed (at any assignee, US address) in the ten years before
joining:
    star       national top 5% of ten-year patent counts in that year, among inventors with at
               least one patent in the window (Moretti and Wilson 2017)
    expns      at least one earlier patent, not a star
    first      no earlier patent
star + expns + first = new.

For every firm x cohort in the TRAP stack whose inventors over [g-3, g-1] live both in the
states adopting at g and elsewhere (0 < focal_near < 1):
    trap_lab = 1   labs in the states adopting at g
    trap_lab = 0   labs in every other state
over years g-5..g+5. Missing location-years are zeros.

Input:  interim/inventor_firm_year.parquet, interim/pv_inventor_year.parquet,
        processed/trap_stack.dta, TRAP law table
Incumbents (inc): existing inventors whose spell at the firm started before the cohort year g, so that
inventors hired after the law are not counted among them in later years (as build_incumbents.py).

Output: processed/within_firm.dta
        (permno _cohort year et trap_lab new exist inc new_star new_expns new_first ever_treated st)
Run after: build/b01_trap_stack.do
Was: scratch wf/build_wf2.py (30 Oct 2026); the 28 Oct version (inventor_panel.dta, no
     inventor_id) is in 03_code/archive/oct2026_within_v1.
Manos 2026-10-28: Table 9 and Figure 6, the within-firm test.
Manos 2026-10-30: rebuilt on inventor_id; star / experienced / first-time new arrivals.
Manos 2026-11-06: incumbents (inc) added for Table 8 and Figure 4.
Manos 2026-11-15: one firm per inventor-year before building spells (spell fix).
Manos 2026-11-16: inc = inventors at the firm in g-1, counted until first patent at another firm (YD 2026), as T7.
"""
import sys, pathlib
import numpy as np
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM, TREAT

STATES = set("AL AK AZ AR CA CO CT DE DC FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO MT NE "
             "NV NH NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY".split())

# spells at the firm
f = pd.read_parquet(INTERIM / "inventor_firm_year.parquet", columns=["inventor_id", "app_year", "permno", "state", "n_patents"])
f = f[f.state.isin(STATES)].rename(columns={"app_year": "year"})
# one firm per inventor-year: the firm with most patents that year, located in that firm's main
# state that year (ties: lowest permno, then state alphabetically). Without this, an inventor with
# two firms in one year (A, B, then A again) restarts a spell at A and counts as a new arrival twice.
f = f.groupby(["inventor_id", "year", "permno", "state"], as_index=False).n_patents.sum()
f["firm_pat"] = f.groupby(["inventor_id", "year", "permno"]).n_patents.transform("sum")
f = f.sort_values(["inventor_id", "year", "firm_pat", "permno", "n_patents", "state"],
                  ascending=[True, True, False, True, False, True])
f = f.drop_duplicates(["inventor_id", "year"])[["inventor_id", "year", "permno", "state"]]
f = f.sort_values(["inventor_id", "year"]).reset_index(drop=True)
f["spell"] = ((f.inventor_id != f.inventor_id.shift()) | (f.permno != f.permno.shift())).cumsum()
sp = f.groupby("spell").agg(inventor_id=("inventor_id", "first"), permno=("permno", "first"),
                            start=("year", "min"), end=("year", "max"), state=("state", "first")).reset_index()

# incumbents (16 Nov, Yalcinkaya and Ding 2026): inventors at the firm in g-1, counted from joining until the
# year before they first patent at another firm (not until their last patent at this firm)
sp["leave"] = np.where(sp.inventor_id.shift(-1) == sp.inventor_id, sp.start.shift(-1).fillna(9999), 9999).astype(int)

# patents in the ten years before joining, at any assignee
pv = pd.read_parquet(INTERIM / "pv_inventor_year.parquet", columns=["inventor_id", "app_year", "n_patents"])
pv = pv.groupby(["inventor_id", "app_year"]).n_patents.sum().reset_index()
m = sp[["inventor_id", "start"]].drop_duplicates().merge(pv, on="inventor_id")
m = m[(m.app_year < m.start) & (m.app_year >= m.start - 10)]
p10 = m.groupby(["inventor_id", "start"]).n_patents.sum().rename("p10").reset_index()
sp = sp.merge(p10, on=["inventor_id", "start"], how="left").fillna({"p10": 0})

# national top-5% cutoff of ten-year patent counts, by year
wide = pv.pivot_table(index="inventor_id", columns="app_year", values="n_patents", aggfunc="sum", fill_value=0)
cut = {}
for t in sorted(sp.start.unique()):
    w10 = [y for y in wide.columns if t - 10 <= y < t]
    s = wide[w10].sum(axis=1)
    cut[t] = s[s > 0].quantile(0.95)
sp["star"] = (sp.p10 > 0) & (sp.p10 >= sp.start.map(cut))
sp["expd"] = sp.p10 > 0

# one row per inventor-year of a spell
L = (sp.end - sp.start + 1).values
ex = pd.DataFrame({"permno": np.repeat(sp.permno.values, L).astype(int), "start": np.repeat(sp.start.values, L),
                   "state": np.repeat(sp.state.values, L), "star": np.repeat(sp.star.values, L),
                   "expd": np.repeat(sp.expd.values, L)})
ex["year"] = ex.start + np.concatenate([np.arange(n) for n in L])
ex["new"] = (ex.year == ex.start).astype(int)
ex["exist"] = (ex.year > ex.start).astype(int)
ex["new_star"] = (ex.new.astype(bool) & ex.star).astype(int)
ex["new_expns"] = (ex.new.astype(bool) & ex.expd & ~ex.star).astype(int)
ex["new_first"] = (ex.new.astype(bool) & ~ex.expd).astype(int)
cols = ["new", "exist", "new_star", "new_expns", "new_first"]

t = pd.read_excel(TREAT / "TRAP_states_dataset_final.xlsx").head(51)
t = t.rename(columns={"State Abbrev": "state", "Treatment Classification": "cls", "Earliest AH Year": "g"})
law = t[t.cls != "Always treated"].set_index("state").g.to_dict()

s = pd.read_stata(PROC / "trap_stack.dta",
                  columns=["permno", "_cohort", "year", "et", "focal_near", "ever_treated", "st"])
fc = s.drop_duplicates(["permno", "_cohort"])
fc = fc[(fc.focal_near > 0) & (fc.focal_near < 1)]

out = []
for g, fg in fc.groupby("_cohort"):
    e = ex[ex.permno.isin(fg.permno) & ex.year.between(g - 5, g + 5)].copy()
    e["trap_lab"] = e.state.map(lambda x: law.get(x) == g).astype(int)
    a = e.groupby(["permno", "year", "trap_lab"], as_index=False)[cols].sum()
    ig = sp[sp.permno.isin(fg.permno) & (sp.start <= g - 1) & (sp.end >= g - 1)]
    ig = pd.concat([ig[(ig.start <= y) & (ig.leave > y)].assign(year=y) for y in range(g - 5, g + 6)])
    ig["trap_lab"] = ig.state.map(lambda x: law.get(x) == g).astype(int)
    ig = ig.groupby(["permno", "year", "trap_lab"]).size().rename("inc").reset_index()
    a = a.merge(ig, on=["permno", "year", "trap_lab"], how="outer")
    full = pd.MultiIndex.from_product([fg.permno.unique(), range(g - 5, g + 6), [0, 1]],
                                      names=["permno", "year", "trap_lab"]).to_frame(index=False)
    a = full.merge(a, how="left").fillna(0)
    a["_cohort"] = g
    out.append(a)
out = pd.concat(out).merge(s[["permno", "_cohort", "year", "et", "ever_treated", "st"]],
                           on=["permno", "_cohort", "year"], how="inner")
for c in ["permno", "year", "trap_lab", "_cohort", "et", "ever_treated"] + cols + ["inc"]:
    out[c] = out[c].astype(int)
out.to_stata(PROC / "within_firm.dta", write_index=False, version=117)
tr = out[out.ever_treated == 1]
print("firm-cohorts: {:,} ({:,} treated firms); rows {:,}".format(
    out.groupby(["permno", "_cohort"]).ngroups, tr.permno.nunique(), len(out)))
print((tr[cols[2:]].sum() / tr.new.sum()).round(3).to_dict())
