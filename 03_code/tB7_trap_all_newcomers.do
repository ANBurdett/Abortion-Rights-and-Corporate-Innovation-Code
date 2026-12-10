*******************************************************************************
* tB7_trap_all_newcomers.do -- TABLE B7, all newcomers, experienced and inexperienced.
* Produces:  Table_B7_trap_all_newcomers.tex
* Question:  the newcomers of Tables 7 and 8 (Bernstein 2015) must have patented at another public firm
*            before joining, which leaves out junior inventors. Do the results hold for all newcomers, and
*            for experienced and inexperienced newcomers alike?
* Design:    three-year blocks of Tables 7 and 8 (build_bernstein_flows.py). Poisson PML, clustered by state.
*            Panel A binary, Panel B continuous (Table 7 design), Panel C within firms (Table 8 design).
*              (1) All newcomers         first patent at the firm in the block (new)
*              (2) Share of newcomers    new, exposure(new + stayers)
*              (3) Experienced           an earlier patent at another public firm (new_b, the Table 7/8 newcomers)
*              (4) Inexperienced         no earlier patent at a public firm (new_first); (3) + (4) = (1)
*            12 regressions.
* Input:     ${flows}/bernstein_flows_firm.dta, ${flows}/bernstein_flows_wf.dta, ${data}/trap_stack.dta
* Was:       Table B7 (types of yearly new arrivals, within_firm.dta) and Table B8 (all newcomers),
*            old files in backup/b7b8_merge_28nov2026. Scratch ~/abortion_build/newtypes.
* Manos 2026-11-28: one table, experienced and inexperienced newcomers, three panels.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1 | et >= 0
bysort permno _cohort: egen D = max(dose)
bysort permno _cohort: egen T = max(ever_treated)
keep if year == _cohort - 1
keep permno _cohort st T D f_*
tempfile fc
save `fc'

*==================== PANELS A AND B, FIRM LEVEL ====================
use "${flows}/bernstein_flows_firm.dta", clear
merge m:1 permno _cohort using `fc', keep(match) nogen
* block p = -2 is years -6..-4, p = -1 years -3..-1 (base), p = 0 years 0..+2
gen pp = p + 3
gen trap = T * (p == 0)
gen dose = D * (p == 0)
gen hs = new + stay
global absW i.pp#c.f_logta i.pp#c.f_tobin_q i.pp#c.f_roa i.pp#c.f_cash_ta i.pp#c.f_lev_ta i.pp#c.f_capex_ta i.pp#c.f_ppe_ta i.pp#c.f_intan_ta i.pp#c.f_unemp i.pp#c.f_exit

ppmlhdfe new trap, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo a1
ppmlhdfe new trap if hs > 0, exposure(hs) absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo a2
ppmlhdfe new_b trap, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo a3
ppmlhdfe new_first trap, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo a4
ppmlhdfe new dose, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo b1
ppmlhdfe new dose if hs > 0, exposure(hs) absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo b2
ppmlhdfe new_b dose, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo b3
ppmlhdfe new_first dose, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo b4

*==================== PANEL C, WITHIN FIRMS ====================
use "${flows}/bernstein_flows_wf.dta", clear
merge m:1 permno _cohort using `fc', keep(match) keepusing(st T) nogen
keep if T == 1
gen hp = trap_lab * (p == 0)
egen fcl = group(permno _cohort trap_lab)
egen fcp = group(permno _cohort p)
gen hs = new + stay

ppmlhdfe new hp, absorb(fcl fcp) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo c1
ppmlhdfe new hp if hs > 0, exposure(hs) absorb(fcl fcp) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo c2
ppmlhdfe new_b hp, absorb(fcl fcp) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo c3
ppmlhdfe new_first hp, absorb(fcl fcp) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo c4

*==================== OUTPUT ====================
esttab a1 a2 a3 a4 using "${tables}/Table_B7_trap_all_newcomers.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(trap) coeflabels(trap "TRAP $\times$ Post") ///
   stats(N fit, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{All newcomers, experienced and inexperienced}" "\label{tab:trapallnew}" ///
      "\def\cwA{5.0cm}\def\cwB{2.10cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&All newcomers&Share of newcomers&Experienced&Inexperienced\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\" "\hline" "\multicolumn{5}{l}{\textit{Panel A: Binary treatment}}\\") ///
   posthead("") prefoot("") postfoot("\addlinespace")
esttab b1 b2 b3 b4 using "${tables}/Table_B7_trap_all_newcomers.tex", append ///
   fragment nonumbers nomtitles collabels(none) nolines ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap) coeflabels(trap "TRAP $\times$ Post") ///
   stats(N fit, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\multicolumn{5}{l}{\textit{Panel B: Continuous treatment}}\\") prefoot("") postfoot("\addlinespace")
esttab c1 c2 c3 c4 using "${tables}/Table_B7_trap_all_newcomers.tex", append ///
   fragment nonumbers nomtitles collabels(none) nolines ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(hp) coeflabels(hp "TRAP-state inventors $\times$ Post") ///
   stats(N fit, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\multicolumn{5}{l}{\textit{Panel C: Within firms}}\\") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table repeats the analysis of Tables~\ref{tab:trapmech} and~\ref{tab:trapwithin} with all newcomers," ///
      "the inventors whose first patent at the firm is in the block, including those with no earlier patent." ///
      "Experienced newcomers have an earlier patent at another public firm and are the newcomers of Tables~\ref{tab:trapmech} and~\ref{tab:trapwithin}." ///
      "Inexperienced newcomers have no earlier patent at a public firm. In the share column, the dependent variable is all newcomers," ///
      "with all newcomers plus stayers as the exposure variable. Panels A and B follow the design of Table~\ref{tab:trapmech}," ///
      "with firm and state controls, firm-by-cohort and block-by-cohort fixed effects, and in Panel B \textit{TRAP} is the share" ///
      "of the firm's inventors in the adopting states. Panel C follows the design of Table~\ref{tab:trapwithin}, with firm-by-cohort-by-group" ///
      "and firm-by-cohort-by-block fixed effects. Estimated by Poisson pseudo-maximum likelihood. \textit{T}-statistics, reported in" ///
      "parentheses, are based on standard errors clustered by state. Significance levels:" ///
      "\sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
