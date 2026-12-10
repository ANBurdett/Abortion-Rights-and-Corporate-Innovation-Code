#!/usr/bin/env python3
"""
merge_bq_cites5yr.py  --  merge the BigQuery 5-year-window citation counts to
firm x filing-year via KPSS, ready for the Stata pipeline.

BigQuery (bigquery_cites5yr.sql) already did the hard part (the fixed window),
so this just maps patent_number -> permno and aggregates.

USAGE:  python3 merge_bq_cites5yr.py  /path/to/bq_cites5yr.csv
        (CSV must have columns: patent_number, cites5yr)
OUTPUT: ${data}/cites5yr_firmyear.dta   (permno, year, cites5yr)
"""
import sys, os, pandas as pd, pyreadstat

ROOT = "/Users/epyrgiotakis/Desktop/Additional_papers/Paper_with_Alejandro"
KPSS = f"{ROOT}/00_final_new_version/01_data/raw/Patent_data/KPSS_data_2024.dta"
OUT  = f"{ROOT}/00_final_new_version/01_data/processed/cites5yr_firmyear.dta"

def main(csv):
    bq = pd.read_csv(csv)
    bq.columns = [c.strip().lower() for c in bq.columns]
    assert {"patent_number","cites5yr"} <= set(bq.columns), f"unexpected cols: {bq.columns.tolist()}"
    bq["patent_number"] = pd.to_numeric(bq["patent_number"], errors="coerce")
    bq = bq.dropna(subset=["patent_number"])
    bq["patent_number"] = bq["patent_number"].astype("int64")

    kp, _ = pyreadstat.read_dta(KPSS, usecols=["patent_num","permno","filing_date"])
    kp = kp.dropna(subset=["patent_num","permno","filing_date"]).copy()
    kp["patent_number"] = kp["patent_num"].astype("int64")
    kp["year"] = (kp["filing_date"].astype("int64")//10000).astype(int)

    m = kp.merge(bq, on="patent_number", how="left")
    m["cites5yr"] = m["cites5yr"].fillna(0)                    # KPSS patents with 0 in-window cites
    fy = m.groupby(["permno","year"], as_index=False)["cites5yr"].sum()
    fy["cites5yr"] = fy["cites5yr"].round().astype("int64")

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    pyreadstat.write_dta(fy, OUT)
    matched = (m["cites5yr"]>0).sum()
    print(f"KPSS patents: {len(kp):,} | matched to BQ w/ >0 cites: {matched:,}")
    print(f"wrote {OUT}: {len(fy):,} firm-years, total cites5yr={fy['cites5yr'].sum():,}")
    print(fy.sort_values('cites5yr',ascending=False).head(6).to_string(index=False))

if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python3 merge_bq_cites5yr.py <bq_cites5yr.csv>")
    main(sys.argv[1])
