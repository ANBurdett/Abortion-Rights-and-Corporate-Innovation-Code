#!/usr/bin/env python3
"""Granted patents -> firm x state x year panel, and firm x year exposure.

This script was MISSING from disk. `pv_firm_state_year.dta` and
`pv_firm_exposure.dta` existed as outputs with no code behind them, which meant
the paper's primary treatment variable could not be audited or changed.
Reconstructed 12 Sep 2026; outputs are diffed against the originals in
processed/_preRebuild_20260912/ by check_rebuild.py.

Input :  processed/interim/pv_patent_state.parquet   (from build_pv.py)
         02_data/01_raw/03_patents/kpss/KPSS_data_2024.dta
         processed/interim/myers_county_year.parquet (from build_myers_county.py)
         raw/Treatment_Dummies/dobbs_two_approaches.xlsx
Output:  processed/pv_firm_state_year.dta   permno x state x county x year
         processed/pv_firm_exposure.dta     permno x year

Two things differ deliberately from the file this replaces:

1. FRACTIONAL PATENT COUNTS. The old firm x state x year panel carried inventor
   headcounts only -- there was no patent-count column, so the within-firm
   across-state design (rung 3) had no granted-patent outcome. A patent with
   inventors in three states is allocated to each state in proportion to the
   inventors living there, so state totals sum back to the firm total instead of
   triple-counting. `n_pat_frac` is the outcome; `n_pat_any` (whole patents,
   double-counted across states) is kept only for reconciliation.

2. FILING-YEAR SANITY BOUND. The old exposure panel ran from 1902, which is not
   a possible filing year for a KPSS-matched granted patent -- CRSP begins in
   1926 and PatentsView's granted series begins in 1976. Those rows are
   malformed filing dates. We bound filing years at MINYEAR and report how many
   rows that removes.
"""
import sys, time, pathlib
import numpy as np, pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import INTERIM, PROC, KPSS, TREAT

MINYEAR, MAXYEAR = 1926, 2024

t0 = time.time()
def log(m): print("[%5.1fs] %s" % (time.time()-t0, m), flush=True)

# ---- 1. patent x state, utility only ------------------------------------
pat = pd.read_parquet(INTERIM / "pv_patent_state.parquet")
log("pv_patent_state: %d rows" % len(pat))
pat = pat[pat.patent_id.str.isdigit()]                      # utility patents
log("utility only: %d rows" % len(pat))

pat["year"] = pat.app_year.astype(int)
bad = ~pat.year.between(MINYEAR, MAXYEAR)
log("filing years outside %d-%d: %d rows (%.3f%%) -- dropped"
    % (MINYEAR, MAXYEAR, bad.sum(), 100 * bad.mean()))
pat = pat[~bad]

# ---- 2. patent -> permno, straight from KPSS ----------------------------
k = pd.read_stata(KPSS, columns=["patent_num", "permno"]).dropna(subset=["permno"])
k["patent_id"] = k.patent_num.astype("int64").astype(str)
k["permno"] = k.permno.astype(int)
k = k[["patent_id", "permno"]].drop_duplicates()
log("KPSS patent-permno pairs: %d (%d permnos)" % (len(k), k.permno.nunique()))

pf = pat.merge(k, on="patent_id", how="inner")
log("matched to a firm: %d patent-state rows, %d patents, %d permnos"
    % (len(pf), pf.patent_id.nunique(), pf.permno.nunique()))

# ---- 3. fractional allocation across an inventor's states ---------------
tot = pf.groupby("patent_id").n_inv.transform("sum")
pf["pat_frac"] = pf.n_inv / tot

# ---- 4. firm x state x county x year ------------------------------------
# dropna=False is load-bearing: pandas drops NaN group keys by default, and
# 399 rows carry no county_fips (381 of them Marshall Islands, which
# PatentsView codes with country US). Silently dropping them is how the
# rebuild first diverged from the original.
fsy = (pf.groupby(["permno", "state", "county_fips", "year"],
                  as_index=False, dropna=False)
         .agg(n_pat_frac=("pat_frac", "sum"),
              n_pat_any=("patent_id", "nunique"),
              n_inv=("n_inv", "sum"),
              n_female=("n_female", "sum"),
              n_gender=("n_gender", "sum")))

NONSTATE = {"PR", "VI", "MH", "GU", "AS", "MP"}
ns = fsy.state.isin(NONSTATE)
log("non-state jurisdictions retained (%d rows, %.3f%%): %s -- no TRAP/Dobbs "
    "treatment and no Myers distance; exclude in the analysis sample, not here"
    % (ns.sum(), 100 * ns.mean(),
       ", ".join(sorted(fsy.loc[ns, "state"].astype(str).unique()))))

cy = pd.read_parquet(INTERIM / "myers_county_year.parquet")
fsy = fsy.merge(cy[["county_fips", "year", "dist"]], on=["county_fips", "year"], how="left")
log("pv_firm_state_year: %d rows, %d permnos, Myers dist matched on %.1f%% of 2009+ rows"
    % (len(fsy), fsy.permno.nunique(),
       100 * fsy.loc[fsy.year >= 2009, "dist"].notna().mean()))

# reconciliation: fractional state counts must sum back to whole firm patents
chk = pf.groupby(["permno", "year"]).agg(frac=("pat_frac", "sum"),
                                         whole=("patent_id", "nunique"))
log("fractional vs whole firm-year patent totals: max abs diff %.6f"
    % (chk.frac - chk.whole).abs().max())

fsy.to_stata(PROC / "pv_firm_state_year.dta", write_index=False, version=117)
fsy.to_parquet(INTERIM / "pv_firm_state_year.parquet", index=False)
log("wrote pv_firm_state_year")

# ---- 5. firm x year exposure --------------------------------------------
# Two defensible Dobbs codings, 14 states each. They are NOT the same 14, and
# the choice moves mean share_trigger by about 20% (0.093 vs 0.113 in 2021),
# reclassifying 11,701 firm-years. Recovered 12 Sep 2026 -- the panel this
# script replaces silently used TRIGGER_LAW.
#
#   TRIGGER_LAW   states with a pre-Dobbs trigger statute on the books. Written
#                 before the event, so exposure cannot respond to it: clean
#                 instrument, but ND and UT were enjoined and never enforced a
#                 total ban, so it overstates who actually lost access.
#   EFFECTIVE_BAN states where a total ban was actually in force (workbook
#                 Approach1 "Total ban"). Adds IN (2022 legislation) and WI
#                 (1849 statute revived), drops the two enjoined ones. Matches
#                 the mechanism, but membership is partly determined after the
#                 event by legislatures and courts.
#
# Run both and report both, as the project rule already requires for TRAP.
TRIGGER_LAW = {"AL","AR","ID","KY","LA","MO","MS","ND","OK","SD","TN","TX","UT","WV"}

ban = pd.read_excel(TREAT / "dobbs_two_approaches.xlsx", sheet_name="Approach1")
EFFECTIVE_BAN = set(ban.loc[ban.Group.eq("Total ban"), "State"])

CODING = sys.argv[1] if len(sys.argv) > 1 else "effective"
trigger = TRIGGER_LAW if CODING == "trigger" else EFFECTIVE_BAN
log("Dobbs coding: %s -- %d states: %s" % (CODING, len(trigger), ", ".join(sorted(trigger))))
log("  disputed either way: %s" % ", ".join(sorted(TRIGGER_LAW ^ EFFECTIVE_BAN)))

fsy["in_trigger"] = fsy.state.isin(trigger)

def firm_year(g):
    inv = g.n_inv.sum()
    shares = g.groupby("state").n_inv.sum() / inv
    wd = g.dist.notna()
    return pd.Series({
        "n_inv":         inv,
        "n_female":      g.n_female.sum(),
        "n_pat_frac":    g.n_pat_frac.sum(),
        "n_states":      g.state.nunique(),
        "share_trigger": g.loc[g.in_trigger, "n_inv"].sum() / inv,
        "hhi_state":     (shares ** 2).sum(),
        "wdist":         np.average(g.loc[wd, "dist"], weights=g.loc[wd, "n_inv"])
                         if wd.any() and g.loc[wd, "n_inv"].sum() > 0 else np.nan,
    })

exp = (fsy.groupby(["permno", "year"], dropna=False)
          .apply(firm_year, include_groups=False).reset_index())
log("pv_firm_exposure: %d rows, %d permnos, years %d-%d"
    % (len(exp), exp.permno.nunique(), exp.year.min(), exp.year.max()))

suffix = "" if CODING == "effective" else "_trigger"
exp.to_stata(PROC / f"pv_firm_exposure{suffix}.dta", write_index=False, version=117)
log("wrote pv_firm_exposure%s (share_trigger uses the %s coding)" % (suffix, CODING))

log("wdist by year, 2018-2024 (unweighted mean across firms):\n%s"
    % exp[exp.year.between(2018, 2024)].groupby("year").wdist.mean().round(2).to_string())
log("DONE")
