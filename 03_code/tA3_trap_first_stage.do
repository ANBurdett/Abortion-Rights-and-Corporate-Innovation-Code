*******************************************************************************
* tA3_trap_first_stage.do -- TABLE A3, do TRAP laws reduce abortion supply?
* Produces:  Table_A3_trap_first_stage.tex
* Question:  validity of the treatment: after a state's first TRAP law, does the
*            number of abortion facilities fall, and does the abortion rate fall?
* Design:    state x year panel, Austin-Harper first-law dates, always-treated states
*            dropped. TRAP x Post = 1 from the year of the state's first law.
*            Outcome ln(1 + abortion facilities), Guttmacher censuses 1992-2020.
*            State and year fixed effects, OLS, clustered by state. 4 regressions:
*              (1) full sample, state and year FE
*              (2) full sample, + state controls at t-1: unemployment rate,
*                  ln income per capita, ln population
*              (3)-(4) the same excluding the 2020 census (COVID)
*            Clinics, distance and women per provider (Myers), and abortion rates,
*            are in scratch_firststage/ (none significant; rates positive).
* Input:     ${data}/guttmacher_state_year.csv, ${data}/state_controls.dta,
*            ${raw}/01_trap_laws/TRAP_states_dataset_final.xlsx
* Was:       build_python/firststage_trap_supply.do (diagnostic, screen only).
* Manos 2026-10-29: a validity paragraph and an appendix table.
* Manos 2026-10-29: facilities only, normal p (no bootstrap), state controls.
* Manos 2026-10-29: four columns, (1)-(2) full sample, (3)-(4) excluding COVID.
* Manos 2026-10-29: renamed A3 -> B1; Appendix A is the variable definitions, Appendix B additional results.
* Manos 2026-10-30: all tables use FE instead of fixed effects in the row labels.
* Manos 2026-11-20: appendix renumbered, was Table B1.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear

use state year unemp_rate ln_pc_income ln_pop using "${data}/state_controls.dta", clear
* controls at t-1, so the law cannot affect them
replace year = year + 1
rename (unemp_rate ln_pc_income ln_pop) (l_unemp l_lninc l_lnpop)
tempfile c
save `c'
import delimited "${data}/guttmacher_state_year.csv", clear varnames(1) case(preserve)
merge 1:1 state year using `c', keep(master match) nogen
tempfile g
save `g'
import excel "${data}/treat/TRAP_states_dataset_final.xlsx", firstrow clear
keep in 1/51
rename (StateAbbrev TreatmentClassification EarliestAHYear) (state cls g)
keep state cls g
merge 1:m state using `g', keep(match) nogen
drop if cls == "Always treated"
keep if year >= 1992
encode state, gen(st)
gen trap = (year >= g) & !missing(g)
gen lnfac = ln(facilities + 1)

*==================== FULL SAMPLE ====================
reghdfe lnfac trap, absorb(st year) cluster(st)
   eststo m1
reghdfe lnfac trap l_unemp l_lninc l_lnpop, absorb(st year) cluster(st)
   eststo m2

*==================== EXCLUDING COVID (2020) ====================
reghdfe lnfac trap if !covid_year, absorb(st year) cluster(st)
   eststo m3
reghdfe lnfac trap l_unemp l_lninc l_lnpop if !covid_year, absorb(st year) cluster(st)
   eststo m4

estadd local sc  "\$\checkmark\$" : m2 m4
estadd local fe1 "\$\checkmark\$" : m1 m2 m3 m4
estadd local fe2 "\$\checkmark\$" : m1 m2 m3 m4

*==================== OUTPUT ====================
esttab m1 m2 m3 m4 using "${tables}/Table_A3_trap_first_stage.tex", replace ///
   fragment nonumbers nomtitles collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(trap) coeflabels(trap "TRAP $\times$ Post") ///
   stats(sc fe1 fe2 N r2_a, fmt(0 0 0 %9.0fc 3) ///
      labels("State controls" "State FE" "Year FE" "N" "Adj. R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and abortion facilities}" "\label{tab:trapfirst}" ///
      "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" "\hline\hline" ///
      "&\multicolumn{2}{c}{Full sample}&\multicolumn{2}{c}{Excl. COVID}\\" ///
      "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" ///
      "&(1)&(2)&(3)&(4)\\" "\hline") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports estimates of the effect of TRAP laws on the" ///
      "number of abortion facilities, from a panel of states. \textit{TRAP} \$\times\$ \textit{Post}" ///
      "equals one from the year in which the state's first TRAP law is enforced, coded as in" ///
      "Table~\ref{tab:traplaws}. The dependent variable is the natural logarithm of one plus the" ///
      "number of abortion facilities in the state, from the Guttmacher Institute's provider" ///
      "censuses of 1992 to 2020. Columns (3) and (4) exclude the 2020 census, taken during the COVID-19 pandemic. State controls are the unemployment rate and the natural" ///
      "logarithms of income per capita and of population, measured in the previous year." ///
      "States with a TRAP law in place before 1990 are excluded. Estimated by OLS." ///
      "\textit{T}-statistics, reported in parentheses, are based on standard errors clustered" ///
      "by state. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\)," ///
      "\sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
