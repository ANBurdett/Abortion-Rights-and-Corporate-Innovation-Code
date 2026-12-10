*******************************************************************************
* tB9_trap_overlap.do -- TABLE B9, TRAP laws and exposure to the other conservative laws.
* Produces:  Table_B9_trap_overlap.tex
* Question:  in Table 10 each law is estimated on its own stacks, so the TRAP stacks do not account for
*            the other laws coming into force during the estimation window. Does Table 4 hold when the
*            firm's exposure to the other five laws is held fixed?
* Design:    Table 4 (t04_trap_main.do) plus five indicators, one per law, equal to one in the years in which
*            more than 25% of the firm's inventors over [g-3, g-1] live in states where the law is in force
*            (build_python/build_overlap_exposure.py). 4 regressions.
* Input:     ${data}/trap_stack.dta, ${data}/overlap_exposure.dta
* Was:       scratch ~/abortion_build/overlap/reg.do (28 Nov 2026; the share version is not reported).
* Manos 2026-11-28: appendix table after Table B8, mentioned at the end of "Confounding events".
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

use "${data}/trap_stack.dta", clear
merge 1:1 permno _cohort year using "${data}/overlap_exposure.dta", keep(master match) nogen keepusing(o_*)
global O o_rtw o_rfra o_syg o_carry o_voterid

ppmlhdfe patents trap $O, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m1
ppmlhdfe cites5yr trap $O, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m2
ppmlhdfe patents dose $O, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m3
ppmlhdfe cites5yr dose $O, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m4
estadd local ctrl "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe1 "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe2 "\$\checkmark\$" : m1 m2 m3 m4

*==================== OUTPUT ====================
esttab m1 m2 m3 m4 using "${tables}/Table_B9_trap_overlap.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap $O) order(trap $O) ///
   coeflabels(trap "TRAP $\times$ Post" o_rtw "Right-to-work" o_rfra "Religious freedom (RFRA)" ///
      o_syg "Stand-your-ground" o_carry "Permitless carry" o_voterid "Voter photo ID") ///
   stats(ctrl fe1 fe2 N r2p, fmt(0 0 0 %9.0fc 3) ///
      labels("Firm and state controls" "Firm $\times$ Cohort FE" ///
             "Year $\times$ Cohort FE" "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and exposure to other conservative laws}" "\label{tab:trapoverlap}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Binary treatment}&\multicolumn{2}{c}{Continuous treatment}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Patents&Citations&Patents&Citations\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\") ///
   prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table repeats Table~\ref{tab:trapmain} adding, for each of the five other" ///
      "conservative laws of Table~\ref{tab:trapotherlaws}, an indicator that equals one in the years in which" ///
      "more than 25\% of the firm's inventors live in states where the law is in force. Inventor locations are" ///
      "measured over the three years before adoption, as for \textit{TRAP}. Treatment, sample, controls and" ///
      "fixed effects are as in Table~\ref{tab:trapmain}. Estimated by Poisson pseudo-maximum likelihood." ///
      "\textit{T}-statistics, reported in parentheses, are based on standard errors clustered by state." ///
      "Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." ///
      "\end{tablenotes}" "\end{threeparttable}")
