* b09_law_stacks.do -- BUILD, one matched stack per law (B8 joint table), into ${data}/law_stacks/.
* Was: scratch audit_12nov/b8/h2_law_stacks.do (12 Nov 2026). Manos 2026-11-12: B8 = matched joint stack.
* One matched stack per law on the FINAL coding, built line for line as
* build/b01_trap_stack.do (final coding, -5/+5 clean controls, firm + state controls at g-1).
* TRAP: masterfile treatment as is, clean controls elig_cw / nc_state_cw -> must equal trap_stack.dta.
* Other law L: treatyear = first cohort with > 25% of inventors in states adopting L (law_focal.dta);
*   always_trt = never-treated firm with > 25% of 1985-2018 inventor-years in pre-sample L states
*   (no inventors: HQ in one of them); nopost as b01; clean controls = same rule with L's own adoptions
*   (law_elig.dta / law_ncstate.dta).
version 17
clear all
set more off
set seed 12345
set sortseed 12345
do "00_globals.do"
global B "${data}/law_stacks"
cap mkdir "$B"
cd "$B"
global matching_controls  logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta
global FC                 logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta

*** firm controls at g-1
use permno year $FC using "${data}/masterfile.dta", clear
rename ($FC) (f_logta f_tobin_q f_roa f_cash_ta f_lev_ta f_capex_ta f_ppe_ta f_intan_ta)
gen _cohort = year + 1
keep permno _cohort f_*
save x_pre.dta, replace
*** state controls at g-1 (b01)
use state year unemp_rate estabs_exit_rate using "${data}/state_controls.dta", clear
gen _cohort = year + 1
drop year
rename (unemp_rate estabs_exit_rate) (f_unemp f_exit)
save x_sc.dta, replace
use permno state hq_state using "${data}/masterfile.dta", clear
bys permno: keep if _n == 1
save x_fs.dta, replace

*** per-law treatment inputs
use permno cohort focal_near using "${data}/focal_exposure.dta", clear
rename cohort _cohort
save dose_trap.dta, replace
use permno _cohort nc_share using "${data}/elig_cw.dta", clear
save elig_trap.dta, replace
use hq_state _cohort hq_nc using "${data}/nc_state_cw.dta", clear
save ncst_trap.dta, replace
foreach L in rtw rfra syg carry voterid {
    use permno cohort focal_near law using law_focal.dta if law == "`L'", clear
    drop law
    rename cohort _cohort
    save dose_`L'.dta, replace
    keep if focal_near > 0.25
    collapse (min) treatyear = _cohort, by(permno)
    save trt_`L'.dta, replace
    use permno share_always law using law_always.dta if law == "`L'", clear
    drop law
    rename share_always sh_al
    save al_`L'.dta, replace
    use permno _cohort nc_share law using law_elig.dta if law == "`L'", clear
    drop law
    save elig_`L'.dta, replace
    use hq_state _cohort hq_nc law using law_ncstate.dta if law == "`L'", clear
    drop law
    save ncst_`L'.dta, replace
}

local pre_rtw     AL AR AZ FL GA IA ID KS LA MS NC ND NE NV SC SD TN TX UT VA WY
local pre_rfra    CT RI
local pre_syg     UT
local pre_carry   VT
local pre_voterid HI
local id = 0
foreach L in trap rtw rfra syg carry voterid {
    local ++id
    di _n "================ `L' ================"
    use "${data}/masterfile.dta", clear
    if "`L'" != "trap" {
        gen long _ord = _n
        drop treatyear ever_treated pre_year always_trt nopost
        capture drop share_always
        merge m:1 permno using trt_`L'.dta, keep(master match) nogen
        gen byte ever_treated = !missing(treatyear)
        gen pre_year = treatyear - 1
        merge m:1 permno using al_`L'.dta, keep(master match) nogen
        gen byte always_trt = ever_treated == 0 & sh_al > 0.25 & !missing(sh_al)
        foreach s of local pre_`L' {
            replace always_trt = 1 if ever_treated == 0 & missing(sh_al) & hq_state == "`s'"
        }
        bys permno: egen last_obs = max(year)
        gen byte nopost = ever_treated == 1 & last_obs < treatyear
        drop last_obs sh_al
        sort _ord
        drop _ord
    }
    save mf_`L'.dta, replace

    *** match (b01 verbatim, law-specific clean controls)
    gen byte treated = (ever_treated == 1 & year == pre_year)
    keep if treated == 1 | ever_treated == 0
    drop if always_trt == 1
    drop if nopost == 1
    gen sic3 = floor(sic4/10)
    egen byte nmiss = rowmiss($matching_controls sic3 year region)
    drop if nmiss
    gen long _ord = _n
    gen int _cohort = year + 1
    merge m:1 permno _cohort using elig_`L'.dta, keep(master match) nogen
    merge m:1 hq_state _cohort using ncst_`L'.dta, keep(master match) nogen
    gen byte bad = ever_treated == 0 & ((nc_share > 0.25 & !missing(nc_share)) | (missing(nc_share) & hq_nc == 1))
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
    save keep_`L'.dta, replace

    *** sample and stacks (b01 verbatim)
    use mf_`L'.dta, clear
    merge m:1 permno using keep_`L'.dta, keep(match) nogen
    xtset permno year
    gen byte trap = ever_treated * (year >= treatyear)
    stackdid patents trap, tr(trap) gr(permno) w(-5 6) nevertreat nolog noregress clear
    keep if !missing(_cohort)
    merge m:1 permno _cohort using x_pre.dta, keep(master match) nogen
    merge m:1 permno _cohort using dose_`L'.dta, keep(master match) nogen
    replace focal_near = 0 if missing(focal_near)
    capture drop state hq_state
    merge m:1 permno using x_fs.dta, keep(master match) nogen
    merge m:1 state _cohort using x_sc.dta, keep(master match) nogen
    merge m:1 permno _cohort using elig_`L'.dta, keep(master match) nogen
    merge m:1 hq_state _cohort using ncst_`L'.dta, keep(master match) nogen
    gen byte bad = ever_treated == 0 & ((nc_share > 0.25 & !missing(nc_share)) | (missing(nc_share) & hq_nc == 1))
    drop if bad == 1
    drop nc_share hq_nc bad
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
    if "`L'" == "trap" {
        preserve
        sort permno _cohort year
        save x_trapchk.dta, replace
        use "${data}/trap_stack.dta", clear
        sort permno _cohort year
        di "REPRO CHECK: kept trap_stack.dta vs rebuilt TRAP stack, N kept = " _N
        capture noisily cf _all using x_trapchk.dta, all
        di "REPRO CHECK rc = " _rc
        restore
    }
    merge m:1 permno year using "${data}/tenure_firmyear.dta", keep(master match) keepusing(ten_new) nogen
    replace ten_new = 0 if missing(ten_new)
    gen byte lawid = `id'
    gen str8 law = "`L'"
    save stack_`L'.dta, replace
    qui distinct permno if ever_treated
    local ntr = r(ndistinct)
    qui distinct permno if !ever_treated
    di "STACK `L': rows " _N "  treated firms `ntr'  control firms " r(ndistinct)
}
cd "${code}"
