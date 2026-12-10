# Project-Specific Rules

*Abortion Rights & Corporate Innovation — Pyrgiotakis & Burdett*

Rules that apply specifically to this paper, extending the global Stata conventions.

---

- Always use application year (`app_year`) not grant year for patents
- Cluster standard errors at state level throughout; never at firm level alone
- Primary sample: 1990–2024; flag years with < 10 observations per state
- Always winsorize continuous outcomes (citations, KPSS value) at 1st and 99th percentile
- M&A cleaning: drop firm-years with `aqc/at > 0.05` before any patent or R&D regression
- R&D outcome: use `ln(xrd + 1)` and `xrd/at`; replace missing `xrd` with 0 only after flagging
- Treatment intensity: inventor-weighted (PatentsView addresses) is the primary spec; HQ-state binary is robustness only
- TRAP: always run both Austin-Harper and Gardner codings; report both
