*******************************************************************************
* b03_trap_randomization.do -- BUILD, randomization inference for Table 4.
* Produces:  ${data}/trap_ri/ri_<mode>_<from>.dta, one row per placebo draw:
*            ntr (treated firms in the draw), b_pb b_cb b_pc b_cc (the four
*            Table 4 coefficients: patents and citations, binary and continuous)
*            and t_pb t_cb t_pc t_cc (their t-statistics). Rep 0 = the actual
*            Table 4 estimates. Read by t06 and f02.
* Design:    each draw takes placebo law dates (build_ri_draws.py) and redoes the
*            whole design as for the real laws: placebo treatment year for every
*            firm (MASTERFILE section 3), treatment flags (sections 6 and 7), the
*            b01 matching and stacking, unchanged, and the four Table 4
*            regressions. The design is rebuilt because the matched stacks are
*            built around the real laws: holding them fixed, a placebo law could
*            reach only the firms already in each stack.
*              timing  years shuffled among the 16 adopting states
*              all42   years (and "never") shuffled across the 42 states that are
*                      not always-treated
* Usage:     run from 03_code, one call per mode and block of draws:
*              do build/b03_trap_randomization.do <timing|all42> <from> <to>
*            The paper uses 1,000 draws per mode, run as 8 parallel blocks:
*              0 125, 126 250, 251 375, 376 500, 501 625, 626 750, 751 875, 876 1000
*            About 33 seconds a draw; NOT in 99_run_all.do because of the run time.
* Input:     ${data}/masterfile.dta, ${data}/trap_ri/placebo_<mode>.dta
* Run after: MASTERFILE.do, then ${pycode}/build_ri_draws.py <mode>
* Was:       firm-level reshuffle (archive/oct2026_ri_firmlevel) and fixed-sample
*            state reshuffle (archive/oct2026_ri_fixedsample); then scratch
*            ri_timing/ri_timing.do (28 Oct).
* Manos 2026-10-27: falsification tests for Table 4.
* Manos 2026-10-28: reassign laws across states and rebuild the design per draw.
*******************************************************************************
version 17
clear all
set more off
args mode from to
set processors 1
do "00_globals.do"
global eligdir = cond("`mode'" == "timing", "elig", "elig_`mode'")
global matching_controls  logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta
global FC                 logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

*** firm controls at g-1, as b01
use permno year $FC using "${data}/masterfile.dta", clear
rename ($FC) (f_logta f_tobin_q f_roa f_cash_ta f_lev_ta f_capex_ta f_ppe_ta f_intan_ta)
gen _cohort = year + 1
keep permno _cohort f_*
tempfile x_pre
save `x_pre'

*** state controls and firm states, as b01 (8 Nov)
use state year unemp_rate estabs_exit_rate using "${data}/state_controls.dta", clear
gen _cohort = year + 1
drop year
rename (unemp_rate estabs_exit_rate) (f_unemp f_exit)
tempfile sc
save `sc'
use permno state hq_state using "${data}/masterfile.dta", clear
bys permno: keep if _n == 1
tempfile fs
save `fs'

*** masterfile without the real treatment
use "${data}/masterfile.dta", clear
drop treatyear ever_treated pre_year always_trt nopost
tempfile mf
save `mf'

tempname h
postfile `h' int rep int ntr double(b_pb b_cb b_pc b_cc t_pb t_cb t_pc t_cc) using "${data}/trap_ri/ri_`mode'_`from'.dta", replace
forvalues r = `from'/`to' {
    * same seeds as b01, so rep 0 reproduces the Table 4 match
    set seed 12345
    set sortseed 12345

    *** placebo treatment year, as MASTERFILE section 3
    use rep permno cohort focal_near if rep == `r' using "${data}/trap_ri/placebo_`mode'.dta", clear
    rename cohort _cohort
    tempfile dose
    save `dose'
    rename _cohort cohort
    keep if focal_near > 0.25
    collapse (min) treatyear = cohort, by(permno)
    tempfile trt
    save `trt'

    *** treatment flags, as MASTERFILE sections 6 and 7
    use `mf', clear
    merge m:1 permno using `trt', keep(master match) nogen
    gen byte ever_treated = !missing(treatyear)
    gen pre_year = treatyear - 1
    gen byte always_trt = ever_treated == 0 & share_always > 0.25 & !missing(share_always)
    replace always_trt = 1 if ever_treated == 0 & missing(share_always) & inlist(hq_state, "AK","CT","GA","IL","IN","MO","RI","WI")
    bys permno: egen last_obs = max(year)
    gen byte nopost = ever_treated == 1 & last_obs < treatyear
    drop last_obs
    tempfile mfr
    save `mfr'

    *** match, as b01
    gen byte treated = (ever_treated == 1 & year == pre_year)
    keep if treated == 1 | ever_treated == 0
    drop if always_trt == 1
    drop if nopost == 1
    gen sic3 = floor(sic4/10)
    egen byte nmiss = rowmiss($matching_controls sic3 year region)
    drop if nmiss
    gen long _ord = _n
    gen int _cohort = year + 1
    merge m:1 permno _cohort using "${data}/trap_ri/${eligdir}/bad_`r'.dta", keep(master match) nogen
    merge m:1 permno _cohort using "${data}/trap_ri/${eligdir}/hasinv.dta", keep(master match) nogen
    merge m:1 hq_state _cohort using "${data}/trap_ri/${eligdir}/nc_`r'.dta", keep(master match) nogen
    drop if ever_treated == 0 & (bad_inv == 1 | (has_inv != 1 & hq_nc == 1))
    drop _cohort bad_inv has_inv hq_nc
    sort _ord
    drop _ord
    set seed 12345
    set sortseed 12345
    cap kmatch ps treated $matching_controls, ematch(sic3 year region) nn(1) wor generate wgenerate att
    if _rc {
        post `h' (`r') (.) (.) (.) (.) (.) (.) (.) (.) (.)
        continue
    }
    keep if (treated == 1 & _KM_nc > 0 & !missing(_KM_nc)) | (treated == 0 & _KM_mw > 0 & !missing(_KM_mw))
    keep permno
    duplicates drop
    tempfile keep_inv
    save `keep_inv'

    *** stacks, as b01
    use `mfr', clear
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
    merge m:1 permno _cohort using "${data}/trap_ri/${eligdir}/bad_`r'.dta", keep(master match) nogen
    merge m:1 permno _cohort using "${data}/trap_ri/${eligdir}/hasinv.dta", keep(master match) nogen
    merge m:1 hq_state _cohort using "${data}/trap_ri/${eligdir}/nc_`r'.dta", keep(master match) nogen
    drop if ever_treated == 0 & (bad_inv == 1 | (has_inv != 1 & hq_nc == 1))
    drop bad_inv has_inv hq_nc
    gen et = year - _cohort
    gen dose = focal_near * (et >= 0)
    qui distinct permno if ever_treated == 1
    local ntr = r(ndistinct)

    *** the four Table 4 regressions; a draw without variation in a column is posted as missing
    local bpb = .
    local bcb = .
    local bpc = .
    local bcc = .
    local tpb = .
    local tcb = .
    local tpc = .
    local tcc = .
    cap ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
    if !_rc {
        local bpb = _b[trap]
        local tpb = _b[trap] / _se[trap]
    }
    cap ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
    if !_rc {
        local bcb = _b[trap]
        local tcb = _b[trap] / _se[trap]
    }
    cap ppmlhdfe patents dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
    if !_rc {
        local bpc = _b[dose]
        local tpc = _b[dose] / _se[dose]
    }
    cap ppmlhdfe cites5yr dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
    if !_rc {
        local bcc = _b[dose]
        local tcc = _b[dose] / _se[dose]
    }
    post `h' (`r') (`ntr') (`bpb') (`bcb') (`bpc') (`bcc') (`tpb') (`tcb') (`tpc') (`tcc')
}
postclose `h'
