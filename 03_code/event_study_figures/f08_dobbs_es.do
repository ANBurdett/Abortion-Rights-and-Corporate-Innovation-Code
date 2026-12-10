*******************************************************************************
* f08_dobbs_es.do -- FIGURE 7, event studies of Table 14.
* Produces:  fig_08_dobbs_es.pdf/.png (via plot_es.py), .csv
*            Panel A applications, B inventors, C female, D male = Table 14 columns (1)-(4);
*            binary (blue) and continuous (orange) in each panel.
* Question:  after the post-Dobbs abortion bans, do firms with inventors in the banning
*            states file fewer patent applications, and do they lose female inventors?
* Design:    stacked DiD on the Dobbs stack (build_python/build_dobbs_stack.py): each firm on
*            the year the bans in its inventors' states take effect (2021 Texas, 2022, 2023),
*            window -3..+2, clean controls in every cohort. Poisson PML. Firm x Cohort and
*            Year x Cohort FE; firm controls at g-1 x year; SIC3 x Year x Cohort FE; the
*            unemployment rate, the establishment exit rate and COVID-19 cases per 100,000
*            (cumulative to end-2021) of the firm's dominant inventor state, all in 2021, x year.
*            Clustered by state.
*              Panel A binary: Ban x Post = treated x 1(t >= coh)
*              Panel B continuous: share of 2019-21 inventors in the banning states x 1(t >= coh)
*              (1) patent applications (12-month publication rule) (2) inventors
*              (3) female inventors (4) male inventors. Treatment x 1(t = k), k = -3..2, base -1.
*              8 regressions, one per line.
* Input:     ${data}/dobbs_stack.dta, ${data}/state_controls.dta, ${data}/covid_state.dta
* Was:       DOBBS_v2.do / old t12_dobbs.do (archived 6 Nov 2026 in archive/nov2026_dobbs);
*            the specification is scratch_specsearch/ss_run_covid.do D 3 uxC (6 Nov 2026).
* Manos 2026-11-06: Dobbs adds SIC3 x Year x Cohort FE and state unemployment, establishment
*            exit and COVID-19 cases for the pandemic years in its pre-period.
* Manos 2026-11-14: window -3..+2 (+3 exists only for the Texas 2021 cohort).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

use state year unemp_rate estabs_exit_rate using "${data}/state_controls.dta", clear
keep if year == 2021
drop year
rename (unemp_rate estabs_exit_rate) (s_unemp s_exit)
tempfile sc
save `sc'

use "${data}/dobbs_stack.dta", clear
merge m:1 state using `sc', keep(master match) nogen
merge m:1 state using "${data}/covid_state.dta", keep(master match) keepusing(c_c) nogen
egen nm = rowmiss(f_* s_unemp s_exit c_c)
drop if nm
gen trap = treated * (et >= 0)
gen dose = sh * (et >= 0)
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta
global absS i.year#c.s_unemp i.year#c.s_exit i.year#c.c_c
global A permno#coh year#coh sic3#year#coh $absF $absS

foreach k in 3 2 {
   gen b_m`k' = treated * (et == -`k')
   gen c_m`k' = sh * (et == -`k')
}
foreach k in 0 1 2 {
   gen b_p`k' = treated * (et == `k')
   gen c_p`k' = sh * (et == `k')
}
global EV  b_m3 b_m2 b_p0 b_p1 b_p2
global CEV c_m3 c_m2 c_p0 c_p1 c_p2
local K -3 -2 0 1 2

tempname h
postfile `h' str40 panel str12 line int k double(b se) using "${figures}/fig_08_dobbs_es.dta", replace
ppmlhdfe apps $EV, absorb($A) cluster(st)
forvalues i = 1/5 {
   local v : word `i' of $EV
   post `h' ("Panel A: Patent applications") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe apps $CEV, absorb($A) cluster(st)
forvalues i = 1/5 {
   local v : word `i' of $CEV
   post `h' ("Panel A: Patent applications") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe n_inv $EV, absorb($A) cluster(st)
forvalues i = 1/5 {
   local v : word `i' of $EV
   post `h' ("Panel B: Inventors") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe n_inv $CEV, absorb($A) cluster(st)
forvalues i = 1/5 {
   local v : word `i' of $CEV
   post `h' ("Panel B: Inventors") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe n_fem $EV, absorb($A) cluster(st)
forvalues i = 1/5 {
   local v : word `i' of $EV
   post `h' ("Panel C: Female inventors") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe n_fem $CEV, absorb($A) cluster(st)
forvalues i = 1/5 {
   local v : word `i' of $CEV
   post `h' ("Panel C: Female inventors") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe n_male $EV, absorb($A) cluster(st)
forvalues i = 1/5 {
   local v : word `i' of $EV
   post `h' ("Panel D: Male inventors") ("Binary") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
ppmlhdfe n_male $CEV, absorb($A) cluster(st)
forvalues i = 1/5 {
   local v : word `i' of $CEV
   post `h' ("Panel D: Male inventors") ("Continuous") (`: word `i' of `K'') (_b[`v']) (_se[`v'])
}
postclose `h'

*==================== OUTPUT ====================
use "${figures}/fig_08_dobbs_es.dta", clear
export delimited using "${figures}/fig_08_dobbs_es.csv", replace
erase "${figures}/fig_08_dobbs_es.dta"
shell python3 "${esfig}/plot_es.py" "${figures}/fig_08_dobbs_es.csv" "${figures}/fig_08_dobbs_es" 95 wide ban
