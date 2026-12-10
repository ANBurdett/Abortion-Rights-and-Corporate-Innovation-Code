#!/usr/bin/env python3
"""State x year economic controls, 1990-2024. All free, all public.

Sources, downloaded 12 Sep 2026 into raw/state_controls/:
  la_state.txt  BLS LAUS statewide series (la.data.1.CurrentS), monthly, averaged
                to annual. Needs a real User-Agent or download.bls.gov 403s.
  sainc/SAINC1  BEA personal income, population, per-capita income, 1929-2025
  sagdp/SAGDP1  BEA real and current-dollar GDP, 1997-2025 (NAICS era only)
  bds_st.csv    Census BDS firm entry/exit and job flows, 1978-2023

Census's BDS *API* now requires a key; the flat files under
www2.census.gov/programs-surveys/bds/tables/time-series/<year>/ do not.
BEA's per-table zips (SAINC1.zip) 404 -- the aggregate SAINC.zip/SAGDP.zip work.

These matter for rungs 1-2 and any state-level DiD. The county-distance
centrepiece absorbs them in state x year FE and does not need them.

Output: processed/state_controls.dta  (state, year, + controls and their logs)
"""
import sys, pathlib
import numpy as np, pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import STATECTL, PROC

SRC = STATECTL
Y0, Y1 = 1990, 2024

FIPS = {
 "01":"AL","02":"AK","04":"AZ","05":"AR","06":"CA","08":"CO","09":"CT","10":"DE",
 "11":"DC","12":"FL","13":"GA","15":"HI","16":"ID","17":"IL","18":"IN","19":"IA",
 "20":"KS","21":"KY","22":"LA","23":"ME","24":"MD","25":"MA","26":"MI","27":"MN",
 "28":"MS","29":"MO","30":"MT","31":"NE","32":"NV","33":"NH","34":"NJ","35":"NM",
 "36":"NY","37":"NC","38":"ND","39":"OH","40":"OK","41":"OR","42":"PA","44":"RI",
 "45":"SC","46":"SD","47":"TN","48":"TX","49":"UT","50":"VT","51":"VA","53":"WA",
 "54":"WV","55":"WI","56":"WY"}

def log(m): print(m, flush=True)

# ---- 1. BLS LAUS: unemployment rate -------------------------------------
la = pd.read_csv(SRC / "la_state.txt", sep="\t", dtype=str)
la.columns = [c.strip() for c in la.columns]
la["series_id"] = la.series_id.str.strip()
la = la[la.series_id.str.startswith("LASST") & la.series_id.str.endswith("03")]
la["fips"] = la.series_id.str[5:7]
la["state"] = la.fips.map(FIPS)
la["year"] = la.year.astype(int)
la["value"] = pd.to_numeric(la.value, errors="coerce")
unemp = (la.dropna(subset=["state", "value"])
           .groupby(["state", "year"], as_index=False)
           .agg(unemp_rate=("value", "mean"), n_months=("period", "nunique")))
log("BLS: %d state-years, %d states, %d-%d"
    % (len(unemp), unemp.state.nunique(), unemp.year.min(), unemp.year.max()))
part = (unemp.n_months < 12).sum()
log("  state-years with <12 months (current year in progress): %d" % part)
unemp = unemp.drop(columns="n_months")

# ---- 2. BEA: income, population, GDP ------------------------------------
def bea(path, linecodes):
    d = pd.read_csv(path, dtype=str, skipfooter=0, engine="python", on_bad_lines="skip")
    d["GeoFIPS"] = d.GeoFIPS.str.replace('"', '').str.strip()
    d = d[d.GeoFIPS.str.len() == 5]
    d["state"] = d.GeoFIPS.str[:2].map(FIPS)
    d = d[d.state.notna()]
    ycols = [c for c in d.columns if c.strip().isdigit()]
    out = []
    for lc, name in linecodes.items():
        s = d[d.LineCode.astype(str).str.strip() == str(lc)]
        m = s.melt(id_vars=["state"], value_vars=ycols, var_name="year", value_name=name)
        m["year"] = m.year.astype(int)
        m[name] = pd.to_numeric(m[name].astype(str).str.replace(r"[^0-9.\-]", "", regex=True),
                                errors="coerce")
        out.append(m.set_index(["state", "year"])[name])
    return pd.concat(out, axis=1).reset_index()

inc = bea(SRC / "sainc" / "SAINC1__ALL_AREAS_1929_2025.csv",
          {1: "pers_income", 2: "pop", 3: "pc_income"})
log("BEA SAINC1: %d state-years, %d-%d" % (len(inc), inc.year.min(), inc.year.max()))
gdp = bea(SRC / "sagdp" / "SAGDP1__ALL_AREAS_1997_2025.csv",
          {1: "real_gdp", 3: "nom_gdp"})
log("BEA SAGDP1: %d state-years, %d-%d  (NAICS era: no pre-1997 GDP)"
    % (len(gdp), gdp.year.min(), gdp.year.max()))

# ---- 3. Census BDS: firm dynamics ---------------------------------------
b = pd.read_csv(SRC / "bds_st.csv", dtype={"st": str})
b["state"] = b.st.str.zfill(2).map(FIPS)
b = b[b.state.notna()].rename(columns={"firms": "n_firms", "estabs": "n_estabs"})
keep = ["state", "year", "n_firms", "n_estabs", "emp", "estabs_entry_rate",
        "estabs_exit_rate", "job_creation_rate", "net_job_creation_rate",
        "firmdeath_firms"]
b = b[[c for c in keep if c in b.columns]]
for c in b.columns:
    if c not in ("state", "year"):
        b[c] = pd.to_numeric(b[c], errors="coerce")
log("BDS: %d state-years, %d-%d" % (len(b), b.year.min(), b.year.max()))

# ---- 4. merge -----------------------------------------------------------
grid = pd.MultiIndex.from_product([sorted(FIPS.values()), range(Y0, Y1 + 1)],
                                  names=["state", "year"]).to_frame(index=False)
d = grid.merge(unemp, "left", ["state","year"]).merge(inc, "left", ["state","year"]) \
        .merge(gdp, "left", ["state","year"]).merge(b, "left", ["state","year"])

for c in ["pop", "pers_income", "pc_income", "real_gdp", "n_firms", "n_estabs", "emp"]:
    if c in d: d["ln_" + c] = np.log(d[c].where(d[c] > 0))
d["gdp_pc"] = d.real_gdp * 1e6 / d["pop"]

log("\nstate_controls: %d rows (%d states x %d years)"
    % (len(d), d.state.nunique(), Y1 - Y0 + 1))
log("coverage by variable:")
for c in sorted(set(d.columns) - {"state", "year"}):
    miss = d[c].isna()
    yrs = sorted(d.loc[miss, "year"].unique())
    span = "" if not yrs else "  missing %d-%d" % (min(yrs), max(yrs))
    log("  %-22s %5.1f%%%s" % (c, 100 * (1 - miss.mean()), span))

d.to_stata(PROC / "state_controls.dta", write_index=False, version=117)
log("\nwrote processed/state_controls.dta")
