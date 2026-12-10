#!/usr/bin/env python3
"""
build_cites5yr.py  --  Truncation-free forward citations via a FIXED 5-year window.

Computes, for every KPSS patent, the number of forward citations received within
5 years of its grant date, then aggregates to firm(permno) x filing-year.
This is the gold-standard truncation fix (unlike raw total cites, which are
truncated for recent patents and create spurious event-study pre-trends).

INPUTS (download from the USPTO Open Data Portal, former PatentsView tables):
  1. g_us_patent_citation.tsv   -- one row per citation edge
        key columns: patent_id (CITING patent), citation_patent_id (CITED patent)
  2. g_patent.tsv               -- one row per granted patent
        key columns: patent_id, patent_date (grant date, YYYY-MM-DD)
  (Unzip both; point the paths below at the .tsv files.)

  KPSS_data_2024.dta already gives us patent_num -> permno and the cited patent's
  own grant/filing dates, so we only need g_patent for the CITING patents' dates.

OUTPUT:
  ${data}/cites5yr_firmyear.dta   -- permno, year(filing), cites5yr
  Merge it into 03_build_panel.do exactly like patent_value.dta, then use
  cites5yr as a Poisson outcome (clean integer count, no truncation).

USAGE:
  python3 build_cites5yr.py  /path/to/g_us_patent_citation.tsv  /path/to/g_patent.tsv
"""
import sys, os, subprocess

ROOT = "/Users/epyrgiotakis/Desktop/Additional_papers/Paper_with_Alejandro"
KPSS = f"{ROOT}/00_final_new_version/01_data/raw/Patent_data/KPSS_data_2024.dta"
OUT  = f"{ROOT}/00_final_new_version/01_data/processed/cites5yr_firmyear.dta"
WINDOW_YEARS = 5

# ---- deps -----------------------------------------------------------------
try:
    import duckdb
except ImportError:
    print("installing duckdb ...")
    subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", "duckdb"])
    import duckdb
import pyreadstat, pandas as pd

def main(cite_tsv, patent_tsv):
    for f in (cite_tsv, patent_tsv, KPSS):
        if not os.path.exists(f):
            sys.exit(f"missing file: {f}")

    con = duckdb.connect()

    # 1) KPSS cited-patent universe: patent_num, permno, grant date, filing year
    kp, _ = pyreadstat.read_dta(KPSS, usecols=["patent_num","permno","issue_date","filing_date"])
    kp = kp.dropna(subset=["patent_num","permno","issue_date","filing_date"]).copy()
    kp["patent_id"]   = kp["patent_num"].astype("int64").astype(str)
    kp["cited_grant"] = pd.to_datetime(kp["issue_date"].astype("int64").astype(str), format="%Y%m%d", errors="coerce")
    kp["filing_year"] = (kp["filing_date"].astype("int64")//10000).astype(int)
    con.register("kpss", kp[["patent_id","permno","cited_grant","filing_year"]])

    # 2) g_patent -> grant date of every (citing) patent
    con.execute(f"""
        CREATE TABLE pdate AS
        SELECT CAST(patent_id AS VARCHAR) AS patent_id,
               TRY_CAST(patent_date AS DATE) AS grant_date
        FROM read_csv_auto('{patent_tsv}', delim='\t', header=True, ignore_errors=true)
    """)

    # 3) citation edges: citing patent_id, cited citation_patent_id
    #    (auto-detect column names across schema versions)
    cols = [c[0] for c in con.execute(
        f"DESCRIBE SELECT * FROM read_csv_auto('{cite_tsv}', delim='\t', header=True, ignore_errors=true, sample_size=1000)"
    ).fetchall()]
    citing = "patent_id"
    cited  = "citation_patent_id" if "citation_patent_id" in cols else ("citation_id" if "citation_id" in cols else None)
    if cited is None:
        sys.exit(f"could not find cited-patent column in {cols}")
    print(f"citation schema: citing='{citing}', cited='{cited}'")

    con.execute(f"""
        CREATE TABLE edges AS
        SELECT CAST({citing} AS VARCHAR) AS citing_id,
               CAST({cited}  AS VARCHAR) AS cited_id
        FROM read_csv_auto('{cite_tsv}', delim='\t', header=True, ignore_errors=true)
    """)

    # 4) fixed-window forward-citation count per cited KPSS patent
    df = con.execute(f"""
        WITH j AS (
            SELECT k.patent_id, k.permno, k.filing_year, k.cited_grant, pd.grant_date AS citing_grant
            FROM kpss k
            JOIN edges e  ON e.cited_id  = k.patent_id
            JOIN pdate pd ON pd.patent_id = e.citing_id
        )
        SELECT patent_id, permno, filing_year,
               COUNT(*) FILTER (
                   WHERE citing_grant IS NOT NULL
                     AND citing_grant >= cited_grant
                     AND citing_grant <  cited_grant + INTERVAL '{WINDOW_YEARS}' YEAR
               ) AS c5
        FROM j
        GROUP BY patent_id, permno, filing_year
    """).df()

    # patents in KPSS with zero in-window cites won't appear via the JOIN; add them as 0
    allpat = kp[["patent_id","permno","filing_year"]].drop_duplicates()
    df = allpat.merge(df[["patent_id","c5"]], on="patent_id", how="left")
    df["c5"] = df["c5"].fillna(0)

    # 5) aggregate to firm x filing-year
    fy = df.groupby(["permno","filing_year"], as_index=False)["c5"].sum()
    fy = fy.rename(columns={"filing_year":"year","c5":"cites5yr"})
    fy["cites5yr"] = fy["cites5yr"].round().astype("int64")

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    pyreadstat.write_dta(fy, OUT, variable_value_labels={})
    print(f"\nwrote {OUT}: {len(fy):,} firm-years, "
          f"total 5yr-cites={fy['cites5yr'].sum():,}")
    print(fy.sort_values('cites5yr', ascending=False).head(6).to_string(index=False))

if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 build_cites5yr.py <g_us_patent_citation.tsv> <g_patent.tsv>")
    main(sys.argv[1], sys.argv[2])
