*******************************************************************************
* t12_trap_efficiency.do -- TABLE 13 (Section 5.1), innovative efficiency.
* Produces:  Table_12_trap_efficiency.tex
* Question:  do TRAP firms get fewer patents and citations per dollar of R&D?
* Design:    innovative efficiency of Hirshleifer, Hsu and Li (2013 JFE): ln(1 + patents_t / RDC)
*            and ln(1 + citations_t / RDC), RDC = R&D capital with weights 1, .8, .6, .4, .2
*            (build_rd_capital.py). R&D capital ends in t-2, as in Hirshleifer, Hsu and Li (2013).
*            Citations are US-only (the same US-inventor patents as `patents`). Firm-year dropped
*            if the latest R&D is missing; older missing years count as zero. OLS, outcomes
*            winsorized 1/99 within cohort. Table 4 design: Firm x Cohort and Year x Cohort FE,
*            firm and state controls at g-1 x year, clustered by state. 4 regressions.
* Input:     ${data}/trap_stack.dta, ${data}/rd_capital_firmyear.dta
* Was:       scratch rerun_8nov/audit_11nov/d3_eff_timing.py, d4_eff_timing.do (11 Nov 2026).
* Manos 2026-11-11: Section 5.1; OLS; R&D capital ending t is the main specification.
* Manos 2026-11-15: portrait, not landscape (narrower columns, tabcolsep 4pt).
* Manos 2026-11-16: t-2 only (HHL 2013); 4 columns, patents and citations x binary and continuous; US-only citations.
* Manos 2026-11-29: mean row = treated firms before adoption (text gives % of it).
* Manos 2026-11-21: N and R2 moved to the last rows (N and R2 end each panel); old file in backup/.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

use "${data}/trap_stack.dta", clear
merge m:1 permno year using "${data}/rd_capital_firmyear.dta", keep(master match) nogen
bysort permno _cohort: egen tr = max(trap)
gen ep = ln(1 + patents / rdc2) if rdc2 > 0 & rdc2 < .
gen ec = ln(1 + cites5yr / rdc2) if rdc2 > 0 & rdc2 < .
winsor2 ep ec, cuts(1 99) by(_cohort) replace
local j = 0
foreach y in ep ec {
   foreach x in trap dose {
      local ++j
      reghdfe `y' `x', absorb(permno#_cohort year#_cohort $absF) cluster(st)
      qui sum `y' if tr == 1 & et < 0 & e(sample)
      estadd scalar ymean = r(mean)
      estadd local ctrl "\$\checkmark\$"
      estadd local fe1  "\$\checkmark\$"
      estadd local fe2  "\$\checkmark\$"
      eststo m`j'
   }
}

*==================== OUTPUT ====================
esttab m1 m2 m3 m4 using "${tables}/Table_12_trap_efficiency.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap) coeflabels(trap "TRAP $\times$ Post") ///
   stats(ymean ctrl fe1 fe2 N r2, fmt(3 0 0 0 %9.0fc 3) ///
      labels("Pre-adoption mean" "Firm and state controls" "Firm $\times$ Cohort FE" "Year $\times$ Cohort FE" "N" "R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and innovative efficiency}" "\label{tab:trapefficiency}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Patents / R\&D capital}&\multicolumn{2}{c}{Citations / R\&D capital}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Binary&Continuous&Binary&Continuous\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\") ///
   prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports stacked difference-in-differences estimates of the effect" ///
      "of TRAP laws on innovative efficiency: the log of one plus the firm's patents filed in year \$t\$ divided" ///
      "by R\&D capital (columns 1 and 2), and the same with the citations those patents receive within five" ///
      "years of the grant date in the numerator (columns 3 and 4). R\&D capital is R\&D expenditure over the" ///
      "five years ending in \$t-2\$ with weights 1, 0.8, 0.6, 0.4 and 0.2 \citep{hirshleifer2013}. A firm-year" ///
      "with missing R\&D in \$t-2\$ is dropped; earlier missing years count as zero. In columns (2) and (4)," ///
      "\textit{TRAP} is the share of the firm's inventors living in the adopting states over the three years" ///
      "before adoption. \textit{Pre-adoption mean} is the mean of the dependent variable for treated firms" ///
      "before adoption. Estimated by OLS. Treatment, controls and" ///
      "fixed effects are as in Table~\ref{tab:trapmain}. \textit{T}-statistics, reported in parentheses, are" ///
      "based on standard errors clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\)," ///
      "\sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
