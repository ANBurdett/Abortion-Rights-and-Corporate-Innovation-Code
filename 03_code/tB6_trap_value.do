*******************************************************************************
* tB6_trap_value.do -- TABLE B6, TRAP laws and patent value.
* Produces:  Table_B6_trap_value.tex
* Question:  does the value of the patents treated firms file fall after the law?
* Design:    the Table 4 design (matched stacked DiD, Poisson PML, Firm x Cohort and
*            Year x Cohort FE, firm controls at g-1 x year, clustered by state).
*            Outcome: total KPSS value (Kogan et al. 2017, $ million, real) of the patents
*            the firm files in the year; each patent valued at its grant date and assigned
*            to its filing year (build_python/build_value_filing.py); winsorized 1/99 in
*            the stack. (1) binary treatment (2) continuous dose. 2 regressions.
* Input:     ${data}/trap_stack.dta, ${data}/value_filing_firmyear.dta
* Was:       03_code/scratch_value/value_pp.do (6 Nov 2026).
* Manos 2026-11-06: appendix table; the text reports both columns.
* Manos 2026-11-20: value of the US-inventor patents of Table 4 only (build_value_filing.py).
* Manos 2026-11-20: appendix renumbered, was Table B6.
* Manos 2026-11-27: renumbered B5 -> B6 (new Table B4, treatment cutoffs).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

use "${data}/trap_stack.dta", clear
merge m:1 permno year using "${data}/value_filing_firmyear.dta", keep(master match) nogen keepusing(val_f)
replace val_f = 0 if missing(val_f)
winsor2 val_f, cuts(1 99) replace
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

ppmlhdfe val_f trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m1
ppmlhdfe val_f dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m2

estadd local ctrl "\$\checkmark\$" : m1 m2
estadd local fe1  "\$\checkmark\$" : m1 m2
estadd local fe2  "\$\checkmark\$" : m1 m2

*==================== OUTPUT ====================
esttab m1 m2 using "${tables}/Table_B6_trap_value.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap) ///
   coeflabels(trap "TRAP $\times$ Post") ///
   stats(ctrl fe1 fe2 N r2p, fmt(0 0 0 %9.0fc 3) ///
      labels("Firm and state controls" "Firm $\times$ Cohort FE" ///
             "Year $\times$ Cohort FE" "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and patent value}" "\label{tab:trapvalue}" ///
      "\def\cwA{4.6cm}\def\cwB{2.80cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{2}{C{\cwB}}}" "\hline\hline" ///
      "&Binary&Continuous\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}" ///
      "&(1)&(2)\\") ///
   prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports the estimates of Table~\ref{tab:trapmain} with the value" ///
      "of the firm's patents as the dependent variable. Following \citet{kogan2017}, each patent is" ///
      "valued at its grant date by the stock market reaction to the grant, and the value is assigned" ///
      "to the year in which the patent was filed. The dependent variable is the total value of the" ///
      "patents the firm files in the year, in millions of real dollars. Column (1) reports the binary" ///
      "treatment and column (2) the continuous treatment. Estimated by Poisson pseudo-maximum" ///
      "likelihood. Treatment, sample, controls and fixed effects are as in Table~\ref{tab:trapmain}." ///
      "\textit{T}-statistics, reported in parentheses, are based on standard errors clustered by" ///
      "state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." ///
      "\end{tablenotes}" "\end{threeparttable}")
