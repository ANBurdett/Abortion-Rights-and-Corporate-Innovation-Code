#!/usr/bin/env python3
"""KPSS patent value dated by FILING year, to match the patent-count outcome.

The Innovation Toolkit's `grant_value_firmyear.dta` dates value by GRANT year,
which is right when you want the market's reaction (the market learns at grant).
But a DiD on TRAP laws is about the firm's FILING decision: the law hits patents
filed after adoption, which are granted ~3 years later. Merging grant-year value
onto a filing-year panel therefore compares different patent cohorts, and leaves
33% of firm-years with no grant that year at all.

This builds the matched version: for each patent, assign its KPSS xi_real to the
year it was FILED. Report both in the paper -- they answer different questions.

Output: processed/filing_value_firmyear.dta (permno, year, xival_filing, npat_filing)
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, KPSS

k = pd.read_stata(KPSS, columns=["permno", "filing_date", "xi_real"])
k = k.dropna(subset=["permno", "filing_date"]).copy()
k["permno"] = k.permno.astype("int64")
k["year"] = (k.filing_date.astype("int64") // 10000).astype(int)
k = k[k.year.between(1926, 2024)]
print("patents with a filing year and permno: {:,}".format(len(k)))
print("  xi_real missing: {:,} ({:.1%})".format(k.xi_real.isna().sum(), k.xi_real.isna().mean()))

g = (k.groupby(["permno", "year"], as_index=False)
       .agg(xival_filing=("xi_real", "sum"), npat_filing=("xi_real", "size")))
print("firm filing-years: {:,}".format(len(g)))
g.to_stata(PROC / "filing_value_firmyear.dta", write_index=False, version=117)
print("wrote filing_value_firmyear.dta")
