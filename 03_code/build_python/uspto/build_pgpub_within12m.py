#!/usr/bin/env python3
"""Pre-grant publications kept for the Dobbs panel: utility applications published within 365 days of filing.

The 12-month rule is the truncation fix of build_pg12.py: every filing year is observed over the same horizon.
This file had no builder on disk; the rule was recovered on 20 Nov 2026 and reproduces the earlier file exactly
(4,145,699 pgpub_ids): patent_type == "utility" and published_date - filing_date <= 365 days.

Input:  raw/03_patents/patentsview/pg_published_application.tsv.zip
Output: processed/interim/pgpub_within12m.parquet (pgpub_id)
Run before: uspto/build_pg12.py
"""
import sys, pathlib, zipfile, os
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from paths import USPTO, INTERIM

z = zipfile.ZipFile(os.path.join(str(USPTO), "pg_published_application.tsv.zip"))
a = pd.read_csv(z.open(z.namelist()[0]), sep="\t", usecols=["pgpub_id", "filing_date", "published_date", "patent_type"], dtype=str)
d = (pd.to_datetime(a.published_date, errors="coerce") - pd.to_datetime(a.filing_date, errors="coerce")).dt.days
out = a.loc[(a.patent_type == "utility") & (d <= 365), ["pgpub_id"]]
out.to_parquet(INTERIM / "pgpub_within12m.parquet", index=False)
print(f"pgpub_within12m: {len(out):,} of {len(a):,} publications")
