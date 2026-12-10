#!/usr/bin/env python3
"""Calendar-time portfolios of the TRAP firms (Section 5.3 table, t15_trap_calendar.do).

Each calendar month, the treated firm-cohorts in their window minus the matched control firm-cohorts
in theirs (long treated, short controls). There are two windows: after the law, event years [g, g+4],
and before it, [g-5, g-1].
    EW  equal-weighted portfolio returns
    VW  value-weighted by the previous month's market cap
A firm in two cohorts in the same window and month counts once. Monthly excess returns are winsorized
at 1/99 within each month and window, before weighting.
Output: one row per month: ls_ew_after ls_ew_before ls_vw_after ls_vw_before, the factors, and
common = 1 for the months in which all four series exist (192 months, 1996-2015). Since 17 Nov 2026 (Manos) the
regressions use each series' own months (276; t14_trap_calendar.do); common is kept for reference only.

Input:  processed/trap_alpha_monthly.dta (build/b04_trap_alpha.do)
Output: processed/trap_calendar_series.dta
Was:    scratch rerun_8nov/crsp_universe_9nov/calendar_common.py (9 Nov 2026). Audited 14 Nov 2026 by an
        independent rebuild from the raw CRSP cut, the French files and trap_stack: all 12 cells identical.
Manos 2026-11-09: calendar-time table, FF5 and FF5 + momentum, EW and VW, the same 192 months.
Manos 2026-11-14: Section 5.3 = calendar-time table, then the alpha DiD; the alpha-means table is dropped.
"""
import sys, pathlib
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC

m = pd.read_stata(PROC / "trap_alpha_monthly.dta")
FAC = ["mktrf", "mktrf5", "smb3", "hml", "smb", "hml5", "rmw", "cma", "umd"]   # FF3: mktrf smb3 hml; FF5: mktrf5 smb hml5 (20 Nov; mktrf5 30 Nov)
fac = m.groupby("ym")[FAC].first()


def long_short(lo, hi, vw):
    x = m[m.et.between(lo, hi) & m.exret.notna()].drop_duplicates(["ym", "treated", "permno"]).copy()
    q = x.groupby("ym").exret
    x["exret"] = x.exret.clip(q.transform(lambda s: s.quantile(.01)), q.transform(lambda s: s.quantile(.99)))
    if vw:
        y = x[x.MthPrevCap > 0].copy()
        y["wr"] = y.exret * y.MthPrevCap
        g = y.groupby(["ym", "treated"])
        r = (g.wr.sum() / g.MthPrevCap.sum()).unstack()
    else:
        r = x.groupby(["ym", "treated"]).exret.mean().unstack()
    r = r.dropna()
    return r[1] - r[0]


s = pd.DataFrame({"ls_ew_after": long_short(0, 4, False), "ls_ew_before": long_short(-5, -1, False),
                  "ls_vw_after": long_short(0, 4, True), "ls_vw_before": long_short(-5, -1, True)})
s = s.join(fac, how="left").reset_index()
s["common"] = s[["ls_ew_after", "ls_ew_before", "ls_vw_after", "ls_vw_before"]].notna().all(axis=1).astype("int8")
s = s.sort_values("ym").reset_index(drop=True)
s.to_stata(PROC / "trap_calendar_series.dta", write_index=False, version=117)
print("calendar series:", len(s), "months,", int(s.common.sum()), "common")
