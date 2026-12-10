# Code Issues Tracker

*Abortion Rights & Corporate Innovation — Pyrgiotakis & Burdett*

Log known bugs, fixes, and pending code decisions here. Add a dated entry whenever something is discovered or resolved.

---

## Active Issues

### `edgar_hq_panel.dta` has no builder — 12 Sep 2026
The EDGAR 10-K header scrape (125,307 firm-years, 12,331 CIKs, from 305,552 filings)
exists only as an output file. No script on disk produces it, so it cannot be
audited, extended to new filings, or regenerated if lost. Re-scraping EDGAR is the
only recovery path. Not blocking — HQ is a robustness column — but it is the last
unreproducible panel in the project.

---

## Known Data / Construction Issues

### Dobbs treatment: two 14-state codings that are NOT the same 14 — 12 Sep 2026
`pv_firm_exposure.dta` was built against the **trigger-law** list
(AL AR ID KY LA MO MS **ND** OK SD TN TX **UT** WV) while
`dobbs_two_approaches.xlsx` Approach1 "Total ban" is the **effective-ban** list
(swaps ND and UT for **IN** and **WI**). Both have 14 states, which is why the
discrepancy went unnoticed. It moves mean `share_trigger` from 0.093 to 0.113 in
2021 and reclassifies 11,603 firm-years.

- ND and UT passed trigger laws that were **enjoined** and never enforced a total ban.
- IN banned by 2022 legislation, WI by the revived 1849 statute — neither is a
  "trigger" law, but both were in force.

Same enjoined-vs-enforced problem already flagged for TRAP, now in the Dobbs coding.
`build_pv_firm.py` takes the coding as an argument and writes both:
`pv_firm_exposure.dta` (effective) and `pv_firm_exposure_trigger.dta`.
**Decide which leads; report both.**

### Non-state jurisdictions in the inventor panels
PR, VI and MH (Marshall Islands) appear with `disambig_country == "US"`. They have no
TRAP or Dobbs treatment and no Myers distance, but their inventors sit in the
denominator of `share_trigger` and `hhi_state`. Retained in the built panels and
logged; exclude in the analysis sample, not in the build.

### pandas `groupby` drops NaN keys by default
`dropna=False` is load-bearing wherever `county_fips` is a group key — 399 rows carry
no county. Omitting it silently deletes them and the row counts still look plausible.

### Malformed filing years
The granted panels contained filing years of 1902–1921, which is impossible for a
KPSS-matched patent (CRSP starts 1926, PatentsView granted series starts 1976).
`build_pv_firm.py` bounds filing years to 1926–2024 and reports the drop (13 rows).

### Patent truncation
- ~~Fix: HJT scaling~~ **SUPERSEDED** — use the fixed 5-year-from-grant window (`cites5yr`).
  See CLAUDE.md; never use `citation` in `patents_firmyear.dta` or KPSS `cites`.

### Grant year vs. application year
- Always use application year (`app_year` from `g_application.tsv`) not grant year
- Grant year adds ~2 year lag and creates artificial truncation at sample end

### KPSS value: public firms only
- KPSS economic value requires stock price data → missing for private firms
- Do not use KPSS as primary outcome; use as robustness alongside R&D and raw patents

### Female flag disambiguation
- PatentsView `gender_code` is populated for 97.2% of inventor-years (verified 8 Sep 2026);
  the 8.4% figure below predates that check
- Exclude unidentified from denominator when computing `female_share`
- Robustness: stricter threshold (probability ≥ 0.7)

---

## Pipeline as of 12 Sep 2026

`03_code/` holds four do-files and a runner. Everything else from the 12 Sep
exploration was deleted; the logs of those runs remain in `04_output/logs/`.

| File | What it does |
|---|---|
| `00_globals.do` | paths |
| `05_hq_vs_inventor.do` | **motivation**: inventor residence -0.356*** vs headquarters -0.092 (ns) |
| `10_trap_main.do` | kmatch + stacked DiD, patents/citations/value + event studies |
| `20_dobbs_main.do` | truncation-free applications, static + event study |
| `99_run_all.do` | runs all three in order |

Python builders live in `03_code/build_python/`; `99_run_all.do` lists the
order they must be run in.

---

## Resolved Issues

### Four missing builders recovered — 12 Sep 2026
`pv_firm_state_year.dta`, `pv_firm_exposure.dta` and `myers_county_year.parquet` existed
as outputs with no code behind them; the three USPTO build scripts carried hard-coded
paths from before the 9 Sep reorganisation and could not run. Rewritten as
`code/build_pv_firm.py` and `code/build_myers_county.py`, with all paths centralised in
`code/paths.py`. Rebuilt from raw and diffed against the originals
(`processed/_preRebuild_20260912/`) by `code/check_rebuild.py`:
`n_inv`, `n_female`, `n_gender`, `n_states`, `hhi_state` reconcile **exactly**
(corr 1.000000, zero differing rows); `wdist` to 8e-6. The only substantive difference
is `share_trigger`, explained by the coding issue above.
New: `n_pat_frac`, fractionally-allocated granted patent counts by inventor location, so
the within-firm across-state design finally has a granted-patent outcome.

### Myers state × month panel is population-weighted — 9 Sep 2026
Aggregated the county × month file to state × month two ways and compared to
`2026.01.01_abortionaccess_statexmonth.dta` (9,800 overlapping state-months):
population-weighted mean corr = 0.99997, mean abs diff 0.03 miles; simple mean
corr = 0.911, mean abs diff 32.25 miles. Weight is `origin_population`.
Illustration (mean miles): TX 119.30 published vs 119.30 pop-wt vs 174.75 simple;
CA 7.07 vs 7.07 vs 30.62. Same result for `asp`. Residual 0.03 is the vintage gap
(county file 2025.07.01, state file 2026.01.01). Use the **county** file regardless —
within-state variation is the point of the design.

---

## Pending Decisions

- [ ] Decide on fiscal year vs. calendar year alignment for patent application dates
- [ ] Confirm Compustat `state` variable is HQ state (not state of incorporation)
