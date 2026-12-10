*******************************************************************************
* fB4_trap_value_es.do -- FIGURE B4, event study of Table B7.
* Produces:  fig_B4_trap_value_es.pdf/.png (via plot_es.py), .csv
*            One panel: patent value, binary (blue) and continuous (orange).
* Design:    as tB5_trap_value.do, with treated x 1(t = k) (binary) or dose x 1(t = k)
*            (continuous), k = t-5..t+5, base t-1. 2 regressions, one per line.
* Input:     ${data}/trap_stack.dta, ${data}/value_filing_firmyear.dta
* Was:       03_code/scratch_value/value_pp.do (6 Nov 2026).
* Manos 2026-11-20: value of the US-inventor patents of Table 4 only (build_value_filing.py).
* Manos 2026-11-20: appendix renumbered, was Figure B3.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

use "${data}/trap_stack.dta", clear
merge m:1 permno year using "${data}/value_filing_firmyear.dta", keep(master match) nogen keepusing(val_f)
replace val_f = 0 if missing(val_f)
winsor2 val_f, cuts(1 99) replace
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit
global EV  lag5 lag4 lag3 lag2 lead0 lead1 lead2 lead3 lead4 lead5
global CEV c_m5 c_m4 c_m3 c_m2 c_p0 c_p1 c_p2 c_p3 c_p4 c_p5
local K -5 -4 -3 -2 0 1 2 3 4 5

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_B4_trap_value_es.dta", replace
ppmlhdfe val_f $EV, absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $EV
   post `h' (" ") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe val_f $CEV, absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $CEV
   post `h' (" ") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
postclose `h'

*==================== OUTPUT ====================
use "${figures}/fig_B4_trap_value_es.dta", clear
export delimited using "${figures}/fig_B4_trap_value_es.csv", replace
erase "${figures}/fig_B4_trap_value_es.dta"
shell python3 "${esfig}/plot_es.py" "${figures}/fig_B4_trap_value_es.csv" "${figures}/fig_B4_trap_value_es" 95 tall
