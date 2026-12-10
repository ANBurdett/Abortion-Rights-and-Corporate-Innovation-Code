*******************************************************************************
* t11_trap_politics.do -- TABLE 11 (Section 4.3), TRAP laws and state politics.
* Produces:  Table_11_trap_politics.tex
* Question:  is the TRAP effect the abortion law, or a general rightward shift
*            in the same states at the same time? Each panel holds one side of
*            state politics fixed, assigned by the location of the firm's
*            inventors as TRAP is:
*            Panel A  who governs: Republican trifecta (governor and both chambers).
*            Panel B  what the state passes: conservative economic policy index.
*            Panel C  what voters believe: citizen conservatism.
* Design:    the Table 4 design: matched stacked DiD, Poisson PML, Firm x Cohort
*            and Year x Cohort FE, firm controls at g-1 x year, clustered by state.
*            Measures from build_politics.py (CSPP 2.6). Indices are in SDs,
*            higher = more conservative.
*            Layout as Table 4 (Manos 20 Nov): (1)-(2) binary, (3)-(4) continuous dose; patents and
*            citations. 12 regressions.
* Input:     ${data}/trap_stack.dta, ${data}/tenure_firmyear.dta,
*            ${data}/politics_exposure.dta
* Was:       scratch politics/party.do (7 Nov), econlib.do and extra.do (8 Nov 2026).
* Manos 2026-11-08: politics confound, test 2: (a) party, (d) economic index named
*            "conservative economic policy index", (e) citizen ideology; one
*            stand-alone table.
* Manos 2026-11-12: Panel A = Republican trifecta (was legislature only).
* Manos 2026-11-28: panels named by dimension (Party control, State policies, Voter preferences); row "Cons. economic policy".
* Manos 2026-11-15: portrait, not landscape (narrower columns, tabcolsep 4pt).
* Manos 2026-11-20: as Table 4 (four columns, patents and citations); new arrivals dropped.
* Manos 2026-11-21: space before the controls and FE rows (N and R2 end each panel); old file in backup/.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

use "${data}/trap_stack.dta", clear
merge 1:1 permno year _cohort using "${data}/politics_exposure.dta", keep(master match) nogen
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

*==================== PANEL A: REPUBLICAN TRIFECTA ====================
ppmlhdfe patents trap x_rtri, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m1
ppmlhdfe cites5yr trap x_rtri, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m2
ppmlhdfe patents dose x_rtri, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m4
ppmlhdfe cites5yr dose x_rtri, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m5

*==================== PANEL B: CONSERVATIVE ECONOMIC POLICY INDEX ====================
ppmlhdfe patents trap cons_econ, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m7
ppmlhdfe cites5yr trap cons_econ, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m8
ppmlhdfe patents dose cons_econ, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m10
ppmlhdfe cites5yr dose cons_econ, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m11

*==================== PANEL C: CITIZEN IDEOLOGY ====================
ppmlhdfe patents trap cons_citi, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m13
ppmlhdfe cites5yr trap cons_citi, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m14
ppmlhdfe patents dose cons_citi, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m16
ppmlhdfe cites5yr dose cons_citi, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m17

estadd local ctrl "\$\checkmark\$" : m13 m14 m16 m17
estadd local fe1  "\$\checkmark\$" : m13 m14 m16 m17
estadd local fe2  "\$\checkmark\$" : m13 m14 m16 m17

*==================== OUTPUT ====================
* binary trap and continuous dose share one row; each panel renames its political measure to pol
esttab m1 m2 m4 m5 using "${tables}/Table_11_trap_politics.tex", replace ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap x_rtri pol) keep(trap pol) ///
   coeflabels(trap "TRAP $\times$ Post" pol "Republican trifecta") ///
   stats(N r2p, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and state politics}" "\label{tab:trappolitics}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns (as Table 4)" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Binary treatment}&\multicolumn{2}{c}{Continuous treatment}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Patents&Citations&Patents&Citations\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\" "\hline" ///
      "\multicolumn{5}{l}{\textit{Panel A: Party control}}\\") ///
   posthead("") prefoot("") postfoot("")
esttab m7 m8 m10 m11 using "${tables}/Table_11_trap_politics.tex", append ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap cons_econ pol) keep(trap pol) ///
   coeflabels(trap "TRAP $\times$ Post" pol "Cons. economic policy") ///
   stats(N r2p, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\addlinespace" "\multicolumn{5}{l}{\textit{Panel B: State policies}}\\") ///
   posthead("") prefoot("") postfoot("")
esttab m13 m14 m16 m17 using "${tables}/Table_11_trap_politics.tex", append ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap cons_citi pol) keep(trap pol) ///
   coeflabels(trap "TRAP $\times$ Post" pol "Citizen conservatism") ///
   stats(N r2p ctrl fe1 fe2, fmt(%9.0fc 3 0 0 0) ///
      labels("N" "Pseudo R$^2$" "\addlinespace Firm and state controls" "Firm $\times$ Cohort FE" "Year $\times$ Cohort FE")) ///
   prehead("\addlinespace" "\multicolumn{5}{l}{\textit{Panel C: Voter preferences}}\\") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports stacked difference-in-differences estimates" ///
      "of the effect of TRAP laws on firm innovation when a measure of state politics enters as a control." ///
      "In Panel A, the control is the share of the firm's inventors living in states where Republicans" ///
      "hold the governorship and both chambers of the legislature. In Panel B, it is \textit{Cons. economic policy}, the conservative economic policy" ///
      "index: the economic policy liberalism score of \citet{caughey2018}, multiplied by minus one." ///
      "In Panel C, it is citizen conservatism: the citizen ideology score of \citet{berry1998}," ///
      "multiplied by minus one. Both indices are in standard deviations, so a higher value means more" ///
      "conservative, and are averaged over the states where the firm's inventors live." ///
      "Inventor locations are measured over the three years before the cohort's adoption year." ///
      "The dependent variables are the number of patents filed and the number of citations those patents" ///
      "receive within five years of the grant date," ///
      "estimated by Poisson pseudo-maximum likelihood. Treatment, sample, controls and fixed effects" ///
      "are as in Table~\ref{tab:trapmain}. \textit{T}-statistics, reported in parentheses, are based on" ///
      "standard errors clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\)," ///
      "\sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
