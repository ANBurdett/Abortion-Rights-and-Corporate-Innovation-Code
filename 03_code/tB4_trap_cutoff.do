*******************************************************************************
* tB4_trap_cutoff.do -- TABLE B4, Table 4 with other treatment cutoffs.
* Produces:  Table_B4_trap_cutoff.tex
* Question:  does Table 4 depend on the 25% cutoff that defines treated firms and the
*            control pool? Here the cutoff is 5, 10, 15, 20 and 30%. The cutoff moves the
*            treated firms (share above it), the clean controls (share at or below it in the
*            states with a law within five years) and the always-treated exclusion.
* Design:    t04_trap_main.do line for line on ${data}/cutoff/trap_stack_cXX.dta
*            (build/MASTERFILE_cutoff.do XX, build/b01k_trap_stack_cutoff.do XX).
*            One row per cutoff: the four Table 4 estimates, N (patent regressions) and the
*            mean share of inventors in the adopting states, treated and control firm-cohorts.
* Manos 2026-11-27: new appendix table; 25% left out (it is Table 4); higher cutoffs left out.
* Manos 2026-11-28: N column dropped (space); "Firm and state controls" -> "Baseline controls".
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

*** 5% cutoff
use "${data}/cutoff/trap_stack_c05.dta", clear
ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c05_1
ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c05_2
ppmlhdfe patents dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c05_3
ppmlhdfe cites5yr dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c05_4
bys permno _cohort: keep if _n == 1
sum focal_near if ever_treated == 1
local sht_c05 = r(mean)
sum focal_near if ever_treated == 0
local shc_c05 = r(mean)

*** 10% cutoff
use "${data}/cutoff/trap_stack_c10.dta", clear
ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c10_1
ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c10_2
ppmlhdfe patents dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c10_3
ppmlhdfe cites5yr dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c10_4
bys permno _cohort: keep if _n == 1
sum focal_near if ever_treated == 1
local sht_c10 = r(mean)
sum focal_near if ever_treated == 0
local shc_c10 = r(mean)

*** 15% cutoff
use "${data}/cutoff/trap_stack_c15.dta", clear
ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c15_1
ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c15_2
ppmlhdfe patents dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c15_3
ppmlhdfe cites5yr dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c15_4
bys permno _cohort: keep if _n == 1
sum focal_near if ever_treated == 1
local sht_c15 = r(mean)
sum focal_near if ever_treated == 0
local shc_c15 = r(mean)

*** 20% cutoff
use "${data}/cutoff/trap_stack_c20.dta", clear
ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c20_1
ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c20_2
ppmlhdfe patents dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c20_3
ppmlhdfe cites5yr dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c20_4
bys permno _cohort: keep if _n == 1
sum focal_near if ever_treated == 1
local sht_c20 = r(mean)
sum focal_near if ever_treated == 0
local shc_c20 = r(mean)

*** 30% cutoff
use "${data}/cutoff/trap_stack_c30.dta", clear
ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c30_1
ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c30_2
ppmlhdfe patents dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c30_3
ppmlhdfe cites5yr dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   eststo c30_4
bys permno _cohort: keep if _n == 1
sum focal_near if ever_treated == 1
local sht_c30 = r(mean)
sum focal_near if ever_treated == 0
local shc_c30 = r(mean)

*==================== OUTPUT ====================
* Coefficient, t-statistic and stars for each stored model, the way esttab prints them
* (t distribution when the model reports degrees of freedom). Mechanical, so a loop.
foreach m in c05_1 c05_2 c05_3 c05_4 c10_1 c10_2 c10_3 c10_4 c15_1 c15_2 c15_3 c15_4 c20_1 c20_2 c20_3 c20_4 c30_1 c30_2 c30_3 c30_4 {
   estimates restore `m'
   local vn = cond(strpos("`m'", "_1") | strpos("`m'", "_2"), "trap", "dose")
   local tt = _b[`vn'] / _se[`vn']
   local pp = cond(missing(e(df_r)), 2*normal(-abs(`tt')), 2*ttail(e(df_r), abs(`tt')))
   local ss = cond(`pp' < 0.01, "***", cond(`pp' < 0.05, "**", cond(`pp' < 0.10, "*", "")))
   local b_`m' : di %6.3f _b[`vn']
   local b_`m' = trim("`b_`m''") + "\sym{`ss'}"
   local t_`m' : di %5.2f `tt'
   local t_`m' = "(" + trim("`t_`m''") + ")"
   local n_`m' : di %9.0fc e(N)
   local n_`m' = trim("`n_`m''")
}
* Shares in percent: two decimals for controls (all below 1%)
foreach c in c05 c10 c15 c20 c30 {
   local sht_`c' : di %3.0f 100*`sht_`c''
   local sht_`c' = trim("`sht_`c''") + "\%"
   local shc_`c' : di %4.2f 100*`shc_`c''
   local shc_`c' = trim("`shc_`c''") + "\%"
}

file open tb using "${tables}/Table_B4_trap_cutoff.tex", write replace
file write tb "\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" _n
file write tb "\caption{TRAP laws and firm innovation, other treatment cutoffs}" _n
file write tb "\label{tab:trapcutoff}" _n
file write tb "\def\cwA{3.3cm}\def\cwB{1.50cm}% column widths: label column, other columns" _n
file write tb "\begin{threeparttable}" _n
file write tb "\begin{tabular}{p{\cwA}*{6}{C{\cwB}}}" _n
file write tb "\hline\hline" _n
file write tb "&\multicolumn{2}{c}{Binary treatment}&\multicolumn{2}{c}{Continuous treatment}&\multicolumn{2}{c}{\shortstack{Inventors in\\adopting states}}\\" _n
file write tb "\cmidrule(lr){2-3}\cmidrule(lr){4-5}\cmidrule(lr){6-7}" _n
file write tb "Cutoff&Patents&Citations&Patents&Citations&Treated&Control\\" _n
file write tb "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}\cmidrule(lr){6-6}\cmidrule(lr){7-7}" _n
file write tb "&(1)&(2)&(3)&(4)&(5)&(6)\\" _n
file write tb "\hline" _n
file write tb "5\%&`b_c05_1'&`b_c05_2'&`b_c05_3'&`b_c05_4'&`sht_c05'&`shc_c05'\\" _n
file write tb "&`t_c05_1'&`t_c05_2'&`t_c05_3'&`t_c05_4'&&\\" _n
file write tb "10\%&`b_c10_1'&`b_c10_2'&`b_c10_3'&`b_c10_4'&`sht_c10'&`shc_c10'\\" _n
file write tb "&`t_c10_1'&`t_c10_2'&`t_c10_3'&`t_c10_4'&&\\" _n
file write tb "15\%&`b_c15_1'&`b_c15_2'&`b_c15_3'&`b_c15_4'&`sht_c15'&`shc_c15'\\" _n
file write tb "&`t_c15_1'&`t_c15_2'&`t_c15_3'&`t_c15_4'&&\\" _n
file write tb "20\%&`b_c20_1'&`b_c20_2'&`b_c20_3'&`b_c20_4'&`sht_c20'&`shc_c20'\\" _n
file write tb "&`t_c20_1'&`t_c20_2'&`t_c20_3'&`t_c20_4'&&\\" _n
file write tb "30\%&`b_c30_1'&`b_c30_2'&`b_c30_3'&`b_c30_4'&`sht_c30'&`shc_c30'\\" _n
file write tb "&`t_c30_1'&`t_c30_2'&`t_c30_3'&`t_c30_4'&&\\" _n
file write tb "\hline" _n
file write tb "Baseline controls&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&&\\" _n
file write tb "Firm \$\times\$ Cohort FE&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&&\\" _n
file write tb "Year \$\times\$ Cohort FE&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&&\\" _n
file write tb "\hline\hline" _n
file write tb "\end{tabular}" _n
file write tb "\begin{tablenotes}[flushleft]" _n
file write tb "\footnotesize" _n
file write tb "\item[] \emph{Notes:} This table reports the estimates of Table~\ref{tab:trapmain} with the" _n
file write tb "cutoff that defines treated and control firms set at 5, 10, 15, 20 and 30\%, instead of 25\%." _n
file write tb "Treated firms have more than the cutoff of their inventors in the adopting states. Control" _n
file write tb "firms have no more than the cutoff of their inventors in states that adopt a TRAP law within" _n
file write tb "five years of the adoption year. Each row is a separate sample, matched and stacked as in" _n
file write tb "Table~\ref{tab:trapmain}. Columns (5)" _n
file write tb "and (6) report the average share of inventors living in the adopting states over the three" _n
file write tb "years before adoption, for treated and control firms. Estimated by Poisson pseudo-maximum" _n
file write tb "likelihood. \textit{T}-statistics, reported in parentheses, are based on standard errors" _n
file write tb "clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\)," _n
file write tb "\sym{***} \(p<0.01\)." _n
file write tb "\end{tablenotes}" _n
file write tb "\end{threeparttable}" _n
file close tb
