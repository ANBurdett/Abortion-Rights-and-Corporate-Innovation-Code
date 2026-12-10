*******************************************************************************
* t10_trap_other_laws.do -- TABLE 11 (Section 4.3), TRAP laws and other conservative laws.
* Produces:  Table_10_trap_other_laws.tex
* Question:  is the TRAP effect the abortion law, or other conservative laws passed by the
*            same states at the same time?
* Design:    matched joint stack. Each of the six laws (TRAP, right-to-work, state RFRA,
*            stand-your-ground, permitless carry, voter photo ID) has its own matched stacks,
*            built as the TRAP stack, with its own -5/+5 clean controls (build/b09_law_stacks.do).
*            The six stacks are appended; stack = law x cohort. Poisson PML with Firm x Stack and
*            Year x Stack FE, firm and state controls at g-1 x year (common slopes), clustered by
*            state. Each law enters with its own Treated x Post (Panel A) or dose (Panel B), so
*            every law is compared only with firms clean of that law (Cengiz et al. 2019).
*            Columns: patents, citations (Table 4), yearly; Bernstein newcomers (Table 7 column 3) in the three-year
*            blocks of Table 7, from build_python/build_bernstein_flows_laws.py. 6 regressions.
* Input:     ${data}/law_stacks/stack_<law>.dta
* Was:       scratch rerun_8nov/audit_12nov/b8/h3_regs.do, block jC1 (12 Nov 2026); the earlier
*            TWFE horse race on the TRAP stacks is replaced.
* Manos 2026-11-12: B8 = matched joint stack, main text (Section 4.3).
* Manos 2026-11-21: space before the controls and FE rows (N and R2 end each panel); old file in backup/.
* Manos 2026-11-21 (code synced 23 Nov): header layout as in the paper (rule under the column titles; plain panel titles / 'Our coding').
* Manos 2026-11-23: wider label column (6.2cm) so the law names fit on one line.
* Manos 2026-11-27: column (3) newcomers (Bernstein, three-year blocks) instead of new arrivals; to discuss (todos).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

clear
foreach L in trap rtw rfra syg carry voterid {
   append using "${data}/law_stacks/stack_`L'.dta"
}
gen long stack = lawid * 10000 + _cohort
foreach L in trap rtw rfra syg carry voterid {
   gen b_`L' = trap * (law == "`L'")
   gen d_`L' = dose * (law == "`L'")
}
* continuous dose shares the binary rows
foreach y in patents cites5yr {
   ppmlhdfe `y' b_trap b_rtw b_rfra b_syg b_carry b_voterid, absorb(permno#stack year#stack $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a_`y'
   ppmlhdfe `y' d_trap d_rtw d_rfra d_syg d_carry d_voterid, absorb(permno#stack year#stack $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo c_`y'
}
* column (3): newcomers in three-year blocks, as Table 7 column (3), each law on its own stacks
tempfile blocks
clear
save `blocks', emptyok
foreach L in trap rtw rfra syg carry voterid {
   use "${data}/law_stacks/stack_`L'.dta", clear
   keep if year == _cohort - 1 | et >= 0
   bysort permno _cohort: egen D = max(dose)
   bysort permno _cohort: egen T = max(ever_treated)
   keep if year == _cohort - 1
   keep permno _cohort st T D f_* lawid law
   merge 1:m permno _cohort using "${data}/law_stacks/flows_`L'.dta", keep(match) nogen
   append using `blocks'
   save `blocks', replace
}
gen long stack = lawid * 10000 + _cohort
gen pp = p + 3
foreach L in trap rtw rfra syg carry voterid {
   gen b_`L' = T * (p == 0) * (law == "`L'")
   gen d_`L' = D * (p == 0) * (law == "`L'")
}
global absW i.pp#c.f_logta i.pp#c.f_tobin_q i.pp#c.f_roa i.pp#c.f_cash_ta i.pp#c.f_lev_ta i.pp#c.f_capex_ta i.pp#c.f_ppe_ta i.pp#c.f_intan_ta i.pp#c.f_unemp i.pp#c.f_exit
ppmlhdfe new_b b_trap b_rtw b_rfra b_syg b_carry b_voterid, absorb(permno#stack pp#stack $absW) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a_new_b
ppmlhdfe new_b d_trap d_rtw d_rfra d_syg d_carry d_voterid, absorb(permno#stack pp#stack $absW) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo c_new_b

estadd local ctrl "\$\checkmark\$" : c_patents c_cites5yr c_new_b
estadd local fe1  "\$\checkmark\$" : c_patents c_cites5yr c_new_b
estadd local fe2  "\$\checkmark\$" : c_patents c_cites5yr c_new_b

local lab coeflabels(b_trap "TRAP" b_rtw "Right-to-work" b_rfra "Religious freedom (RFRA)" b_syg "Stand-your-ground" b_carry "Permitless carry" b_voterid "Voter photo ID")
esttab a_patents a_cites5yr a_new_b using "${tables}/Table_10_trap_other_laws.tex", replace ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(b_*) `lab' ///
   stats(N r2p, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and other conservative laws}" "\label{tab:trapotherlaws}" ///
      "\def\cwA{6.2cm}\def\cwB{2.3cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{3}{C{\cwB}}}" "\hline\hline" ///
      "&Patents&Citations&Newcomers\\" "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}" "&(1)&(2)&(3)\\" "\hline" ///
      "\multicolumn{4}{l}{\textit{Panel A: Binary treatment}}\\") ///
   posthead("") prefoot("") postfoot("")
esttab c_patents c_cites5yr c_new_b using "${tables}/Table_10_trap_other_laws.tex", append ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(d_trap b_trap d_rtw b_rtw d_rfra b_rfra d_syg b_syg d_carry b_carry d_voterid b_voterid) keep(b_*) `lab' ///
   stats(N r2p ctrl fe1 fe2, fmt(%9.0fc 3 0 0 0) ///
      labels("N" "Pseudo R$^2$" "\addlinespace Firm and state controls" "Firm $\times$ Stack FE" "Year $\times$ Stack FE")) ///
   prehead("\addlinespace" "\multicolumn{4}{l}{\textit{Panel B: Continuous treatment}}\\") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports estimates from one stacked regression in which six state" ///
      "laws are estimated jointly. Each law has its own matched stacks, built as in Table~\ref{tab:trapmain}:" ///
      "treated firms have more than 25\% of their inventors in the states adopting the law, and control firms" ///
      "have less than 25\% of their inventors in states adopting the same law within five years of the" ///
      "adoption year \citep{cengiz2019}. The stacks of the six laws are appended, and each law enters with its" ///
      "own treatment indicator, so each law is compared only with firms clean of that law. Fixed effects are" ///
      "at the stack (law $\times$ cohort) level; firm and state controls at \$g-1\$ interacted with year." ///
      "Column (3) counts newcomers in three-year blocks as in Table~\ref{tab:trapmech}, with Block $\times$ Stack fixed effects." ///
      "Law dates are from the Correlates of State Policy Project \citep{grossmann2021}. Estimated by Poisson" ///
      "pseudo-maximum likelihood. \textit{T}-statistics, reported in parentheses, are based on standard errors" ///
      "clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." ///
      "\end{tablenotes}" "\end{threeparttable}")
