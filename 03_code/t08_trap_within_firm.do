*******************************************************************************
* t08_trap_within_firm.do -- TABLE 8, TRAP laws and inventors within firms.
* Produces:  Table_08_trap_within_firm.tex
* Question:  within the same firm and block, do the firm's inventors in the adopting
*            states take in fewer newcomers than its inventors elsewhere, and do their
*            existing inventors leave? A firm that is simply doing worse would hire
*            less everywhere, so a group-specific drop rules out firm-level explanations.
* Design:    treated firms with inventors both in the adopting states and elsewhere
*            over [g-3, g-1] (as before, within_firm.dta). Three-year blocks -6..-4,
*            -3..-1 (base), 0..+2 and the Bernstein (2015) groups of Table 7 (build_bernstein_flows.py).
*            Each firm-block enters twice, once for its inventors in the adopting states (trap_lab = 1)
*            and once for its inventors in other states. Poisson PML, Firm x Cohort x Group and
*            Firm x Cohort x Block FE (the latter absorb the firm controls), clustered by state.
*              (1) Newcomers  (2) Stayers  (3) Leavers  (4) Share of newcomers, exposure(newcomers + stayers)
*              (5) Female newcomers  (6) Male newcomers (known gender)
*              (7) Female - male: each firm x group x block twice (female, male newcomers),
*                  Firm x Cohort x Group x Gender and Firm x Cohort x Block x Group FE;
*                  the row is TRAP-state inventors x Post x Female. 7 regressions.
* Input:     ${flows}/bernstein_flows_wf.dta, ${data}/trap_stack.dta (state for clustering, treated firms)
* Was:       yearly new arrivals, incumbents, their triple difference and the three types of
*            new arrivals (types now in Table B8); old file in backup/nov23_before_bernstein.
* Manos 2026-10-28: new section "Within firms".
* Manos 2026-10-30: "hub" instead of "lab" (row TRAP-state inventors x Post), as in Section 3.
* Manos 2026-11-21: landscape (sidewaystable in main.tex), wider columns.
* Manos 2026-11-22/23: Bernstein newcomers, stayers, leavers, share, then female and male newcomers and
*            their difference; stars etc. to the appendix (Table B8).
* Manos 2026-11-28: 'hub' renamed: row TRAP-state inventors x Post, Firm x Cohort x Group FE, notes say groups.
* Manos 2026-11-23: two FE rows for all columns; in (7) the FE are interacted with the group (said in the note).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1
keep permno _cohort st ever_treated
tempfile fc
save `fc'

use "${flows}/bernstein_flows_wf.dta", clear
merge m:1 permno _cohort using `fc', keep(match) nogen
keep if ever_treated == 1
gen trap_lab_post = trap_lab * (p == 0)
egen fcl = group(permno _cohort trap_lab)
egen fcp = group(permno _cohort p)
gen hs = new_b + stay

ppmlhdfe new_b trap_lab_post, absorb(fcl fcp) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m1
ppmlhdfe stay trap_lab_post, absorb(fcl fcp) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m2
ppmlhdfe leave trap_lab_post, absorb(fcl fcp) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m3
ppmlhdfe new_b trap_lab_post if hs > 0, exposure(hs) absorb(fcl fcp) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m4
ppmlhdfe new_fem trap_lab_post, absorb(fcl fcp) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m5
ppmlhdfe new_male trap_lab_post, absorb(fcl fcp) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m6

*==================== FEMALE - MALE, COLUMN (7) ====================
* each firm x group x block twice: female (grp = 1) and male (grp = 0) newcomers
gen long rid = _n
keep rid permno _cohort trap_lab p st new_fem new_male
rename (new_fem new_male) (g1 g0)
reshape long g, i(rid) j(grp)
egen fclg = group(permno _cohort trap_lab grp)
egen fcpg = group(permno _cohort p grp)
* tsi_post = TRAP-state inventors x Post; trap_lab_post = TRAP-state inventors x Post x Female, shown in the table
gen tsi_post = trap_lab * (p == 0)
gen trap_lab_post = tsi_post * grp
ppmlhdfe g tsi_post trap_lab_post, absorb(fclg fcpg) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo m7

estadd local fe1 "\$\checkmark\$" : m1 m2 m3 m4 m5 m6 m7
estadd local fe2 "\$\checkmark\$" : m1 m2 m3 m4 m5 m6 m7

*==================== OUTPUT ====================
esttab m1 m2 m3 m4 m5 m6 m7 using "${tables}/Table_08_trap_within_firm.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(trap_lab_post) ///
   coeflabels(trap_lab_post "TRAP-state inventors $\times$ Post") ///
   stats(fe1 fe2 N r2p, fmt(0 0 %9.0fc 3) ///
      labels("Firm $\times$ Cohort $\times$ Group FE" "Firm $\times$ Cohort $\times$ Block FE" "N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and inventors within firms}" "\label{tab:trapwithin}" ///
      "\def\cwA{5.6cm}\def\cwB{2.05cm}% column widths: label column, other columns (landscape)" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{7}{C{\cwB}}}" "\hline\hline" ///
      "&&&&&\multicolumn{3}{c}{Newcomers by gender}\\" "\cmidrule(lr){6-8}" ///
      "&Newcomers&Stayers&Leavers&Share of newcomers&Female&Male&Female $-$ male\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}\cmidrule(lr){6-6}\cmidrule(lr){7-7}\cmidrule(lr){8-8}" ///
      "&(1)&(2)&(3)&(4)&(5)&(6)&(7)\\") ///
   prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table compares, within the same" ///
      "firm and block, the firm's inventors living in the states adopting a TRAP law with its inventors living in all" ///
      "other states. The sample is the treated firms with inventors in both groups over the three years" ///
      "before adoption, and each firm-block enters once for each group. Blocks, \textit{Newcomers}, \textit{Stayers}, \textit{Leavers} and the \textit{Share of newcomers}" ///
      "are as in Table~\ref{tab:trapmech}, and \textit{Post} equals one for the block from the adoption year to two years after." ///
      "Existing inventors are located in the state of their last patent at the firm before the block and newcomers in the state of their first patent at the firm." ///
      "Columns (5) and (6) split newcomers by gender, for inventors whose gender is known." ///
      "In column (7), each firm-group-block enters twice, once for female and once for male newcomers," ///
      "the fixed effects are interacted with gender, and the coefficient measures how much more female" ///
      "newcomers change than male newcomers among TRAP-state inventors. \textit{TRAP-state inventors} equals" ///
      "one for the group of the firm's inventors living in the adopting states. Estimated by Poisson pseudo-maximum" ///
      "likelihood, which drops firm-groups with a zero count in every block, so N differs across columns." ///
      "\textit{T}-statistics, reported in parentheses, are based on standard errors" ///
      "clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\)," ///
      "\sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
