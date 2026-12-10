#!/usr/bin/env python3
"""Myers county x month driving distance -> county x year.

Input :  raw/Distance_to_abortion_Provider/2025.07.01_abortionaccess_countyxmonth.dta
Output:  processed/interim/myers_county_year.parquet   (county_fips, year, dist, asp, pop, n_months)
         processed/myers_county_year.dta

`dist` is the simple mean of the monthly distance within the calendar year, so a
state that bans in June 2022 shows a partial-year move in 2022 and the full move
in 2023. Do NOT population-weight here: the weighting that matters (Myers' own
state panel is population-weighted, verified 9 Sep 2026) is across counties, and
we aggregate across counties later, weighting by inventors rather than by women
aged 15-44.

This script was missing from disk -- build_pg_firm.py read its output but nothing
produced it. Rewritten 12 Sep 2026.
"""
import sys, time
import pandas as pd
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
from paths import MYERS_COUNTY, INTERIM, PROC

t0 = time.time()
def log(m): print("[%5.1fs] %s" % (time.time()-t0, m), flush=True)

COLS = ["origin_fips_code", "origin_state", "origin_population",
        "year", "month", "distance_origintodest", "dest_asp"]

parts = []
for i, ch in enumerate(pd.read_stata(MYERS_COUNTY, columns=COLS, chunksize=500_000)):
    parts.append(ch)
    log("chunk %d (%d rows)" % (i, len(ch)))
d = pd.concat(parts, ignore_index=True)
log("read %d county-months" % len(d))

d = d.rename(columns={"origin_fips_code": "county_fips",
                      "origin_state": "state",
                      "distance_origintodest": "dist",
                      "dest_asp": "asp",
                      "origin_population": "pop"})
d["county_fips"] = d.county_fips.astype(str).str.zfill(5)
d["year"] = d.year.astype(int)

# one row per county-month before averaging: a county can list several
# destinations in a month (ties), which would otherwise over-weight that month
d = (d.groupby(["county_fips", "state", "year", "month"], as_index=False)
       .agg(dist=("dist", "min"), asp=("asp", "mean"), pop=("pop", "first")))
log("collapsed to %d unique county-months" % len(d))

cy = (d.groupby(["county_fips", "state", "year"], as_index=False)
        .agg(dist=("dist", "mean"), asp=("asp", "mean"),
             pop=("pop", "first"), n_months=("month", "nunique")))
log("county-years: %d  counties: %d  years: %d-%d"
    % (len(cy), cy.county_fips.nunique(), cy.year.min(), cy.year.max()))

incomplete = (cy.n_months != 12).sum()
log("county-years with <12 months: %d (%.2f%%)" % (incomplete, 100*incomplete/len(cy)))

cy.to_parquet(INTERIM / "myers_county_year.parquet", index=False)
cy.to_stata(PROC / "myers_county_year.dta", write_index=False, version=117)
log("wrote myers_county_year (parquet + dta)")

# sanity: the national picture either side of Dobbs
nat = cy[cy.year.between(2019, 2024)].groupby("year").apply(
    lambda g: (g.dist * g["pop"]).sum() / g["pop"].sum(), include_groups=False)
log("population-weighted mean miles by year:\n%s" % nat.round(1).to_string())
