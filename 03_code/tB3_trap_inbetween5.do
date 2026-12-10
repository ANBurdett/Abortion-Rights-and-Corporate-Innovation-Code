*******************************************************************************
* tB3_trap_inbetween5.do -- TABLE B3, Table 4 with the in-between states as controls.
* Produces:  Table_B3_trap_inbetween5.tex
* Question:  does Table 4 depend on excluding the states with a TRAP law only in Jones and
*            Pineda-Torres (2024)? Here: AL AR KS OK SD back in their clean cohorts; NC ID never (Table B5).
* Design:    t04_trap_main.do line for line on ${data}/trap_stack_ib5.dta
*            (build_clean_controls_inbetween.py, build/b01i_trap_stack_inbetween.do ib5).
* Manos 2026-11-20: appendix table + event-study figure (Figure B3).
* Manos 2026-11-20: appendix renumbered, was Table B9.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

use "${data}/trap_stack_ib5.dta", clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

ppmlhdfe patents trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m1
ppmlhdfe cites5yr trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m2
ppmlhdfe patents dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m3
ppmlhdfe cites5yr dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m4

estadd local ctrl "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe1  "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe2  "\$\checkmark\$" : m1 m2 m3 m4

*==================== OUTPUT ====================
esttab m1 m2 m3 m4 using "${tables}/Table_B3_trap_inbetween5.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap) ///
   coeflabels(trap "TRAP $\times$ Post") ///
   stats(ctrl fe1 fe2 N r2p, fmt(0 0 0 %9.0fc 3) ///
      labels("Firm and state controls" "Firm $\times$ Cohort FE" ///
             "Year $\times$ Cohort FE" "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and firm innovation, in-between states as controls}" "\label{tab:trapinbetween5}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Binary treatment}&\multicolumn{2}{c}{Continuous treatment}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Patents&Citations&Patents&Citations\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\") ///
   prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports the estimates of Table~\ref{tab:trapmain} with" ///
      "a broader control group. In Table~\ref{tab:trapmain}, firms with inventors in the seven states" ///
      "that adopt a TRAP law under \citet{jones2024} but not under \citet{austin2019} are never" ///
      "controls. Here, firms with inventors in Alabama, Arkansas, Kansas, Oklahoma and South Dakota" ///
      "are controls in the cohorts in which these states' laws fall outside the five-year window." ///
      "North Carolina and Idaho, whose laws predate the sample, remain excluded." ///
      "\textit{TRAP} $\times$ \textit{Post} equals one after adoption for firms with more" ///
      "than 25\% of their inventors in the adopting states. In columns (3) and (4), \textit{TRAP} is the share" ///
      "of the firm's inventors living in the adopting states over the three years before" ///
      "adoption. The dependent variables are the number of patents filed and the number of" ///
      "citations those patents receive within five years of the grant date, estimated by" ///
      "Poisson pseudo-maximum likelihood. Treated firms are matched to control firms in" ///
      "the same three-digit SIC industry, year and Census region. Control firms have less than" ///
      "25\% of their inventors in states that adopt a TRAP law within five years of the adoption" ///
      "year \citep{cengiz2019}. Firm controls and state controls (the unemployment rate and the" ///
      "establishment exit rate of the firm's main inventor state) are measured in the year before" ///
      "adoption and interacted with year. The estimation window is \$t-5\$ to" ///
      "\$t+5\$. \textit{T}-statistics, reported in parentheses, are based on standard errors" ///
      "clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\)," ///
      "\sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
