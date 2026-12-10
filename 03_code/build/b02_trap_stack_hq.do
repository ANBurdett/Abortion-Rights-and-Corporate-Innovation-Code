*******************************************************************************
* b02_trap_stack_hq.do -- BUILD, the matched and stacked TRAP sample with the
*            treatment assigned by headquarters state, once.
* Produces:  ${data}/trap_stack_hq.dta, used by tB4_trap_hq.do.
* Design:    as b01_trap_stack.do, with treatment, Census region and the
*            always-treated screen taken from the EDGAR headquarters state
*            instead of inventor residence. Treated firms matched 1:1 on the
*            propensity score (firm controls), exact on SIC3, year and the HQ
*            Census region. HQ firms never observed at or after their treatment
*            year dropped. Stacked by cohort, window t-5..t+5, never-treated
*            controls. One HQ per firm, so there is no continuous dose.
*              trap = HQ state adopts x post
*              f_*  = firm controls frozen at g-1
* Input:     ${data}/masterfile.dta
* Run after: MASTERFILE.do
* Was:       TRAP_bridge_YD.do section 2a, column B6 (archived 27 Oct).
*******************************************************************************
version 17
clear all
set more off
set seed 12345
set sortseed 12345
do "00_globals.do"

global matching_controls  logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta
global FC                 logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta

*** firm controls at g-1, one row per firm x cohort (cohort = year + 1)
use permno year $FC using "${data}/masterfile.dta", clear
rename ($FC) (f_logta f_tobin_q f_roa f_cash_ta f_lev_ta f_capex_ta f_ppe_ta f_intan_ta)
gen _cohort = year + 1
keep permno _cohort f_*
tempfile x_pre
save `x_pre'

*** state controls at g-1 of the firm's main inventor state (else HQ), Table B4 definition; named f_* to travel with the firm controls
use state year unemp_rate estabs_exit_rate using "${data}/state_controls.dta", clear
gen _cohort = year + 1
drop year
rename (unemp_rate estabs_exit_rate) (f_unemp f_exit)
rename state hq_state
tempfile sc
save `sc'
use permno hq_state using "${data}/masterfile.dta", clear
bys permno: keep if _n == 1
tempfile fsh
save `fsh'

*** match
use "${data}/masterfile.dta", clear
gen byte treated = (ever_treated_hq == 1 & year == pre_year_hq)
keep if treated == 1 | ever_treated_hq == 0
drop if always_trt_hq == 1
drop if nopost_hq == 1
gen sic3 = floor(sic4/10)
egen byte nmiss = rowmiss($matching_controls sic3 year region_hq)
drop if nmiss
* Manos 2026-11-08: clean controls by HQ state, law in [g-5,g+5]
gen long _ord = _n
gen int _cohort = year + 1
merge m:1 hq_state _cohort using "${data}/nc_state_cw.dta", keep(master match) nogen
drop if ever_treated_hq == 0 & hq_nc == 1
drop _cohort hq_nc
sort _ord
drop _ord
set seed 12345
set sortseed 12345
kmatch ps treated $matching_controls, ematch(sic3 year region_hq) nn(1) wor generate wgenerate att
keep if (treated == 1 & _KM_nc > 0 & !missing(_KM_nc)) | (treated == 0 & _KM_mw > 0 & !missing(_KM_mw))
keep permno
duplicates drop
tempfile keep_hq
save `keep_hq'

*** sample and stacks
use "${data}/masterfile.dta", clear
merge m:1 permno using `keep_hq', keep(match) nogen
gen byte trap = ever_treated_hq * (year >= treatyear_hq)
encode hq_state, gen(st_hq)
stackdid patents trap, tr(trap) gr(permno) w(-5 6) nevertreat nolog noregress clear
keep if !missing(_cohort)
merge m:1 permno _cohort using `x_pre', keep(master match) nogen
capture drop hq_state
merge m:1 permno using `fsh', keep(master match) nogen
merge m:1 hq_state _cohort using `sc', keep(master match) nogen
merge m:1 hq_state _cohort using "${data}/nc_state_cw.dta", keep(master match) nogen
drop if ever_treated_hq == 0 & hq_nc == 1
drop hq_nc

*** event-study dummies
gen et = year - _cohort
gen byte lag5  = ever_treated_hq * (year == treatyear_hq - 5)
gen byte lag4  = ever_treated_hq * (year == treatyear_hq - 4)
gen byte lag3  = ever_treated_hq * (year == treatyear_hq - 3)
gen byte lag2  = ever_treated_hq * (year == treatyear_hq - 2)
gen byte lead0 = ever_treated_hq * (year == treatyear_hq)
gen byte lead1 = ever_treated_hq * (year == treatyear_hq + 1)
gen byte lead2 = ever_treated_hq * (year == treatyear_hq + 2)
gen byte lead3 = ever_treated_hq * (year == treatyear_hq + 3)
gen byte lead4 = ever_treated_hq * (year == treatyear_hq + 4)
gen byte lead5 = ever_treated_hq * (year == treatyear_hq + 5)

keep permno year st_hq _cohort et trap ever_treated_hq treatyear_hq ///
    patents cites5yr f_* lag* lead*
compress
save "${data}/trap_stack_hq.dta", replace
