*******************************************************************************
* t13_trap_rd_intensity.do -- TABLE 13 (Section 5.2), heterogeneity by R&D intensity.
* Produces:  Table_13_trap_rd_intensity.tex
* Question:  is the TRAP effect concentrated in R&D-intensive firms, those that depend most on
*            recruiting inventors?
* Design:    split at the cohort median of pre-law R&D capital / sales (both at g-1;
*            build_rd_capital.py). TRAP x Post interacted with the two groups, with group-specific
*            Year (Block) x Cohort FE, so each group is compared with its own controls. Full Table 4 stack.
*            Poisson PML, Firm x Cohort FE, firm and state controls at g-1 x year (x block), clustered by state.
*            Panel A binary, Panel B continuous dose (Manos 23 Nov).
*              (1) patents (2) citations (Table 4, yearly)
*              (3) newcomers (Table 7 column 3, three-year blocks, build_bernstein_flows.py)
*            12 regressions. The alpha split is appendix Table B10 (tB8_trap_rd_alpha.do; Manos 20 Nov).
* Input:     ${data}/trap_stack.dta, ${data}/rd_split_cohort.dta, ${flows}/bernstein_flows_firm.dta
* Was:       new arrivals, incumbents, patents, citations, binary only; old file in backup/nov23_before_bernstein.
* Manos 2026-11-11: Section 5.2, split by R&D capital / sales. 2026-11-12: full stack.
* Manos 2026-11-20: alphas moved to appendix Table B9 (B10 from 23 Nov).
* Manos 2026-11-21: N and Pseudo R2 the last rows.
* Manos 2026-11-23: patents, citations, then newcomers (blocks); incumbents and group headers dropped;
*            binary and continuous panels.
* Manos 2026-11-23: FE row 'Year x Cohort x Group' (as Table 7); the note says the year is the block in (3).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

*==================== COLUMNS (1)-(2): PATENTS AND CITATIONS, YEARLY ====================
use "${data}/trap_stack.dta", clear
merge m:1 permno _cohort using "${data}/rd_split_cohort.dta", keep(master match) keepusing(hi_rd) nogen
keep if hi_rd < .
gen t_lo = trap * (1 - hi_rd)
gen t_hi = trap * hi_rd
gen d_lo = dose * (1 - hi_rd)
gen d_hi = dose * hi_rd

ppmlhdfe patents t_lo t_hi, absorb(permno#_cohort year#_cohort#hi_rd $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   lincom t_hi - t_lo
   estadd scalar dif = r(estimate)
   estadd scalar dif_t = r(estimate) / r(se)
   eststo m1
ppmlhdfe cites5yr t_lo t_hi, absorb(permno#_cohort year#_cohort#hi_rd $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   lincom t_hi - t_lo
   estadd scalar dif = r(estimate)
   estadd scalar dif_t = r(estimate) / r(se)
   eststo m2
ppmlhdfe patents d_lo d_hi, absorb(permno#_cohort year#_cohort#hi_rd $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   lincom d_hi - d_lo
   estadd scalar dif = r(estimate)
   estadd scalar dif_t = r(estimate) / r(se)
   eststo m4
ppmlhdfe cites5yr d_lo d_hi, absorb(permno#_cohort year#_cohort#hi_rd $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   lincom d_hi - d_lo
   estadd scalar dif = r(estimate)
   estadd scalar dif_t = r(estimate) / r(se)
   eststo m5

*==================== COLUMN (3): NEWCOMERS, THREE-YEAR BLOCKS ====================
use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1 | et >= 0
bysort permno _cohort: egen D = max(dose)
bysort permno _cohort: egen T = max(ever_treated)
keep if year == _cohort - 1
keep permno _cohort st T D f_*
merge 1:1 permno _cohort using "${data}/rd_split_cohort.dta", keep(master match) keepusing(hi_rd) nogen
tempfile fc
save `fc'

use "${flows}/bernstein_flows_firm.dta", clear
merge m:1 permno _cohort using `fc', keep(match) nogen
keep if hi_rd < .
* block p = -2 is years -6..-4, p = -1 years -3..-1 (base), p = 0 years 0..+2
gen pp = p + 3
gen t_lo = T * (p == 0) * (1 - hi_rd)
gen t_hi = T * (p == 0) * hi_rd
gen d_lo = D * (p == 0) * (1 - hi_rd)
gen d_hi = D * (p == 0) * hi_rd
global absW i.pp#c.f_logta i.pp#c.f_tobin_q i.pp#c.f_roa i.pp#c.f_cash_ta i.pp#c.f_lev_ta i.pp#c.f_capex_ta i.pp#c.f_ppe_ta i.pp#c.f_intan_ta i.pp#c.f_unemp i.pp#c.f_exit

ppmlhdfe new_b t_lo t_hi, absorb(permno#_cohort pp#_cohort#hi_rd $absW) cluster(st)
   estadd scalar r2p = e(r2_p)
   lincom t_hi - t_lo
   estadd scalar dif = r(estimate)
   estadd scalar dif_t = r(estimate) / r(se)
   eststo m3
ppmlhdfe new_b d_lo d_hi, absorb(permno#_cohort pp#_cohort#hi_rd $absW) cluster(st)
   estadd scalar r2p = e(r2_p)
   lincom d_hi - d_lo
   estadd scalar dif = r(estimate)
   estadd scalar dif_t = r(estimate) / r(se)
   eststo m6

estadd local ctrl "\$\checkmark\$" : m4 m5 m6
estadd local fe1  "\$\checkmark\$" : m4 m5 m6
estadd local fe2  "\$\checkmark\$" : m4 m5 m6

*==================== OUTPUT ====================
esttab m1 m2 m3 using "${tables}/Table_13_trap_rd_intensity.tex", replace ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(t_lo t_hi) order(t_hi t_lo) coeflabels(t_hi "TRAP $\times$ Post $\times$ High R\&D" t_lo "TRAP $\times$ Post $\times$ Low R\&D") ///
   stats(dif dif_t N r2p, fmt(3 2 %9.0fc 3) ///
      labels("High $-$ Low" "\quad \textit{t}-statistic" "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and R\&D intensity}" "\label{tab:traprdsplit}" ///
      "\def\cwA{6.0cm}\def\cwB{2.45cm}% column widths: label column, columns (1)-(3); 15.4cm text width" "\setlength{\tabcolsep}{4pt}" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{3}{C{\cwB}}}" "\hline\hline" ///
      "&Patents&Citations&Newcomers\\" "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}" "&(1)&(2)&(3)\\" "\hline" ///
      "\multicolumn{4}{l}{\textit{Panel A: Binary treatment}}\\") ///
   posthead("") prefoot("") postfoot("")
esttab m4 m5 m6 using "${tables}/Table_13_trap_rd_intensity.tex", append ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(d_lo t_lo d_hi t_hi) keep(t_lo t_hi) order(t_hi t_lo) coeflabels(t_hi "TRAP $\times$ Post $\times$ High R\&D" t_lo "TRAP $\times$ Post $\times$ Low R\&D") ///
   stats(dif dif_t N r2p ctrl fe1 fe2, fmt(3 2 %9.0fc 3 0 0 0) ///
      labels("High $-$ Low" "\quad \textit{t}-statistic" "N" "Pseudo R$^2$" "\addlinespace Firm and state controls" "Firm $\times$ Cohort FE" "Year $\times$ Cohort $\times$ Group FE")) ///
   prehead("\addlinespace" "\multicolumn{4}{l}{\textit{Panel B: Continuous treatment}}\\") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table splits the effect of TRAP laws by the firm's R\&D intensity before" ///
      "the law: R\&D capital \citep{hirshleifer2013} over sales in the year before adoption, above or below" ///
      "the cohort median. \textit{High} and \textit{Low} R\&D each have their own Year $\times$ Cohort fixed" ///
      "effects, so each group is compared with control firms of the same group. Panel A reports the binary treatment and Panel B the continuous treatment." ///
      "Columns (1) and (2) are defined as in Table~\ref{tab:trapmain} and estimated on firm-years from five years before to five years after adoption." ///
      "Column (3) is defined as in column (3) of Table~\ref{tab:trapmech} and estimated on three-year blocks, in which the year of the fixed effects and of the controls is the block." ///
      "All columns are estimated by Poisson pseudo-maximum likelihood. \textit{T}-statistics, reported in" ///
      "parentheses, are based on standard errors clustered by state. Significance levels: \sym{*} \(p<0.10\)," ///
      "\sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
