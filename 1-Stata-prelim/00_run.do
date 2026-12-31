version 17
* Run from this directory. Use a fresh Stata session and secure storage.
args raw out layout
if "`raw'"=="" | "`out'"=="" | !inlist("`layout'","AB","ABCD") {
    di as error "Supply raw directory, separate secure output directory and AB or ABCD"
    exit 198
}
clear all
if "`raw'"=="`out'" exit 198
set more off
set varabbrev off
global RAW "`raw'"
global OUT "`out'"
global MBSF "`layout'"
capture mkdir "$OUT"
log using "$OUT/pilot.log", text replace name(hnc)
program define checkwidth
    args path width
    tempname fh
    file open `fh' using "`path'", read text
    file read `fh' record
    if strlen(`"`macval(record)'"') != `width' {
        di as error "Unexpected first record length in `path'. Expected `width' bytes."
        exit 459
    }
    file close `fh'
end
capture noisily {
    checkwidth "$RAW/seer.txt" 829
    local mw=cond("$MBSF"=="AB",114,526)
    forvalues y=2015/2020 {
        checkwidth "$RAW/mbsf_`y'.txt" `mw'
        checkwidth "$RAW/carrier_`y'.txt" 557
        checkwidth "$RAW/outpatient_`y'.txt" 439
        checkwidth "$RAW/ma_carrier_`y'.txt" 165
        checkwidth "$RAW/ma_outpatient_`y'.txt" 156
    }
    do 01_registry.do
    do 02_services.do
    do 03_course.do
    do 04_coverage.do
    do 05_tables.do
}
local status=_rc
log close hnc
exit `status'
