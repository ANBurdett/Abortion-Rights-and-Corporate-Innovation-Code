*******************************************************************************
* tB10_trap_rd_alpha.do -- TABLE B10 (appendix), long-run alphas split by R&D intensity.
* Produces:  Table_B10_trap_rd_alpha.tex
* Question:  is the TRAP effect concentrated in R&D-intensive firms, those that depend most on
*            recruiting inventors?
* Design:    split at the cohort median of pre-law R&D capital / sales (both at g-1;
*            build_rd_capital.py). TRAP x Post interacted with the two groups, with group-specific
*            Year x Cohort FE (Post x Cohort for alphas), so each group is compared with its own
*            controls. Full Table 4 stack (Manos 12 Nov). Counts: Poisson PML with Firm x Cohort FE
*            and firm and state controls at g-1 x year. Alphas (Table 12 panel, monthly alpha in %):
*            OLS with Firm x Cohort and Post x Cohort x Group FE and controls x Post. Clustered by state.
*            (1) new arrivals (2) incumbents (Table 7) (3) patents (4) citations (Table 4)
*            (1) Carhart alpha (2) Fama-French five-factor + momentum alpha (Table 15). Was columns (5)-(6)
*            of the R&D-intensity table; moved here by Manos 20 Nov 2026.
* Input:     ${data}/trap_stack.dta, ${data}/rd_split_cohort.dta, ${data}/tenure_firmyear.dta,
*            ${data}/incumbents_cohort.dta, ${data}/trap_alpha_grouped.dta
* Was:       scratch rerun_8nov/audit_11nov/d9-d11 (11 Nov 2026) on the product-market panel.
* Manos 2026-11-11: Section 5.2, split by R&D capital / sales. 2026-11-12: full stack.
* Manos 2026-11-15: portrait, not landscape (narrower columns, tabcolsep 4pt).
* Manos 2026-11-20: appendix renumbered, was Table B7.
* Manos 2026-11-21: N and R2 moved to the last rows (N and R2 end each panel); old file in backup/.
* Manos 2026-11-27: renumbered B8 -> B9 (new Table B4, treatment cutoffs), then B9 -> B10 (new Table B9, stayers).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit
global absX i.post#c.f_logta i.post#c.f_tobin_q i.post#c.f_roa i.post#c.f_cash_ta i.post#c.f_lev_ta i.post#c.f_capex_ta i.post#c.f_ppe_ta i.post#c.f_intan_ta i.post#c.f_unemp i.post#c.f_exit

local j = 0
use "${data}/trap_alpha_grouped.dta", clear
merge m:1 permno _cohort using "${data}/rd_split_cohort.dta", keep(master match) keepusing(hi_rd) nogen
keep if hi_rd < .
gen tp = treated * post
gen t_lo = tp * (1 - hi_rd)
gen t_hi = tp * hi_rd
foreach a in a4 a6 {
   local ++j
   reghdfe `a' t_lo t_hi, absorb(permno#_cohort post#_cohort#hi_rd $absX) cluster(st)
   estadd scalar r2p = e(r2)
   lincom t_hi - t_lo
   estadd scalar dif = r(estimate)
   estadd scalar dif_t = r(estimate) / r(se)
   eststo m`j'
}
estadd local ctrl "\$\checkmark\$" : m1 m2
estadd local fe1  "\$\checkmark\$" : m1 m2
estadd local fe2  "\$\checkmark\$" : m1 m2

esttab m1 m2 using "${tables}/Table_B10_trap_rd_alpha.tex", replace ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(t_lo t_hi) order(t_hi t_lo) coeflabels(t_hi "TRAP $\times$ Post $\times$ High R\&D" t_lo "TRAP $\times$ Post $\times$ Low R\&D") ///
   stats(dif dif_t ctrl fe1 fe2 N r2p, fmt(3 2 0 0 0 %9.0fc 3) ///
      labels("High $-$ Low" "\quad \textit{t}-statistic" "Firm and state controls" "Firm $\times$ Cohort FE" "Post $\times$ Cohort $\times$ Group FE" "N" "R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws, R\&D intensity and long-run alphas}" "\label{tab:traprdalpha}" ///
      "\def\cwA{4.6cm}\def\cwB{2.40cm}% column widths" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{2}{C{\cwB}}}" "\hline\hline" ///
      "&FF3 + Momentum&FF5 + Momentum\\" "\cmidrule(lr){2-2}\cmidrule(lr){3-3}" "&(1)&(2)\\" "\hline") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table splits the long-run alphas of Table~\ref{tab:trapalpha} by the firm's R\&D intensity" ///
      "before the law, defined as in Table~\ref{tab:traprdsplit}. The dependent variable is the monthly alpha in percent," ///
      "estimated by OLS with Post $\times$ Cohort fixed effects for each group, so each group is compared with control firms" ///
      "of the same group. \textit{T}-statistics, reported in parentheses, are based on standard errors clustered by state." ///
      "Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
