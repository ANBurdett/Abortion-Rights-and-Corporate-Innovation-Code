*******************************************************************************
* tA2_trap_coding.do -- TABLE A2, treated states: comparison of sources.
* Produces:  Table_A2_trap_coding.tex
* Question:  how does our year of the first TRAP law compare with the three papers
*            that code TRAP laws by state?
* Design:    one row per treated state (Table 1 order). Years as recorded in
*              AH  Austin and Harper (2019), Table 2, enforced year
*              JPT Jones and Pineda-Torres (2024), Tables 1-2 and Appendix A
*              YD  Yalcinkaya and Ding (2026), Figure 1, enactment year
*            "--" = not coded as treated in that source. Source = where our year comes from.
* Manos 2026-11-20: Difference column replaced by Source (AH, or JPT for AZ and NE).
* Input:     none (the years are typed from the three papers)
* Was:       03_code/archive/nov2026_scratch/coding_8nov/build_identification_pdf.py, Table 2 (8 Nov 2026).
* Manos 2026-11-11: appendix table comparing the three codings.
* Manos 2026-11-20: Table B1.
* Manos 2026-11-26: all 51 states in panels: A treated (16), B always-treated (8), C in-between (7);
*            the 20 never-treated listed in the note. YD years for B and C read from YD Figure 1.
*            AH for AL AR KS OK = laws enacted but blocked, never enforced (AH enforced year = --).
* Manos 2026-11-26: Panel B note explains later YD/JPT years (Casey).
* Manos 2026-11-26: Panel C = 'Ambiguous states'; note names the never-treated states.
* Manos 2026-11-21 (code synced 23 Nov): header layout as in the paper (rule under the column titles; plain panel titles / 'Our coding').
* Manos 2026-11-30: JPT column = earliest JPT law of any type (Tables 1-2, IZA DP 14837), Pre-1990 if before 1990 (final audit).
*******************************************************************************
version 17
clear all
set more off
do "00_globals.do"

clear
input str16 name str8 ours str8 ah str12 jpt str6 yd str4 src byte panel
"South Carolina" "1996" "1996" "Pre-1990" "1996" "AH" 1
"Kentucky" "1998" "1998" "1998" "1998" "AH" 1
"Utah" "1998" "1998" "Pre-1990" "2011" "AH" 1
"Michigan" "1999" "1999" "2000" "2000" "AH" 1
"Ohio" "1999" "1999" "2006" "--" "AH" 1
"Arizona" "2000" "--" "2000" "2012" "JPT" 1
"Nebraska" "2001" "--" "2001" "2000" "JPT" 1
"Texas" "2004" "2004" "1998" "2003" "AH" 1
"Mississippi" "2005" "2005" "1991" "2005" "AH" 1
"Maryland" "2012" "2012" "2012" "--" "AH" 1
"Pennsylvania" "2012" "2012" "Pre-1990" "2012" "AH" 1
"Tennessee" "2012" "2012" "2012" "2012" "AH" 1
"Virginia" "2012" "2012" "2012" "2012" "AH" 1
"Louisiana" "2014" "2014" "2014" "2014" "AH" 1
"North Dakota" "2014" "2014" "2011" "2013" "AH" 1
"Florida" "2016" "2016" "2006" "2006" "AH" 1
"Alaska" "Pre-1990" "Pre-1990" "Pre-1990" "--" "AH" 2
"Connecticut" "Pre-1990" "--" "Pre-1990" "--" "JPT" 2
"Georgia" "Pre-1990" "Pre-1990" "2013" "--" "AH" 2
"Illinois" "Pre-1990" "Pre-1990" "2016" "--" "AH" 2
"Indiana" "Pre-1990" "Pre-1990" "1993" "2006" "AH" 2
"Missouri" "Pre-1990" "Pre-1990" "Pre-1990" "2005" "AH" 2
"Rhode Island" "Pre-1990" "Pre-1990" "2002" "2002" "AH" 2
"Wisconsin" "Pre-1990" "Pre-1990" "Pre-1990" "1999" "AH" 2
"Alabama" "--" "--" "1997" "2013" "AH" 3
"Arkansas" "--" "--" "1999" "2012" "AH" 3
"Idaho" "--" "--" "Pre-1990" "--" "AH" 3
"Kansas" "--" "--" "2011" "2011" "AH" 3
"North Carolina" "--" "--" "Pre-1990" "2013" "AH" 3
"Oklahoma" "--" "--" "1998" "1998" "AH" 3
"South Dakota" "--" "--" "2006" "2006" "AH" 3
end

tempname f
file open `f' using "${tables}/Table_A2_trap_coding.tex", write replace
file write `f' "\caption{TRAP states: comparison of sources}" _n "\label{tab:trapcoding}" _n
file write `f' "\def\cwA{3.2cm}\def\cwB{1.8cm}\def\cwC{2.2cm}% column widths" _n
file write `f' "\begin{threeparttable}" _n "\begin{tabular}{p{\cwA}C{\cwB}C{\cwC}C{\cwB}C{\cwC}C{\cwB}}" _n "\hline\hline" _n
file write `f' "&Our coding&Source&AH&JPT&YD\\" _n
file write `f' "\cmidrule(lr){2-2}\cmidrule(lr){3-3}\cmidrule(lr){4-4}\cmidrule(lr){5-5}\cmidrule(lr){6-6}" _n
forvalues i = 1/`=_N' {
   if `i' == 1 file write `f' "\multicolumn{6}{@{}l}{\textit{Panel A: Treated states}}\\" _n
   if `i' > 1 & panel[`i'] != panel[`i'-1] & panel[`i'] == 2 file write `f' "\addlinespace" _n "\multicolumn{6}{@{}l}{\textit{Panel B: Always-treated states}}\\" _n
   if `i' > 1 & panel[`i'] != panel[`i'-1] & panel[`i'] == 3 file write `f' "\addlinespace" _n "\multicolumn{6}{@{}l}{\textit{Panel C: Ambiguous states}}\\" _n
   file write `f' (name[`i']) "&" (ours[`i']) "&" (src[`i']) "&" (ah[`i']) "&" (jpt[`i']) "&" (yd[`i']) "\\" _n
}
file write `f' "\hline\hline" _n "\end{tabular}" _n "\begin{tablenotes}[flushleft]" _n "\footnotesize" _n
file write `f' "\item[] \emph{Notes:} This table compares the year of the first TRAP law in each state" _n
file write `f' "with the coding of \citet{austin2019} (AH, year of enforcement), \citet{jones2024} (JPT, earliest law of any type) and" _n
file write `f' "\citet{yalcinkaya2026} (YD, year of enactment). A dash indicates that the source does not code" _n
file write `f' "the state as treated. Our year follows AH, except for Arizona and Nebraska, which AH do not code, where it" _n
file write `f' "follows JPT. The sources differ mainly in the date they record (enforcement, effective date or enactment)" _n
file write `f' "and in whether laws that apply only to later-term abortions count. Every treated state is coded as treated" _n
file write `f' "in at least two of the three sources. Panel B lists the states with a TRAP law in place before 1990. For these" _n
file write `f' "states, YD record a later year or none because they code only laws enacted after the 1992 \textit{Casey} decision, and JPT" _n
file write `f' "record a later year for Georgia, Illinois, Indiana and Rhode Island. We follow AH, and JPT for Connecticut, who record a TRAP law" _n
file write `f' "in each of these states before 1990. Panel C lists the ambiguous states, which have a TRAP law in JPT that we do not classify as treated. AH record laws in" _n
file write `f' "Alabama, Arkansas, Kansas and Oklahoma that were blocked and never enforced. Firms exposed to the states in" _n
file write `f' "Panels B and C are not used as controls. The remaining 19 states and the District of Columbia (California," _n
file write `f' "Colorado, Delaware, Hawaii, Iowa, Maine, Massachusetts, Minnesota, Montana, Nevada, New Hampshire, New Jersey," _n
file write `f' "New Mexico, New York, Oregon, Vermont, Washington, West Virginia and Wyoming) have no TRAP law in any of" _n
file write `f' "the three sources (never-treated states)." _n
file write `f' "\end{tablenotes}" _n "\end{threeparttable}" _n
file close `f'
