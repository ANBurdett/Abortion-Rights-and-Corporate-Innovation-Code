* b00_crsp_cut.do -- CRSP monthly returns cut used by b04 (20 Nov 2026: build step from raw, was a hand copy in crsp_new/)
* Input:  ${raw}/04_firms/crsp_monthly/crsp_monthly_universe_1985_2025.dta
* Output: ${data}/interim/monthly_returns.dta
version 17
clear all
set more off
do "00_globals.do"
use PERMNO SecurityEndDt DelActionType YYYYMM MthCap MthPrevCap MthRet vwretd using "${raw}/04_firms/crsp_monthly/crsp_monthly_universe_1985_2025.dta", clear
order PERMNO SecurityEndDt DelActionType YYYYMM MthCap MthPrevCap MthRet vwretd
save "${data}/interim/monthly_returns.dta", replace
