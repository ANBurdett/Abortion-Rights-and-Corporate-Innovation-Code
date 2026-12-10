*******************************************************************************
* t06_trap_tech_domains.do -- TABLE 6, patents by technology domain.
* Produces:  Table_06_trap_tech_domains.tex
* Question:  is the fall in patenting confined to one field (Yalcinkaya and Ding
*            find it only in pharmaceuticals), or does it reach the fields that
*            depend on recruiting scientists and engineers more broadly?
* Design:    the Table 4 design, with the dependent variable the number of US-inventor
*            patents in each domain (counted as Table 4). Panel A binary, Panel B continuous.
*            Poisson PML, Firm x Cohort and Year x Cohort FE, firm and state controls at
*            g-1 x year, clustered by state. 16 regressions. Domains (permno x filing year):
*              (1) Software         any CPC code G06F, G06N, G06Q
*              (2) Climate          any CPC code Y02, Y04S
*              (3) Pharmaceuticals  any CPC code A61K (excl. A61K8), A61P
*              (4) Biotechnology    any CPC code C12N, C12P, C12Q, C12M, C07K, A61K38/39/48
*              (5) Telecom          main CPC class H04
*              (6) Electronics      main CPC class H01, H02, H03, H10, excl. semiconductors
*              (7) Semiconductors   main CPC subclass H01L, H10 (WIPO field 8)
*              (8) Chemistry        main CPC class in section C, excl. C12
* Input:     ${data}/trap_stack.dta, ${data}/tech_domains_us_firmyear.dta (build_tech_domains_us.py)
* Was:       scratch rerun_8nov/audit_12nov/g2_t6_regs.do, g3_elec_exsemi.do (12 Nov 2026).
* Manos 2026-11-12: new T6. US-inventor counts; software replaces AI (AI without software n.s.);
*            semiconductors replace optics; electronics excludes semiconductors. Leads not shown.
* Manos 2026-11-21: space before the controls and FE rows (N and R2 end each panel); old file in backup/.
* Manos 2026-11-23: header 'Semi-/conductors' on two lines so it does not run into Chemistry.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
eststo clear
global absF i.year#c.f_logta i.year#c.f_tobin_q i.year#c.f_roa i.year#c.f_cash_ta i.year#c.f_lev_ta i.year#c.f_capex_ta i.year#c.f_ppe_ta i.year#c.f_intan_ta i.year#c.f_unemp i.year#c.f_exit

use "${data}/trap_stack.dta", clear
merge m:1 permno year using "${data}/tech_domains_us_firmyear.dta", keep(master match) nogen
* a firm-year with no patent in a domain has zero patents in it
foreach v in sw green pharma biotech telecom elec_xs semi chem {
   replace `v' = 0 if missing(`v')
}

*==================== PANEL A: BINARY ====================
ppmlhdfe sw trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a1
ppmlhdfe green trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a2
ppmlhdfe pharma trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a3
ppmlhdfe biotech trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a4
ppmlhdfe telecom trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a5
ppmlhdfe elec_xs trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a6
ppmlhdfe semi trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a7
ppmlhdfe chem trap, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo a8

*==================== PANEL B: CONTINUOUS ====================
ppmlhdfe sw dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b1
ppmlhdfe green dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b2
ppmlhdfe pharma dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b3
ppmlhdfe biotech dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b4
ppmlhdfe telecom dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b5
ppmlhdfe elec_xs dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b6
ppmlhdfe semi dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b7
ppmlhdfe chem dose, absorb(permno#_cohort year#_cohort $absF) cluster(st)
   estadd scalar r2p = e(r2_p)
   eststo b8

estadd local ctrl "\$\checkmark\$" : b1 b2 b3 b4 b5 b6 b7 b8
estadd local fe1  "\$\checkmark\$" : b1 b2 b3 b4 b5 b6 b7 b8
estadd local fe2  "\$\checkmark\$" : b1 b2 b3 b4 b5 b6 b7 b8

*==================== OUTPUT ====================
esttab a1 a2 a3 a4 a5 a6 a7 a8 using "${tables}/Table_06_trap_tech_domains.tex", replace ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   keep(trap) coeflabels(trap "TRAP $\times$ Post") ///
   stats(N r2p, fmt(%9.0fc 3) labels("N" "Pseudo R$^2$")) ///
   prehead("\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" ///
      "\caption{TRAP laws and patents by technology domain}" "\label{tab:trapdomain}" ///
      "\def\cwA{3.4cm}\def\cwB{2.0cm}% column widths: label column, other columns" "\begin{threeparttable}" "\begin{tabular}{p{\cwA}*{8}{C{\cwB}}}" "\hline\hline" ///
      "&Software&Climate&Pharma&Biotech&Telecom&Electronics&Semi-\newline conductors&Chemistry\\" ///
      "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}\cmidrule(lr){6-6}\cmidrule(lr){7-7}\cmidrule(lr){8-8}\cmidrule(lr){9-9}" ///
      "&(1)&(2)&(3)&(4)&(5)&(6)&(7)&(8)\\" "\hline" ///
      "\multicolumn{9}{l}{\textit{Panel A: Binary treatment}}\\") ///
   posthead("") prefoot("") postfoot("")
esttab b1 b2 b3 b4 b5 b6 b7 b8 using "${tables}/Table_06_trap_tech_domains.tex", append ///
   fragment nonumbers nomtitles nolines collabels(none) ///
   b(3) t(2) nogaps star(* 0.10 ** 0.05 *** 0.01) ///
   rename(dose trap) keep(trap) coeflabels(trap "TRAP $\times$ Post") ///
   stats(N r2p ctrl fe1 fe2, fmt(%9.0fc 3 0 0 0) ///
      labels("N" "Pseudo R$^2$" "\addlinespace Firm and state controls" "Firm $\times$ Cohort FE" ///
             "Year $\times$ Cohort FE")) ///
   prehead("\addlinespace" "\multicolumn{9}{l}{\textit{Panel B: Continuous treatment}}\\") ///
   posthead("") prefoot("") ///
   postfoot("\hline\hline" "\end{tabular}" "\begin{tablenotes}[flushleft]" "\footnotesize" ///
      "\item[] \emph{Notes:} This table reports stacked difference-in-differences estimates of" ///
      "the effect of TRAP laws on the number of patents the firm files in each technology domain." ///
      "Patents are counted as in Table~\ref{tab:trapmain}: patents with at least one inventor in a US state," ///
      "by filing year. Columns (1) to (4) count patents with any Cooperative Patent Classification (CPC)" ///
      "code in the domain; columns (5) to (8) count patents by their main CPC code." ///
      "\textit{Semiconductors} is technology field 8 of the WIPO concordance \citep{schmoch2008};" ///
      "\textit{Electronics} excludes it. All definitions are in Table~\ref{tab:appvars}. A patent can" ///
      "belong to more than one domain or to none. Panel A reports the binary treatment and Panel B the" ///
      "continuous treatment, in which \textit{TRAP} is the share of the firm's inventors in the adopting states." ///
      "Estimated by Poisson pseudo-maximum likelihood, which drops firms with no patent in a" ///
      "domain, so N differs across columns. Treatment, controls and fixed effects are as in" ///
      "Table~\ref{tab:trapmain}. \textit{T}-statistics, reported in parentheses, are based on" ///
      "standard errors clustered by state. Significance levels: \sym{*} \(p<0.10\)," ///
      "\sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." "\end{tablenotes}" "\end{threeparttable}")
