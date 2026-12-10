*******************************************************************************
* t14_trap_calendar.do -- TABLE 15 (Section 5.3), calendar-time portfolios.
* Produces:  Table_14_trap_calendar.tex
* Question:  do the shares of firms with inventors in TRAP states underperform after
*            the law, and did they before it?
* Design:    each month, long the treated firm-cohorts in their window and short the
*            matched control firm-cohorts in theirs (Table 4 sample); after = event years
*            [g, g+4], before = [g-5, g-1]. Alpha = intercept of the long-short return on
*            the five Fama-French factors (FF5) or FF5 + momentum, Newey-West, 3 lags.
*            Columns: EW before, EW after, VW before, VW after. Rows: FF3, FF3 + momentum, FF5, FF5 + momentum.
*            Each series uses all its own months. 16 regressions.
* Input:     ${data}/trap_calendar_series.dta (build_python/build_calendar_time.py)
* Was:       scratch rerun_8nov/crsp_universe_9nov/calendar_common.py (9 Nov 2026).
* Manos 2026-11-09: FF5 and FF5 + momentum, EW and VW, the same 192 months.
* Manos 2026-11-14: Section 5.3 = this table, then the alpha DiD.
* Manos 2026-11-17: After - Before column dropped (the two portfolios hold different cohorts
*            in a month); before first, then after; FF3 and FF3 + momentum added; each
*            series on all its own months. Old version: t9/t15_old_3col.do.
* Manos 2026-11-21: four columns (EW before/after | VW before/after), rows FF3 ... FF5 + Momentum as Table 15;
*            old two-panel file in backup/.
* Manos 2026-11-20: three-factor models use the FF3 file's SMB (was the FF5 SMB); FF5 models use the FF5 file's HML.
* Manos 2026-11-23: Months row and the space above it deleted; the number of months is in the note.
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

use "${data}/trap_calendar_series.dta", clear
sort ym
* each series on its own months; the months are not consecutive, Newey-West runs across the gaps

*---- ls_ew_before
preserve
keep if !missing(ls_ew_before)
gen m = _n
tsset m
local n_eb = _N
newey ls_ew_before mktrf smb3 hml, lag(3) force
local b_eb3 : di %5.3f _b[_cons]
local t_eb3 : di %4.2f _b[_cons]/_se[_cons]
local p_eb3 = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_eb3 = cond(`p_eb3'<0.01,"\sym{***}",cond(`p_eb3'<0.05,"\sym{**}",cond(`p_eb3'<0.10,"\sym{*}","")))
newey ls_ew_before mktrf smb3 hml umd, lag(3) force
local b_eb3m : di %5.3f _b[_cons]
local t_eb3m : di %4.2f _b[_cons]/_se[_cons]
local p_eb3m = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_eb3m = cond(`p_eb3m'<0.01,"\sym{***}",cond(`p_eb3m'<0.05,"\sym{**}",cond(`p_eb3m'<0.10,"\sym{*}","")))
newey ls_ew_before mktrf5 smb hml5 rmw cma, lag(3) force
local b_eb5 : di %5.3f _b[_cons]
local t_eb5 : di %4.2f _b[_cons]/_se[_cons]
local p_eb5 = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_eb5 = cond(`p_eb5'<0.01,"\sym{***}",cond(`p_eb5'<0.05,"\sym{**}",cond(`p_eb5'<0.10,"\sym{*}","")))
newey ls_ew_before mktrf5 smb hml5 rmw cma umd, lag(3) force
local b_eb5m : di %5.3f _b[_cons]
local t_eb5m : di %4.2f _b[_cons]/_se[_cons]
local p_eb5m = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_eb5m = cond(`p_eb5m'<0.01,"\sym{***}",cond(`p_eb5m'<0.05,"\sym{**}",cond(`p_eb5m'<0.10,"\sym{*}","")))
restore

*---- ls_ew_after
preserve
keep if !missing(ls_ew_after)
gen m = _n
tsset m
local n_ea = _N
newey ls_ew_after mktrf smb3 hml, lag(3) force
local b_ea3 : di %5.3f _b[_cons]
local t_ea3 : di %4.2f _b[_cons]/_se[_cons]
local p_ea3 = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_ea3 = cond(`p_ea3'<0.01,"\sym{***}",cond(`p_ea3'<0.05,"\sym{**}",cond(`p_ea3'<0.10,"\sym{*}","")))
newey ls_ew_after mktrf smb3 hml umd, lag(3) force
local b_ea3m : di %5.3f _b[_cons]
local t_ea3m : di %4.2f _b[_cons]/_se[_cons]
local p_ea3m = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_ea3m = cond(`p_ea3m'<0.01,"\sym{***}",cond(`p_ea3m'<0.05,"\sym{**}",cond(`p_ea3m'<0.10,"\sym{*}","")))
newey ls_ew_after mktrf5 smb hml5 rmw cma, lag(3) force
local b_ea5 : di %5.3f _b[_cons]
local t_ea5 : di %4.2f _b[_cons]/_se[_cons]
local p_ea5 = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_ea5 = cond(`p_ea5'<0.01,"\sym{***}",cond(`p_ea5'<0.05,"\sym{**}",cond(`p_ea5'<0.10,"\sym{*}","")))
newey ls_ew_after mktrf5 smb hml5 rmw cma umd, lag(3) force
local b_ea5m : di %5.3f _b[_cons]
local t_ea5m : di %4.2f _b[_cons]/_se[_cons]
local p_ea5m = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_ea5m = cond(`p_ea5m'<0.01,"\sym{***}",cond(`p_ea5m'<0.05,"\sym{**}",cond(`p_ea5m'<0.10,"\sym{*}","")))
restore

*---- ls_vw_before
preserve
keep if !missing(ls_vw_before)
gen m = _n
tsset m
local n_vb = _N
newey ls_vw_before mktrf smb3 hml, lag(3) force
local b_vb3 : di %5.3f _b[_cons]
local t_vb3 : di %4.2f _b[_cons]/_se[_cons]
local p_vb3 = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_vb3 = cond(`p_vb3'<0.01,"\sym{***}",cond(`p_vb3'<0.05,"\sym{**}",cond(`p_vb3'<0.10,"\sym{*}","")))
newey ls_vw_before mktrf smb3 hml umd, lag(3) force
local b_vb3m : di %5.3f _b[_cons]
local t_vb3m : di %4.2f _b[_cons]/_se[_cons]
local p_vb3m = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_vb3m = cond(`p_vb3m'<0.01,"\sym{***}",cond(`p_vb3m'<0.05,"\sym{**}",cond(`p_vb3m'<0.10,"\sym{*}","")))
newey ls_vw_before mktrf5 smb hml5 rmw cma, lag(3) force
local b_vb5 : di %5.3f _b[_cons]
local t_vb5 : di %4.2f _b[_cons]/_se[_cons]
local p_vb5 = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_vb5 = cond(`p_vb5'<0.01,"\sym{***}",cond(`p_vb5'<0.05,"\sym{**}",cond(`p_vb5'<0.10,"\sym{*}","")))
newey ls_vw_before mktrf5 smb hml5 rmw cma umd, lag(3) force
local b_vb5m : di %5.3f _b[_cons]
local t_vb5m : di %4.2f _b[_cons]/_se[_cons]
local p_vb5m = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_vb5m = cond(`p_vb5m'<0.01,"\sym{***}",cond(`p_vb5m'<0.05,"\sym{**}",cond(`p_vb5m'<0.10,"\sym{*}","")))
restore

*---- ls_vw_after
preserve
keep if !missing(ls_vw_after)
gen m = _n
tsset m
local n_va = _N
newey ls_vw_after mktrf smb3 hml, lag(3) force
local b_va3 : di %5.3f _b[_cons]
local t_va3 : di %4.2f _b[_cons]/_se[_cons]
local p_va3 = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_va3 = cond(`p_va3'<0.01,"\sym{***}",cond(`p_va3'<0.05,"\sym{**}",cond(`p_va3'<0.10,"\sym{*}","")))
newey ls_vw_after mktrf smb3 hml umd, lag(3) force
local b_va3m : di %5.3f _b[_cons]
local t_va3m : di %4.2f _b[_cons]/_se[_cons]
local p_va3m = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_va3m = cond(`p_va3m'<0.01,"\sym{***}",cond(`p_va3m'<0.05,"\sym{**}",cond(`p_va3m'<0.10,"\sym{*}","")))
newey ls_vw_after mktrf5 smb hml5 rmw cma, lag(3) force
local b_va5 : di %5.3f _b[_cons]
local t_va5 : di %4.2f _b[_cons]/_se[_cons]
local p_va5 = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_va5 = cond(`p_va5'<0.01,"\sym{***}",cond(`p_va5'<0.05,"\sym{**}",cond(`p_va5'<0.10,"\sym{*}","")))
newey ls_vw_after mktrf5 smb hml5 rmw cma umd, lag(3) force
local b_va5m : di %5.3f _b[_cons]
local t_va5m : di %4.2f _b[_cons]/_se[_cons]
local p_va5m = 2*ttail(e(df_r), abs(_b[_cons]/_se[_cons]))
local s_va5m = cond(`p_va5m'<0.01,"\sym{***}",cond(`p_va5m'<0.05,"\sym{**}",cond(`p_va5m'<0.10,"\sym{*}","")))
restore

*==================== OUTPUT ====================
file open fh using "${tables}/Table_14_trap_calendar.tex", write replace
file write fh "\def\sym#1{\ifmmode^{#1}\else\(^{#1}\)\fi}" _n
file write fh "\caption{TRAP laws and stock returns: calendar-time portfolios}" _n
file write fh "\label{tab:trapcalendar}" _n
file write fh "\def\cwA{4.6cm}\def\cwB{2.15cm}% column widths: label column, other columns" _n
file write fh "\begin{threeparttable}" _n
file write fh "\begin{tabular}{p{\cwA}*{4}{C{\cwB}}}" _n
file write fh "\hline\hline" _n
file write fh "&\multicolumn{2}{c}{Equal-weighted}&\multicolumn{2}{c}{Value-weighted}\\" _n
file write fh "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" _n
file write fh "&Before adoption&After adoption&Before adoption&After adoption\\" _n
file write fh "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}" _n
file write fh "&(1)&(2)&(3)&(4)\\" _n
file write fh "\hline" _n
file write fh "FF3&`b_eb3'`s_eb3'&`b_ea3'`s_ea3'&`b_vb3'`s_vb3'&`b_va3'`s_va3'\\" _n
file write fh "&(`t_eb3')&(`t_ea3')&(`t_vb3')&(`t_va3')\\" _n
file write fh "FF3 + Momentum&`b_eb3m'`s_eb3m'&`b_ea3m'`s_ea3m'&`b_vb3m'`s_vb3m'&`b_va3m'`s_va3m'\\" _n
file write fh "&(`t_eb3m')&(`t_ea3m')&(`t_vb3m')&(`t_va3m')\\" _n
file write fh "FF5&`b_eb5'`s_eb5'&`b_ea5'`s_ea5'&`b_vb5'`s_vb5'&`b_va5'`s_va5'\\" _n
file write fh "&(`t_eb5')&(`t_ea5')&(`t_vb5')&(`t_va5')\\" _n
file write fh "FF5 + Momentum&`b_eb5m'`s_eb5m'&`b_ea5m'`s_ea5m'&`b_vb5m'`s_vb5m'&`b_va5m'`s_va5m'\\" _n
file write fh "&(`t_eb5m')&(`t_ea5m')&(`t_vb5m')&(`t_va5m')\\" _n
* the four series use the same months; the number goes in the note (Manos 23 Nov)
assert "`n_eb'" == "`n_ea'" & "`n_eb'" == "`n_vb'" & "`n_eb'" == "`n_va'"
file write fh "\hline\hline" _n
file write fh "\end{tabular}" _n
file write fh "\begin{tablenotes}[flushleft]" _n
file write fh "\footnotesize" _n
file write fh "\item[] \emph{Notes:} This table reports the monthly alpha, in percent, of a portfolio" _n
file write fh "that each month buys the treated firms and sells the control firms of Table~\ref{tab:trapmain}." _n
file write fh "\textit{Before adoption} holds each firm from \$g-5\$ to \$g-1\$ and \textit{After adoption} from \$g\$ to \$g+4\$," _n
file write fh "where \$g\$ is the adoption year. Alpha is the intercept of a regression of the portfolio return on the" _n
file write fh "three factors of \citet{fama1993} (FF3) or the five factors of \citet{fama2015} (FF5), with and without" _n
file write fh "momentum \citep{carhart1997}. Columns (1) and (2) weight firms equally and columns (3) and (4) by market" _n
file write fh "capitalization. Each portfolio uses the `n_eb' months in which it holds treated and control firms." _n
file write fh "\textit{T}-statistics, reported in parentheses, are based on \citet{newey1987} standard errors with three" _n
file write fh "lags. Significance levels: \sym{*} \(p<0.10\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." _n
file write fh "\end{tablenotes}" _n
file write fh "\end{threeparttable}" _n
file close fh
