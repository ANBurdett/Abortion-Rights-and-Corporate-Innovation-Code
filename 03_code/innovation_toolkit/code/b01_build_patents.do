*******************************************************************************
* File:      01_build_patents.do
* Purpose:   Build the firm-year patent panel from raw KPSS (2024 vintage).
*            *** Uses FILING year, not grant/issue year. ***
* Inputs:    ${raw}/Patent_data/KPSS_data_2024.dta   (patent-level, permno)
* Outputs:   ${data}/patents_firmyear.dta            (permno-year)
* Run order: after 00_globals.do
* Author:    Manos
*
* WHY FILING YEAR:
*   The old patent_measures.do used  gen year = floor(issue_date/10000).
*   issue_date is the GRANT date, which lags filing by 2-4 years. That backloads
*   patents into recent years (grants of old filings) and truncates the most
*   recent filing cohorts, creating look-ahead bias in every patent outcome.
*   KPSS_data_2024.dta already carries filing_date, so we key on it directly.
*   (Verified: old all_data.patents correlates 1.00 with issue-year counts,
*    0.92 with filing-year counts — i.e. the old panel WAS grant-year.)
*******************************************************************************

version 17
clear all
set more off
* Source globals so this file RUNS STANDALONE, not only via 99_run_build.do.
* Without it ${raw}/${data} are empty and Stata reports a confusing
* "file /Patent_data/... not found" with the global silently stripped out.
do "/Users/epyrgiotakis/Desktop/Additional_papers/Paper_with_Alejandro/00_final_new_version/02_code/00_globals.do"
* cap log close
* log using "${logs}/01_build_patents.log", replace text

*------------------------------------------------------------------------------
* 1. Load raw patent-level KPSS data
*------------------------------------------------------------------------------
use patent_num permno issue_date filing_date cites xi_real xi_nominal ///
    using "${raw}/Patent_data/KPSS_data_2024.dta", clear

* Keep patents with a valid firm link and a valid filing date
drop if missing(permno)
drop if missing(filing_date)          // 2 obs in the 2024 vintage

*------------------------------------------------------------------------------
* 2. Filing year (8-digit YYYYMMDD -> YYYY)
*------------------------------------------------------------------------------
gen year = floor(filing_date/10000)
label variable year "Patent filing year"

*------------------------------------------------------------------------------
* 3. Collapse to firm-year
*     patents  = count of patents filed by the firm that year
*     citation = total forward citations of those patents
*     xi_real  = total real market value of innovation (Kogan et al. 2017)
*------------------------------------------------------------------------------
collapse (count) patents = patent_num ///
         (sum)   citation = cites ///
         (sum)   total_xi_real = xi_real, ///
         by(permno year)

label variable patents       "Patents (filing year)"
label variable citation      "Forward citations"
label variable total_xi_real "KPSS patent value (real)"

*------------------------------------------------------------------------------
* 4. Save firm-year patent panel
*------------------------------------------------------------------------------
compress
sort permno year
save "${data}/patents_firmyear.dta", replace

* log close
