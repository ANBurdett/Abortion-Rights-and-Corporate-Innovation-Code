version 17
* Paths for every do-file. Data in 02_data, code in 03_code (reorganised 29 Oct 2026).
global root    "/Users/epyrgiotakis/Library/CloudStorage/Box-Box/myBox/Abortion"
global raw     "${root}/02_data/01_raw"
global toolkit "${root}/02_data/02_innovation_toolkit/data"
global data    "${root}/02_data/03_processed"
global code    "${root}/03_code"
global build   "${code}/build"
global pycode  "${code}/build_python"
global esfig   "${code}/event_study_figures"
global output  "${root}/04_output"
global logs    "${output}/logs"
global tables  "${output}/tables"
global figures "${output}/figures"
cap mkdir "${logs}"
cap mkdir "${tables}"
cap mkdir "${figures}"
global newm    "${data}/interim"
global flows   "${data}"   // Bernstein flows and filing dates (23 Nov 2026)
global today : di %tdCYND daily("$S_DATE","DMY")


** Hello Manos from Kitty 
** Hellow Kitty from Manos
