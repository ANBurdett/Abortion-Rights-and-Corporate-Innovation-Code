"""State-level COVID-19 exposure for the Dobbs analysis (2020-21).
    c_c  COVID-19 cases per 100,000 residents, cumulative to 31 Dec 2021 (New York Times, us-states.csv)
    c_d  COVID-19 deaths per 100,000 residents, cumulative to 31 Dec 2021 (same source)
    c_s  mean Oxford COVID-19 Government Response Tracker stringency index, 2020-2021 (state-wide)
Population: state_controls.dta, 2021.
Input:  raw/05_covid/nyt_us_states.csv, raw/05_covid/oxcgrt_us_states.csv (downloaded 6 Nov 2026 from the
        nytimes/covid-19-data and OxCGRT/USA-covid-policy GitHub repositories), processed/state_controls.dta
Output: processed/covid_state.dta (state c_c c_d c_s)
Was:    03_code/scratch_specsearch/make_covid_state.py (6 Nov 2026).
Manos 2026-11-06: COVID cases enter the Dobbs specification.
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import ROOT, PROC
B = str(ROOT) + "/"
R = B + "02_data/01_raw/05_covid/"
ab = {"Alabama":"AL","Alaska":"AK","Arizona":"AZ","Arkansas":"AR","California":"CA","Colorado":"CO","Connecticut":"CT","Delaware":"DE","District of Columbia":"DC","Florida":"FL","Georgia":"GA","Hawaii":"HI","Idaho":"ID","Illinois":"IL","Indiana":"IN","Iowa":"IA","Kansas":"KS","Kentucky":"KY","Louisiana":"LA","Maine":"ME","Maryland":"MD","Massachusetts":"MA","Michigan":"MI","Minnesota":"MN","Mississippi":"MS","Missouri":"MO","Montana":"MT","Nebraska":"NE","Nevada":"NV","New Hampshire":"NH","New Jersey":"NJ","New Mexico":"NM","New York":"NY","North Carolina":"NC","North Dakota":"ND","Ohio":"OH","Oklahoma":"OK","Oregon":"OR","Pennsylvania":"PA","Rhode Island":"RI","South Carolina":"SC","South Dakota":"SD","Tennessee":"TN","Texas":"TX","Utah":"UT","Vermont":"VT","Virginia":"VA","Washington":"WA","West Virginia":"WV","Wisconsin":"WI","Wyoming":"WY"}
n = pd.read_csv(R + "nyt_us_states.csv")
n = n[n.date == "2021-12-31"].assign(state=lambda d: d.state.map(ab)).dropna(subset=["state"])
pop = pd.read_stata(str(PROC) + "/state_controls.dta", columns=["state", "year", "pop"])
pop = pop[pop.year == 2021][["state", "pop"]]
n = n.merge(pop, on="state")
n["c_d"] = n.deaths / n["pop"] * 1e5
n["c_c"] = n.cases / n["pop"] * 1e5
o = pd.read_csv(R + "oxcgrt_us_states.csv", usecols=["RegionCode", "Jurisdiction", "Date", "StringencyIndex"], low_memory=False)
o = o[(o.Jurisdiction == "STATE_WIDE") & o.Date.between(20200101, 20211231)]
o["state"] = o.RegionCode.str[-2:]
s = o.groupby("state").StringencyIndex.mean().rename("c_s").reset_index()
out = n[["state", "c_d", "c_c"]].merge(s, on="state", how="outer")
print(out.describe().round(1).to_string()); print(len(out), out.isna().sum().to_dict())
out.to_stata(PROC / "covid_state.dta", write_index=False, version=117)
