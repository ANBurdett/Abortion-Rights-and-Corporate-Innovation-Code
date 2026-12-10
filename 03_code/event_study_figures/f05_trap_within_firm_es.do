*******************************************************************************
* f05_trap_within_firm_es.do -- FIGURE 5, event studies of Table 8 columns (1)-(6).
* Produces:  fig_05_trap_within_firm_es.pdf/.png (via plot_es_windows.py), .csv
*            Panel A newcomers, B stayers, C leavers, D share of newcomers, E female newcomers,
*            F male newcomers (3 x 2, the column order of Table 8; each panel its own scale, Manos 23 Nov).
* Design:    as t08_trap_within_firm.do, three-year blocks -6..-4, -3..-1 (base), 0..+2, with
*            TRAP-state inventors x 1(block = -6..-4) and TRAP-state inventors x 1(block = 0..+2). 6 regressions.
* Input:     ${flows}/bernstein_flows_wf.dta, ${data}/trap_stack.dta
* Was:       one panel, new arrivals - incumbents (yearly); old file in backup/nov23_before_bernstein.
* Manos 2026-11-23: six panels; female and male side by side, female - male only in Table 8.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1
keep permno _cohort st ever_treated
tempfile fc
save `fc'

use "${flows}/bernstein_flows_wf.dta", clear
merge m:1 permno _cohort using `fc', keep(match) nogen
keep if ever_treated == 1
gen tsi_m2 = trap_lab * (p == -2)
gen tsi_p0 = trap_lab * (p == 0)
egen fcl = group(permno _cohort trap_lab)
egen fcp = group(permno _cohort p)
gen hs = new_b + stay

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_05_trap_within_firm_es.dta", replace
ppmlhdfe new_b tsi_m2 tsi_p0, absorb(fcl fcp) cluster(st)
post `h' ("Panel A: Newcomers") ("Within") (-2) (_b[tsi_m2]) (_se[tsi_m2])
post `h' ("Panel A: Newcomers") ("Within") (0) (_b[tsi_p0]) (_se[tsi_p0])
ppmlhdfe stay tsi_m2 tsi_p0, absorb(fcl fcp) cluster(st)
post `h' ("Panel B: Stayers") ("Within") (-2) (_b[tsi_m2]) (_se[tsi_m2])
post `h' ("Panel B: Stayers") ("Within") (0) (_b[tsi_p0]) (_se[tsi_p0])
ppmlhdfe leave tsi_m2 tsi_p0, absorb(fcl fcp) cluster(st)
post `h' ("Panel C: Leavers") ("Within") (-2) (_b[tsi_m2]) (_se[tsi_m2])
post `h' ("Panel C: Leavers") ("Within") (0) (_b[tsi_p0]) (_se[tsi_p0])
ppmlhdfe new_b tsi_m2 tsi_p0 if hs > 0, exposure(hs) absorb(fcl fcp) cluster(st)
post `h' ("Panel D: Share of newcomers") ("Within") (-2) (_b[tsi_m2]) (_se[tsi_m2])
post `h' ("Panel D: Share of newcomers") ("Within") (0) (_b[tsi_p0]) (_se[tsi_p0])
ppmlhdfe new_fem tsi_m2 tsi_p0, absorb(fcl fcp) cluster(st)
post `h' ("Panel E: Female newcomers") ("Within") (-2) (_b[tsi_m2]) (_se[tsi_m2])
post `h' ("Panel E: Female newcomers") ("Within") (0) (_b[tsi_p0]) (_se[tsi_p0])
ppmlhdfe new_male tsi_m2 tsi_p0, absorb(fcl fcp) cluster(st)
post `h' ("Panel F: Male newcomers") ("Within") (-2) (_b[tsi_m2]) (_se[tsi_m2])
post `h' ("Panel F: Male newcomers") ("Within") (0) (_b[tsi_p0]) (_se[tsi_p0])
postclose `h'

*==================== OUTPUT ====================
use "${figures}/fig_05_trap_within_firm_es.dta", clear
export delimited using "${figures}/fig_05_trap_within_firm_es.csv", replace
erase "${figures}/fig_05_trap_within_firm_es.dta"
shell python3 "${esfig}/plot_es_windows.py" "${figures}/fig_05_trap_within_firm_es.csv" "${figures}/fig_05_trap_within_firm_es"
