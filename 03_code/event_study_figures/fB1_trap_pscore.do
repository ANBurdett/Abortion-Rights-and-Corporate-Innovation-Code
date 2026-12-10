*******************************************************************************
* fB1_trap_pscore.do -- FIGURE B1, propensity scores before and after matching.
* Produces:  fig_B1_trap_pscore.pdf/.png (via plot_pscore.py), fig_B1_trap_pscore.csv
* Question:  how well does the propensity-score match of b01_trap_stack.do align
*            treated and control firms?
* Design:    the kmatch call of b01_trap_stack.do (ps on the eight firm controls,
*            exact on SIC3 x year x region, 1:1 nearest neighbour without
*            replacement). Panel A: all treated firm-years at g-1 and all candidate
*            control firm-years. Panel B: matched treated and matched control firms.
* Input:     ${data}/masterfile.dta
* Manos 2026-11-03: figure for the matching paragraph in Section 3.2.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
global matching_controls logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta

use "${data}/masterfile.dta", clear
gen byte treated = (ever_treated == 1 & year == pre_year)
keep if treated == 1 | ever_treated == 0
drop if always_trt == 1
drop if nopost == 1
gen sic3 = floor(sic4/10)
egen byte nmiss = rowmiss($matching_controls sic3 year region)
drop if nmiss
* Manos 2026-11-08: clean controls. A control firm has at most 25% of its inventors, summed, in states with a law in [g-5,g+5], over g-3..g-1; no inventors -> HQ state.
gen long _ord = _n
gen int _cohort = year + 1
merge m:1 permno _cohort using "${data}/elig_cw.dta", keep(master match) nogen
merge m:1 hq_state _cohort using "${data}/nc_state_cw.dta", keep(master match) nogen
gen byte bad = ever_treated == 0 & ((nc_share > 0.25 & !missing(nc_share)) | (missing(nc_share) & hq_nc == 1))
drop if bad == 1
drop _cohort nc_share hq_nc bad
sort _ord
drop _ord
set seed 12345
set sortseed 12345
kmatch ps treated $matching_controls, ematch(sic3 year region) nn(1) wor generate wgenerate att
gen byte matched = (treated == 1 & _KM_nc > 0 & _KM_nc < .) | (treated == 0 & _KM_mw > 0 & _KM_mw < .)
* score in percent
gen ps = 100*_KM_ps
keep treated matched ps

*==================== OUTPUT ====================
export delimited using "${figures}/fig_B1_trap_pscore.csv", replace
shell python3 "${esfig}/plot_pscore.py" "${figures}/fig_B1_trap_pscore.csv" "${figures}/fig_B1_trap_pscore"
