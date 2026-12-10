*******************************************************************************
* tB1_trap_wild_bootstrap.do -- TABLE B1, Table 4 with wild bootstrap p-values.
* Produces:  Table_B1_trap_wild_bootstrap.tex
* Question:  most of the treated firms sit in a few states (TX alone holds 81 of
*            399), so standard errors clustered by state may be too small. Do the
*            Table 4 estimates survive a wild cluster bootstrap?
* Design:    the four Table 4 regressions, unchanged (ppmlhdfe). The bootstrap
*            runs on the same model refitted with glm, the fixed effects as
*            dummies, on the ppmlhdfe sample (glm keeps the firm x cohorts whose
*            outcome is always zero and then does not converge). boottest after
*            glm = score bootstrap (Kline and Santos 2012), clustered by state,
*            Webb weights, 9,999 draws (26 Nov 2026; was 999). glm reproduces the Table 4 coefficients.
*            4 regressions + 4 glm refits. About 40 minutes.
* Input:     ${data}/trap_stack.dta
* Was:       scratch boot/boot.do (28 Oct).
* Manos 2026-10-28: bootstrap p-values in an appendix table and a footnote only;
*            Table 4 keeps the clustered t-statistics.
* Manos 2026-10-28: renamed A1 -> A2; A1 is now the variable definitions.
* Manos 2026-10-29: renamed A2 -> B3; Appendix A is the variable definitions, Appendix B additional results.
* Manos 2026-10-30: stars from the bootstrap p-values, which are shown in parentheses (no t-statistics).
* Manos 2026-10-30: all tables use FE instead of fixed effects in the row labels.
* Manos 2026-11-06: renamed from tB4_trap_wild_bootstrap.do so the file matches the printed table number (B2).
* Manos 2026-11-20: appendix renumbered, was Table B2.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
set processors 2
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit
global ctrl i.year#c.(f_logta f_tobin_q f_roa f_cash_ta f_lev_ta f_capex_ta f_ppe_ta f_intan_ta f_unemp f_exit)

use "${data}/trap_stack.dta", clear
egen fc = group(permno _cohort)
egen yc = group(year _cohort)
tempfile s
save `s'

*==================== (1) PATENTS, BINARY ====================
ppmlhdfe patents trap, absorb(fc yc $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m1
keep if e(sample)
glm patents trap i.fc i.yc $ctrl, family(poisson) vce(cluster st)
boottest trap, reps(9999) weight(webb) seed(12345) nograph
matrix pb = (r(p))
matrix colnames pb = trap
   estadd matrix pb = pb : m1

*==================== (2) CITATIONS, BINARY ====================
use `s', clear
ppmlhdfe cites5yr trap, absorb(fc yc $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m2
keep if e(sample)
glm cites5yr trap i.fc i.yc $ctrl, family(poisson) vce(cluster st)
boottest trap, reps(9999) weight(webb) seed(12345) nograph
matrix pb = (r(p))
matrix colnames pb = trap
   estadd matrix pb = pb : m2

*==================== (3) PATENTS, CONTINUOUS ====================
use `s', clear
ppmlhdfe patents dose, absorb(fc yc $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m3
keep if e(sample)
glm patents dose i.fc i.yc $ctrl, family(poisson) vce(cluster st)
boottest dose, reps(9999) weight(webb) seed(12345) nograph
matrix pb = (r(p))
matrix colnames pb = dose
   estadd matrix pb = pb : m3

*==================== (4) CITATIONS, CONTINUOUS ====================
use `s', clear
ppmlhdfe cites5yr dose, absorb(fc yc $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m4
keep if e(sample)
glm cites5yr dose i.fc i.yc $ctrl, family(poisson) vce(cluster st)
boottest dose, reps(9999) weight(webb) seed(12345) nograph
matrix pb = (r(p))
matrix colnames pb = dose
   estadd matrix pb = pb : m4

estadd local ctrl "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe1  "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe2  "\$\checkmark\$" : m1 m2 m3 m4

*==================== OUTPUT ====================
esttab m1 m2 m3 m4 using "${tables}/Table_B1_trap_wild_bootstrap.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   cells(b(star pvalue(pb) fmt(3)) pb(par fmt(3))) ///
   rename(dose trap) keep(trap) ///
   coeflabels(trap "TRAP $\times$ Post") ///
   stats(ctrl fe1 fe2 N r2p, fmt(0 0 0 %9.0fc 3) ///
      labels("Firm and state controls" ///
             "Firm $\times$ Cohort FE" "Year $\times$ Cohort FE" ///
             "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and firm innovation, wild cluster bootstrap}" "\label{tab:trapboot}" ///
      "\def\cwA{4.8cm}\def\cwB{2.15cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Binary treatment}&\multicolumn{2}{c}{Continuous treatment}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Patents&Citations&Patents&Citations\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\") ///
   prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table repeats Table~\ref{tab:trapmain}" ///
      "with inference from a wild cluster bootstrap clustered by state. Because the outcomes are estimated by Poisson pseudo-maximum" ///
      "likelihood, the bootstrap is the score bootstrap of \citet{kline2012}, implemented with" ///
      "\citet{roodman2019}, with Webb weights and 9,999 draws. Treatment, sample, controls and" ///
      "fixed effects are as in Table~\ref{tab:trapmain}. Bootstrap \textit{p}-values are" ///
      "reported in parentheses, and the significance levels are based on them:" ///
      "\sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
