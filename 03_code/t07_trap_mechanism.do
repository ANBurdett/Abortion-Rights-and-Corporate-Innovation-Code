*******************************************************************************
* t07_trap_mechanism.do -- TABLE 7, TRAP laws and inventors.
* Produces:  Table_07_trap_mechanism.tex
* Question:  is the fall in patenting a fall in the number of inventors or in what
*            each inventor produces, and does it come from fewer inventors joining
*            the firm or from its existing inventors leaving?
* Design:    the Table 4 design. Panel A binary treatment, Panel B continuous dose. Poisson PML, clustered by state.
*            Three-year blocks -6..-4, -3..-1 (base), 0..+2 (build_bernstein_flows.py),
*            Bernstein (2015) definitions, blocks as Brav et al. (2018); Post = the block 0..+2:
*              (1) Newcomers   first patent at the firm in the block, an earlier patent at another public firm
*              (2) Stayers     existing inventors (at the firm in the three years before the block) who patent only there
*              (3) Leavers     existing inventors with a patent at another firm in the block
*              (4) Share of newcomers  newcomers, exposure(newcomers + stayers)
*            Firm x Cohort and Block x Cohort FE; firm and state controls (g-1) x block. 8 regressions.
* Input:     ${data}/trap_stack.dta, ${flows}/bernstein_flows_firm.dta (build_bernstein_flows.py)
* Was:       columns (3)-(5) new arrivals, incumbents and their triple difference; old file in backup/nov23_before_bernstein.
* Manos 2026-10-27: counts only; the hire and retention rates are not in the table.
* Manos 2026-10-29: Panel A binary, Panel B continuous, one TRAP row; portrait.
* Manos 2026-11-19/20: 2-year rule for inventors; patents per inventor by Poisson with exposure.
* Manos 2026-11-22: newcomers, stayers, leavers and the share of newcomers (Bernstein 2015) replace new arrivals,
*            incumbents and the triple difference; share by Poisson with exposure; one FE row "Year (period) x Cohort".
* Manos 2026-11-23: two pre blocks (-6..-4, -3..-1); adoption-year newcomers counted from the law's effective date;
*            yearly columns (1)-(2) and block columns (3)-(6) in one table, a header over each.
* Manos 2026-11-23: FE row 'Year x Cohort' (one line); the note says the year is the block in (3)-(6).
* Manos 2026-11-27: yearly columns (inventors, patents per inventor) dropped; blocks only, as Bernstein (2015) and
*            Brav et al. (2018); stayers' productivity in Table B9. Old file in backup/t07_blocks_only_27nov2026.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

*==================== THREE-YEAR BLOCKS ====================
* treatment and controls of each firm-cohort, as in the yearly stack (controls at g-1; dose = post-adoption share)
use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1 | et >= 0
bysort permno _cohort: egen D = max(dose)
bysort permno _cohort: egen T = max(ever_treated)
keep if year == _cohort - 1
keep permno _cohort st T D f_*
tempfile fc
save `fc'

use "${flows}/bernstein_flows_firm.dta", clear
merge m:1 permno _cohort using `fc', keep(match) nogen
* block p = -2 is years -6..-4, p = -1 years -3..-1 (base), p = 0 years 0..+2
gen pp = p + 3
gen trap = T * (p == 0)
gen dose = D * (p == 0)
gen hs = new_b + stay
global absW i.pp#c.f_logta i.pp#c.f_tobin_q i.pp#c.f_roa i.pp#c.f_cash_ta i.pp#c.f_lev_ta i.pp#c.f_capex_ta i.pp#c.f_ppe_ta i.pp#c.f_intan_ta i.pp#c.f_unemp i.pp#c.f_exit

ppmlhdfe new_b trap, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m3
ppmlhdfe stay trap, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m4
ppmlhdfe leave trap, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m5
ppmlhdfe new_b trap if hs > 0, exposure(hs) absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m6
ppmlhdfe new_b dose, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m9
ppmlhdfe stay dose, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m10
ppmlhdfe leave dose, absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m11
ppmlhdfe new_b dose if hs > 0, exposure(hs) absorb(permno#_cohort pp#_cohort $absW) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m12

estadd local ctrl "\$\checkmark\$" : m9 m10 m11 m12
estadd local fe1  "\$\checkmark\$" : m9 m10 m11 m12
estadd local fe2  "\$\checkmark\$" : m9 m10 m11 m12

*==================== OUTPUT ====================
esttab m3 m4 m5 m6 using "${tables}/Table_07_trap_mechanism.tex", replace ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(trap) coeflabels(trap "TRAP $\times$ Post") ///
   stats(N fit, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and inventors}" "\label{tab:trapmech}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns (as Table 4)" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&Newcomers&Stayers&Leavers&Share of newcomers\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\" "\hline" ///
      "\multicolumn{5}{l}{\textit{Panel A: Binary treatment}}\\") ///
   posthead("") prefoot("") postfoot("")
esttab m9 m10 m11 m12 using "${tables}/Table_07_trap_mechanism.tex", append ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap) coeflabels(trap "TRAP $\times$ Post") ///
   stats(N fit ctrl fe1 fe2, fmt(%9.0fc 3 0 0 0) ///
      labels("N" "Pseudo R$^2$" "\addlinespace Firm and state controls" ///
             "Firm $\times$ Cohort FE" "Block $\times$ Cohort FE")) ///
   prehead("\addlinespace" "\multicolumn{5}{l}{\textit{Panel B: Continuous treatment}}\\") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports stacked" ///
      "difference-in-differences estimates of the effect of TRAP laws on the firm's" ///
      "inventors. Panel A reports the binary treatment and Panel B the continuous treatment, in which \textit{TRAP} is the share of the firm's inventors in the adopting states." ///
      "The table is estimated on three-year blocks, from six to four years before adoption, from three to one year before adoption and from the adoption year to two years after, and \textit{Post} equals one for the last block." ///
      "Following \citet{bernstein2015} and \citet{brav2018}, the firm's existing inventors in a block are those who patented at the firm over the three years before it and whose last patent in those years is at the firm." ///
      "\textit{Stayers} are existing inventors whose patents in the block are all at the firm, and \textit{Leavers} existing inventors with a patent at another firm in the block; existing inventors with no patent in the block are not counted." ///
      "\textit{Newcomers} are inventors whose first patent at the firm is in the block and who patented at another public firm before. In the adoption year, newcomers are counted from the date the law takes effect, where this date falls in the adoption year." ///
      "In column (4), the dependent variable is newcomers, with newcomers plus stayers as the exposure variable." ///
      "All columns are estimated by Poisson pseudo-maximum" ///
      "likelihood. Treatment, sample and controls are as in Table~\ref{tab:trapmain}. The controls are interacted with the block." ///
      "\textit{T}-statistics, reported in" ///
      "parentheses, are based on standard errors clustered by state. Significance levels:" ///
      "\sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
