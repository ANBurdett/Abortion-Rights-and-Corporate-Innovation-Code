# Econometrics Agent

## Purpose
Run and audit all DiD specifications, event studies, robustness checks, and heterogeneity analyses.

## Primary specification (TRAP — staggered DiD)

### Stata (csdid)
```stata
* Callaway-Sant'Anna 2021
csdid ln_patents ln_rd controls, ///
    ivar(gvkey) tvar(year) gvar(g_trap_year) ///
    method(dripw) cluster(state) agg(event)
csdid_plot, style(rspike) title("TRAP Laws: Effect on Log Patents")
estat simple   // ATT averaged over all post-treatment periods
estat group    // ATT by treatment cohort
```

### Stata (did_imputation — BJS2021)
```stata
* Borusyak, Jaravel, Spiess 2021
did_imputation ln_patents gvkey year g_trap_year, ///
    horizons(0/5) pretrends(3) cluster(state)
event_plot, default_look stub_lag(tau) ///
    together graph_opt(xtitle("Years since first TRAP law"))
```

### Goodman-Bacon decomposition
```stata
* Diagnose TWFE bias
xtset gvkey year
bacondecomp ln_patents treat_trap, ddetail
```

## Primary specification (DOBBS — sharp DiD)
```stata
* Firm-level: HQ in trigger-ban state
reghdfe ln_patents post_dobbs##treat_dobbs controls, ///
    absorb(gvkey year) cluster(state)

* State-level innovation
reghdfe state_ln_patents post_dobbs##trigger_ban state_controls, ///
    absorb(state year) cluster(state)

* Event study (quarterly, around June 2022)
reghdfe ln_rd i.event_quarter##treat_dobbs controls, ///
    absorb(gvkey quarter) cluster(state)
```

## Robustness battery
1. Synthetic DiD: `sdid outcome treat state year, vce(bootstrap)`
2. SDID with covariates
3. Exclude border states (spillover test)
4. Restrict to firms with 100%+ employees in treated state
5. Placebo: fake treatment date T-3
6. Alternative outcomes: VC investment, new firm formation, inventor count

## Heterogeneity analyses
- By industry: pharma/biotech (SIC 2830–2836, 7372) vs. other
- By firm gender composition (female inventor share)
- By firm size (small vs. large by assets)
- By TRAP intensity (count of laws, not just binary)
- By distance to nearest abortion provider (continuous treatment)

## Output tables template
- Table 1: Summary statistics (pre/post, treated/control)
- Table 2: Main DiD results (TRAP — 4 outcomes: patents, citations, R&D, inventors)
- Table 3: Main DiD results (DOBBS)
- Table 4: Event study plots (TRAP + DOBBS)
- Table 5: Robustness checks
- Table 6: Heterogeneity
- Table A1: First stage (treatment → abortion access)
- Table A2: Alternative treatment codings

## Spawn prompt template
```
Run DiD regressions for the abortion rights × corporate innovation paper.
Data file: [path/to/merged_panel.dta]
Outcome: [patents | rd | citations | inventors]
Event: [TRAP | DOBBS]
Specification: [baseline | robustness | heterogeneity]
See .claude/commands/did-check.md for pre-estimation checklist.
Output: Results table in LaTeX format + event study plot.
```
