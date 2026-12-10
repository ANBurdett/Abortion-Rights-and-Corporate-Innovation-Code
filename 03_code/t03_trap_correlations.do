*******************************************************************************
* t03_trap_correlations.do -- TABLE 3, correlation matrix.
* Produces:  Table_03_trap_correlations.tex (sideways page in main.tex)
* Sample:    as Table 2 (every firm-year in the TRAP stacks, counted once).
* Format:    as the correlation table of the option-listing paper (Ale zip):
*            lower triangle, pairwise Pearson correlations, significance marked
*            a (1%), b (5%), c (10%) instead of stars.
* Input:     ${data}/trap_stack.dta, ${data}/masterfile.dta, ${data}/tenure_firmyear.dta
* Manos 2026-10-30: new Table 3, sideways, a/b/c significance.
* Manos 2026-11-20: inventors on the 2-year rule of Table 7; existing inventors dropped.
*******************************************************************************
* Manos 2026-11-26: New arrivals dropped.
* Manos 2026-11-26: two state controls added (unemployment rate, establishment exit rate); columns 1.1cm.
version 17
clear all
set more off
do "00_globals.do"

use permno year patents cites5yr using "${data}/trap_stack.dta", clear
duplicates drop permno year, force
merge 1:1 permno year using "${data}/masterfile.dta", keepusing(logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta) keep(master match) nogen
* state controls (Manos 2026-11-26): unemployment and establishment exit rate of the firm's state (as b01), same year
preserve
    use permno state using "${data}/masterfile.dta", clear
    bys permno: keep if _n == 1
    tempfile fs
    save `fs'
restore
merge m:1 permno using `fs', keep(master match) nogen
merge m:1 state year using "${data}/state_controls.dta", keepusing(unemp_rate estabs_exit_rate) keep(master match) nogen
rename (unemp_rate estabs_exit_rate) (unemp exit)
preserve
    use permno year ten_tot using "${data}/incumbents_cohort.dta", clear
    collapse (max) ten = ten_tot, by(permno year)
    tempfile inv
    save `inv'
restore
merge 1:1 permno year using `inv', keep(master match) nogen
merge 1:1 permno year using "${data}/tenure_firmyear.dta", keep(master match) keepusing(ten_new) nogen
replace ten       = 0 if missing(ten)
replace ten_new   = 0 if missing(ten_new)

local vars patents cites5yr ten logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta unemp exit
local names `""Patents" "Citations" "Inventors" "Ln(Size)" "Tobin's \textit{q}" "ROA" "Cash" "Leverage" "Capex" "PPE" "Intangibles" "Unemployment rate" "Establishment exit rate""'
pwcorr `vars', sig
matrix C = r(C)
matrix P = r(sig)
local k : word count `vars'

*==================== OUTPUT ====================
* lower triangle, one row per variable (mechanical loops over the matrix)
file open fh using "${tables}/Table_03_trap_correlations.tex", write replace
file write fh "\caption{Correlation matrix}" _n "\label{tab:corr}" _n
file write fh "\def\cwA{5.2cm}\def\cwB{1.1cm}% column widths: label column, other columns" _n
file write fh "\begin{threeparttable}" _n "\begin{tabular}{p{\cwA}*{`=`k'-1'}{C{\cwB}}}" _n "\hline\hline" _n
file write fh "&"
forvalues j = 1/`=`k'-1' {
   file write fh "(`j')"
   if `j' < `k'-1 file write fh "&"
}
file write fh "\\" _n "\hline" _n
forvalues i = 1/`k' {
   local nm : word `i' of `names'
   file write fh "(`i') `nm'"
   forvalues j = 1/`=`k'-1' {
      if `j' < `i' {
         local c = C[`i',`j']
         local p = P[`i',`j']
         local s ""
         if `p' < 0.10 local s "\$^{c}\$"
         if `p' < 0.05 local s "\$^{b}\$"
         if `p' < 0.01 local s "\$^{a}\$"
         file write fh "&" %5.2f (`c') "`s'"
      }
      else file write fh "&"
   }
   file write fh "\\" _n
}
file write fh "\hline\hline" _n "\end{tabular}" _n "\begin{tablenotes}[flushleft]" _n "\footnotesize" _n
file write fh "\item[] \emph{Notes:} This table reports pairwise Pearson correlations among the outcome and" _n
file write fh "control variables for the firm-years in our sample, each counted once. All variables are" _n
file write fh "defined in Table~\ref{tab:appvars}. Significance levels: \textsuperscript{a} \(p<0.01\)," _n
file write fh "\textsuperscript{b} \(p<0.05\), \textsuperscript{c} \(p<0.10\)." _n
file write fh "\end{tablenotes}" _n "\end{threeparttable}" _n
file close fh
