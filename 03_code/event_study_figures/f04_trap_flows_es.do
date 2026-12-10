*******************************************************************************
* f04_trap_flows_es.do -- FIGURE 4, event studies of Table 7 columns (3)-(6).
* Produces:  fig_04_trap_flows_es.pdf/.png (via plot_es_windows.py), .csv
*            Panel A newcomers, B stayers, C leavers, D share of newcomers (2 x 2, the column order of Table 7).
*            Binary treatment (blue) and continuous dose (orange) in each panel.
* Design:    as t07_trap_mechanism.do columns (3)-(6), three-year blocks -6..-4, -3..-1 (base), 0..+2,
*            with treated x 1(block = -6..-4) and treated x 1(block = 0..+2) (binary) or the dose
*            (continuous). 8 regressions.
* Input:     ${flows}/bernstein_flows_firm.dta, ${data}/trap_stack.dta
* Manos 2026-11-23: new figure; three points per panel, the base block is -3..-1.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1 | et >= 0
bysort permno _cohort: egen D = max(dose)
bysort permno _cohort: egen T = max(ever_treated)
keep if year == _cohort - 1
keep permno _cohort st T D f_*
tempfile fc
save `fc'

use "${flows}/bernstein_flows_firm.dta", clear
merge m:1 permno _cohort using `fc', keep(match) nogen
gen pp = p + 3
gen trap_m2 = T * (p == -2)
gen trap_p0 = T * (p == 0)
gen dose_m2 = D * (p == -2)
gen dose_p0 = D * (p == 0)
gen hs = new_b + stay
global absW i.pp#c.f_logta i.pp#c.f_tobin_q i.pp#c.f_roa i.pp#c.f_cash_ta i.pp#c.f_lev_ta i.pp#c.f_capex_ta i.pp#c.f_ppe_ta i.pp#c.f_intan_ta i.pp#c.f_unemp i.pp#c.f_exit

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_04_trap_flows_es.dta", replace
ppmlhdfe new_b trap_m2 trap_p0, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel A: Newcomers") ("Binary") (-2) (_b[trap_m2]) (_se[trap_m2])
post `h' ("Panel A: Newcomers") ("Binary") (0) (_b[trap_p0]) (_se[trap_p0])
ppmlhdfe new_b dose_m2 dose_p0, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel A: Newcomers") ("Continuous") (-2) (_b[dose_m2]) (_se[dose_m2])
post `h' ("Panel A: Newcomers") ("Continuous") (0) (_b[dose_p0]) (_se[dose_p0])
ppmlhdfe stay trap_m2 trap_p0, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel B: Stayers") ("Binary") (-2) (_b[trap_m2]) (_se[trap_m2])
post `h' ("Panel B: Stayers") ("Binary") (0) (_b[trap_p0]) (_se[trap_p0])
ppmlhdfe stay dose_m2 dose_p0, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel B: Stayers") ("Continuous") (-2) (_b[dose_m2]) (_se[dose_m2])
post `h' ("Panel B: Stayers") ("Continuous") (0) (_b[dose_p0]) (_se[dose_p0])
ppmlhdfe leave trap_m2 trap_p0, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel C: Leavers") ("Binary") (-2) (_b[trap_m2]) (_se[trap_m2])
post `h' ("Panel C: Leavers") ("Binary") (0) (_b[trap_p0]) (_se[trap_p0])
ppmlhdfe leave dose_m2 dose_p0, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel C: Leavers") ("Continuous") (-2) (_b[dose_m2]) (_se[dose_m2])
post `h' ("Panel C: Leavers") ("Continuous") (0) (_b[dose_p0]) (_se[dose_p0])
ppmlhdfe new_b trap_m2 trap_p0 if hs > 0, exposure(hs) absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel D: Share of newcomers") ("Binary") (-2) (_b[trap_m2]) (_se[trap_m2])
post `h' ("Panel D: Share of newcomers") ("Binary") (0) (_b[trap_p0]) (_se[trap_p0])
ppmlhdfe new_b dose_m2 dose_p0 if hs > 0, exposure(hs) absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel D: Share of newcomers") ("Continuous") (-2) (_b[dose_m2]) (_se[dose_m2])
post `h' ("Panel D: Share of newcomers") ("Continuous") (0) (_b[dose_p0]) (_se[dose_p0])
postclose `h'

*==================== OUTPUT ====================
use "${figures}/fig_04_trap_flows_es.dta", clear
export delimited using "${figures}/fig_04_trap_flows_es.csv", replace
erase "${figures}/fig_04_trap_flows_es.dta"
shell python3 "${esfig}/plot_es_windows.py" "${figures}/fig_04_trap_flows_es.csv" "${figures}/fig_04_trap_flows_es"
