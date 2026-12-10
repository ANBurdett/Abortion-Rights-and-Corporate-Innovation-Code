*******************************************************************************
* b04_trap_alpha.do -- BUILD. Abnormal returns of the firms in the TRAP stacks.
* Produces:  ${data}/trap_alpha_monthly.dta  firm-cohort x month, years g-5..g+5
*                                            (calendar-time portfolios, Table B6)
*            ${data}/trap_alpha_grouped.dta  firm-cohort x window: alpha over
*                                            [g-5, g-1] (post=0) and [g, g+4] (post=1)
*                                            under FF3, FF3 + momentum, FF5,
*                                            FF5 + momentum (Tables 11, 12A)
*            ${data}/trap_alpha_pseudo.dta   the same with the event moved four
*                                            years early: [g-9, g-5] and [g-4, g-1]
*                                            (Table 12B)
* Design:    the firm-cohorts of trap_stack.dta (Table 4 sample). Alpha = intercept
*            of the firm's monthly excess return (%) on the factors, at least 24
*            monthly returns in the window. Winsorized 1/99 by cohort and window.
* Input:     ${newm}/monthly_returns.dta  CRSP monthly universe, CIZ format (all 666 stack firms);
*               MthRet includes delisting returns. (The 3 Nov 2026 pull in ${raw}/04_firms/crsp_monthly/
*               covers only 518 of the 666 and is not used.)
*            ${raw}/04_firms/crsp_monthly/F-F_*.csv  Ken French library, downloaded
*               3 Nov 2026 (FF3, FF5 2x3, momentum; 202609 CRSP vintage)
*            ${data}/trap_stack.dta
* Was:       first version (archive/nov2026_section6_v1) built one alpha per window
*            under FF5 + momentum only, plus Bessembinder (2018) wealth creation.
* Manos 2026-11-03: grouped DiD on alphas, four factor models, pseudo adoption at
*            g-4; Bessembinder (2018) dropped.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
global M "${raw}/04_firms/crsp_monthly"

*---- factors. Each model takes its factors from its own file (20 Nov 2026): FF3 = mktrf smb3 hml; FF5 = mktrf5 smb hml5 rmw cma (Mkt-RF from the FF5 file since 30 Nov 2026: differs from the FF3 file in 113 of 492 months).
*     (HML is identical in the two files in this vintage; SMB is not.)
*---- factors. The csv files carry the annual series below the monthly one; keep 6-digit dates
import delimited "${M}/F-F_Research_Data_Factors.csv", varnames(nonames) stringcols(_all) clear
keep if ustrregexm(strtrim(v1), "^[0-9]{6}$")
destring v1-v5, replace
rename (v1 v2 v3 v4 v5) (yyyymm mktrf smb3 hml rf)
save "${data}/interim/ff3.dta", replace

import delimited "${M}/F-F_Research_Data_5_Factors_2x3.csv", varnames(nonames) stringcols(_all) clear
keep if ustrregexm(strtrim(v1), "^[0-9]{6}$")
destring v1-v7, replace
rename (v1 v2 v3 v4 v5 v6) (yyyymm mktrf5 smb hml5 rmw cma)
keep yyyymm mktrf5 smb hml5 rmw cma
save "${data}/interim/ff5.dta", replace

import delimited "${M}/F-F_Momentum_Factor.csv", varnames(nonames) stringcols(_all) clear
keep if ustrregexm(strtrim(v1), "^[0-9]{6}$")
destring v1 v2, replace
rename (v1 v2) (yyyymm umd)
merge 1:1 yyyymm using "${data}/interim/ff3.dta", keep(match) nogen
merge 1:1 yyyymm using "${data}/interim/ff5.dta", keep(match) nogen
gen ym = ym(floor(yyyymm/100), mod(yyyymm,100))
format ym %tm
* factors stay in percent; the T-bill rate is also kept as a decimal
gen rf_d = rf/100
drop yyyymm
save "${data}/interim/ff_factors.dta", replace
erase "${data}/interim/ff3.dta"
erase "${data}/interim/ff5.dta"

*---- CRSP monthly. Months with two distributions appear twice, with the same return
use PERMNO YYYYMM MthRet MthPrevCap using "${newm}/monthly_returns.dta", clear
rename PERMNO permno
gen ym = ym(floor(YYYYMM/100), mod(YYYYMM,100))
format ym %tm
duplicates drop permno ym, force
drop YYYYMM
save "${data}/interim/crsp_m.dta", replace

*---- firm-cohorts of the stacks: treatment, dose, state, controls at g-1
use "${data}/trap_stack.dta", clear
collapse (max) treated=ever_treated dose (first) st f_*, by(permno _cohort)
save "${data}/interim/alpha_fc.dta", replace

*---- firm-cohort x month panel, years g-5..g+5
use "${data}/interim/alpha_fc.dta", clear
joinby permno using "${data}/interim/crsp_m.dta"
gen yr = year(dofm(ym))
gen et = yr - _cohort
keep if inrange(et, -5, 5) & MthRet < .
merge m:1 ym using "${data}/interim/ff_factors.dta", keep(match) nogen
gen exret = 100*MthRet - rf
label var exret "Monthly return minus T-bill, %"
compress
save "${data}/trap_alpha_monthly.dta", replace

*==================== ALPHAS, [g-5, g-1] AND [g, g+4] ====================
use "${data}/trap_alpha_monthly.dta", clear
keep if inrange(et, -5, 4)
gen post = et >= 0
egen fcw = group(permno _cohort post)
bys fcw: egen nm = count(exret)
keep if nm >= 24
preserve
statsby a3=_b[_cons], by(fcw) clear: reg exret mktrf smb3 hml
save "${data}/interim/a3.dta", replace
restore
preserve
statsby a4=_b[_cons], by(fcw) clear: reg exret mktrf smb3 hml umd
save "${data}/interim/a4.dta", replace
restore
preserve
statsby a5=_b[_cons], by(fcw) clear: reg exret mktrf5 smb hml5 rmw cma
save "${data}/interim/a5.dta", replace
restore
preserve
statsby a6=_b[_cons], by(fcw) clear: reg exret mktrf5 smb hml5 rmw cma umd
save "${data}/interim/a6.dta", replace
restore
bys fcw: keep if _n == 1
keep fcw permno _cohort post treated dose st f_*
merge 1:1 fcw using "${data}/interim/a3.dta", nogen
merge 1:1 fcw using "${data}/interim/a4.dta", nogen
merge 1:1 fcw using "${data}/interim/a5.dta", nogen
merge 1:1 fcw using "${data}/interim/a6.dta", nogen
winsor2 a3 a4 a5 a6, cuts(1 99) replace by(_cohort post)
* firm-cohorts with an alpha in both windows (Table 11)
bys permno _cohort: gen byte both = _N == 2
drop fcw
label var a3 "Alpha, FF3, % per month"
label var a4 "Alpha, FF3 + momentum, % per month"
label var a5 "Alpha, FF5, % per month"
label var a6 "Alpha, FF5 + momentum, % per month"
label var post "1 = [g, g+4], 0 = [g-5, g-1]"
compress
save "${data}/trap_alpha_grouped.dta", replace

*==================== PSEUDO ADOPTION FOUR YEARS EARLY: [g-9, g-5] AND [g-4, g-1] ====================
use "${data}/interim/alpha_fc.dta", clear
joinby permno using "${data}/interim/crsp_m.dta"
gen yr = year(dofm(ym))
gen et = yr - _cohort
keep if inrange(et, -9, -1) & MthRet < .
merge m:1 ym using "${data}/interim/ff_factors.dta", keep(match) nogen
gen exret = 100*MthRet - rf
gen post = et >= -4
egen fcw = group(permno _cohort post)
bys fcw: egen nm = count(exret)
keep if nm >= 24
preserve
statsby a3=_b[_cons], by(fcw) clear: reg exret mktrf smb3 hml
save "${data}/interim/a3.dta", replace
restore
preserve
statsby a4=_b[_cons], by(fcw) clear: reg exret mktrf smb3 hml umd
save "${data}/interim/a4.dta", replace
restore
preserve
statsby a5=_b[_cons], by(fcw) clear: reg exret mktrf5 smb hml5 rmw cma
save "${data}/interim/a5.dta", replace
restore
preserve
statsby a6=_b[_cons], by(fcw) clear: reg exret mktrf5 smb hml5 rmw cma umd
save "${data}/interim/a6.dta", replace
restore
bys fcw: keep if _n == 1
keep fcw permno _cohort post treated dose st f_*
merge 1:1 fcw using "${data}/interim/a3.dta", nogen
merge 1:1 fcw using "${data}/interim/a4.dta", nogen
merge 1:1 fcw using "${data}/interim/a5.dta", nogen
merge 1:1 fcw using "${data}/interim/a6.dta", nogen
winsor2 a3 a4 a5 a6, cuts(1 99) replace by(_cohort post)
drop fcw
label var post "1 = [g-4, g-1], 0 = [g-9, g-5]"
compress
save "${data}/trap_alpha_pseudo.dta", replace
erase "${data}/interim/a3.dta"
erase "${data}/interim/a4.dta"
erase "${data}/interim/a5.dta"
erase "${data}/interim/a6.dta"
