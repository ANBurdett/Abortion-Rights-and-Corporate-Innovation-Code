#!/usr/bin/env python3
"""
merge_bq_tech.py  --  map BigQuery patent-category flags to firm x filing-year
counts, ready for the Stata pipeline.

Mirrors merge_bq_cites5yr.py: same KPSS join (patent_num -> permno), same
filing-year convention (filing_date // 10000), same output directory.

USAGE
    python3 merge_bq_tech.py <file|glob|dir> [<file|glob|dir> ...]

    # everything sitting in the category folder:
    python3 merge_bq_tech.py 01_data/type_patent_data/

    # or name the files:
    python3 merge_bq_tech.py climate_big_Query_csv.csv nano_quantum_etc.csv

INPUTS
    Any number of CSVs, each with a patent_number column plus one or more 0/1
    flag columns. The flag columns are discovered automatically, so adding a
    new category later needs no change here -- just a new SQL and a new CSV.
    Produced by:
        bigquery_green_only.sql   -> green
        bigquery_tech_flags.sql   -> biotech, pharma, nano, quantum
        bigquery_tech_classes.sql -> green, sec_a..sec_h   (sharded)
    Files are stacked and reduced with max(), so a patent appearing in two
    files keeps every flag it earned. .gz is read directly.

OUTPUT
    ${data}/tech_classes_firmyear.dta
        permno, year, <flag>_patents for each flag, patents_classified

COVERAGE REPORT
    Prints, for every flag, how many TREATED firms have at least one such
    patent. Poisson with firm FE drops all-zero firms, so a category with few
    identifying firms cannot support a column -- this is what killed the AI
    column in 23_governance_moderators.do (4 identifying firms).
"""
import sys, os, glob, pandas as pd, pyreadstat

ROOT = "/Users/epyrgiotakis/Desktop/Additional_papers/Paper_with_Alejandro"
KPSS = f"{ROOT}/00_final_new_version/01_data/raw/Patent_data/KPSS_data_2024.dta"
PROC = f"{ROOT}/00_final_new_version/01_data/processed"
OUT = f"{PROC}/tech_classes_firmyear.dta"
MATCHED = f"{PROC}/matched_panel.dta"
MIN_FIRMS = 30                      # below this a category is a footnote


def resolve(args):
    """Expand files, shell globs and directories into a sorted file list."""
    files = []
    for a in args:
        a = os.path.expanduser(a)
        if os.path.isdir(a):
            files += sorted(glob.glob(os.path.join(a, "*.csv"))
                            + glob.glob(os.path.join(a, "*.csv.gz")))
        elif any(ch in a for ch in "*?["):
            files += sorted(glob.glob(a))
        elif os.path.exists(a):
            files.append(a)
        else:
            sys.exit(f"not found: {a}")
    if not files:
        sys.exit(f"no CSVs found in: {args}")
    return files


def main(args):
    files = resolve(args)
    print(f"reading {len(files)} file(s):")
    frames = []
    for f in files:
        d = pd.read_csv(f)
        d.columns = [c.strip().lower() for c in d.columns]
        assert "patent_number" in d.columns, f"{f}: no patent_number column"
        flags = [c for c in d.columns if c != "patent_number"]
        print(f"  {os.path.basename(f):<32} {len(d):>9,} rows   flags: {', '.join(flags)}")
        frames.append(d)

    # Stack, then reduce with max(): a patent present in two files keeps every
    # flag it earned, and a flag absent from one file is simply 0 there.
    bq = pd.concat(frames, ignore_index=True)
    bq["patent_number"] = pd.to_numeric(bq["patent_number"], errors="coerce")
    bq = bq.dropna(subset=["patent_number"])
    bq["patent_number"] = bq["patent_number"].astype("int64")
    FLAGS = [c for c in bq.columns if c != "patent_number"]
    bq[FLAGS] = bq[FLAGS].fillna(0)
    bq = bq.groupby("patent_number", as_index=False)[FLAGS].max()
    for f in FLAGS:
        bq[f] = bq[f].round().astype("int64")
    print(f"\ncombined: {len(bq):,} distinct patents, flags: {', '.join(FLAGS)}")

    # ---- KPSS: patent -> permno, filing year -------------------------------
    kp, _ = pyreadstat.read_dta(KPSS, usecols=["patent_num", "permno", "filing_date"])
    kp = kp.dropna(subset=["patent_num", "permno", "filing_date"]).copy()
    kp["patent_number"] = kp["patent_num"].astype("int64")
    kp["year"] = (kp["filing_date"].astype("int64") // 10000).astype(int)

    m = kp.merge(bq, on="patent_number", how="left")
    m["classified"] = m[FLAGS[0]].notna().astype(int)
    for f in FLAGS:
        m[f] = m[f].fillna(0).astype(int)

    # ---- aggregate to firm x filing-year -----------------------------------
    agg = {f: "sum" for f in FLAGS}
    agg["classified"] = "sum"
    fy = m.groupby(["permno", "year"], as_index=False).agg(agg)
    fy = fy.rename(columns={f: f"{f}_patents" for f in FLAGS})
    fy = fy.rename(columns={"classified": "patents_classified"})
    for c in fy.columns:
        if c not in ("permno", "year"):
            fy[c] = fy[c].round().astype("int64")

    os.makedirs(PROC, exist_ok=True)
    pyreadstat.write_dta(fy, OUT)

    # ---- coverage report ---------------------------------------------------
    print(f"\nKPSS patents      : {len(kp):,}")
    print(f"firm-years written: {len(fy):,}")
    print(f"\n{'category':<12} {'patents':>10} {'firm-years':>11} {'firms':>8}")
    print("-" * 45)
    for f in FLAGS:
        col = f"{f}_patents"
        print(f"{f:<12} {m[f].sum():>10,} {(fy[col]>0).sum():>11,} "
              f"{fy.loc[fy[col]>0,'permno'].nunique():>8,}")

    if os.path.exists(MATCHED):
        try:
            mp, _ = pyreadstat.read_dta(MATCHED, usecols=["permno", "peer"])
            treated = set(mp.loc[mp["peer"] == 1, "permno"].dropna().astype(int))
            print(f"\nTREATED (peer==1) firms: {len(treated):,}")
            print(f"\n{'category':<12} {'treated firms with >=1':>23}   verdict")
            print("-" * 58)
            for f in FLAGS:
                col = f"{f}_patents"
                have = set(fy.loc[fy[col] > 0, "permno"].astype(int))
                n = len(treated & have)
                verdict = "OK" if n >= MIN_FIRMS else f"TOO THIN (<{MIN_FIRMS}) -> footnote"
                print(f"{f:<12} {n:>23,}   {verdict}")
        except Exception as e:                      # noqa: BLE001
            print(f"(coverage vs matched_panel skipped: {e})")

    print(f"\nwrote {OUT}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
