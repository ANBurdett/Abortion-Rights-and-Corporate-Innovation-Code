*******************************************************************************
* fB3_trap_inbetween5_es.do -- FIGURE B3, event studies of Table B5.
* Design:    f01_trap_main_es.do line for line on ${data}/trap_stack_ib5.dta (AL AR KS OK SD back in their clean cohorts; NC ID never (Table B5)).
* Manos 2026-11-20.
* Manos 2026-11-20: appendix renumbered, was Figure B5.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

use "${data}/trap_stack_ib5.dta", clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit
global EV  lag5 lag4 lag3 lag2 lead0 lead1 lead2 lead3 lead4 lead5
global CEV c_m5 c_m4 c_m3 c_m2 c_p0 c_p1 c_p2 c_p3 c_p4 c_p5
local K -5 -4 -3 -2 0 1 2 3 4 5

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_B3_trap_inbetween5_es.dta", replace

ppmlhdfe patents $EV, absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $EV
   post `h' ("Panel A: Patents") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe patents $CEV, absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $CEV
   post `h' ("Panel A: Patents") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe cites5yr $EV, absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $EV
   post `h' ("Panel B: Citations") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe cites5yr $CEV, absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $CEV
   post `h' ("Panel B: Citations") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
postclose `h'

*==================== OUTPUT ====================
use "${figures}/fig_B3_trap_inbetween5_es.dta", clear
export delimited using "${figures}/fig_B3_trap_inbetween5_es.csv", replace
erase "${figures}/fig_B3_trap_inbetween5_es.dta"
shell python3 "${esfig}/plot_es.py" "${figures}/fig_B3_trap_inbetween5_es.csv" "${figures}/fig_B3_trap_inbetween5_es"
