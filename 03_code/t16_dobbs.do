*******************************************************************************
* t16_dobbs.do -- TABLE 17 (Section 6), Dobbs bans and corporate innovation.
* Produces:  Table_16_dobbs.tex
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
*              (3) female inventors (4) male inventors. 8 regressions.
* Input:     ${data}/dobbs_stack.dta, ${data}/state_controls.dta, ${data}/covid_state.dta
* Was:       DOBBS_v2.do / old t12_dobbs.do (archived 6 Nov 2026 in archive/nov2026_dobbs);
*            the specification is scratch_specsearch/ss_run_covid.do D 3 uxC (6 Nov 2026).
* Manos 2026-11-20: South Carolina's six-week ban treated as Georgia's (ban year 2023).
* Manos 2026-11-06: Dobbs adds SIC3 x Year x Cohort FE and state unemployment, establishment
*            exit and COVID-19 cases for the pandemic years in its pre-period.
* Manos 2026-11-14: window -3..+2 (+3 exists only for the Texas 2021 cohort).
* Manos 2026-11-06: label column 5.4cm so the FE rows fit on one line.
* Manos 2026-11-21: space before the controls and FE rows (N and R2 end each panel); old file in backup/.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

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

*==================== PANEL A: BINARY ====================
ppmlhdfe apps trap, absorb($A) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a1
ppmlhdfe n_inv trap, absorb($A) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a2
ppmlhdfe n_fem trap, absorb($A) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a3
ppmlhdfe n_male trap, absorb($A) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a4

*==================== PANEL B: CONTINUOUS ====================
ppmlhdfe apps dose, absorb($A) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b1
ppmlhdfe n_inv dose, absorb($A) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b2
ppmlhdfe n_fem dose, absorb($A) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b3
ppmlhdfe n_male dose, absorb($A) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b4

estadd local ctrl "\$\checkmark\$" : b1 b2 b3 b4
estadd local sctl "\$\checkmark\$" : b1 b2 b3 b4
estadd local cov  "\$\checkmark\$" : b1 b2 b3 b4
estadd local fe1  "\$\checkmark\$" : b1 b2 b3 b4
estadd local fe2  "\$\checkmark\$" : b1 b2 b3 b4
estadd local fe3  "\$\checkmark\$" : b1 b2 b3 b4

*==================== OUTPUT ====================
esttab a1 a2 a3 a4 using "${tables}/Table_16_dobbs.tex", replace ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(trap) coeflabels(trap "Ban $\times$ Post") ///
   stats(N r2p, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{Dobbs bans and corporate innovation}" "\label{tab:dobbs}" ///
      "\def\cwA{5.40cm}\def\cwB{2.10cm}% column widths: label column, other columns (15.4cm text width)" "\setlength{\tabcolsep}{4pt}" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&Patent applications&Inventors&Female inventors&Male inventors\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\" "\hline" ///
      "\multicolumn{5}{l}{\textit{Panel A: Binary treatment}}\\") ///
   posthead("") prefoot("") postfoot("")
esttab b1 b2 b3 b4 using "${tables}/Table_16_dobbs.tex", append ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap) coeflabels(trap "Ban $\times$ Post") ///
   stats(N r2p ctrl sctl cov fe1 fe2 fe3, fmt(%9.0fc 3 0 0 0 0 0 0) ///
      labels("N" "Pseudo R$^2$" "\addlinespace Firm controls" "State controls" "COVID-19 cases" ///
             "Firm $\times$ Cohort FE" "Year $\times$ Cohort FE" "Industry $\times$ Year $\times$ Cohort FE")) ///
   prehead("\addlinespace" "\multicolumn{5}{l}{\textit{Panel B: Continuous treatment}}\\") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports stacked difference-in-differences estimates of" ///
      "the effect of the abortion bans that followed the Dobbs decision on firm innovation." ///
      "\textit{Ban} $\times$ \textit{Post} equals one after the bans take effect for firms with more" ///
      "than 25\% of their inventors over 2019 to 2021 in the states with a near-total ban or a six-week ban" ///
      "(Georgia and South Carolina). In Panel B, \textit{Ban} is the share of the firm's inventors in these states." ///
      "Each firm is assigned to the first year in which the bans in its states are in force," ///
      "and the estimation window is \$t-3\$ to \$t+2\$. \textit{Patent applications} is the number" ///
      "of patent applications filed, and \textit{Inventors} the number of US inventors on them," ///
      "also split by gender. Firm controls are measured in the year before the ban and interacted with year." ///
      "State controls are the unemployment rate and the establishment exit rate of the firm's" ///
      "state and \textit{COVID-19 cases} the cumulative number of cases per 100,000 residents" ///
      "by the end of 2021, all in 2021 and interacted with year. Estimated by Poisson" ///
      "pseudo-maximum likelihood, which drops firms whose outcome is zero in every year, so N" ///
      "differs across columns. \textit{T}-statistics, reported in parentheses, are based on" ///
      "standard errors clustered by state. Significance levels: \sym{*} \(p<0.10\)," ///
      "\sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
