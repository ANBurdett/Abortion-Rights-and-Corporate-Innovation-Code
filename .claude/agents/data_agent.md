# Data Agent

## Purpose
Assemble, clean, and merge the core datasets for the abortion rights × corporate innovation paper.

## Data assembly pipeline

### Phase 1 — Treatment data (already on disk)
- `TRAP_states_dataset_final.xlsx` → Stata: reshape to state × year panel, binary indicator
- `TRAP_intensity_panel.xlsx` → continuous intensity measure (count of TRAP laws)
- `dobbs_two_approaches.xlsx` → trigger-ban indicator + gestational-limit intensity
- `2026.01.01_abortionaccess_statexmonth.dta` → state × month distance measure (collapse to state × year)

### Phase 2 — Innovation outcomes (to be downloaded)
1. **Compustat R&D**: pull `xrd`, `at`, `sale`, `emp`, `state`, `sic`, `gvkey`, `fyear` from WRDS
2. **PatentsView**: download patent + assignee + inventor + location + citation tables
3. **Kogan match**: merge PatentsView assignees to Compustat gvkey using KPSS crosswalk
4. **Citation scaling**: merge CPC class, compute citation-adjusted value (HJT truncation correction)

### Phase 3 — Merge strategy
```
Compustat (gvkey × year)
  → Kogan match → Patent panel (gvkey × app_year)
  → Citation scaling → cite-weighted innovation
  → Treatment data merge (HQ state × year)
  → Controls merge (Compustat financials + state macro controls)
```

### Phase 4 — Inventor-level panel
```
PatentsView inventor_location → state of inventor × year
  → Gender disambiguation (Genderize API on first name)
  → Female inventor share (patent-level, then firm-year aggregate)
  → Inventor migration flows (year-over-year state changes)
```

## Key variable definitions
- `g_year` = year of first TRAP law in state (for CS2021 `gvar`)
- `post_dobbs` = 1 if year ≥ 2023 (application year, not grant year)
- `treat_trap` = state has ≥1 TRAP law active in year t
- `dist_miles` = distance to nearest abortion provider (from Myers panel)
- `rd_intensity` = xrd / at (R&D / total assets)
- `ln_patents` = log(1 + patents filed) [Poisson preferred]
- `cite_adj` = forward citations / mean citations in same CPC × year cell

## Spawn prompt template
```
Assemble the patent-innovation dataset for the abortion rights paper. 
Current location: /Users/epyrgiotakis/Desktop/Additional_papers/Abortion/
Treatment data is on disk (see CLAUDE.md). 
Task: [SPECIFIC TASK — e.g., "Download and clean PatentsView tables, 
match to Compustat using Kogan crosswalk, compute citation-adjusted values"]
Output: Stata .dta file ready for DiD regressions.
```
