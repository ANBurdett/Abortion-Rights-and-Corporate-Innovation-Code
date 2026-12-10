**Tidy-up 1 Dec 2026.** Folders moved, nothing deleted: `backup/` → `archive/backups_nov2026/`, `dropped/` → `archive/dropped_nov2026/`, `archive_20nov2026/` → `archive/snapshot_20nov2026/`, `archive_23nov2026/` → `archive/snapshot_23nov2026/`, loose logs → `archive/logs_loose_1dec2026/`. Header comments in the do-files that say "old file in backup/" now mean `archive/backups_nov2026/`. No executable path changed.

# 03_code — current code (promoted 23 Nov 2026)

**Current as of 23 Nov 2026.** `99_run_all.do` reproduces every table and figure of `05_paper/paper_23nov2026`
(`run_final.sh` runs it and stops on the first error). Everything below the line is the older history of this folder.

25 Nov 2026 (Manos): appendix renumbered. Appendix A "Data and treatment" = A1 variables, A2 coding
(`tA2_trap_coding.do`, was tB1), A3 abortion facilities (`tA3_trap_first_stage.do`, was tB2). Appendix B "Additional
results" = old B3-B10 renumbered B1-B8: tB1 wild bootstrap, tB2 no controls, tB3 in-between, tB4 HQ, tB5 value,
tB6 newcomer types, tB7 all newcomers, tB8 R&D alphas. Do-files, 04_output/tables and paper Tables/ renamed alike;
contents unchanged. Old copies: `archive/backups_nov2026/appendix_renumber_25nov2026/`. Table numbers in the 23 Nov notes below are the old ones.

23 Nov 2026 changes (Manos), audited (clean rebuild identical; independent recount 0 mismatches):
- `build_python/build_filing_dates.py` -> `02_data/03_processed/inventor_firm_filing_date.parquet` (filing date by inventor-firm-year).
- `build_python/build_bernstein_flows.py` -> `bernstein_flows_firm.dta`, `bernstein_flows_wf.dta` (newcomers, stayers, leavers
  in three-year blocks -6..-4, -3..-1, 0..+2; Bernstein 2015, blocks as Brav et al. 2018; adoption-year newcomers from the law date).
- `t07_trap_mechanism.do` Table 7: inventors, patents per inventor (yearly) + newcomers, stayers, leavers, share (blocks).
- `t08_trap_within_firm.do` Table 8: the same within firms + female, male, female - male.
- `t13_trap_rd_intensity.do` Table 13: patents, citations, newcomers by R&D intensity, binary and continuous.
- `tB6_trap_newcomer_types.do` (B8, types, yearly), `tB7_trap_all_newcomers.do` (B9, all newcomers), `tB8_trap_rd_alpha.do` (B10, was tB9).
- Figures: `f03` (inventors, patents per inventor), new `f04_trap_flows_es.do`, `f05` (within firms, 6 panels); `plot_es_windows.py`.
- Dropped: Table B8 strict arrivals and Figure B5 (`tB8_trap_strict_arrivals.do`, `fB5_trap_strict_es.do`).
- Old versions of every replaced file: `archive/snapshot_23nov2026/` (outputs in `04_output/archive_23nov2026/`).

---

# 03_code/new_14nov — candidate do-files for the November paper (TEMPORARY)

Built 14 Nov 2026 from the audited rerun (`archive/nov2026_scratch/rerun_8nov/audit_13nov/code`).
Nothing in the kept `03_code/` files has been changed. This folder replaces them only when Manos says go.

## Status
- Audited 13–14 Nov 2026. A one-command run of `99_run_all.do` on fresh data gave 0 errors, and every table was identical to the audit outputs.
- Table numbers follow the paper (14 Nov numbering):

| File | Paper | Was |
|---|---|---|
| t01–t09 | Tables 1–9 | same |
| t10_trap_spillovers.do | Table 10, 4.3 spillovers (Berg et al. 2021) | tX_trap_berg_spillovers |
| t11_trap_other_laws.do | Table 11, 4.3 confounding events | tB8 |
| t12_trap_politics.do | Table 12, 4.3 state politics | tB9 |
| t13_trap_efficiency.do | Table 13, 5.1 | tE1 |
| t14_trap_rd_intensity.do | Table 14, 5.2 | tE2 |
| t15_trap_calendar.do | Table 15, 5.3 calendar-time | new 14 Nov |
| t16_trap_alpha_did.do | Table 16, 5.3 alpha DiD | t12 |
| t17_dobbs.do | Table 17, Dobbs (window −3..+2) | t14 |
| tB1–tB6 | Appendix B1–B6 | same |
| archive/backups_nov2026/ | not in the paper: product markets, alpha means, delisting, Bessembinder–Zhang, f06, f07, b05–b07 | |

## Changes on 14 Nov (on top of the 13 Nov audit)
- T5 Panel C and Figure 2: states and dates are permuted across the 42 non-always-treated states (`all42`), and the p-value is the one-sided share of placebo **t-statistics** at or below the actual one (MacKinnon & Webb 2020): 0.068 / 0.018 / 0.075 / 0.064.
- T15 calendar-time table is now pipeline code (`build_python/build_calendar_time.py` + `t15_trap_calendar.do`).
- T17 Dobbs window is −3..+2.
- Table notes:
  - The control-row label is "Firm and state controls".
  - The T4 note gives the matching, the clean-control rule ("less than 25%") and the state controls.
  - The T1 note says Arizona and Nebraska are dated by Jones & Pineda-Torres.
  - Winsorizing is no longer mentioned in the T10 and T13 notes.
  - "t−1" is replaced by "the year before adoption".
  - T11 cites CSPP as grossmann2021; T12 cites caughey2018 (the source the CSPP codebook gives for `policyeconlib_est`).
- `build_ri_draws.py` and `build_ri_elig.py` take a mode (timing | all42 | region).

## Before promotion
- **Paths.** `00_globals.do` and `build_python/paths.py` point to the session scratchpad data (`.../scratchpad/audit13/data`). That data must be copied to `02_data/03_processed/` and the paths repointed.
- **TRAP spreadsheet.** The corrected sheet (`${data}/treat`) must be saved as a coded file.
- **CRSP cut.** It must become a build step.
- **RI.** `b03` is not in `99_run_all.do` (about 2 hours on 14 workers; the commands are in the run-all comments).

## 14 Nov overnight results
- Note reruns (17 tables): 0 errors, and every number is identical to the tables before the rerun. Only notes and labels changed.
- Region RI (states and dates permuted within Census region, 1,000 draws, rep 0 = T4). One-sided p-values:

| | Patents (bin) | Citations (bin) | Patents (cont) | Citations (cont) |
|---|---|---|---|---|
| Dates only, t | 0.098 | 0.005 | 0.103 | 0.032 |
| States and dates (T5), t | 0.068 | 0.018 | 0.075 | 0.064 |
| Within region, t | 0.094 | 0.014 | 0.104 | 0.046 |
| Within region, coefficient | 0.085 | 0.099 | 0.108 | 0.091 |

  T5 is not changed.
- Caliper check (0.2 SD of the logit, scratch only): 193 of 357 treated firms are kept (46% lost). T4 with the caliper: −0.377*** / −0.446*** / −0.342* / −0.421**. The paper's 3.3 sentence is updated to 46%.
- Paper: `05_paper/paper_nov2026/`, zip `05_paper/paper_nov2026_14nov_v14.zip`. v13 is kept.

## 15 Nov 2026: B4 and FB2 = no controls only, caliper match
- New build `build/b01c_trap_stack_caliper.do` → `${data}/trap_stack_caliper.dta` (b01 line for line, plus a caliper of 0.2 SD of the logit index; 193 of 357 treated kept). Added to `99_run_all.do` after b01.
- `tB2_trap_controls.do`: 2 columns (patents, citations) × 2 panels, Firm × Cohort and Year × Cohort FE only. Binary −0.522*** / −0.481***, continuous −0.638** / −0.625**; N 11,571 / 11,418.
- `fB2_trap_controls_es.do`: 1 × 2 grid (patents, citations), binary and continuous. Leads: largest t = 1.77 (citations, binary, t−4); none significant at 5%.
- The old six-column B4 and 3 × 2 FB2 are in `archive/backups_nov2026/` (code) and `output/backup_6col_14nov/` (outputs).
- Run on the 9 Nov data copy (`archive/.../rerun_data_copy_9nov`), through a temporary globals file; `trap_stack.dta` rebuilt from it matches the copy (cf, all match).
