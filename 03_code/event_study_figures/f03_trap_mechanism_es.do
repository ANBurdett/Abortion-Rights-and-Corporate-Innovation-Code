*******************************************************************************
* f03_trap_mechanism_es.do -- FIGURE 3, event studies of Table 7 columns (1)-(2).
* Produces:  fig_03_trap_mechanism_es.pdf/.png (via plot_es_grid.py), .csv
*            Panel A inventors, Panel B patents per inventor, side by side.
*            Binary treatment (blue) and continuous dose (orange) in each panel.
* Design:    as t07_trap_mechanism.do columns (1)-(2), with treated x 1(t = k) (binary) or
*            dose x 1(t = k) (continuous), k = t-5..t+5, base t-1. 4 regressions.
* Input:     ${data}/trap_stack.dta, ${data}/incumbents_cohort.dta
* Was:       Panels A-E (inventors, patents per inventor, new arrivals, incumbents, triple);
*            old file in backup/nov23_before_bernstein.
* Manos 2026-11-19/20: 2-year rule (build_inventors_2yr.py); patents per inventor by Poisson with exposure.
* Manos 2026-11-23: yearly panels only; the window outcomes of Table 7 are Figure 4.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

use "${data}/trap_stack.dta", clear
merge 1:1 permno year _cohort using "${data}/incumbents_cohort.dta", keep(master match) keepusing(ten_tot) nogen
replace ten_tot = 0 if missing(ten_tot)
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit
global EV  lag5 lag4 lag3 lag2 lead0 lead1 lead2 lead3 lead4 lead5
global CEV c_m5 c_m4 c_m3 c_m2 c_p0 c_p1 c_p2 c_p3 c_p4 c_p5
local K -5 -4 -3 -2 0 1 2 3 4 5

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_03_trap_mechanism_es.dta", replace
ppmlhdfe ten_tot $EV, absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $EV
   post `h' ("Panel A: Inventors") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe ten_tot $CEV, absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $CEV
   post `h' ("Panel A: Inventors") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe patents $EV if ten_tot > 0, exposure(ten_tot) absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $EV
   post `h' ("Panel B: Patents per inventor") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe patents $CEV if ten_tot > 0, exposure(ten_tot) absorb(permno#_cohort year#_cohort $absF) cluster(st)
forvalues i = 1/10 {
   local v : word `i' of $CEV
   post `h' ("Panel B: Patents per inventor") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
postclose `h'

*==================== OUTPUT ====================
use "${figures}/fig_03_trap_mechanism_es.dta", clear
export delimited using "${figures}/fig_03_trap_mechanism_es.csv", replace
erase "${figures}/fig_03_trap_mechanism_es.dta"
shell python3 "${esfig}/plot_es_grid.py" "${figures}/fig_03_trap_mechanism_es.csv" "${figures}/fig_03_trap_mechanism_es"
