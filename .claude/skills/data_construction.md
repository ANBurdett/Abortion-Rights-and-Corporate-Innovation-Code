# Data Construction

*Abortion Rights & Corporate Innovation — Pyrgiotakis & Burdett*

---

## Outcome Variables (Priority Order)

| Priority | Variable | Source | Key note |
|---|---|---|---|
| 1 | `ln(xrd+1)`, `xrd/at` | Compustat `xrd` | No truncation; immune to M&A; primary DOBBS outcome |
| 2 | `ln(patents+1)` (application year) | PatentsView + KPSS crosswalk | Use app year, not grant year; Poisson preferred |
| 3 | HJT-scaled citations | PatentsView citations + CPC | Divide raw cites by CPC4 × app_year cohort mean |
| 4 | KPSS economic value | KPSS GitHub | Market-assessed value; public firms only |
| 5 | Female inventor share | PatentsView `female_flag` | Direct talent channel test |
| 6 | Inventor count | PatentsView + KPSS crosswalk | Decompose by gender, star status |
| 7 | State-year inventor outflow | PatentsView addresses | Cleanest specification — immune to both contamination problems |

---

## Data on Disk

| File | Contents |
|---|---|
| `Treatment_Dummies/TRAP_states_dataset_final.xlsx` | Binary TRAP panel (Austin-Harper) |
| `Treatment_Dummies/TRAP_intensity_panel.xlsx` | Continuous TRAP intensity |
| `Treatment_Dummies/dobbs_two_approaches.xlsx` | DOBBS treatment, two HQ-assignment approaches |
| `Distance_to_abortion_Provider/2026.01.01_abortionaccess_statexmonth.dta` | Myers state × month distance panel |
| `Distance_to_abortion_Provider/2025.07.01_abortionaccess_countyxmonth.dta` | Myers county × month panel |
| `Abortion_Ban_Measurement.xlsx` | Combined ban measurement |

Myers panel key variables: `origin_state`, `origin_fips_code`, `origin_population` (women 15-44), `monthlydate`, `year`, `month`, `distance_origintodest` (driving miles), `dest_asp` (facility congestion).

---

## Data Still Needed

### HIGH PRIORITY (blocks all analysis)

**Compustat Fundamentals Annual** — WRDS > `comp.funda`
- Variables: `gvkey`, `fyear`, `xrd`, `at`, `sale`, `aqc`, `capx`, `che`, `sic`, `state`, `conm`
- Years: 1990–2024; filters: `indfmt=INDL datafmt=STD popsrc=D consol=C`

**Compustat Company Header** — WRDS > `comp.company`
- Variables: `gvkey`, `conm`, `city`, `state`, `zip`, `sic`
- One row per firm (static)

**CRSP-Compustat link** — WRDS > `crsp.ccmxpf_linktable`
- Variables: `permno`, `gvkey`, `linkdt`, `linkenddt`, `linktype` (keep LC/LU/LS)

**PatentsView bulk files** (~20GB) — patentsview.org/download
- `g_patent.tsv`, `g_assignee_disambiguated.tsv`, `g_inventor_disambiguated.tsv`
- `g_application.tsv`, `g_us_patent_citation.tsv`, `g_cpc_current.tsv`

### MEDIUM PRIORITY

**KPSS patent value** — github.com/KPSS2017/Technological-Innovation-Resource-Allocation-and-Growth-Extended-Data
- `patent_value_granted_1926_2023.csv`, `firm_innovation_grant_1926_2023.csv`

**HUD ZIP-to-County crosswalk** — huduser.gov/portal/datasets/usps_crosswalk.html
- Select ZIP-COUNTY, most recent quarter
- Key field: `res_ratio` — keep dominant county per ZIP: `keep if res_ratio == max(res_ratio)`

### LOW PRIORITY
**AIPD** (USPTO AI Patent Dataset) — heterogeneity analysis only

---

## DOBBS Treatment Intensity Construction

```stata
* From Myers state × month panel
use "Distance_to_abortion_Provider/2026.01.01_abortionaccess_statexmonth.dta", clear

gen pre  = (year == 2021 & month >= 7) | (year == 2022 & month <= 6)
gen post = (year == 2022 & month >= 7) | (year == 2023 & month <= 6)

bysort origin_state: egen dist_pre  = mean(distance_origintodest) if pre == 1
bysort origin_state: egen dist_post = mean(distance_origintodest) if post == 1
bysort origin_state: egen dist_pre2  = max(dist_pre)
bysort origin_state: egen dist_post2 = max(dist_post)

collapse (firstnm) dist_pre2 dist_post2, by(origin_state)
gen delta_dist = dist_post2 - dist_pre2
gen ln_delta_dist = ln(delta_dist + 1)
rename origin_state state
```

For county-level HQ intensity: merge `comp.company` zip → HUD crosswalk → county FIPS → Myers county × month panel.

---

## M&A Cleaning

```stata
gen acq_intensity = aqc / at
drop if acq_intensity > 0.05 & !missing(acq_intensity)
```

R&D expenditure (`xrd`) is immune to M&A — acquired R&D expensed separately under GAAP. Use as primary outcome for this reason.

---

## Inventor-Weighted Treatment Intensity

```stata
* From PatentsView inventor addresses + treatment panel
bysort gvkey fyear: gen treat_intensity = n_inventors_in_treated / n_total_inventors

* Geographic HHI (for concentrated-firm robustness)
bysort gvkey fyear state: gen n_inv_state = _N
bysort gvkey fyear: gen total_inv = _N
gen share_sq = (n_inv_state / total_inv)^2
bysort gvkey fyear: egen hhi_inventor = sum(share_sq)
* Robustness sample: keep if hhi_inventor > 0.80
```

---

## Merge Pipeline

```
Compustat funda (gvkey × fyear)
    + comp.company (gvkey → zip → county FIPS via HUD)
    → CRSP-Compustat link (gvkey ↔ permno)
    → KPSS crosswalk (permno → patent_id)
    → PatentsView (patent_id → inventor addresses, citations, CPC)
    → Treatment panel (state × year)
    → Final: gvkey × fyear analysis panel
```

---

## Key Variable Definitions

| Variable | Definition |
|---|---|
| `g_trap_year` | Year of first TRAP law in state (CS2021 `gvar`; 0 for never-treated) |
| `treat_dobbs` | 1 if firm HQ in trigger-ban state at June 2022 |
| `post_dobbs` | 1 if fyear ≥ 2023 (or quarter ≥ 2022q3 for quarterly) |
| `delta_dist` | Change in driving miles to nearest provider (pre/post DOBBS) |
| `rd_intensity` | `xrd / at` |
| `ln_rd` | `ln(xrd + 1)` |
| `ln_patents` | `ln(patent_count + 1)` (Poisson preferred for robustness) |
| `cite_adj` | Raw forward citations / mean citations in same CPC4 × app_year cell |
| `female_share` | Female inventors / total inventors per firm-year (PatentsView `female_flag`) |
| `treat_intensity` | Share of firm's inventors in treated states |
| `hhi_inventor` | Herfindahl of inventor addresses across states |
