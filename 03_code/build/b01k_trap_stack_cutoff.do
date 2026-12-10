*******************************************************************************
* b01k_trap_stack_cutoff.do -- BUILD, b01_trap_stack.do line for line with the treatment cutoff
*            as an argument (Table B4). Manos 2026-11-27.
* Usage:     do MASTERFILE_cutoff.do 05, then do b01k_trap_stack_cutoff.do 05
* Changes:   reads ${data}/cutoff/masterfile_tmp_c`lab'.dta; clean-control limit (nc_share) uses the
*            argument; saves ${data}/cutoff/trap_stack_c<lab>.dta and erases the temp masterfile.
* Was header of b01_trap_stack.do:
*******************************************************************************
* b01_trap_stack.do -- BUILD, the matched and stacked TRAP sample, once.
* Produces:  ${data}/trap_stack.dta, used by every TRAP table and figure, so no
*            table file re-matches.
* Design:    treatment = TRAP adoption in the states where the firm's inventors
*            live. Treated firms matched 1:1 on the propensity score (firm
*            controls), exact on SIC3, year and Census region. Always-treated
*            states (AK CT GA IL IN MO RI WI) out of the control pool; treated
*            firms never observed at or after their treatment year dropped.
*            Stacked by cohort, window t-5..t+5, never-treated controls.
*              trap = treated x post (inventor share above 25%)
*              dose = focal_near x post, focal_near = share of the firm's
*                     inventors in the states adopting at the stack's cohort,
*                     over [g-3, g-1]; controls carry their own small dose
*              f_*  = firm controls frozen at g-1
* Input:     ${data}/cutoff/masterfile_tmp_c`lab'.dta (from MASTERFILE_cutoff.do), ${data}/focal_exposure.dta
* Run after: MASTERFILE.do
* Was:       TRAP_v2.do sections 0 to 1c (archived 27 Oct).
* Manos 2026-10-26: continuous dose is the main specification; controls at g-1.
* Manos 2026-10-27: firm controls only, so no state controls are built here.
*******************************************************************************
version 17
clear all
set more off
set seed 12345
set sortseed 12345
do "00_globals.do"
args lab
local cut = `lab'/100

global matching_controls  logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta
global FC                 logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta

*** firm controls at g-1, one row per firm x cohort (cohort = year + 1)
use permno year $FC using "${data}/cutoff/masterfile_tmp_c`lab'.dta", clear
rename ($FC) (f_logta f_tobin_q f_roa f_cash_ta f_lev_ta f_capex_ta f_ppe_ta f_intan_ta)
gen _cohort = year + 1
keep permno _cohort f_*
tempfile x_pre
save `x_pre'

*** continuous dose, one row per firm x cohort
use permno cohort focal_near using "${data}/focal_exposure.dta", clear
rename cohort _cohort
tempfile dose
save `dose'

*** state controls at g-1 of the firm's main inventor state (else HQ), Table B4 definition; named f_* to travel with the firm controls
use state year unemp_rate estabs_exit_rate using "${data}/state_controls.dta", clear
gen _cohort = year + 1
drop year
rename (unemp_rate estabs_exit_rate) (f_unemp f_exit)
tempfile sc
save `sc'
use permno state hq_state using "${data}/cutoff/masterfile_tmp_c`lab'.dta", clear
bys permno: keep if _n == 1
tempfile fs
save `fs'

*** match
use "${data}/cutoff/masterfile_tmp_c`lab'.dta", clear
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
gen byte bad = ever_treated == 0 & ((nc_share > `cut' & !missing(nc_share)) | (missing(nc_share) & hq_nc == 1))
drop if bad == 1
drop _cohort nc_share hq_nc bad
sort _ord
drop _ord
set seed 12345
set sortseed 12345
kmatch ps treated $matching_controls, ematch(sic3 year region) nn(1) wor generate wgenerate att
keep if (treated == 1 & _KM_nc > 0 & !missing(_KM_nc)) | (treated == 0 & _KM_mw > 0 & !missing(_KM_mw))
keep permno
duplicates drop
tempfile keep_inv
save `keep_inv'

*** sample and stacks
use "${data}/cutoff/masterfile_tmp_c`lab'.dta", clear
merge m:1 permno using `keep_inv', keep(match) nogen
xtset permno year
gen byte trap = ever_treated * (year >= treatyear)
stackdid patents trap, tr(trap) gr(permno) w(-5 6) nevertreat nolog noregress clear
keep if !missing(_cohort)
merge m:1 permno _cohort using `x_pre', keep(master match) nogen
merge m:1 permno _cohort using `dose', keep(master match) nogen
replace focal_near = 0 if missing(focal_near)
capture drop state hq_state
merge m:1 permno using `fs', keep(master match) nogen
merge m:1 state _cohort using `sc', keep(master match) nogen
merge m:1 permno _cohort using "${data}/elig_cw.dta", keep(master match) nogen
merge m:1 hq_state _cohort using "${data}/nc_state_cw.dta", keep(master match) nogen
gen byte bad = ever_treated == 0 & ((nc_share > `cut' & !missing(nc_share)) | (missing(nc_share) & hq_nc == 1))
drop if bad == 1
drop nc_share hq_nc bad

*** event time, treatment and event-study dummies
gen et = year - _cohort
gen dose = focal_near * (et >= 0)
gen byte lag5  = ever_treated * (year == treatyear - 5)
gen byte lag4  = ever_treated * (year == treatyear - 4)
gen byte lag3  = ever_treated * (year == treatyear - 3)
gen byte lag2  = ever_treated * (year == treatyear - 2)
gen byte lead0 = ever_treated * (year == treatyear)
gen byte lead1 = ever_treated * (year == treatyear + 1)
gen byte lead2 = ever_treated * (year == treatyear + 2)
gen byte lead3 = ever_treated * (year == treatyear + 3)
gen byte lead4 = ever_treated * (year == treatyear + 4)
gen byte lead5 = ever_treated * (year == treatyear + 5)
gen c_m5 = focal_near * (et == -5)
gen c_m4 = focal_near * (et == -4)
gen c_m3 = focal_near * (et == -3)
gen c_m2 = focal_near * (et == -2)
gen c_p0 = focal_near * (et == 0)
gen c_p1 = focal_near * (et == 1)
gen c_p2 = focal_near * (et == 2)
gen c_p3 = focal_near * (et == 3)
gen c_p4 = focal_near * (et == 4)
gen c_p5 = focal_near * (et == 5)

keep permno year st _cohort et trap dose focal_near ever_treated treatyear ///
    patents cites5yr f_* lag* lead* c_m* c_p*
compress
save "${data}/cutoff/trap_stack_c`lab'.dta", replace
erase "${data}/cutoff/masterfile_tmp_c`lab'.dta"
