*******************************************************************************
* t02_trap_summary.do -- TABLE 2, summary statistics.
* Produces:  Table_02_trap_summary.tex
* Sample:    every firm-year that enters the TRAP stacks (b01_trap_stack.do),
*            counted once (a firm-year can sit in several cohorts' stacks).
* Variables: patents, citations (five-year window), tenure-filled inventors,
*            new arrivals and existing inventors (build_tenure.py), and the eight
*            firm controls in the year itself (the regressions freeze them at g-1).
* Format:    as the summary table of the option-listing paper (Ale zip): N, mean,
*            standard deviation, p10, p25, median, p75, p90.
* Input:     ${data}/trap_stack.dta, ${data}/masterfile.dta, ${data}/tenure_firmyear.dta
* Manos 2026-10-30: new Table 2, format from Is_Attention_Zero_Sum Table 2.
* Manos 2026-10-30: Panel B, treated vs control firms in the year before adoption (g-1),
*            means, difference and t-statistic clustered by state.
* Manos 2026-10-30: rules above and below the Panel B column header; a rule above Panel B.
* Manos 2026-10-30: Panel B count row named Firm-cohorts; note says controls enter every cohort.
* Manos 2026-11-03: Panel B count row removed (redundant with Table 1, confusing).
* Manos 2026-11-03: Panel B renamed "Matching quality".
* Manos 2026-11-20: inventors on the 2-year rule of Table 7; existing inventors dropped.
* Manos 2026-11-26: New arrivals row dropped (old tenure measure, not the Bernstein newcomers of Table 7).
* Manos 2026-11-26: two state controls (unemployment rate, establishment exit rate) added to both panels.
* Manos 2026-11-26: state controls dropped from Panel B (we do not match on state variables); kept in Panel A.
* Manos 2026-11-23: panel titles in the first cell of the header row, rule under each (as Table 1);
*            new arrivals referred to Table B8 (Table 7 now has newcomers in blocks).
*******************************************************************************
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
* a firm-year with no inventor spell has no inventors
replace ten       = 0 if missing(ten)
replace ten_new   = 0 if missing(ten_new)

label var patents   "Patents"
label var cites5yr  "Citations"
label var ten       "Inventors"
label var ten_new   "New arrivals"
label var logta     "Ln(Size)"
label var tobin_q   "Tobin's \textit{q}"
label var roa       "ROA"
label var cash_ta   "Cash"
label var lev_ta    "Leverage"
label var capex_ta  "Capex"
label var ppe_ta    "PPE"
label var intan_ta  "Intangibles"
label var unemp     "Unemployment rate"
label var exit      "Establishment exit rate"

*==================== OUTPUT ====================
file open fh using "${tables}/Table_02_trap_summary.tex", write replace
file write fh "\caption{Summary statistics}" _n "\label{tab:summary}" _n
file write fh "\def\cwA{4.2cm}\def\cwB{1.15cm}% column widths: label column, other columns" _n
file write fh "\setlength{\tabcolsep}{3pt}" _n "\begin{threeparttable}" _n "\begin{tabular}{p{\cwA}*{8}{C{\cwB}}}" _n "\hline\hline" _n
file write fh "\multicolumn{1}{@{}l}{\textit{Panel A: All firm-years}}&N&Mean&Std. dev.&p10&p25&Median&p75&p90\\" _n
file write fh "\cmidrule(lr){1-1}\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}\cmidrule(lr){6-6}\cmidrule(lr){7-7}\cmidrule(lr){8-8}\cmidrule(lr){9-9}" _n
* one row per variable (mechanical, same statistics for each)
foreach v in patents cites5yr ten logta tobin_q roa cash_ta lev_ta capex_ta ppe_ta intan_ta unemp exit {
   quietly summarize `v', detail
   file write fh "`: variable label `v''&" %9.0fc (r(N)) "&" %9.2f (r(mean)) "&" %9.2f (r(sd)) "&" %9.2f (r(p10)) "&" %9.2f (r(p25)) "&" %9.2f (r(p50)) "&" %9.2f (r(p75)) "&" %9.2f (r(p90)) "\\" _n
}
file close fh

*==================== PANEL B: TREATED VS CONTROL FIRMS AT g-1 ====================
use permno year _cohort et trap st patents cites5yr f_* using "${data}/trap_stack.dta", clear
bysort permno _cohort: egen tr = max(trap)
keep if et == -1
preserve
    use permno year ten_tot using "${data}/incumbents_cohort.dta", clear
    collapse (max) ten = ten_tot, by(permno year)
    tempfile inv
    save `inv'
restore
merge m:1 permno year using `inv', keep(master match) nogen
merge m:1 permno year using "${data}/tenure_firmyear.dta", keep(master match) keepusing(ten_new) nogen
replace ten       = 0 if missing(ten)
replace ten_new   = 0 if missing(ten_new)
label var patents   "Patents"
label var cites5yr  "Citations"
label var ten       "Inventors"
label var ten_new   "New arrivals"
label var f_logta   "Ln(Size)"
label var f_tobin_q "Tobin's \textit{q}"
label var f_roa     "ROA"
label var f_cash_ta "Cash"
label var f_lev_ta  "Leverage"
label var f_capex_ta "Capex"
label var f_ppe_ta  "PPE"
label var f_intan_ta "Intangibles"

file open fh using "${tables}/Table_02_trap_summary.tex", write append
file write fh "\hline" _n
file write fh "\multicolumn{1}{@{}l}{\textit{Panel B: Matching quality}}&\multicolumn{2}{c}{Treated}&\multicolumn{2}{c}{Control}&\multicolumn{2}{c}{Difference}&\multicolumn{2}{c}{\textit{T}-statistic}\\" _n
file write fh "\cmidrule(lr){1-1}\cmidrule(lr){2-3}\cmidrule(lr){4-5}\cmidrule(lr){6-7}\cmidrule(lr){8-9}" _n
* one row per variable (mechanical, same comparison for each)
foreach v in patents cites5yr ten f_logta f_tobin_q f_roa f_cash_ta f_lev_ta f_capex_ta f_ppe_ta f_intan_ta {
   quietly summarize `v' if tr == 1
   local m1 = r(mean)
   quietly summarize `v' if tr == 0
   local m0 = r(mean)
   quietly regress `v' tr, cluster(st)
   local tt = _b[tr] / _se[tr]
   file write fh "`: variable label `v''&\multicolumn{2}{c}{" %9.2f (`m1') "}&\multicolumn{2}{c}{" %9.2f (`m0') "}&\multicolumn{2}{c}{" %9.2f (`m1'-`m0') "}&\multicolumn{2}{c}{" %9.2f (`tt') "}\\" _n
}
file write fh "\hline\hline" _n "\end{tabular}" _n "\begin{tablenotes}[flushleft]" _n "\footnotesize" _n
file write fh "\item[] \emph{Notes:} Panel A reports summary statistics for the firm-years in our sample," _n
file write fh "each counted once. Panel B compares treated and control firms in the year before adoption," _n
file write fh "one observation per firm and cohort. Control firms enter every cohort in which they are" _n
file write fh "observed, as in Table~\ref{tab:traplaws}. \textit{T}-statistics are based on standard errors clustered" _n
file write fh "by state. \textit{Patents} is the number of patents the firm files in a given year," _n
file write fh "and \textit{Citations} is the number of citations these patents receive within five years of" _n
file write fh "their grant. \textit{Inventors} is the number of inventors at the firm who patented there in the year" _n
file write fh "or the year before and have not yet patented at another public firm. The remaining variables are the firm" _n
file write fh "and state controls in Panel A, measured in the same year, and the firm controls in Panel B, measured in the year before adoption." _n
file write fh "All variables are defined in Table~\ref{tab:appvars}." _n
file write fh "\end{tablenotes}" _n "\end{threeparttable}" _n
file close fh
