#!/usr/bin/env python3
"""permno <-> gvkey crosswalk from the CUSIP fields already in crsp.dta.

No WRDS trip required. `crsp.dta` carries four CUSIP fields and the choice
between them decides whether the merge is clean or unusable (measured 12 Sep 2026
against the 50,606 patenting firm-years in pv_firm_exposure, 1990-2024):

  HdrCUSIP9  (static, one per permno)     93.3% of firm-years, ZERO duplication
  + CUSIP9   (historical, year-blind)     99.0%, but +870% rows, up to 19 gvkeys
                                          for a single firm-year -- unusable
  CUSIP9     (historical, within-year)    63.7% -- fails precisely for firms that
                                          changed CUSIP, because Compustat's own
                                          `cusip` is static-latest and so cannot
                                          match a historical value

We use HdrCUSIP9. Both vendors carry their current header CUSIP, so this is the
conceptually consistent pairing; the historical CUSIPs cannot be used safely
without the link dates in crsp.ccmxpf_lnkhist (linkdt/linkenddt/linkprim), which
is what that table is actually for. The old static 8-char crosswalk in
the old project's permno_cusip_xw.dta (02_data/archive/ale_processed) reaches only 84.3% and
covers 5,491 of 6,742 patenting permnos -- do not use it.

Output: processed/permno_gvkey_xw.dta   permno, gvkey, cusip9  (1:1)
"""
import sys, time, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import COMPUSTAT, PROC

t0=time.time()
def log(m): print("[%6.1fs] %s" % (time.time()-t0, m), flush=True)

CRSP = COMPUSTAT / "crsp.dta"
COMP = COMPUSTAT / "compustat_full.dta"

parts=[]
for i, ch in enumerate(pd.read_stata(CRSP, columns=["PERMNO","HdrCUSIP9"], chunksize=4_000_000)):
    parts.append(ch.drop_duplicates())
h = pd.concat(parts).drop_duplicates()
h.columns = ["permno","cusip9"]
h["permno"] = h.permno.astype(int)
h["cusip9"] = h.cusip9.astype(str).str.strip()
log("CRSP header CUSIPs: %d permnos" % h.permno.nunique())
assert h.groupby("permno").cusip9.nunique().max() == 1, "HdrCUSIP9 not static"

c = pd.read_stata(COMP, columns=["gvkey","cusip"]).drop_duplicates()
c["cusip9"] = c.cusip.astype(str).str.strip()
c = c[c.cusip9.str.len() == 9][["gvkey","cusip9"]].drop_duplicates()
log("Compustat: %d gvkeys, %d distinct 9-char CUSIPs" % (c.gvkey.nunique(), c.cusip9.nunique()))

xw = h.merge(c, on="cusip9", how="inner")
log("matched pairs: %d" % len(xw))

for col, other in [("permno","gvkey"), ("gvkey","permno")]:
    dupes = xw.groupby(col)[other].nunique()
    n = (dupes > 1).sum()
    log("%s mapping to >1 %s: %d" % (col, other, n))
    if n:
        xw = xw[~xw[col].isin(dupes[dupes > 1].index)]
log("after dropping ambiguous pairs: %d  (%d permnos, %d gvkeys)"
    % (len(xw), xw.permno.nunique(), xw.gvkey.nunique()))

xw.to_stata(PROC / "permno_gvkey_xw.dta", write_index=False, version=117)
log("wrote permno_gvkey_xw.dta")

ex = pd.read_stata(PROC / "pv_firm_exposure.dta")
ex["permno"] = ex.permno.astype(int); ex["year"] = ex.year.astype(int)
ex = ex[ex.year.between(1990, 2024)]
m = ex.merge(xw[["permno","gvkey"]], on="permno", how="left")
log("coverage on patenting firm-years 1990-2024: %.1f%% of %d firm-years, %.1f%% of %d firms"
    % (m.gvkey.notna().mean()*100, len(ex),
       m.groupby("permno").gvkey.apply(lambda s: s.notna().any()).mean()*100, ex.permno.nunique()))
log("rows added by the merge (must be 0): %d" % (len(m) - len(ex)))
