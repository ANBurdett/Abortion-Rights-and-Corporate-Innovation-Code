*******************************************************************************
* t15_trap_alpha_did.do -- TABLE 16 (Section 5.3), TRAP laws and abnormal returns.
* Produces:  Table_15_trap_alpha_did.tex
* Question:  do firms exposed to a TRAP law earn lower abnormal returns after the law,
*            relative to the matched control firms?
* Design:    grouped stacked DiD. Two observations per firm-cohort: alpha over
*            [g-5, g-1] and over [g, g+4]. Firm x Cohort FE, Post x Cohort FE, firm
*            controls at g-1 x Post, clustered by state. Columns = factor model of the
*            alpha: FF3, FF3 + momentum, FF5, FF5 + momentum. Rows = binary and
*            continuous treatment (one regression each). Panel B moves the event four
*            years early: [g-9, g-5] against [g-4, g-1]. 16 regressions.
* Input:     ${data}/trap_alpha_grouped.dta, ${data}/trap_alpha_pseudo.dta (build/b04)
* Was:       archive/nov2026_section6_v1/t11_trap_alpha.do (cross-section of alphas).
* Manos 2026-11-03: grouped DiD with controls, four factor models, pseudo adoption.
* Manos 2026-11-21: row labels shortened (bin., cont.); Panel B rows without "Pseudo".
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"
global absX i.post#c.f_logta i.post#c.f_tobin_q i.post#c.f_roa i.post#c.f_cash_ta i.post#c.f_lev_ta i.post#c.f_capex_ta i.post#c.f_ppe_ta i.post#c.f_intan_ta i.post#c.f_unemp i.post#c.f_exit

*==================== PANEL A: ADOPTION ====================
use "${data}/trap_alpha_grouped.dta", clear
gen trap_post = treated*post
gen dose_post = dose*post
reghdfe a3 trap_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Ab1 : di %5.3f _b[trap_post]
local t_Ab1 : di %4.2f _b[trap_post]/_se[trap_post]
local p_Ab1 = 2*ttail(e(df_r), abs(_b[trap_post]/_se[trap_post]))
local s_Ab1 = cond(`p_Ab1'<0.01,"\sym{***}",cond(`p_Ab1'<0.05,"\sym{**}",cond(`p_Ab1'<0.10,"\sym{*}","")))
local n_A1 : di %9.0fc e(N)
reghdfe a3 dose_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Ac1 : di %5.3f _b[dose_post]
local t_Ac1 : di %4.2f _b[dose_post]/_se[dose_post]
local p_Ac1 = 2*ttail(e(df_r), abs(_b[dose_post]/_se[dose_post]))
local s_Ac1 = cond(`p_Ac1'<0.01,"\sym{***}",cond(`p_Ac1'<0.05,"\sym{**}",cond(`p_Ac1'<0.10,"\sym{*}","")))
local n_A1 : di %9.0fc e(N)
reghdfe a4 trap_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Ab2 : di %5.3f _b[trap_post]
local t_Ab2 : di %4.2f _b[trap_post]/_se[trap_post]
local p_Ab2 = 2*ttail(e(df_r), abs(_b[trap_post]/_se[trap_post]))
local s_Ab2 = cond(`p_Ab2'<0.01,"\sym{***}",cond(`p_Ab2'<0.05,"\sym{**}",cond(`p_Ab2'<0.10,"\sym{*}","")))
local n_A2 : di %9.0fc e(N)
reghdfe a4 dose_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Ac2 : di %5.3f _b[dose_post]
local t_Ac2 : di %4.2f _b[dose_post]/_se[dose_post]
local p_Ac2 = 2*ttail(e(df_r), abs(_b[dose_post]/_se[dose_post]))
local s_Ac2 = cond(`p_Ac2'<0.01,"\sym{***}",cond(`p_Ac2'<0.05,"\sym{**}",cond(`p_Ac2'<0.10,"\sym{*}","")))
local n_A2 : di %9.0fc e(N)
reghdfe a5 trap_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Ab3 : di %5.3f _b[trap_post]
local t_Ab3 : di %4.2f _b[trap_post]/_se[trap_post]
local p_Ab3 = 2*ttail(e(df_r), abs(_b[trap_post]/_se[trap_post]))
local s_Ab3 = cond(`p_Ab3'<0.01,"\sym{***}",cond(`p_Ab3'<0.05,"\sym{**}",cond(`p_Ab3'<0.10,"\sym{*}","")))
local n_A3 : di %9.0fc e(N)
reghdfe a5 dose_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Ac3 : di %5.3f _b[dose_post]
local t_Ac3 : di %4.2f _b[dose_post]/_se[dose_post]
local p_Ac3 = 2*ttail(e(df_r), abs(_b[dose_post]/_se[dose_post]))
local s_Ac3 = cond(`p_Ac3'<0.01,"\sym{***}",cond(`p_Ac3'<0.05,"\sym{**}",cond(`p_Ac3'<0.10,"\sym{*}","")))
local n_A3 : di %9.0fc e(N)
reghdfe a6 trap_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Ab4 : di %5.3f _b[trap_post]
local t_Ab4 : di %4.2f _b[trap_post]/_se[trap_post]
local p_Ab4 = 2*ttail(e(df_r), abs(_b[trap_post]/_se[trap_post]))
local s_Ab4 = cond(`p_Ab4'<0.01,"\sym{***}",cond(`p_Ab4'<0.05,"\sym{**}",cond(`p_Ab4'<0.10,"\sym{*}","")))
local n_A4 : di %9.0fc e(N)
reghdfe a6 dose_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Ac4 : di %5.3f _b[dose_post]
local t_Ac4 : di %4.2f _b[dose_post]/_se[dose_post]
local p_Ac4 = 2*ttail(e(df_r), abs(_b[dose_post]/_se[dose_post]))
local s_Ac4 = cond(`p_Ac4'<0.01,"\sym{***}",cond(`p_Ac4'<0.05,"\sym{**}",cond(`p_Ac4'<0.10,"\sym{*}","")))
local n_A4 : di %9.0fc e(N)

*==================== PANEL B: PSEUDO ADOPTION FOUR YEARS EARLY ====================
use "${data}/trap_alpha_pseudo.dta", clear
gen trap_post = treated*post
gen dose_post = dose*post
reghdfe a3 trap_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Bb1 : di %5.3f _b[trap_post]
local t_Bb1 : di %4.2f _b[trap_post]/_se[trap_post]
local p_Bb1 = 2*ttail(e(df_r), abs(_b[trap_post]/_se[trap_post]))
local s_Bb1 = cond(`p_Bb1'<0.01,"\sym{***}",cond(`p_Bb1'<0.05,"\sym{**}",cond(`p_Bb1'<0.10,"\sym{*}","")))
local n_B1 : di %9.0fc e(N)
reghdfe a3 dose_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Bc1 : di %5.3f _b[dose_post]
local t_Bc1 : di %4.2f _b[dose_post]/_se[dose_post]
local p_Bc1 = 2*ttail(e(df_r), abs(_b[dose_post]/_se[dose_post]))
local s_Bc1 = cond(`p_Bc1'<0.01,"\sym{***}",cond(`p_Bc1'<0.05,"\sym{**}",cond(`p_Bc1'<0.10,"\sym{*}","")))
local n_B1 : di %9.0fc e(N)
reghdfe a4 trap_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Bb2 : di %5.3f _b[trap_post]
local t_Bb2 : di %4.2f _b[trap_post]/_se[trap_post]
local p_Bb2 = 2*ttail(e(df_r), abs(_b[trap_post]/_se[trap_post]))
local s_Bb2 = cond(`p_Bb2'<0.01,"\sym{***}",cond(`p_Bb2'<0.05,"\sym{**}",cond(`p_Bb2'<0.10,"\sym{*}","")))
local n_B2 : di %9.0fc e(N)
reghdfe a4 dose_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Bc2 : di %5.3f _b[dose_post]
local t_Bc2 : di %4.2f _b[dose_post]/_se[dose_post]
local p_Bc2 = 2*ttail(e(df_r), abs(_b[dose_post]/_se[dose_post]))
local s_Bc2 = cond(`p_Bc2'<0.01,"\sym{***}",cond(`p_Bc2'<0.05,"\sym{**}",cond(`p_Bc2'<0.10,"\sym{*}","")))
local n_B2 : di %9.0fc e(N)
reghdfe a5 trap_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Bb3 : di %5.3f _b[trap_post]
local t_Bb3 : di %4.2f _b[trap_post]/_se[trap_post]
local p_Bb3 = 2*ttail(e(df_r), abs(_b[trap_post]/_se[trap_post]))
local s_Bb3 = cond(`p_Bb3'<0.01,"\sym{***}",cond(`p_Bb3'<0.05,"\sym{**}",cond(`p_Bb3'<0.10,"\sym{*}","")))
local n_B3 : di %9.0fc e(N)
reghdfe a5 dose_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Bc3 : di %5.3f _b[dose_post]
local t_Bc3 : di %4.2f _b[dose_post]/_se[dose_post]
local p_Bc3 = 2*ttail(e(df_r), abs(_b[dose_post]/_se[dose_post]))
local s_Bc3 = cond(`p_Bc3'<0.01,"\sym{***}",cond(`p_Bc3'<0.05,"\sym{**}",cond(`p_Bc3'<0.10,"\sym{*}","")))
local n_B3 : di %9.0fc e(N)
reghdfe a6 trap_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Bb4 : di %5.3f _b[trap_post]
local t_Bb4 : di %4.2f _b[trap_post]/_se[trap_post]
local p_Bb4 = 2*ttail(e(df_r), abs(_b[trap_post]/_se[trap_post]))
local s_Bb4 = cond(`p_Bb4'<0.01,"\sym{***}",cond(`p_Bb4'<0.05,"\sym{**}",cond(`p_Bb4'<0.10,"\sym{*}","")))
local n_B4 : di %9.0fc e(N)
reghdfe a6 dose_post, absorb(permno#_cohort post#_cohort $absX) cluster(st)
local b_Bc4 : di %5.3f _b[dose_post]
local t_Bc4 : di %4.2f _b[dose_post]/_se[dose_post]
local p_Bc4 = 2*ttail(e(df_r), abs(_b[dose_post]/_se[dose_post]))
local s_Bc4 = cond(`p_Bc4'<0.01,"\sym{***}",cond(`p_Bc4'<0.05,"\sym{**}",cond(`p_Bc4'<0.10,"\sym{*}","")))
local n_B4 : di %9.0fc e(N)

*==================== OUTPUT ====================
file open fh using "${tables}/Table_15_trap_alpha_did.tex", write replace
file write fh "\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" _n
file write fh "\caption{TRAP laws and abnormal returns}" _n
file write fh "\label{tab:trapalpha}" _n
file write fh "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" _n
file write fh "\begin{threeparttable}" _n
file write fh "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" _n
file write fh "\hline\hline" _n
file write fh "&FF3&FF3 + Momentum&FF5&FF5 + Momentum\\" _n
file write fh "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" _n
file write fh "&(1)&(2)&(3)&(4)\\" _n
file write fh "\hline" _n
file write fh "\multicolumn{5}{l}{\textit{Panel A: Adoption}}\\" _n
file write fh "TRAP $\times$ Post, bin.&`b_Ab1'`s_Ab1'&`b_Ab2'`s_Ab2'&`b_Ab3'`s_Ab3'&`b_Ab4'`s_Ab4'\\" _n
file write fh "&(`t_Ab1')&(`t_Ab2')&(`t_Ab3')&(`t_Ab4')\\" _n
file write fh "TRAP $\times$ Post, cont.&`b_Ac1'`s_Ac1'&`b_Ac2'`s_Ac2'&`b_Ac3'`s_Ac3'&`b_Ac4'`s_Ac4'\\" _n
file write fh "&(`t_Ac1')&(`t_Ac2')&(`t_Ac3')&(`t_Ac4')\\" _n
file write fh "N&`n_A1'&`n_A2'&`n_A3'&`n_A4'\\" _n
file write fh "\addlinespace" _n
file write fh "\multicolumn{5}{l}{\textit{Panel B: Pseudo adoption}}\\" _n
file write fh "TRAP $\times$ Post, bin.&`b_Bb1'`s_Bb1'&`b_Bb2'`s_Bb2'&`b_Bb3'`s_Bb3'&`b_Bb4'`s_Bb4'\\" _n
file write fh "&(`t_Bb1')&(`t_Bb2')&(`t_Bb3')&(`t_Bb4')\\" _n
file write fh "TRAP $\times$ Post, cont.&`b_Bc1'`s_Bc1'&`b_Bc2'`s_Bc2'&`b_Bc3'`s_Bc3'&`b_Bc4'`s_Bc4'\\" _n
file write fh "&(`t_Bc1')&(`t_Bc2')&(`t_Bc3')&(`t_Bc4')\\" _n
file write fh "N&`n_B1'&`n_B2'&`n_B3'&`n_B4'\\" _n
file write fh "\addlinespace" _n
file write fh "Firm and state controls&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$\\" _n
file write fh "Firm \$\times\$ Cohort FE&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$\\" _n
file write fh "Post \$\times\$ Cohort FE&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$&\$\checkmark\$\\" _n
file write fh "\hline\hline" _n
file write fh "\end{tabular}" _n
file write fh "\begin{tablenotes}[flushleft]" _n
file write fh "\footnotesize" _n
file write fh "\item[] \emph{Notes:} This table reports stacked difference-in-differences estimates" _n
file write fh "of the effect of TRAP laws on abnormal returns. The dependent variable is the firm's" _n
file write fh "monthly alpha, in percent, estimated separately over the five years before adoption," _n
file write fh "\$[g-5, g-1]\$, and the five years after, \$[g, g+4]\$, with the factors in the column" _n
file write fh "heading \citep{fama1993, carhart1997, fama2015}. Each row reports a separate regression." _n
file write fh "The binary (bin.) and continuous (cont.) treatments are defined as in Table~\ref{tab:trapmain}. In" _n
file write fh "Panel B the event is moved four years earlier, and alpha is estimated over \$[g-9, g-5]\$" _n
file write fh "and \$[g-4, g-1]\$. Firm and state controls are measured in the year before adoption and interacted with" _n
file write fh "\textit{Post}. \textit{T}-statistics, reported in parentheses, are based on standard" _n
file write fh "errors clustered by state. Significance levels: \sym{*} \(p<0.10\), \sym{**}" _n
file write fh "\(p<0.05\), \sym{***} \(p<0.01\)." _n
file write fh "\end{tablenotes}" _n
file write fh "\end{threeparttable}" _n
file close fh
