*******************************************************************************
* t05_trap_falsification.do -- TABLE 5, falsification tests for Table 4.
* Produces:  Table_05_trap_falsification.tex
* Question:  does the Table 4 design find effects where there should be none?
* Design:    columns as Table 4: (1)-(2) binary, (3)-(4) continuous; patents and
*            citations. Table 4 FE, controls, estimator and clustering throughout.
*            Panel A  pseudo adoption three years early: pre-period only
*                     (t-5..t-1), fake post = t >= g-3. 4 regressions.
*            Panel B  placebo states: control firms only; fake treatment =
*                     inventors in the never-TRAP neighbours of the adopting
*                     states (build_placebo_neighbours.py), share above 25% x
*                     post, or the share x post. 4 regressions.
*            Panel C  randomization inference from b03, placebo laws: the 16
*                     adoption years (and "never") shuffled across the 42 states
*                     that are not always treated, the whole design rebuilt,
*                     5,000 draws (26 Nov 2026; was 1,000); one-sided p = share of draws with placebo
*                     t-statistic <= actual (MacKinnon and Webb 2020). No regressions here.
* Input:     ${data}/trap_stack.dta, ${data}/placebo_nbr_exposure.dta,
*            ${data}/trap_ri/ri_all42_*.dta
* Was:       scratch fals/pseudo.do, fals/placebo.do, ri/ri.do (27 Oct).
* Manos 2026-10-27: Panel C reassigns states, not firms (b03 rewritten).
* Manos 2026-10-27: Table 6 = all the falsification tests.
* Manos 2026-10-28: Panel C = placebo dates, design rebuilt per draw, one-sided p.
* Manos 2026-10-30: Panel C row named "Permutation p-value".
* Manos 2026-10-30: no rules between panels (as the other tables); label column 4.6cm.
* Manos 2026-10-30: Panel B row "Pseudo TRAP x Post", as Panel A and the text.
* Manos 2026-10-29: one TRAP row (binary and dose); a rule under each panel name.
* Manos 2026-10-30: all tables use FE instead of fixed effects in the row labels.
* Manos 2026-11-14: Panel C = states and dates permuted, t-statistic (was: dates among the
*            adopting states, coefficient: 0.075/0.035/0.095/0.052).
* Manos 2026-11-23: Pseudo R2 under N in Panels A and B, as in the other tables.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

*==================== PANEL A: PSEUDO ADOPTION AT t-3 ====================
use "${data}/trap_stack.dta", clear
bysort permno _cohort: egen tr = max(trap)
keep if et < 0
gen fake_b = tr * (et >= -3)
gen fake_c = focal_near * (et >= -3)
ppmlhdfe patents fake_b, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a1
ppmlhdfe cites5yr fake_b, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a2
ppmlhdfe patents fake_c, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a3
ppmlhdfe cites5yr fake_c, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a4

*==================== PANEL B: PLACEBO STATES ====================
use "${data}/trap_stack.dta", clear
bysort permno _cohort: egen tr = max(trap)
keep if tr == 0
gen cohort = _cohort
merge m:1 permno cohort using "${data}/placebo_nbr_exposure.dta", keep(master match) nogen
replace plc = 0 if missing(plc)
gen fake_b = (plc > 0.25) * (et >= 0)
gen fake_c = plc * (et >= 0)
ppmlhdfe patents fake_b, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b1
ppmlhdfe cites5yr fake_b, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b2
ppmlhdfe patents fake_c, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b3
ppmlhdfe cites5yr fake_c, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b4

*==================== RANDOMIZATION-INFERENCE p-VALUES ====================
clear
local files : dir "${data}/trap_ri" files "ri_all42_*.dta"
foreach f of local files {
   append using "${data}/trap_ri/`f'"
}
sort rep
assert rep[1] == 0
gen byte beyond_pb = t_pb <= t_pb[1] if rep > 0 & !missing(t_pb)
gen byte beyond_cb = t_cb <= t_cb[1] if rep > 0 & !missing(t_cb)
gen byte beyond_pc = t_pc <= t_pc[1] if rep > 0 & !missing(t_pc)
gen byte beyond_cc = t_cc <= t_cc[1] if rep > 0 & !missing(t_cc)
qui sum beyond_pb
local p_pb : di %5.3f r(mean)
local n_pb : di %9.0fc r(N)
qui sum beyond_cb
local p_cb : di %5.3f r(mean)
local n_cb : di %9.0fc r(N)
qui sum beyond_pc
local p_pc : di %5.3f r(mean)
local n_pc : di %9.0fc r(N)
qui sum beyond_cc
local p_cc : di %5.3f r(mean)
local n_cc : di %9.0fc r(N)
di "RI p-values: `p_pb' `p_cb' `p_pc' `p_cc'  (permutations `n_pb' `n_cb' `n_pc' `n_cc')"

*==================== OUTPUT ====================
esttab a1 a2 a3 a4 using "${tables}/Table_05_trap_falsification.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(fake_c fake_b) keep(fake_b) ///
   coeflabels(fake_b "Pseudo TRAP $\times$ Post") ///
   stats(N r2p, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{Falsification tests}" "\label{tab:trapfals}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Binary treatment}&\multicolumn{2}{c}{Continuous treatment}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Patents&Citations&Patents&Citations\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\" "\hline" ///
      "\multicolumn{5}{l}{\textit{Panel A: Pseudo adoption}}\\") ///
   posthead("") prefoot("") postfoot("")
esttab b1 b2 b3 b4 using "${tables}/Table_05_trap_falsification.tex", append ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(fake_c fake_b) keep(fake_b) ///
   coeflabels(fake_b "Pseudo TRAP $\times$ Post") ///
   stats(N r2p, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\addlinespace" "\multicolumn{5}{l}{\textit{Panel B: Placebo states}}\\") posthead("") prefoot("") ///
   postfoot("\addlinespace" ///
      "\multicolumn{5}{l}{\textit{Panel C: Randomization inference}}\\" ///
      "Permutation \textit{p}-value&`p_pb'&`p_cb'&`p_pc'&`p_cc'\\" ///
      "Placebo draws&`n_pb'&`n_cb'&`n_pc'&`n_cc'\\" ///
      "\addlinespace" ///
      "Firm and state controls&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$\\" ///
      "Firm $\times$ Cohort FE&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$\\" ///
      "Year $\times$ Cohort FE&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$\\" ///
      "\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports falsification tests" ///
      "for Table~\ref{tab:trapmain}. In Panel A the sample is restricted to the five years" ///
      "before adoption and the treatment is moved three years earlier. In Panel B the sample" ///
      "is restricted to control firms, and the treatment is the share of the firm's inventors" ///
      "living in neighbouring states of the adopting states that never adopt a TRAP law." ///
      "Panel C reports the share of placebo draws in which the \textit{t}-statistic is at or below" ///
      "the \textit{t}-statistic in Table~\ref{tab:trapmain} \citep{mackinnon2020}. In each draw the" ///
      "sixteen adoption years are reassigned at random across the 42 states that are not always" ///
      "treated, and the treatment, the matched control firms and the stacks are rebuilt from the" ///
      "placebo laws. Estimated by Poisson pseudo-maximum" ///
      "likelihood. \textit{T}-statistics, reported in parentheses, are based on standard errors" ///
      "clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\)," ///
      "\sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
