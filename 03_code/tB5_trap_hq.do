*******************************************************************************
* tB5_trap_hq.do -- TABLE B5, TRAP laws and firm innovation, headquarters state.
* Produces:  Table_B5_trap_hq.tex
* Question:  does the effect in Table 4 appear when treatment is assigned by the
*            state of the firm's headquarters, as in the earlier literature,
*            instead of where its inventors live?
* Design:    the Table 4 design on the HQ sample (b02_trap_stack_hq.do), Poisson
*            PML, Firm x Cohort and Year x Cohort fixed effects, firm controls at
*            g-1 x year, clustered by HQ state. Binary treatment only (one HQ per
*            firm). 2 regressions.
* Input:     ${data}/trap_stack_hq.dta
* Was:       TRAP_bridge_YD.do column B6 (archived 27 Oct).
* Manos 2026-10-26: HQ columns only, patents and citations.
* Manos 2026-10-30: moved to the appendix as Table B2 (was Table 5, t05_trap_hq.do).
* Manos 2026-10-30: all tables use FE instead of fixed effects in the row labels.
* Manos 2026-11-06: renamed from tB2_trap_hq.do so the file matches the printed table number (B5).
* Manos 2026-11-20: appendix renumbered, was Table B5.
* Manos 2026-11-27: renumbered B4 -> B5 (new Table B4, treatment cutoffs).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

use "${data}/trap_stack_hq.dta", clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort $absF) cluster(st_hq)
   estadd scalar r2p = e(r2_p)
   eststo m1
ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort $absF) cluster(st_hq)
   estadd scalar r2p = e(r2_p)
   eststo m2

estadd local ctrl "\$\checkmark\$" : m1 m2
estadd local fe1  "\$\checkmark\$" : m1 m2
estadd local fe2  "\$\checkmark\$" : m1 m2

*==================== OUTPUT ====================
esttab m1 m2 using "${tables}/Table_B5_trap_hq.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(trap) coeflabels(trap "TRAP (HQ) $\times$ Post") ///
   stats(ctrl fe1 fe2 N r2p, fmt(0 0 0 %9.0fc 3) ///
      labels("Firm and state controls" "Firm $\times$ Cohort FE" ///
             "Year $\times$ Cohort FE" "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and firm innovation, headquarters state}" "\label{tab:traphq}" ///
      "\def\cwA{6.0cm}\def\cwB{2.60cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{2}{C{\cwB}}}" "\hline\hline" ///
      "&Patents&Citations\\" "\cmidrule(lr){2-2}\cmidrule(lr){3-3}" "&(1)&(2)\\") ///
   prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table repeats the binary" ///
      "columns of Table~\ref{tab:trapmain} with treatment assigned by the state of the" ///
      "firm's headquarters. \textit{TRAP (HQ)} $\times$ \textit{Post} equals one after" ///
      "the headquarters state adopts a TRAP law. Treated firms are matched to control" ///
      "firms in the same three-digit SIC industry, year and Census region of the" ///
      "headquarters. Estimated by Poisson pseudo-maximum likelihood. Firm and state controls are" ///
      "measured in the year before adoption and interacted with year. \textit{T}-statistics, reported in" ///
      "parentheses, are based on standard errors clustered by headquarters state." ///
      "Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
