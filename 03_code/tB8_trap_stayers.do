*******************************************************************************
* tB8_trap_stayers.do -- TABLE B8, stayers' productivity within firms.
* Produces:  Table_B8_trap_stayers.tex
* Question:  do the inventors who stay at a treated firm become less productive in the
*            adopting states, relative to the stayers in the same firm's
*            other states? Lower productivity would point to worse working conditions or
*            weaker firm fundamentals, an alternative to fewer newcomers.
* Design:    Table 8 sample (treated firms with inventors in the adopting and in other states),
*            stayers as in Table 7 (build_python/build_stayers_wf.py), two cross sections
*            per cohort as Brav et al. (2018) Table 7 Panel B: before block g-6..g-4 and
*            after block g-3..g-1 (Post = 0); before g-3..g-1 and after g..g+2 (Post = 1).
*              (1) Patents    Poisson, levels: each stayer twice (before, after), Stayer FE
*              (2) Citations  same, citations within five years of grant
*              (3) Change in patents             OLS, after minus before (Brav et al. 2018)
*              (4) Change in citations per patent OLS, after minus before (Brav et al. 2018)
*            Row: TRAP-state inventors x Post (x After in (1)-(2)). Inventor controls: ln(1 + patents
*            before) and experience, each x Post (x After). Firm x Cohort x Group and
*            Firm x Cohort x Block FE as Table 8; (3)-(4) winsorized at 1/99. Clustered by state.
* Manos 2026-11-30: 'hub' renamed as in Table 8: row TRAP-state inventors x Post, Firm x Cohort x Group FE.
* Input:     ${data}/stayers_wf.dta, ${data}/trap_stack.dta (state, treated firms)
* Was:       scratch ~/abortion_build/stayers/reg7.do (27 Nov 2026).
* Manos 2026-11-28: one row 'Pseudo R2 / Adj. R2'.
* Manos 2026-11-27: appendix table after Table 8; Poisson patents and citations, and Brav's two changes.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

use "${data}/trap_stack.dta", clear
keep if year == _cohort - 1
keep permno _cohort st ever_treated
duplicates drop permno _cohort, force
tempfile fc
save `fc'

use "${data}/stayers_wf.dta", clear
merge m:1 permno _cohort using `fc', keep(match) nogen
keep if ever_treated == 1
gen lpre = ln(1 + pat0)
gen tsi_post = trap_lab * post

*** (3)-(4) Brav et al. (2018): changes, OLS
gen dpat = pat1 - pat0
gen dcpp = cit1 / pat1 - cit0 / pat0
winsor2 dpat dcpp, cuts(1 99) replace
egen fcl = group(permno _cohort trap_lab)
egen fcp = group(permno _cohort post)
reghdfe dpat tsi_post c.lpre##i.post c.exper##i.post, absorb(fcl fcp) cluster(st)
   estadd scalar fit = e(r2_a)
   eststo m3
reghdfe dcpp tsi_post c.lpre##i.post c.exper##i.post, absorb(fcl fcp) cluster(st)
   estadd scalar fit = e(r2_a)
   eststo m4

*** (1)-(2) Poisson in levels: each stayer twice, before and after
gen long sid = _n
keep sid permno _cohort post st trap_lab exper lpre pat0 pat1 cit0 cit1
reshape long pat cit, i(sid) j(after)
gen tsi_post = trap_lab * post * after
egen fclA = group(permno _cohort trap_lab after)
egen fcpA = group(permno _cohort post after)
ppmlhdfe pat tsi_post c.lpre#i.after#i.post c.exper#i.after#i.post, absorb(sid fclA fcpA) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m1
ppmlhdfe cit tsi_post c.lpre#i.after#i.post c.exper#i.after#i.post, absorb(sid fclA fcpA) cluster(st)
   estadd scalar fit = e(r2_p)
   eststo m2

estadd local ictl "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe0  "\$\checkmark\$" : m1 m2
estadd local fe1  "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe2  "\$\checkmark\$" : m1 m2 m3 m4
estadd local est1 "Poisson" : m1 m2
estadd local est1 "OLS" : m3 m4

*==================== OUTPUT ====================
esttab m1 m2 m3 m4 using "${tables}/Table_B8_trap_stayers.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(tsi_post) coeflabels(tsi_post "TRAP-state inventors $\times$ Post") ///
   prefoot("") ///
   stats(est1 ictl fe0 fe1 fe2 N fit, fmt(0 0 0 0 0 %9.0fc 3) ///
      labels("Estimator" "Inventor controls" "Stayer FE" "Firm $\times$ Cohort $\times$ Group FE" ///
             "Firm $\times$ Cohort $\times$ Block FE" "N" "Pseudo R$^2$ / Adj. R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and the productivity of stayers within firms}" "\label{tab:trapstayers}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Levels}&\multicolumn{2}{c}{Changes}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&Patents&Citations&Patents&Citations per patent\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" ///
      "&(1)&(2)&(3)&(4)\\") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports estimates of the effect of TRAP laws on the productivity" ///
      "of stayers living in the adopting states, relative to stayers living in other states within the same firm." ///
      "The sample is the treated firms of Table~\ref{tab:trapwithin}. Stayers are defined as in Table~\ref{tab:trapmech}," ///
      "and each stayer is located in the state of their last patent at the firm before the block. Following" ///
      "\citet{brav2018}, each cohort enters twice: stayers between the block from six to four years before adoption" ///
      "and the block from three to one year before adoption (\textit{Post} = 0), and stayers between the block from" ///
      "three to one year before adoption and the block from the adoption year to two years after (\textit{Post} = 1)." ///
      "In columns (1) and (2), each stayer enters once for each of the two blocks, and the dependent variables are" ///
      "the number of patents the stayer files at the firm and the citations these patents receive within five years" ///
      "of the grant date, estimated by Poisson pseudo-maximum likelihood with stayer fixed effects; the row is" ///
      "\textit{TRAP-state inventors} $\times$ \textit{Post} $\times$ \textit{After}, where \textit{After} equals one for the" ///
      "later block. In columns (3) and (4), the dependent variables are the change between the two blocks in the" ///
      "number of patents and in citations per patent, estimated by OLS. Inventor controls are the log of one plus" ///
      "the stayer's patents in the earlier block and the years since their first patent, interacted with \textit{Post}" ///
      "(and \textit{After}). \textit{T}-statistics, reported in parentheses, are based on standard errors clustered by" ///
      "state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." ///
      "\end{tablenotes}" "\end{threeparttable}")
