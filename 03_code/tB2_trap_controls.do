*******************************************************************************
* tB2_trap_controls.do -- TABLE B2, Table 4 without controls.
* Produces:  Table_B2_trap_controls.tex
* Question:  does the main result depend on the controls?
* Design:    the Table 4 design (stacked DiD, Poisson PML, clustered by state) on the
*            caliper-matched stack (0.2 SD of the logit index, Austin 2011), with
*            Firm x Cohort and Year x Cohort FE only, no firm or state controls.
*            Columns 1-2 binary treatment, 3-4 continuous dose (Table 4 layout). 4 regressions.
* Input:     ${data}/trap_stack_caliper.dta (build/b01c_trap_stack_caliper.do)
* Was:       six columns on trap_stack.dta (no controls, state controls, industry FE);
*            kept as backup/tB4_trap_controls_6col_14nov.do.
* Manos 2026-11-14: any no-controls specification uses the caliper match, to account
*            for the difference observed in Table 2.
* Manos 2026-11-15: B4 = the no-controls version only.
* Manos 2026-11-20: P5 match (pre-period patents and citations in the score); note updated.
* Manos 2026-11-21: four columns as Table 4 (binary | continuous); old two-panel file in backup/.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
set processors 2
eststo clear

use "${data}/trap_stack_caliper.dta", clear

*==================== PANEL A: BINARY ====================
ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a1
ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a2

*==================== PANEL B: CONTINUOUS ====================
ppmlhdfe patents dose, absorb(permno#_cohort year#_cohort) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b1
ppmlhdfe cites5yr dose, absorb(permno#_cohort year#_cohort) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b2

estadd local ctrl "\$\times\$" : a1 a2 b1 b2
estadd local fe1  "\$\checkmark\$" : a1 a2 b1 b2
estadd local fe2  "\$\checkmark\$" : a1 a2 b1 b2

*==================== OUTPUT (Table 4 layout) ====================
esttab a1 a2 b1 b2 using "${tables}/Table_B2_trap_controls.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap) ///
   coeflabels(trap "TRAP $\times$ Post") ///
   stats(ctrl fe1 fe2 N r2p, fmt(0 0 0 %9.0fc 3) ///
      labels("Firm and state controls" "Firm $\times$ Cohort FE" ///
             "Year $\times$ Cohort FE" "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and firm innovation, no controls}" "\label{tab:trapcontrols}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Binary treatment}&\multicolumn{2}{c}{Continuous treatment}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Patents&Citations&Patents&Citations\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\") ///
   prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports the estimates of Table~\ref{tab:trapmain}" ///
      "without firm or state controls. Because we do not control for the differences in observable" ///
      "characteristics between treated and control firms reported in Table~\ref{tab:summary}," ///
      "we re-match treated and control firms with a stricter caliper of 0.2 standard deviations of the logit" ///
      "of the propensity score \citep{austin2011}. This improves the balance" ///
      "between treated and control firms, particularly with respect to size and intangibles." ///
      "In columns (3) and (4), \textit{TRAP} is the share of the firm's inventors living in the adopting states" ///
      "over the three years before adoption. Estimated by Poisson pseudo-maximum likelihood." ///
      "\textit{T}-statistics, reported in parentheses, are based on standard errors" ///
      "clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\)," ///
      "\sym{***} \(p<0.01\)." ///
      "\end{tablenotes}" "\end{threeparttable}")
