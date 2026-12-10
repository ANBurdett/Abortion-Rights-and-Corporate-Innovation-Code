*******************************************************************************
* t09_trap_spillovers.do -- TABLE 10 (Section 4.3), spillovers to control firms.
* Produces:  Table_09_trap_spillovers.tex
* Question:  do inventors deterred from TRAP states go to the control firms' labs instead,
*            so the control group gains and the TRAP effect is overstated?
* Design:    Berg, Reisinger and Streitz (2021 JFE), eq. (10), on the Table 4 design:
*              y = b1 TRAPxPost + bT TRAPxPostxE + bC (1-Treated)xPostxE + FE + controls
*            E = exposure to the TRAP states' tech labour market (build_berg_exposure.py),
*            in standard deviations across firm-cohorts. b1 = effect at zero exposure (no
*            centering); bC = spillover to control firms.
*            Manos 2026-11-20: effect-at-the-treated-mean rows removed.
*            Patents raw; citations winsorized at p99 within cohort. Poisson PML, Firm x Cohort
*            and Year x Cohort FE, firm and state controls at g-1 x year, clustered by state.
*            All control firms kept (the 144 with inventors in TRAP states are low-dose by design).
* Input:     ${data}/trap_stack.dta, ${data}/berg_exposure.dta
* Was:       scratch rerun_8nov/audit_10nov/a31_berg_absorb.do, spec abs_all (11 Nov 2026).
* Manos 2026-11-10: one specification, CPC class only. 2026-11-11: absorption exposure;
*            citations winsorized p99 within cohort; do not drop the 144 controls.
* Manos 2026-11-21: N and Pseudo R2 moved to the last rows (N and R2 end each panel); old file in backup/.
* Manos 2026-11-21 (code synced 23 Nov): header layout as in the paper (rule under the column titles; plain panel titles / 'Our coding').
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

use "${data}/trap_stack.dta", clear
merge m:1 permno _cohort using "${data}/berg_exposure.dta", keep(master match) nogen
bysort permno _cohort: egen tr = max(trap)
bysort permno _cohort: gen byte first = _n == 1
gen byte post = et >= 0
egen p99_c = pctile(cites5yr), p(99) by(_cohort)
gen cites5yr_w = min(cites5yr, p99_c)
qui sum E_abs if first
gen e = E_abs / r(sd)
gen ctrlE = (1 - tr) * post * e
gen trapE = trap * e
gen doseE = dose * e

local i = 0
foreach x in trap dose {
   foreach y in patents cites5yr_w {
      local ++i
      ppmlhdfe `y' `x' `x'E ctrlE, absorb(permno#_cohort year#_cohort $absF) cluster(st)
      estadd scalar r2p = e(r2_p)
      eststo m`i'
   }
}
estadd local ctrl "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe1  "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe2  "\$\checkmark\$" : m1 m2 m3 m4

esttab m1 m2 m3 m4 using "${tables}/Table_09_trap_spillovers.tex", replace ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap doseE trapE) keep(trap trapE ctrlE) order(trap trapE ctrlE) ///
   coeflabels(trap "TRAP $\times$ Post" trapE "TRAP $\times$ Post $\times$ Exposure" ctrlE "Control $\times$ Post $\times$ Exposure") ///
   stats(ctrl fe1 fe2 N r2p, fmt(0 0 0 %9.0fc 3) ///
      labels("Firm and state controls" "Firm $\times$ Cohort FE" "Year $\times$ Cohort FE" "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{Spillovers to control firms}" "\label{tab:trapberg}" ///
      "\def\cwA{5.2cm}\def\cwB{2.0cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Binary treatment}&\multicolumn{2}{c}{Continuous treatment}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Patents&Citations&Patents&Citations\\" "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" "&(1)&(2)&(3)&(4)\\" "\hline") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports the spillover test of \citet{berg2021}, their equation (10)," ///
      "on the stacked difference-in-differences design of Table~\ref{tab:trapmain}. \textit{Exposure} is the" ///
      "firm's exposure to the labour market for inventors in the adopting states, by technology: for each" ///
      "primary CPC class, the ratio of other firms' inventors in the adopting states to their inventors elsewhere," ///
      "over the three years before the adoption year, averaged over the classes of the firm's inventors" ///
      "(for control firms, of its inventors outside the adopting states). It is in standard deviations." ///
      "\textit{TRAP} $\times$ \textit{Post} is the effect at zero exposure; \textit{Control} $\times$ \textit{Post} $\times$" ///
      "\textit{Exposure} is the spillover to control firms. Estimated by Poisson pseudo-maximum likelihood. \textit{T}-statistics, reported in" ///
      "parentheses, are based on standard errors clustered by state. Significance levels: \sym{*} \(p<0.10\)," ///
      "\sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
