# Abortion Rights and Corporate Innovation

## Project Summary
This paper examines whether reproductive rights restrictions causally reduce corporate innovation in the United States. We exploit two quasi-natural experiments with staggered state-level variation to identify causal effects on firm patenting, forward citations, R&D expenditure, and inventor mobility.

**Team:** Emmanouil Pyrgiotakis (Finance, UCD) · Ashley Burdett (ISER, University of Essex)
**Target outlet:** Journal of Finance / Journal of Financial Economics / Review of Financial Studies

---

## Research Question
Do abortion rights restrictions reduce corporate innovation output and inventor mobility, and through what channels?

---

## Identification Strategy

### Event 1 — DOBBS Decision (June 24, 2022)
- SCOTUS overturned *Roe v. Wade*; triggered automatic bans in 14 "trigger-ban" states
- Sharp national shock with differential state-level implementation
- Design: DiD / event study comparing firms in trigger-ban vs. non-ban states
- Data: `02_data/01_raw/01_trap_laws/dobbs_two_approaches.xlsx`

### Event 2 — TRAP Laws (1990–2017)
- Targeted Regulation of Abortion Providers: supply-side clinic regulations
- Staggered state adoption → staggered DiD
- Two codings: Austin & Harper (2019); Gardner (JHE 2024)
- Estimators: Callaway-Sant'Anna (2021); Borusyak-Jaravel-Spiess (2021)
- Data: `02_data/01_raw/01_trap_laws/TRAP_states_dataset_final.xlsx`, `TRAP_intensity_panel.xlsx`

---

## Key Mechanisms (Hypothesized)
1. **Female human capital drain** — restrictions → out-migration of high-skilled women → reduced R&D workforce
2. **Recruitment/retention friction** — firms in restrictive states face higher cost attracting female STEM talent
3. **Female entrepreneurship suppression** — unintended births interrupt innovator career trajectories
4. **Ecosystem relocation** — VC and knowledge spillovers follow talent to non-restrictive states
5. **Corporate uncertainty** — volatile policy environment → lower long-run R&D investment

---

## Outcome Variables (To Assemble)
| Variable | Source | Notes |
|---|---|---|
| Patent count (firm-year) | `02_data/02_innovation_toolkit/data/patents_firmyear.dta` | **Built.** KPSS 2024, permno × **filing** year |
| Forward citations | `02_data/02_innovation_toolkit/data/cites5yr_firmyear.dta` | **Built.** `cites5yr` = citations within 5 yrs of grant. Replaces HJT scaling — see below |
| Patent value | `02_data/02_innovation_toolkit/data/grant_value_firmyear.dta` | **Built.** KPSS `xival_grant`, grant year; `ln(1+x)`, OLS not Poisson |
| Tech domains (AI/green/bio/pharma) | `02_data/02_innovation_toolkit/data/{ai_patents,tech_classes}_firmyear.dta` | **Built.** Not a partition — never build shares summing to total |
| R&D expenditure | Compustat `xrd` | Short-run proxy; no lag problem. **Primary DOBBS outcome** |
| Inventor count / mobility | USPTO inventor disambiguation | Address → state-of-residence |
| VC investment (state-year) | VentureXpert / Crunchbase | Innovation ecosystem proxy |
| New firm formation | Census BDS | Entrepreneurship measure |

### Citations: fixed 5-year window, NOT HJT scaling
Forward citations are truncated — a 1995 patent has had 30 years to be cited, a 2020 patent 5.
We count only citations received **within 5 years of the patent's own grant date**, so every
patent is observed over an identical window and cohorts are comparable without truncating the
sample. Built from Google Patents BigQuery (`03_code/innovation_toolkit/sql/bigquery_cites5yr.sql`),
method follows Lerner & Seru (2024 JPE). This **supersedes** the earlier plan to scale by
tech class × year — same problem, cleaner fix, no scaling factor to defend.

Do **not** use `citation` in `patents_firmyear.dta` or KPSS `cites`: both are counts as of the
2024 vintage and embed exactly this truncation.

**Dating asymmetry — state it explicitly in the paper.** Patent *counts* are dated by **filing**
year (when the innovation happened); the *citation window* and patent *value* are anchored on the
**grant** date (when the market learns of the patent). This is deliberate, not an inconsistency,
and a referee will ask. Three table notes on the prior project said "within five years of filing"
when the code used grant — caught only in a late audit.

**Estimation:** Poisson PML on counts (`patents`, `cites5yr`) — coefficients read as `exp(b)-1`
(Cohn, Liu & Wardlaw 2022); never log a count with zeros. OLS on `ln(1+x)` for values. Poisson
with firm FE silently drops firms whose outcome is zero in **every** year, so N differs across
count and value columns — footnote it.

---

## Data Assets (On Disk)
| File | Description |
|---|---|
| `02_data/01_raw/02_abortion_access/myers/2025.07.01_abortionaccess_countyxmonth.dta` | County × month abortion access panel (Myers 2025) |
| `02_data/01_raw/02_abortion_access/myers/2026.01.01_abortionaccess_statexmonth.dta` | State × month abortion access panel |
| `02_data/01_raw/01_trap_laws/TRAP_states_dataset_final.xlsx` | Binary TRAP treatment panel |
| `02_data/01_raw/01_trap_laws/TRAP_intensity_panel.xlsx` | TRAP intensity (alternative) |
| `02_data/01_raw/01_trap_laws/Abortion_Ban_Measurement.xlsx` | Combined ban measurement |
| `01_literature/abortion/` | **The four abortion papers**, moved out of the project root 12 Sep 2026: Austin & Harper (2019 HSR, TRAP coding), Gardner (2024 JHE, maternal/infant health), Dave et al. (2025 JHE, IPV), plus the Gardner TRAP-coding .docx |
| `02_data/01_raw/04_firms/crsp_compustat/` | **CRSP + Compustat universe.** `compustat_full` (xrd, at, ppent, sic, capx), `compustat_extra` (aqc, sale, emp, ib). **No `state` field** — geography must come from PatentsView/EDGAR |
| `02_data/01_raw/04_firms/crsp_compustat/crsp.dta` | Daily CRSP (6.9 GB) — for a possible Dobbs announcement-return test (24 Jun 2022) |
| `02_data/01_raw/03_patents/kpss/KPSS_data_2024.dta` | Patent-level KPSS: `patent_num permno issue_date filing_date xi_real cites`. Source behind the toolkit |
| `02_data/01_raw/03_patents/bigquery/cites5yr_20260724.csv` | **Patent-level** 5-yr citations — rejoinable to inventor geography |
| `02_data/archive/ale_processed/firm_controls_full.dta` | permno × year controls: logta, tobin_q, rd_ta, capex_ta, ppe_ta, lev_ta, inta_ta |
| `02_data/03_processed/guttmacher_state_year.dta` | **Guttmacher abortion supply + rates, state x year.** Facilities 1982/1992/1996/2000/2005/2008/2011/2014/2017/2020; clinics 2008-2020; abortion rates 1988-2020 (annual from 2006). Recovered from AISA report tables (the Data Center was retired in 2025); the 2020 wave from Europe PMC XML. Carries `covid_year` — 2020 is pre-Dobbs but is the COVID wave; run every spec `if !covid_year` too |
| `02_data/01_raw/02_abortion_access/guttmacher/` | The seven source PDFs, the 2020 XML and the appendix xlsx (builder in `03_code/build_python/`) |
| `03_code/archive/ale_build/` | Builder do-files + Python from the prior project — templates for our pipeline |
| `03_code/build_python/` | **Our own Python builders** (paths in `paths.py`); `firststage_trap_supply.do` |
| `02_data/README.md` | **Read this first** — every dataset, the script that builds it and what uses it (layout reorganised 29 Oct 2026: 02_data / 03_code / 04_output / 05_paper / 06_notes) |
| `02_data/archive/ale_archive/` | Prior project's data (21 GB), archived 2026-09-07. See its README |
| `02_data/01_raw/03_patents/patentsview/` | **PatentsView bulk zips (3.4 GB)** — 10 files + README explaining each (build scripts in `03_code/build_python/uspto/`). Granted (`g_*`) and pre-grant (`pg_*`). A second full copy sits at `~/Desktop/USPTO_raw_Data/` |
| `02_data/03_processed/pv_*.dta`, `pg_*.dta` | Inventor-geography panels: firm × state × year, firm exposure, county-year (utility patents only) |
| `02_data/02_innovation_toolkit/` | **Prebuilt innovation panels** (permno × year, 101,709 firm-years, 10,082 firms, 1926–2024). Five ready-to-merge `.dta` + BigQuery SQL + builders + 4 docs. Read `docs/04_pitfalls_and_decisions.md` before writing code |

---

## Econometric Approach
- **Primary estimator (TRAP):** Callaway-Sant'Anna (2021) staggered DiD; robustness with BJS (2021)
- **Primary estimator (DOBBS):** Event study + DiD; state × time FE
- **Robustness:** Synthetic DiD (Arkhangelsky et al. 2021), SDID
- **Unit of analysis:** Firm-year (Compustat × USPTO); state-year
- **Standard errors:** Clustered at state level (two-way for firm × state specs)

---

## Key Identification Challenges
| Challenge | Solution |
|---|---|
| Patent/citation lags (2–5 yr) | Lead with R&D expenditure + inventor mobility as short-run outcomes |
| State-level confounders | Time-varying state controls; state × time FE |
| Firm sorting into states | Inventor-level data; within-firm variation across states |
| TRAP coding ambiguity | Run both Austin-Harper and Gardner codings; report both |
| Staggered DiD bias | Callaway-Sant'Anna; BJS; test for heterogeneous treatment effects |
| **M&A contamination** | Drop firm-years with `aqc/at > 5%`; R&D expenditure is immune (acquired R&D expensed separately under GAAP); restrict to organic patents by application date |
| **Multistate firm misassignment** | Primary spec: inventor-weighted treatment intensity (share of firm's inventors in ban states, from PatentsView addresses); robustness: restrict to geographically concentrated firms (inventor HHI > 0.8); state-year mobility analysis is immune to both problems (treats by inventor address, not firm HQ) |

---

## Seed Bibliography (Papers On Disk)
- Dave, Durrance, Erten, Wang, Wolfe (2025) — Abortion restrictions and IPV, *JHE* 104 ← DID design reference
- Gardner (2024) — Maternal/infant health, restricted abortion, *JHE* 98 ← TRAP coding + Myers data
- Austin & Harper (2019) — Longitudinal TRAP law database ← primary treatment coding
- Myers (2023/2025) — Abortion access distance panel (county × month) ← treatment intensity data

---

## Custom Commands (`.claude/commands/`)
- `/session-brief` — **Start here after any break**: inventory of what data is on disk vs. what you need to provide, plus full identification plan with all known issues
- `/lit-search` — Run literature search for new relevant papers
- `/patent-fetch` — Guide on assembling patent-firm data
- `/did-check` — Audit DiD specification for common pitfalls
- `/bib-update` — Append new papers to `bibliography.md`

## Reference Guides (`06_notes/guides/`)
- `innovation_proxies_guide.md` — All innovation outcome measures with Stata code (R&D, patents, KPSS, citations, AI, green, generality, female inventor share)
- `inventor_mobility_guide.md` — All inventor mobility measurement approaches with Stata code (USPTO address, assignee-change, FIVES, star scientists, gender triple-diff)
- `unit_hierarchy.md` — **Unit of exposure + the 6-rung identification ladder.** Why inventor addresses beat HQ/TRI; the within-firm and gender triple-diff specs; the county-distance × state×year FE centrepiece
- `bibliography.md` — 54 papers across 9 sections with relevance notes and ⚠️ CLOSE PRIOR flags
- `06_notes/todos.md` — **work blocked on access or hardware** (Eikon VC pull, Census API key, WRDS link table)

## Agent Templates (`.claude/agents/`)
- `literature_agent.md` — Web-crawl agent for paper discovery
- `data_agent.md` — Data assembly and merge agent
- `econometrics_agent.md` — Estimation and robustness agent

---

## Closest Prior Papers (Must differentiate from these)
1. **Nguyen & Qiu (2022) JCF** — RTW laws → patents/citations, staggered DiD. Same design; different mechanism.
2. **Moretti & Wilson (2017) AER** — Tax policy → star scientist location. Same channel; different policy.
3. **Nix et al. (2023) SSRN** — DOBBS → job-seeker clicks for firms. Our paper tests actual innovation output.
4. **Jones & Pineda-Torres (2024) JPE** — TRAP → women's education. We extend to corporate outcomes.
5. **Dench, Lindo et al. (2025) NBER w33328** — DOBBS → population migration. We connect migration to innovation.

---

## Project Status
- [x] TRAP treatment data assembled (Austin-Harper + Gardner codings)
- [x] DOBBS treatment data assembled (two approaches)
- [x] Abortion access distance panel (county/state × month, Myers 2025)
- [x] Literature review: 54 papers catalogued in `bibliography.md`
- [x] Innovation proxy guide complete (`innovation_proxies_guide.md`)
- [x] Inventor mobility measurement guide complete (`inventor_mobility_guide.md`)
- [x] Patent-firm match assembled — KPSS 2024 carries permno natively (`02_data/02_innovation_toolkit/`)
- [x] Citation data assembled — truncation-free `cites5yr` (5-yr window from grant)
- [x] CRSP-Compustat link — `permno_gvkey_xw.dta` from CRSP **header** CUSIP9: 93.3% of patenting firm-years, 1:1, no duplication. (`ccmxpf_lnkhist` would buy the last 6.7%, non-random; optional, see `06_notes/todos.md`)
- [x] Pre-grant application data for DOBBS (`pg_firm_state_year.dta`; 2023 last clean year)
- [ ] Compustat R&D panel merged with patent data
- [x] Inventor-level geography panel (PatentsView, 1976–2025; 2.09M US inventors, gender 97.2%)
- [x] Historical HQ panel from EDGAR (`edgar_hq_panel.dta`, 1993–2025) — Compustat `state` verified static, not usable as a panel
- [x] Guttmacher supply panel built (`build_guttmacher.py`) — every state count reconciles to the published US total; only Wyoming clinics differ across vintages, and Guttmacher footnotes that revision
- [ ] Reconcile the two TRAP codings (they disagree on first-treatment year); check enacted vs enjoined. **The second coding is Jones & Pineda-Torres, not Gardner** — Gardner exists only as a .docx note. First stage on ln(facilities) favours Austin-Harper: -0.152 (wild-bootstrap p=0.071) vs -0.086 (p=0.301) for JPT; in a horse race AH survives (-0.139) and JPT collapses (-0.025)
- [ ] Backfill pre-1996 HQ with earliest EDGAR observation; optionally hand-collect 123 early-cohort patenting firms
- [ ] First-stage regressions (access → innovation outcomes)
- [x] State-year controls built (`state_controls.dta`) — BLS unemployment, BEA income/population/GDP, Census BDS firm entry/exit. GDP is 1997+ only
- [ ] **Dobbs treatment has two 14-state codings** and they are not the same 14: trigger-law (…ND, UT) vs effective-ban (…IN, WI). Moves `share_trigger` 0.093→0.113 in 2021, reclassifies 11,603 firm-years. Both built (`pv_firm_exposure.dta` / `_trigger.dta`) — decide which leads
- [ ] VC data for mechanism 4 — pull from Eikon on the old laptop, see `06_notes/todos.md`
