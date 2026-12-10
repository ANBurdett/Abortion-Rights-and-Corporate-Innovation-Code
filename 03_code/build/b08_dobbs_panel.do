*******************************************************************************
* b08_dobbs_panel.do -- BUILD. Firm x year panel for the Dobbs analysis, 2015-2024.
* Produces:  ${data}/dobbs_panel.dta   (permno year sic3 state st region, firm controls,
*            f_* = firm controls in 2021)
* Design:    Compustat firms with pre-grant applications over 2019-21 (pg12_firm_state_year.dta).
*            Firm controls as in MASTERFILE.do (winsorized 1/99); sic3 from the historical SIC
*            (sich), else the header SIC. state = the firm's dominant inventor state over
*            2019-21; st = its numeric code (the clustering variable). Firms treated in the
*            2014-2016 TRAP cohorts are dropped, since their TRAP post-period overlaps the
*            Dobbs pre-period.
* Input:     compustat_full, compustat_extra, ${data}/permno_gvkey_xw.dta,
*            ${data}/pg12_firm_state_year.dta, ${data}/trap_stack.dta
* Was:       03_code/scratch_dobbs_nov/dobbs_specs.do sections 1-4 (4 Nov 2026), itself from the
*            old t12_dobbs.do (DOBBS_v2.do, archived 6 Nov 2026 in archive/nov2026_dobbs).
* Manos 2026-11-06: Dobbs rebuilt as a cohort stack (build_dobbs_stack.py); this file only
*            makes the firm panel.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

global FC logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta

*** Compustat 2015-2024
use gvkey fyear oibdp che indfmt datafmt consol ///
	using "${raw}/04_firms/crsp_compustat/compustat_extra.dta", clear
keep if indfmt == "INDL" & datafmt == "STD" & consol == "C"
drop indfmt datafmt consol
egen nmiss = rowmiss(oibdp che)
bys gvkey fyear (nmiss): keep if _n == 1
drop nmiss
tempfile extra
save `extra'

use gvkey datadate sic sich at ppent capx ceq dlc dltt csho prcc_f intan ///
	indfmt datafmt consol using "${raw}/04_firms/crsp_compustat/compustat_full.dta", clear
keep if indfmt == "INDL" & datafmt == "STD" & consol == "C"
drop indfmt datafmt consol
gen fyear = year(datadate) - (month(datadate) < 6)
keep if inrange(fyear, 2015, 2024)
drop if missing(at) | at <= 0
duplicates drop gvkey fyear, force
merge 1:1 gvkey fyear using `extra', keep(master match) nogen
preserve
	use permno gvkey using "${data}/permno_gvkey_xw.dta", clear
	duplicates drop gvkey, force
	tempfile xw
	save `xw'
restore
merge m:1 gvkey using `xw', keep(match) nogen
rename fyear year
duplicates drop permno year, force
gen sic4 = real(cond(missing(sich), sic, string(sich,"%04.0f")))
replace sic4 = real(sic) if missing(sic4)
gen sic3 = floor(sic4/10)
gen mktcap   = prcc_f * csho
gen logta    = ln(at)
gen tobin_q  = (at - ceq + mktcap)/at
gen roa      = oibdp/at
gen cash_ta  = che/at
gen capex_ta = capx/at
gen ppe_ta   = ppent/at
gen intan_ta = intan/at
gen lev_ta   = (dlc + dltt)/at
winsor2 tobin_q roa cash_ta capex_ta ppe_ta intan_ta lev_ta, replace cuts(1 99)
keep permno year sic3 $FC
tempfile cs
save `cs'

*** firms with inventors over 2019-21, and their dominant inventor state
use "${data}/pg12_firm_state_year.dta", clear
keep if inrange(year, 2019, 2021)
collapse (sum) n_inv, by(permno state)
bys permno (n_inv state): keep if _n == _N
keep permno state
tempfile dm
save `dm'

*** firm controls in 2021
use `cs', clear
keep if year == 2021
keep permno $FC
rename ($FC) (f_logta f_tobin_q f_roa f_cash_ta f_lev_ta f_capex_ta f_ppe_ta f_intan_ta)
tempfile x21
save `x21'

*** firms in the 2014-2016 TRAP cohorts
use permno treatyear using "${data}/trap_stack.dta", clear
keep if inlist(treatyear, 2014, 2015, 2016)
keep permno
duplicates drop
tempfile trap1416
save `trap1416'

*** panel
use `dm', clear
merge 1:m permno using `cs', keep(match) nogen
merge m:1 permno using `x21', keep(master match) nogen
merge m:1 permno using `trap1416', keep(master match) gen(_t)
drop if _t == 3
drop _t
gen byte region = .
replace region = 1 if inlist(state, "CT","ME","MA","NH","RI","VT","NJ","NY","PA")
replace region = 2 if inlist(state, "IL","IN","MI","OH","WI","IA","KS","MN","MO")
replace region = 2 if inlist(state, "NE","ND","SD")
replace region = 3 if inlist(state, "DE","DC","FL","GA","MD","NC","SC","VA","WV")
replace region = 3 if inlist(state, "AL","KY","MS","TN","AR","LA","OK","TX")
replace region = 4 if inlist(state, "AZ","CO","ID","MT","NV","NM","UT","WY")
replace region = 4 if inlist(state, "AK","CA","HI","OR","WA")
egen st = group(state)
compress
save "${data}/dobbs_panel.dta", replace
