version 17
clear all
set more off
set seed 12345
set sortseed 12345

**********************************************************************************
** MASTERFILE_cutoff.do -- BUILD, MASTERFILE.do line for line with the treatment cutoff as an
**   argument (Table B4, cutoffs 5, 10, 15, 20 and 30%). Manos 2026-11-27.
** Usage: do MASTERFILE_cutoff.do 05   (cutoff in percent, two digits)
** Changes vs MASTERFILE.do: the 25% treatment cutoff (focal_near) and the 25% always-treated
**   cutoff (share_always) use the argument; output goes to ${data}/cutoff/masterfile_tmp_c`lab'.dta,
**   read by b01k_trap_stack_cutoff.do and erased there.
**********************************************************************************
args lab
local cut = `lab'/100

**********************************************************************************
** TRAP LAWS AND FIRM INNOVATION -- MASTERFILE
**
** Date: September 13, 2026
** Author: Manos
** Modified on:
** Manos 2026-10-29: sample ends in 2018 (was 2017): last filing year whose five-year citation window
**   closes by 2025-26, when the citation data were collected. 2017 files in 02_data/archive/sample_to2017_oct2026.
**
** Input:
**    compustat_full.dta  compustat_extra.dta   the Compustat universe
**    permno_gvkey_xw.dta                       gvkey -> permno
**    firm_year_analysis.dta                    KPSS patent counts, filing year
**    cites5yr_firmyear.dta                     5-year citation window
**    filing_value_firmyear.dta                 KPSS value, filing year
**    focal_exposure.dta                        our treatment, inventor residence
**    firm_cohort_state.dta                     dominant inventor state, per cohort
**
** Output:
**    masterfile.dta      every Compustat firm-year, patents filled to zero
**
** Run after: 00_globals.do
** Run before: TRAP.do  (which does the matching and the regressions)
**
** Run this once. It is slow and nothing in it needs adjusting.
**
** WHY THE UNIVERSE IS COMPUSTAT AND NOT THE PATENT PANEL. Only 27% of Compustat
** firms ever file a patent. Building the panel from the patent side first threw
** the other 73% away before matching ever ran, which is why N was 43,649 instead
** of 179,363. A firm with no patents has patents = 0, not patents = missing, and
** it is a legitimate control.
**********************************************************************************

do "00_globals.do"
cap log close
log using "${logs}/MASTERFILE_${today}.log", replace text


********************************************************************************
// 1. THE UNIVERSE
********************************************************************************
*** compustat_extra carries duplicate gvkey-fyear rows; keep the fullest one ***
use gvkey fyear sale oibdp che emp ib aqc indfmt datafmt consol ///
	using "${raw}/04_firms/crsp_compustat/compustat_extra.dta", clear
keep if indfmt == "INDL" & datafmt == "STD" & consol == "C"
drop indfmt datafmt consol
egen nmiss = rowmiss(sale oibdp che emp ib aqc)
bys gvkey fyear (nmiss): keep if _n == 1
drop nmiss
tempfile extra
save `extra'

use gvkey datadate sic sich at ppent xrd capx ceq dlc dltt csho prcc_f intan ///
	indfmt datafmt consol using "${raw}/04_firms/crsp_compustat/compustat_full.dta", clear
keep if indfmt == "INDL" & datafmt == "STD" & consol == "C"
drop indfmt datafmt consol

gen fyear = year(datadate) - (month(datadate) < 6)
keep if inrange(fyear,1985,2018)
drop if missing(at) | at <= 0
* gvkey-fyear duplicates: keep the latest fiscal year-end, as build_rd_capital.py (20 Nov 2026; none in the sample)
bys gvkey fyear (datadate): keep if _n == _N

merge 1:1 gvkey fyear using `extra', keepusing(sale oibdp che emp ib aqc) keep(master match) nogen

preserve
	use permno gvkey using "${data}/permno_gvkey_xw.dta", clear
	duplicates drop gvkey, force
	tempfile xw
	save `xw'
restore
merge m:1 gvkey using `xw', keep(match) nogen

rename fyear year
duplicates drop permno year, force

*** industry ***
gen sic4 = real(cond(missing(sich), sic, string(sich,"%04.0f")))
replace sic4 = real(sic) if missing(sic4)
gen sic2 = floor(sic4/100)
gen sic1 = floor(sic4/1000)
drop if missing(sic2)

*** firm characteristics ***
gen mktcap   = prcc_f * csho
gen logta    = ln(at)
gen lnsale   = ln(sale) if sale > 0
gen lnemp    = ln(emp)  if emp  > 0
gen tobin_q  = (at - ceq + mktcap)/at
gen roa      = oibdp/at
gen cash_ta  = che/at
gen capex_ta = capx/at
gen ppe_ta   = ppent/at
gen intan_ta = intan/at
gen lev_ta   = (dlc + dltt)/at
gen aqc_ta   = aqc/at

*** R&D two ways: missing left missing, and missing set to zero ***
gen rd_ta  = xrd/at
gen rd_ta0 = cond(missing(xrd), 0, xrd/at)
label var rd_ta  "R\&D/assets, missing kept missing"
label var rd_ta0 "R\&D/assets, missing set to zero"

xtset permno year
gen sale_gr = sale/L.sale - 1
bys permno (year): gen firm_age = year - year[1]

winsor2 tobin_q roa cash_ta capex_ta ppe_ta intan_ta lev_ta rd_ta rd_ta0 sale_gr aqc_ta, replace cuts(1 99)

di _n "*** COMPUSTAT UNIVERSE ***"
count
qui distinct permno
di "firms: " r(ndistinct)


********************************************************************************
// 2. INNOVATION OUTCOMES -- no patent means zero, not missing
********************************************************************************
merge 1:1 permno year using "${data}/firm_year_analysis.dta", ///
	keepusing(patents n_inv n_female) keep(master match) nogen
* 16 Nov 2026 (Manos): US-only citations = 5-yr citations of exactly the US-inventor patents in `patents`
merge 1:1 permno year using "${data}/cites_us_firmyear.dta", ///
	keepusing(cites_us) keep(master match) nogen
rename cites_us cites5yr
merge 1:1 permno year using "${data}/filing_value_firmyear.dta", ///
	keepusing(xival_filing) keep(master match) nogen

replace patents      = 0 if missing(patents)
replace cites5yr     = 0 if missing(cites5yr)
replace xival_filing = 0 if missing(xival_filing)
replace n_inv        = 0 if missing(n_inv)
replace n_female     = 0 if missing(n_female)

winsor2 xival_filing, replace cuts(1 99)
gen ln_val = ln(xival_filing + 1)

label var patents  "Patents (filing year)"
label var cites5yr "Citations within 5 years of grant"
label var ln_val   "ln(1 + KPSS value)"

di _n "*** share of firm-years with no patent ***"
qui count if patents == 0
di r(N)/_N


********************************************************************************
// 3. TREATMENT -- our definition, inventor residence
********************************************************************************
preserve
	use "${data}/focal_exposure.dta", clear
	keep if focal_near > `cut'
	collapse (min) treatyear = cohort, by(permno)
	tempfile trt
	save `trt'
restore
merge m:1 permno using `trt', keep(master match) nogen

gen byte ever_treated = !missing(treatyear)
gen pre_year = treatyear - 1
label var treatyear "First year >25% of the firm's inventors live in a TRAP state"


********************************************************************************
// 4. CLUSTERING STATE AND SIZE BIN
**
** cluster() silently drops any row whose cluster is missing, and a firm with no
** inventors has no dominant inventor state -- which would throw away exactly the
** non-patenting firms this file exists to keep. Modal inventor state first,
** modal EDGAR headquarters state as the fallback. Treatment itself is still
** assigned from inventor residence; this only decides the cluster.
********************************************************************************
preserve
	use permno dom_state using "${data}/firm_cohort_state.dta", clear
	drop if missing(permno) | missing(dom_state)
	gen one = 1
	collapse (sum) n = one, by(permno dom_state)
	bys permno (n dom_state): keep if _n == _N
	keep permno dom_state
	tempfile inv
	save `inv'
restore
merge m:1 permno using `inv', keep(master match) nogen

preserve
	use permno hq_state using "${data}/edgar_hq_panel.dta", clear
	drop if missing(permno) | missing(hq_state)
	gen one = 1
	collapse (sum) n = one, by(permno hq_state)
	bys permno (n hq_state): keep if _n == _N
	keep permno hq_state
	tempfile hq
	save `hq'
restore
merge m:1 permno using `hq', keep(master match) nogen

gen state = dom_state
replace state = hq_state if missing(state)
encode state, gen(st)
label var state "Modal inventor state, else modal EDGAR HQ state"

*** Census regions and divisions of that state, for regional matching / FE ***
gen byte division = .
replace division = 1 if inlist(state, "CT","ME","MA","NH","RI","VT")
replace division = 2 if inlist(state, "NJ","NY","PA")
replace division = 3 if inlist(state, "IL","IN","MI","OH","WI")
replace division = 4 if inlist(state, "IA","KS","MN","MO","NE","ND","SD")
replace division = 5 if inlist(state, "DE","DC","FL","GA","MD","NC","SC","VA","WV")
replace division = 6 if inlist(state, "AL","KY","MS","TN")
replace division = 7 if inlist(state, "AR","LA","OK","TX")
replace division = 8 if inlist(state, "AZ","CO","ID","MT","NV","NM","UT","WY")
replace division = 9 if inlist(state, "AK","CA","HI","OR","WA")
gen byte region = .
replace region = 1 if inlist(division, 1, 2)
replace region = 2 if inlist(division, 3, 4)
replace region = 3 if inlist(division, 5, 6, 7)
replace region = 4 if inlist(division, 8, 9)
label var division "Census division of state (1-9)"
label var region   "Census region of state: 1 NE, 2 MW, 3 S, 4 W"
tab state if missing(division) & !missing(state)

*** same, for the modal EDGAR HQ state -- the HQ treatment matches on this ***
gen byte region_hq = .
replace region_hq = 1 if inlist(hq_state, "CT","ME","MA","NH","RI","VT","NJ","NY","PA")
replace region_hq = 2 if inlist(hq_state, "IL","IN","MI","OH","WI","IA","KS","MN","MO")
replace region_hq = 2 if inlist(hq_state, "NE","ND","SD")
replace region_hq = 3 if inlist(hq_state, "DE","DC","FL","GA","MD","NC","SC","VA","WV")
replace region_hq = 3 if inlist(hq_state, "AL","KY","MS","TN","AR","LA","OK","TX")
replace region_hq = 4 if inlist(hq_state, "AZ","CO","ID","MT","NV","NM","UT","WY")
replace region_hq = 4 if inlist(hq_state, "AK","CA","HI","OR","WA")
label var region_hq "Census region of modal EDGAR HQ state"

*** within-year asset quintile, for exact matching on size ***
bys year: egen sizeq = xtile(logta), nq(5)
label var sizeq "Within-year asset quintile"

di _n "*** clustering state: inventor / HQ fallback / still missing ***"
count if !missing(dom_state)
count if missing(dom_state) & !missing(hq_state)
count if missing(state)


********************************************************************************
// 5. THE OTHER PAPERS' TREATMENT -- headquarters
**
** Austin-Harper adoption year of the state the firm was headquartered in, taking
** the LAST EDGAR filing observed over [g-3, g-1]. Same rule as the inventor
** treatment uses for its pre-period window, and the same rule as
** build_match_inputs.py, so the two treatments stay comparable.
********************************************************************************
preserve
	import excel using "${data}/treat/TRAP_states_dataset_final.xlsx", firstrow clear
	keep in 1/51
	rename (StateAbbrev TreatmentClassification EarliestAHYear) (hq_state cls g_law)
	keep if cls != "Always treated" & !missing(g_law)
	keep hq_state g_law
	tempfile law
	save `law'

	keep g_law
	duplicates drop
	rename g_law cohort
	tempfile cohorts
	save `cohorts'

	use permno year hq_state using "${data}/edgar_hq_panel.dta", clear
	drop if missing(permno) | missing(hq_state)
	cross using `cohorts'
	keep if inrange(year, cohort - 3, cohort - 1)
	bys permno cohort (year): keep if _n == _N
	merge m:1 hq_state using `law', keepusing(g_law) keep(master match) nogen
	keep if g_law == cohort
	collapse (min) treatyear_hq = cohort, by(permno)
	tempfile trthq
	save `trthq'
restore
merge m:1 permno using `trthq', keep(master match) nogen

gen byte ever_treated_hq = !missing(treatyear_hq)
gen pre_year_hq = treatyear_hq - 1
label var treatyear_hq "Austin-Harper adoption year of the firm's HQ state"

*** 5b. Same, with the HQ BACKFILLED before EDGAR. EDGAR starts in 1993 (median
*** patenting firm 1996), so a firm with no filing in [g-3, g-1] could never be
*** HQ-treated and fell into the control pool -- 58 assignee-treated firms in the
*** 1996-2012 cohorts alone. Address panel on every Compustat firm-year: EDGAR HQ
*** where filed, carried forward through gaps, and the EARLIEST EDGAR HQ carried
*** back before the first filing. Then the identical [g-3, g-1] rule.
preserve
	keep permno year
	tempfile py
	save `py'

	use permno year hq_state using "${data}/edgar_hq_panel.dta", clear
	drop if missing(permno) | missing(hq_state)
	bys permno year: keep if _n == _N
	tempfile edg
	save `edg'

	use `py', clear
	merge 1:1 permno year using `edg', keep(master match) nogen
	bys permno (year): replace hq_state = hq_state[_n-1] if missing(hq_state)
	gsort permno -year
	by permno: replace hq_state = hq_state[_n-1] if missing(hq_state)
	drop if missing(hq_state)
	cross using `cohorts'
	keep if inrange(year, cohort - 3, cohort - 1)
	bys permno cohort (year): keep if _n == _N
	merge m:1 hq_state using `law', keepusing(g_law) keep(master match) nogen
	keep if g_law == cohort
	collapse (min) treatyear_hq_bf = cohort, by(permno)
	tempfile trthq_bf
	save `trthq_bf'
restore
merge m:1 permno using `trthq_bf', keep(master match) nogen

gen byte ever_treated_hq_bf = !missing(treatyear_hq_bf)
gen pre_year_hq_bf = treatyear_hq_bf - 1
label var treatyear_hq_bf "As treatyear_hq, HQ backfilled before the first EDGAR filing"

di _n "*** HQ treatment ***"
qui distinct permno if ever_treated_hq
di "HQ-treated firms: " r(ndistinct)
di "*** agreement between the two treatments ***"
preserve
	bys permno: keep if _n == 1
	tab ever_treated ever_treated_hq
	tab ever_treated_hq ever_treated_hq_bf
restore

********************************************************************************
// 6. ALWAYS-TREATED STATES -- AK CT GA IL IN MO RI WI
**
** These states had TRAP laws before 1989, so they never switch on inside the
** sample. Both treatments above drop them from the law list, so their firms
** score as never-treated and enter the CONTROL pool. Flag them here; TRAP.do
** decides whether to keep them (knob drop_always).
**
** Inventor version: >25% of the firm's 1985-2018 inventor-years live in one of
** the 8 states (same threshold as the treatment). Firms with no inventors fall
** back on the modal EDGAR HQ state. HQ version: modal HQ state is one of the 8.
** Only never-treated firms are flagged -- a treated firm stays treated.
********************************************************************************

preserve
	use permno state year n_inv using "${data}/pv_firm_state_year.dta", clear
	keep if inrange(year, 1985, 2018)
	gen byte at = inlist(state, "AK","CT","GA","IL","IN","MO","RI","WI")
	gen n_at = n_inv * at
	collapse (sum) n_at n_inv, by(permno)
	gen share_always = n_at / n_inv
	keep permno share_always
	tempfile at
	save `at'
restore
merge m:1 permno using `at', keep(master match) nogen

gen byte always_trt = ever_treated == 0 & share_always > `cut' & !missing(share_always)
replace always_trt = 1 if ever_treated == 0 & missing(share_always) & inlist(hq_state, "AK","CT","GA","IL","IN","MO","RI","WI")
label var always_trt "Never-treated firm whose inventors (else HQ) sit in an always-treated state"

gen byte always_trt_hq = ever_treated_hq == 0 & inlist(hq_state, "AK","CT","GA","IL","IN","MO","RI","WI")
label var always_trt_hq "Never-treated (HQ) firm headquartered in an always-treated state"
*** treated firms never observed at or after their treatment year: the treatment dummy never
*** switches on, so stackdid reads them as never-treated controls (26 inventor-treated firms,
*** found 26 Oct 2026). Flagged here, dropped in the estimation files.
bys permno: egen last_obs = max(year)
gen byte nopost    = ever_treated    == 1 & last_obs < treatyear
gen byte nopost_hq = ever_treated_hq == 1 & last_obs < treatyear_hq
drop last_obs
label var nopost    "Inventor-treated, no observation at or after treatyear"
label var nopost_hq "HQ-treated, no observation at or after treatyear_hq"

gen byte always_trt_hq_bf = ever_treated_hq_bf == 0 & inlist(hq_state, "AK","CT","GA","IL","IN","MO","RI","WI")
label var always_trt_hq_bf "As always_trt_hq, for the backfilled HQ treatment"

di _n "*** always-treated firms sitting in the control pool ***"
preserve
	bys permno: keep if _n == 1
	tab always_trt if ever_treated == 0
	tab always_trt_hq if ever_treated_hq == 0
restore

compress
cap mkdir "${data}/cutoff"
save "${data}/cutoff/masterfile_tmp_c`lab'.dta", replace

di _n "*** MASTERFILE ***"
count
qui distinct permno
di "firms: " r(ndistinct)
qui distinct permno if ever_treated
di "treated firms: " r(ndistinct)

log close
