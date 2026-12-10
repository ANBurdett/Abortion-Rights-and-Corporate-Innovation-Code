*******************************************************************************
* fB2_trap_controls_es.do -- FIGURE B2, event studies of Table B4.
* Produces:  fig_B2_trap_controls_es.pdf/.png (via plot_es.py), .csv
*            Panel A patents above Panel B citations (as Figure B3), no controls.
*            Binary (blue) and continuous (orange) in each.
* Design:    as tB2_trap_controls.do (caliper-matched stack, Firm x Cohort and
*            Year x Cohort FE only), with treated x 1(t = k) (binary) or
*            dose x 1(t = k) (continuous), k = t-5..t+5, base t-1. 4 regressions.
* Input:     ${data}/trap_stack_caliper.dta (build/b01c_trap_stack_caliper.do)
* Was:       3 x 2 grid on trap_stack.dta (no controls, state controls, industry FE);
*            kept as backup/event_study_figures/fB2_trap_controls_es_6panel_14nov.do.
* Manos 2026-11-14: any no-controls specification uses the caliper match.
* Manos 2026-11-15: B2 = the no-controls version only.
* Manos 2026-11-23: panels stacked vertically, as Figure B3 (plot_es.py).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
set processors 2

use "${data}/trap_stack_caliper.dta", clear
global EV  lag5 lag4 lag3 lag2 lead0 lead1 lead2 lead3 lead4 lead5
global CEV c_m5 c_m4 c_m3 c_m2 c_p0 c_p1 c_p2 c_p3 c_p4 c_p5
local K -5 -4 -3 -2 0 1 2 3 4 5

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_B2_trap_controls_es.dta", replace

*==================== NO CONTROLS ====================
ppmlhdfe patents $EV, absorb(permno#_cohort year#_cohort) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $EV
   post `h' ("Panel A: Patents") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe patents $CEV, absorb(permno#_cohort year#_cohort) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $CEV
   post `h' ("Panel A: Patents") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe cites5yr $EV, absorb(permno#_cohort year#_cohort) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $EV
   post `h' ("Panel B: Citations") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe cites5yr $CEV, absorb(permno#_cohort year#_cohort) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $CEV
   post `h' ("Panel B: Citations") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}

postclose `h'

*==================== OUTPUT ====================
use "${figures}/fig_B2_trap_controls_es.dta", clear
export delimited using "${figures}/fig_B2_trap_controls_es.csv", replace
erase "${figures}/fig_B2_trap_controls_es.dta"
shell python3 "${esfig}/plot_es.py" "${figures}/fig_B2_trap_controls_es.csv" "${figures}/fig_B2_trap_controls_es"
