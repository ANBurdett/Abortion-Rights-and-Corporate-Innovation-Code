*******************************************************************************
* File:      99_run_all.do  -- FINAL RUN (20 Nov 2026)
* Purpose:   one command -> every main table (T1-T16), the main figures, Tables B7-B8 and Figure B4.
*            Run from code/ AFTER run_upstream.sh (raw -> PatentsView, Compustat, CRSP, state panels).
* Not here:  randomization inference (b03) and T5 / F2, run after the audit (Manos 20 Nov);
*            appendix B1-B6 and FB1-FB3 (later; B4 needs the new propensity-score match).
* Changes vs full_o2: T9 dropped, T10-T17 renumbered T9-T16; 2-year rule for inventors and incumbents
*            (build_inventor_panel.py, build_inventors_2yr.py); strict arrivals in appendix (Table B8, Figure B4);
*            T11 politics as Table 4; T13 without alphas (alphas = Table B7); US-only citations everywhere.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

* --- Build (raw-derived inputs from run_upstream.sh) ---------------------------
shell python3 "${pycode}/build_focal_exposure.py"      // treatment exposure by inventor residence
shell python3 "${pycode}/build_clean_controls.py"      // -5/+5 clean controls, option 2 (7 in-between never controls)
shell python3 "${pycode}/build_cites_us.py"            // US-only citations
shell python3 "${pycode}/build_cohort_dominant_state.py" // firm_cohort_state
do "${build}/MASTERFILE.do"                            // Compustat x patents x treatment
do "${build}/b01_trap_stack.do"                        // TRAP match and stacks
shell python3 "${pycode}/build_inventor_panel.py"      // inventor x year, one firm per inventor-year (from raw)
shell python3 "${pycode}/build_tenure.py"              // new arrivals (first year of a spell)
shell python3 "${pycode}/build_within_firm.py"         // T8 within firms (types of new arrivals)
shell python3 "${pycode}/build_inventors_2yr.py"       // 2-year rule: total, incumbents, strict arrivals (T7, T8)
shell python3 "${pycode}/build_filing_dates.py"        // filing dates, adoption-year newcomers (T7, T8, B9) - 23 Nov
shell python3 "${pycode}/build_bernstein_flows.py"     // newcomers, stayers, leavers in three-year windows (T7, T8, B9) - 23 Nov
shell python3 "${pycode}/build_bernstein_flows_post2.py"   // the same with a second post block g+3..g+5 (Figure B5) - 28 Nov
shell python3 "${pycode}/build_placebo_neighbours.py"  // placebo exposure, T5 Panel B
shell python3 "${pycode}/build_politics.py"            // politics exposure (T11)
shell python3 "${pycode}/build_tech_domains_us.py"     // T6 domains
shell python3 "${pycode}/build_berg_exposure.py"       // spillover exposure (T9)
shell python3 "${pycode}/build_rd_capital.py"          // R&D capital and R&D/sales split (T12, T13, B7)
shell python3 "${pycode}/build_other_laws.py"          // other conservative laws, state x year (T10 inputs)
shell python3 "${pycode}/build_law_inputs.py"          // per-law inputs for the joint stack (T10)
do "${build}/b09_law_stacks.do"                        // one matched stack per law (T10)
shell python3 "${pycode}/build_overlap_exposure.py"   // firm exposure to the other laws by year (Table B9) - 28 Nov
shell python3 "${pycode}/build_bernstein_flows_laws.py"   // newcomers in three-year blocks per law stack (T10) - 27 Nov
do "${build}/b04_trap_alpha.do"                        // monthly returns and grouped alphas (T15, B7)
shell python3 "${pycode}/build_calendar_time.py"       // calendar-time portfolios (T14)

* --- Section 3: data ----------------------------------------------------------
do "${code}/t01_trap_laws.do"
do "${code}/tA2_trap_coding.do"                     // appendix Table A2, coding comparison
do "${code}/t02_trap_summary.do"
do "${code}/t03_trap_correlations.do"
* --- Section 4: main results -------------------------------------------------
do "${code}/t04_trap_main.do"
do "${esfig}/f01_trap_main_es.do"
do "${code}/t06_trap_tech_domains.do"
do "${code}/t07_trap_mechanism.do"
* do "${esfig}/f03_trap_mechanism_es.do"   // Manos 2026-11-27: yearly inventor figure dropped with Table 7 columns (1)-(2)
do "${esfig}/f04_trap_flows_es.do"
do "${code}/t08_trap_within_firm.do"
do "${esfig}/f05_trap_within_firm_es.do"
do "${code}/t09_trap_spillovers.do"
do "${code}/t10_trap_other_laws.do"
do "${code}/t11_trap_politics.do"
* --- Section 5: additional analysis -------------------------------------------
do "${code}/t12_trap_efficiency.do"
do "${code}/t13_trap_rd_intensity.do"
do "${code}/t14_trap_calendar.do"
do "${code}/t15_trap_alpha_did.do"
do "${code}/tB7_trap_all_newcomers.do"   // all newcomers, experienced, inexperienced (merged old B7 + B8) - 28 Nov
shell python3 "${pycode}/build_stayers_wf.py"        // stayers within firms, patents and citations (Table B9) - 27 Nov
do "${code}/tB8_trap_stayers.do"
do "${code}/tB9_trap_overlap.do"   // TRAP stacks with exposure to the other laws - 28 Nov
do "${code}/tB10_trap_rd_alpha.do"

* --- Appendix: first stage, wild bootstrap, propensity score (Manos 20 Nov) -----------
shell python3 "${pycode}/build_guttmacher.py"         // Guttmacher facilities, from the raw reports
do "${code}/tA3_trap_first_stage.do"
do "${code}/tB1_trap_wild_bootstrap.do"
do "${esfig}/fB1_trap_pscore.do"

* --- Appendix: headquarters state and patent value (Manos 20 Nov) ----------------------
do "${build}/b02_trap_stack_hq.do"
do "${code}/tB5_trap_hq.do"
shell python3 "${pycode}/build_value_filing.py"
do "${code}/tB6_trap_value.do"
do "${esfig}/fB4_trap_value_es.do"
do "${esfig}/fB5_trap_newcomers_post2_es.do"

* --- Appendix: no controls (P5 match, Manos 20 Nov) --------------------------------
do "${build}/b01c_trap_stack_caliper.do"
do "${code}/tB2_trap_controls.do"
do "${esfig}/fB2_trap_controls_es.do"

* --- Appendix: five in-between states as controls in their clean cohorts (Manos 20 Nov) ---
shell python3 "${pycode}/build_clean_controls_inbetween.py"
do "${build}/b01i_trap_stack_inbetween.do" ib5
do "${code}/tB3_trap_inbetween5.do"
do "${esfig}/fB3_trap_inbetween5_es.do"

* --- Appendix: other treatment cutoffs, 5 10 15 20 30% (Table B4, Manos 27 Nov) ------
do "${build}/MASTERFILE_cutoff.do" 05
do "${build}/b01k_trap_stack_cutoff.do" 05
do "${build}/MASTERFILE_cutoff.do" 10
do "${build}/b01k_trap_stack_cutoff.do" 10
do "${build}/MASTERFILE_cutoff.do" 15
do "${build}/b01k_trap_stack_cutoff.do" 15
do "${build}/MASTERFILE_cutoff.do" 20
do "${build}/b01k_trap_stack_cutoff.do" 20
do "${build}/MASTERFILE_cutoff.do" 30
do "${build}/b01k_trap_stack_cutoff.do" 30
do "${code}/tB4_trap_cutoff.do"

* --- Section 6: Dobbs ----------------------------------------------------------
shell python3 "${pycode}/uspto/build_pg12_firm.py"     // assignee -> permno link and pre-grant panels
do "${build}/b08_dobbs_panel.do"
shell python3 "${pycode}/build_dobbs_inventors.py"
shell python3 "${pycode}/build_covid_state.py"
shell python3 "${pycode}/build_dobbs_stack.py"
do "${code}/t16_dobbs.do"
do "${esfig}/f08_dobbs_es.do"

display as result "=== FINAL RUN DONE ==="
