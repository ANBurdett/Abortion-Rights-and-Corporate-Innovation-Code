*******************************************************************************
* f02_trap_randomization.do -- FIGURE 2, randomization inference for Table 4.
* Produces:  fig_02_trap_randomization.pdf/.png (via plot_ri.py), .csv
*            One panel per Table 4 column: the distribution of placebo
*            t-statistics from b03, placebo laws (the 16 adoption years shuffled
*            across the 42 states that are not always treated, whole design rebuilt,
*            5,000 draws (26 Nov 2026; was 1,000), with the actual t-statistic marked and the one-sided
*            p-value = Table 5 Panel C.
*            No regressions.
* Input:     ${data}/trap_ri/ri_all42_*.dta
* Was:       scratch ri/hist.py (27 Oct).
* Manos 2026-10-27: state-level draws; same x-axis in every panel, text clear of the line.
* Manos 2026-10-28: placebo dates, design rebuilt per draw, one-sided p.
* Manos 2026-11-14: states and dates permuted, t-statistics (MacKinnon and Webb 2020).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

clear
local files : dir "${data}/trap_ri" files "ri_all42_*.dta"
foreach f of local files {
   append using "${data}/trap_ri/`f'"
}
keep rep t_pb t_cb t_pc t_cc
reshape long t_, i(rep) j(col) string
* column b holds the t-statistic (plot_ri.py reads b)
rename t_ b
gen panel = ""
replace panel = "Panel A: Patents, binary"       if col == "pb"
replace panel = "Panel B: Citations, binary"     if col == "cb"
replace panel = "Panel C: Patents, continuous"   if col == "pc"
replace panel = "Panel D: Citations, continuous" if col == "cc"
gen line = cond(inlist(col, "pb", "cb"), "Binary", "Continuous")
keep panel line rep b
drop if missing(b)
sort panel rep

*==================== OUTPUT ====================
export delimited using "${figures}/fig_02_trap_randomization.csv", replace
shell python3 "${esfig}/plot_ri.py" "${figures}/fig_02_trap_randomization.csv" "${figures}/fig_02_trap_randomization"
