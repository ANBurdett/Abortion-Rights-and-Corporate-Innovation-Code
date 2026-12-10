# Identification Strategy

*Abortion Rights & Corporate Innovation — Pyrgiotakis & Burdett*

---

## Event 1: DOBBS (June 24, 2022)

**Variation:** SCOTUS overturned Roe v. Wade; triggered automatic bans in 14 "trigger-ban" states. Sharp national shock, differential state implementation.

**Exogeneity argument:** Decision timing driven by Supreme Court composition, not state economic conditions. Trigger-ban status was written into law years prior — predeterminate.

**Primary estimator:** Event study + DiD; firm FE + year FE; compare trigger-ban vs. non-ban states.

**Treatment variables:**
- Binary: trigger-ban state indicator (from `dobbs_two_approaches.xlsx`)
- Continuous (preferred): ∆distance to nearest abortion provider = mean(distance post-DOBBS) − mean(distance pre-DOBBS), from Myers state × month panel
- County-level: firm HQ zip → county FIPS (HUD crosswalk) → county × month distance (Myers county panel)

**Robustness:** Synthetic DiD; exclude near-ban states (partial restrictions) from control; placebo date June 2020.

**Key limitation:** Post-period only 4 years — patent data truncated. Lead with R&D expenditure and inventor mobility as primary outcomes.

---

## Event 2: TRAP Laws (1990–2017)

**Variation:** Staggered state adoption of Targeted Regulation of Abortion Provider laws. Supply-side clinic restrictions; adoption dates vary across states and decades.

**Exogeneity argument:** State adoption is plausibly uncorrelated with firm-level innovation conditional on state × time FE. TRAP laws target clinics, not firms.

**Primary estimator:** Callaway-Sant'Anna (2021) — avoids bad comparisons in staggered DiD with heterogeneous treatment timing. `csdid` in Stata.

**Robustness estimators:** Borusyak-Jaravel-Spiess (2021) `did_imputation`; Synthetic DiD; Sun-Abraham (2021); Goodman-Bacon decomposition to diagnose TWFE bias.

**Treatment variables:**
- Binary: state has ≥1 TRAP law active in year t (Austin-Harper coding, `TRAP_states_dataset_final.xlsx`)
- Continuous: TRAP intensity count (`TRAP_intensity_panel.xlsx`)
- Alternative coding: Gardner (JHE 2024) — run both, report both

**Standard errors:** Clustered at state level throughout. Wild cluster bootstrap if <30 treated clusters.

---

## Primary Treatment Variable (Both Events): Inventor-Weighted Intensity

Instead of binary HQ-state treatment:

```stata
* Share of firm's inventors in ban/TRAP states (from PatentsView addresses)
bysort gvkey fyear: gen treat_intensity = n_inventors_in_treated / n_inventors_total
```

This is the preferred main specification. Absorbs geographic heterogeneity. Robustness: restrict to firms with inventor HHI > 0.80 (geographically concentrated).

---

## Key Identification Threats and Solutions

| Threat | Solution | Status |
|---|---|---|
| Patent/citation truncation | Lead with R&D expenditure + inventor mobility | Designed |
| DOBBS post-period short | R&D as primary short-run outcome | Designed |
| State-level confounders | Time-varying state controls; state × time FE | Designed |
| Firm sorting into states | Inventor-level treatment by address | Needs PatentsView |
| TRAP coding ambiguity | Both Austin-Harper and Gardner codings | Both on disk |
| Staggered DiD bias | CS2021 primary; BJS robustness | Designed |
| **M&A contamination** | Drop `aqc/at > 5%`; organic patents only; `xrd` is immune | Needs Compustat |
| **Multistate firm misassignment** | Inventor-weighted intensity (primary); HHI > 0.80 (robustness) | Needs PatentsView |
| Parallel trends violation | Pre-trend event study plots; Roth (2022) sensitivity | Designed |
| Spillovers to control states | Exclude border states in robustness | Designed |

---

## Cleanest Specification

**State-year inventor outflow analysis** is immune to both main contamination concerns:
- M&A does not move an inventor's residential address
- Treatment is by inventor location, not firm HQ

Use in mechanism section as anchor: "Our most credible estimate uses state-year inventor outflows, which are immune to M&A contamination and multistate firm misclassification."

---

## Estimation Code

### TRAP — Callaway-Sant'Anna
```stata
csdid outcome_var controls, ///
    ivar(gvkey) tvar(fyear) gvar(g_trap_year) ///
    method(dripw) cluster(state) agg(event)
csdid_plot, style(rspike)
estat simple
estat group
```

### TRAP — BJS Robustness
```stata
did_imputation outcome_var gvkey fyear g_trap_year, ///
    horizons(0/5) pretrends(3) cluster(state)
event_plot, default_look stub_lag(tau)
```

### DOBBS — Event Study
```stata
reghdfe outcome_var i.event_time##treat_dobbs controls, ///
    absorb(gvkey fyear) cluster(state)
```

### DOBBS — Continuous Treatment (∆distance)
```stata
reghdfe outcome_var c.delta_dist##c.post controls, ///
    absorb(gvkey fyear) cluster(state)
```

### Goodman-Bacon Decomposition
```stata
bacondecomp outcome_var treat_trap, ddetail
```
