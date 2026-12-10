*******************************************************************************
* f01_trap_main_es.do -- FIGURE 1, event studies of Table 4.
* Produces:  fig_01_trap_main_es.pdf/.png (via plot_es.py), fig_01_trap_main_es.csv
*            Panel A patents, Panel B citations; binary and continuous in each.
* Design:    as t04_trap_main.do, with the treatment replaced by event-time
*            indicators t-5..t+5, base t-1. Binary treated x 1(t = k);
*            continuous dose x 1(t = k). 4 regressions, one per line.
* Input:     ${data}/trap_stack.dta
* Was:       TRAP_v2.do models iep2, iec2, cep2, cec2.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

use "${data}/trap_stack.dta", clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit
global EV  lag5 lag4 lag3 lag2 lead0 lead1 lead2 lead3 lead4 lead5
global CEV c_m5 c_m4 c_m3 c_m2 c_p0 c_p1 c_p2 c_p3 c_p4 c_p5
local K -5 -4 -3 -2 0 1 2 3 4 5

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_01_trap_main_es.dta", replace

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
use "${figures}/fig_01_trap_main_es.dta", clear
export delimited using "${figures}/fig_01_trap_main_es.csv", replace
erase "${figures}/fig_01_trap_main_es.dta"
shell python3 "${esfig}/plot_es.py" "${figures}/fig_01_trap_main_es.csv" "${figures}/fig_01_trap_main_es"
