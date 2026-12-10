# /did-check

Audit the DiD specification for common pitfalls before running regressions.

## Pre-estimation checklist

### 1. Parallel trends
- [ ] Plot raw outcome trends for treated vs. control groups pre-treatment
- [ ] Run event study: check coefficients for leads (pre-period) are near zero
- [ ] For TRAP: use Callaway-Sant'Anna with `anticipation=0` first, then `anticipation=1`
- [ ] Pretrends test: Roth (2022) sensitivity analysis

### 2. Staggered treatment (TRAP laws)
- [ ] Do NOT use two-way fixed effects (TWFE) as primary — it is biased with heterogeneous effects
- [ ] Primary: Callaway & Sant'Anna (2021) — `csdid` in Stata, `did` package in R
- [ ] Robustness: Borusyak, Jaravel, Spiess (2021) — `did_imputation` in Stata
- [ ] Check: Sun & Abraham (2021) — `eventstudyinteract` in Stata
- [ ] Report: Goodman-Bacon decomposition to diagnose TWFE bias magnitude

### 3. Control group
- [ ] "Never treated" preferred over "not yet treated" as clean control
- [ ] Check: are control states absorbing treated workers/inventors post-treatment? (spillovers)
- [ ] Placebo: re-run with fake treatment date 3 years earlier

### 4. Standard errors
- [ ] Cluster at state level (treatment assignment level)
- [ ] For firm-level regressions: two-way cluster (firm + state)?
- [ ] Wild cluster bootstrap if few clusters (<30 states treated)

### 5. DOBBS-specific
- [ ] Treatment assignment: trigger-ban states vs. others (at June 2022)
- [ ] Partial treatment: states with gestational limits (6-week, 12-week) — define treatment intensity
- [ ] Drop ambiguous states (blocked bans, court challenges) or run robustness excluding them
- [ ] Placebo date: re-run as if DOBBS happened in June 2020

### 6. Outcome-specific notes
- **R&D (Compustat):** Use 3-year moving average to smooth lumpiness; take logs
- **Patents:** Use Poisson QMLE (count outcome with zeros); do not log(1+patents)
- **Citations:** Heavy right skew — winsorize at 99th percentile; report raw + winsorized
- **Inventor count:** Poisson; check for zeros in small states

### 7. Robustness battery
- [ ] Synthetic DiD (Arkhangelsky et al. 2021) — `sdid` package
- [ ] Add state-level time-varying controls (GDP, unemployment, political party of governor)
- [ ] Heterogeneity: by industry (pharma/biotech vs. other), by firm size, by female workforce share
- [ ] Exclude states bordering treated states (spillover test)

## Quick Stata snippet (Callaway-Sant'Anna)
```stata
* Install: ssc install csdid, replace
csdid outcome_var controls, ivar(firm_id) tvar(year) gvar(first_treatment_year) ///
    method(dripw) cluster(state) agg(event)
csdid_plot, style(rspike)
```
