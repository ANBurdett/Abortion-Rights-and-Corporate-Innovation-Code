---
paths:
  - "scripts/**"
  - "paper/**"
  - "output/**"
  - "data/**"
  - "explorations/**"
---

# Project Knowledge Base: Abortion Laws & Innovation

**Project:** Abortion Laws and Innovation in the United States
**Strategy:** Staggered difference-in-differences (Callaway-Sant'Anna preferred)
**Outcome:** Patent applications (PatentsView / USPTO)
**Treatment:** State-level abortion restrictions (TRAP laws + Dobbs 2022)

---

## DiD Notation Conventions

| Symbol | Definition |
|--------|-----------|
| `i` or `s` | Unit index (state or inventor, depending on level) |
| `t` | Year |
| `D_st` | Treatment indicator: 1 if state s has active restriction in year t |
| `G_s` | First-treated cohort: year state s first adopted restriction |
| `ATT` | Average Treatment effect on the Treated (aggregate) |
| `ATT(g,t)` | Cohort-time ATT — Callaway-Sant'Anna (2021) |
| `Y_st` | Outcome: patent application count (or log(1+count)) |
| `alpha_s` | State fixed effect |
| `delta_t` | Year fixed effect |
| `X_st` | Time-varying state controls vector |
| `tau` | Event time (relative to first treatment; tau=0 is treatment year) |

**Transformation convention:** Use `ln_patents = log(1 + patent_count)` as baseline. Report both levels and logs in robustness.

---

## Key Variables

### Outcome Variables
- `n_patents_applied` — count of patent applications by state-year (primary)
- `n_patents_granted` — count of granted patents (secondary; note grant lag)
- `n_inventors_female` — female inventor count (subgroup analysis)
- `n_patents_biotech`, `n_patents_ict` — technology-field breakdowns

### Treatment Variables
- `trap_active` — 1 if any TRAP law active in state s, year t
- `trap_count` — count of TRAP law provisions active
- `dobbs_post` — 1 if post-June 2022 AND state had trigger law enforce
- `restrict_index` — continuous restriction index (Guttmacher)
- `g_cohort` — first year of restriction adoption (for CS estimator)

### Controls (State-Year Level)
- `log_gdp_pc` — log real GDP per capita
- `unemp_rate` — state unemployment rate
- `lfp_female` — female labour force participation rate
- `log_pop` — log state population
- `rep_gov` — 1 if Republican governor
- `rep_legislature` — 1 if Republican-controlled legislature

---

## Data Sources

### Patent Data
- **PatentsView** (patentsview.org) — USPTO-linked, inventor-level, open access
  - Use application date (`filing_date`), NOT grant date
  - Inventor disambiguation available; use `disambig_inventor_id`
  - Gender imputation via `inventor_gender` field (based on first name)
  - **Truncation warning:** Applications filed within ~2 years of data vintage are systematically undercounted; trim sample end accordingly
- **Google Patents Public Data** (BigQuery) — alternative; good for bulk downloads
- **NBER Patent Data** (Hall, Jaffe, Trajtenberg) — older but widely cited benchmark

### Abortion Law Data
- **Guttmacher Institute** — gold standard for state-level law coding; annual snapshots
  - Variables: gestational limits, TRAP laws, mandatory delays, parental notification
  - Coding: effective/enforcement date (use this, not enactment date)
- **Myers & Ladd** — researcher-coded panel; used in several published papers
- **Dobbs v. Jackson Women's Health Organization** — June 24, 2022 (SCOTUS decision)
  - Trigger laws: had varying enforcement timelines by state (days to months after)
  - Note: distinguish "trigger" states (immediate or near-immediate ban) from "hostile" states

### Economic Controls
- **BEA** — state GDP, personal income
- **BLS** — state unemployment, LFPR
- **Census / ACS** — demographic controls

---

## Key Papers

### DiD Methodology (cite & cross-check methods against)
- Callaway, B. & Sant'Anna, P.H.C. (2021). "Difference-in-Differences with Multiple Time Periods." *Journal of Econometrics*, 225(2), 200–230.
- Sun, L. & Abraham, S. (2021). "Estimating Dynamic Treatment Effects in Event Studies with Heterogeneous Treatment Effects." *Journal of Econometrics*, 225(2), 175–199.
- de Chaisemartin, C. & D'Haultfoeuille, X. (2020). "Two-Way Fixed Effects Estimators with Heterogeneous Treatment Effects." *American Economic Review*, 110(9), 2964–2996.
- Roth, J., Sant'Anna, P.H.C., Bilinski, A. & Poe, J. (2023). "What's Trending in Difference-in-Differences?" *Journal of Econometrics*, 235(2), 2218–2244.
- Borusyak, K., Jaravel, X. & Spiess, J. (2024). "Revisiting Event Study Designs: Robust and Efficient Estimation." *Review of Economic Studies*.

### Abortion Law Economics
- Myers, C.K. (2021). "Measuring the Burden: The Effect of Travel Distance on Abortions and Births." *IZA Discussion Paper*.
- Lindo, J.M. & Pineda-Torres, M. (2021). "New Evidence on the Effects of Mandatory Waiting Periods for Abortion." *Journal of Health Economics*.
- Quast, T., Gonzalez, F. & Ulrich, R. (2017). "Health Insurance and Health Care among TRAP Laws."
- Dobkin, C. & Shabani-Niya, M. (2023). — economic effects of post-Dobbs restrictions

### Innovation and Labour Supply
- Bell, A., Chetty, R., Jaravel, X., Petkova, N. & Van Reenen, J. (2019). "Who Becomes an Inventor in America?" *Quarterly Journal of Economics*, 134(2), 647–713.
- Akcigit, U. & Grigsby, J. (2023). — inventor demographics and innovation
- Hsieh, C.T., Hurst, E., Jones, C.I. & Klenow, P.J. (2019). "The Allocation of Talent and U.S. Economic Growth." *Quarterly Journal of Economics*, 134(3), 1479–1524.

### Gender and Patents
- Toole, A.A., Devine, D., Jankowski, J. & Jones, C. (2020). "Progress and Potential: A Profile of Women Inventors on U.S. Patents." USPTO Economic Working Paper.
- Kahn, S. & Ginther, D.K. (2017). "Women and STEM." *NBER Working Paper* 23525.

---

## Stata Packages (Primary Analysis)

| Package | Purpose | Install |
|---------|---------|---------|
| `reghdfe` | TWFE with high-dimensional FE | `ssc install reghdfe` |
| `csdid` | Callaway-Sant'Anna estimator | `ssc install csdid` |
| `eventstudyinteract` | Sun-Abraham estimator | `ssc install eventstudyinteract` |
| `did2s` | Two-stage DiD (Gardner 2022) | `ssc install did2s` |
| `event_plot` | Event-study plots from csdid/es | `ssc install event_plot` |
| `estout` / `esttab` | Regression tables → LaTeX | `ssc install estout` |
| `outreg2` | Alternative table export | `ssc install outreg2` |
| `ftools` | Fast Stata tools (dependency) | `ssc install ftools` |
| `boottest` | Wild cluster bootstrap | `ssc install boottest` |

---

## Known Data Pitfalls

### Patent Data
1. **Truncation bias** — Patent applications filed in the last 1–2 years of the sample are systematically under-represented (not all are yet in PatentsView). Drop final 2 years or use truncation-corrected counts.
2. **Application vs. grant date** — Always use application (filing) date for the timing of innovation. Grant can lag by 2–5 years and introduces endogenous selection.
3. **Inventor gender** — Gender is imputed from first names; female identification is imprecise for ambiguous names. Use with caution; report imputation method.
4. **State assignment** — Use inventor's state at time of application; firms with multiple sites may record headquarters rather than inventor location. Check documentation.
5. **Technology classification** — IPC codes change over time; use CPC codes if comparing across long panels.

### Abortion Law Data
1. **Enactment vs. enforcement** — Laws can be enacted but immediately enjoined by courts. Use enforcement date.
2. **Dobbs timing** — June 24, 2022 is the SCOTUS decision; trigger law enforcement varied from immediate (e.g., Missouri: same day) to weeks/months later. Document by state.
3. **TRAP law heterogeneity** — "TRAP law" is an umbrella term. Distinguish: admitting privileges requirements, ambulatory surgical centre standards, physician-only requirements, medication abortion restrictions.
4. **Partial year treatment** — Laws enacted mid-year create a fractional treatment in that year. Be explicit about how this is handled (drop year? fractional indicator? assign to next year?).
