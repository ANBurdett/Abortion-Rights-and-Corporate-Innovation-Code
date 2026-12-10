*******************************************************************************
* fB5_trap_newcomers_post2_es.do -- FIGURE B5, newcomers over four three-year blocks.
* Produces:  fig_B5_trap_newcomers_post2_es.pdf/.png (via plot_es_windows.py), .csv
*            Panel A newcomers, firm level (Table 7 column 1): binary (blue) and continuous (orange).
*            Panel B newcomers within firms (Table 8 column 1).
* Design:    as f04/f05, with a second post block g+3..g+5 (build_bernstein_flows_post2.py; its existing
*            inventors are fixed at g-3..g-1, which only matters for stayers and leavers, not shown).
*            Blocks -6..-4, -3..-1 (base), 0..+2, +3..+5. 3 regressions.
* Input:     ${flows}/bernstein_flows_post2_firm.dta, ${flows}/bernstein_flows_post2_wf.dta, ${data}/trap_stack.dta
* Was:       scratch ~/abortion_build/post2 (reg.do, es8.do), 28 Nov 2026.
* Manos 2026-11-28: appendix figure, newcomers only, firm level and within firms.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

*** Panel A: firm level, as f04_trap_flows_es.do
use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1 | et >= 0
bysort permno _cohort: egen D = max(dose)
bysort permno _cohort: egen T = max(ever_treated)
keep if year == _cohort - 1
keep permno _cohort st T D f_*
tempfile fc
save `fc'

use "${flows}/bernstein_flows_post2_firm.dta", clear
merge m:1 permno _cohort using `fc', keep(match) nogen
gen pp = p + 3
gen trap_m2 = T * (p == -2)
gen trap_p0 = T * (p == 0)
gen trap_p1 = T * (p == 1)
gen dose_m2 = D * (p == -2)
gen dose_p0 = D * (p == 0)
gen dose_p1 = D * (p == 1)
global absW i.pp#c.f_logta i.pp#c.f_tobin_q i.pp#c.f_roa i.pp#c.f_cash_ta i.pp#c.f_lev_ta i.pp#c.f_capex_ta i.pp#c.f_ppe_ta i.pp#c.f_intan_ta i.pp#c.f_unemp i.pp#c.f_exit

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_B5_trap_newcomers_post2_es.dta", replace
ppmlhdfe new_b trap_m2 trap_p0 trap_p1, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel A: Newcomers") ("Binary") (-2) (_b[trap_m2]) (_se[trap_m2])
post `h' ("Panel A: Newcomers") ("Binary") (0) (_b[trap_p0]) (_se[trap_p0])
post `h' ("Panel A: Newcomers") ("Binary") (1) (_b[trap_p1]) (_se[trap_p1])
ppmlhdfe new_b dose_m2 dose_p0 dose_p1, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
post `h' ("Panel A: Newcomers") ("Continuous") (-2) (_b[dose_m2]) (_se[dose_m2])
post `h' ("Panel A: Newcomers") ("Continuous") (0) (_b[dose_p0]) (_se[dose_p0])
post `h' ("Panel A: Newcomers") ("Continuous") (1) (_b[dose_p1]) (_se[dose_p1])

*** Panel B: within firms, as f05_trap_within_firm_es.do
use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1
keep permno _cohort st ever_treated
tempfile fw
save `fw'
use "${flows}/bernstein_flows_post2_wf.dta", clear
merge m:1 permno _cohort using `fw', keep(match) nogen
keep if ever_treated == 1
gen hub_m2 = trap_lab * (p == -2)
gen hub_p0 = trap_lab * (p == 0)
gen hub_p1 = trap_lab * (p == 1)
egen fcl = group(permno _cohort trap_lab)
egen fcp = group(permno _cohort p)
ppmlhdfe new_b hub_m2 hub_p0 hub_p1, absorb(fcl fcp) cluster(st)
post `h' ("Panel B: Newcomers within firms") ("Within") (-2) (_b[hub_m2]) (_se[hub_m2])
post `h' ("Panel B: Newcomers within firms") ("Within") (0) (_b[hub_p0]) (_se[hub_p0])
post `h' ("Panel B: Newcomers within firms") ("Within") (1) (_b[hub_p1]) (_se[hub_p1])
postclose `h'

*==================== OUTPUT ====================
use "${figures}/fig_B5_trap_newcomers_post2_es.dta", clear
export delimited using "${figures}/fig_B5_trap_newcomers_post2_es.csv", replace
erase "${figures}/fig_B5_trap_newcomers_post2_es.dta"
shell python3 "${esfig}/plot_es_windows.py" "${figures}/fig_B5_trap_newcomers_post2_es.csv" "${figures}/fig_B5_trap_newcomers_post2_es"
