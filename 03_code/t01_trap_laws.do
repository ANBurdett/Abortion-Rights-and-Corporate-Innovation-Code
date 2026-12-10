*******************************************************************************
* t01_trap_laws.do -- TABLE 1, the TRAP laws and the treated cohorts.
* Produces:  Table_01_trap_laws.tex
* Question:  which states adopt a TRAP law, when, which type of law, and how many
*            treated and control firms each adoption year contributes.
* Design:    Panel A  the 16 states adopting a TRAP law in the sample, with the
*                     year each of the three types takes effect (Austin and
*                     Harper coding). The first of the three is the adoption year.
*            Panel B  one row per cohort: adopting states, treated and matched
*                     control firms in the stacks, and the years observed
*                     (t-5 to t+5, cut at 2017). No regressions.
* Input:     ${raw}/01_trap_laws/TRAP_states_dataset_final.xlsx,
*            ${data}/trap_stack.dta
* Manos 2026-11-14: note says Arizona and Nebraska are dated by jones2024.
* Manos 2026-10-29: a table so the reader sees what is treated and when.
* Manos 2026-10-29: keep Panel B; wider adopting-states column (\cwC).
* Manos 2026-11-23: panel titles in the first cell of the header row (no separate line), rule under each.
* Manos 2026-10-29: states in column 1 and years in column 2 in both panels; wide column 1.
* Manos 2026-10-29: sample ends in 2018.
* Manos 2026-10-29: Total row also counts control firms, each firm once.
* Manos 2026-10-30: two total rows, firm-cohorts (400 / 3,114) and distinct firms (400 / 378).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

*==================== PANEL A: LAWS BY STATE ====================
import excel using "${data}/treat/TRAP_states_dataset_final.xlsx", firstrow clear
rename (StateName AHASC AHTransfer AHAdmit TreatmentClassification EarliestAHYear) ///
       (name asc transfer admit cls g)
keep if cls != "Always treated" & !missing(g)
tostring asc transfer admit, replace
* Arizona and Nebraska are not coded by AH: their law types come from JPT (Sec 3.1; Nebraska transfer agreement 2001). Manos 2026-11-30
capture confirm string variable JPTTransfer
if _rc tostring JPTTransfer, replace
replace transfer = JPTTransfer if inlist(name, "Arizona", "Nebraska") & inlist(transfer, "", ".") & !inlist(JPTTransfer, "", ".")
replace asc      = "" if asc == "."
replace transfer = "" if transfer == "."
replace admit    = "" if admit == "."
* a type the state never adopts is shown as a dash
replace asc      = "--" if asc == ""
replace transfer = "--" if transfer == ""
replace admit    = "--" if admit == ""
sort g name
tempfile laws
save `laws'

tempname f
file open `f' using "${tables}/Table_01_trap_laws.tex", write replace
file write `f' "\caption{TRAP laws}" _n "\label{tab:traplaws}" _n
file write `f' "\def\cwA{4.4cm}\def\cwC{2.0cm}\def\cwB{2.3cm}% column widths: first column (states), second column (years), other columns" _n
file write `f' "\begin{threeparttable}" _n "\begin{tabular}{p{\cwA}C{\cwC}*{3}{C{\cwB}}}" _n "\hline\hline" _n
file write `f' "\textit{Panel A: Adopting states}&First TRAP law&Ambulatory surgical centre&Transfer agreement&Admitting privileges\\" _n
file write `f' "\cmidrule(lr){1-1}\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" _n
forvalues i = 1/`=_N' {
   file write `f' (name[`i']) "&" %4.0f (g[`i']) "&" (asc[`i']) "&" (transfer[`i']) "&" (admit[`i']) "\\" _n
}

*==================== PANEL B: COHORTS ====================
* adopting states per cohort, in the order of Panel A
gen str200 states = name
* short forms so that the 2012 cohort fits on one line (Manos 23 Nov)
replace states = "Penn." if name == "Pennsylvania"
replace states = "Tenn." if name == "Tennessee"
bys g (name): replace states = states[_n-1] + ", " + states if _n > 1
bys g (name): keep if _n == _N
keep g states
rename g _cohort
tempfile st
save `st'

use permno _cohort ever_treated using "${data}/trap_stack.dta", clear
duplicates drop permno _cohort, force
* a control firm can serve in several cohorts, so the total counts each firm once
qui distinct permno if ever_treated == 0
local uc : di %9.0fc r(ndistinct)
qui distinct permno if ever_treated == 1
local ut : di %9.0fc r(ndistinct)
gen byte ctl = ever_treated == 0
collapse (sum) treated = ever_treated control = ctl, by(_cohort)
merge 1:1 _cohort using `st', assert(match) nogen
sort _cohort
qui sum treated
local tt : di %9.0fc r(sum)
qui sum control
local tc : di %9.0fc r(sum)

file write `f' "\hline" _n
file write `f' "\textit{Panel B: Cohorts}&Cohort&Treated firms&Control firms&Years observed\\" _n
file write `f' "\cmidrule(lr){1-1}\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" _n
forvalues i = 1/`=_N' {
   local c = _cohort[`i']
   local last = min(`c' + 5, 2018)
   file write `f' (states[`i']) "&`c'&" %9.0fc (treated[`i']) "&" %9.0fc (control[`i']) "&`=`c'-5'--`last'\\" _n
}
file write `f' "\hline" _n "Total firm-cohorts&&`tt'&`tc'&\\" _n "Distinct firms&&`ut'&`uc'&\\" _n "\hline\hline" _n "\end{tabular}" _n "\begin{tablenotes}[flushleft]" _n "\footnotesize" _n
file write `f' "\item[] \emph{Notes:} Panel A reports the states that adopt a" _n
file write `f' "TRAP law between 1996 and 2016, coded by \citet{austin2019}, and the year in which each of" _n
file write `f' "the three types of law takes effect. A state is treated from the first of the three." _n
file write `f' "Arizona and Nebraska, which \citet{austin2019} do not code, are dated by \citet{jones2024}." _n
file write `f' "Alaska, Connecticut, Georgia, Illinois, Indiana, Missouri, Rhode Island and Wisconsin had a" _n
file write `f' "TRAP law before 1990 (Connecticut in the coding of \citet{jones2024}); firms exposed to them" _n
file write `f' "are treated throughout and are excluded. Panel B reports, for each adoption year, the" _n
file write `f' "adopting states, the treated firms, more than 25\% of whose inventors lived in those states" _n
file write `f' "over the three years before adoption, and their matched control firms. A control" _n
file write `f' "firm enters every cohort in which it is observed, so the number of distinct control firms is smaller than the number of control firm-cohorts. Each cohort is observed from five years before to" _n
file write `f' "five years after adoption, and the sample ends in 2018." _n "\end{tablenotes}" _n "\end{threeparttable}" _n
file close `f'
