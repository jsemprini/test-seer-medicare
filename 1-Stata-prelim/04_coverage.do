version 17
tempfile years
local started=0
forvalues y=2015/2020 {
    local base=cond("$MBSF"=="AB",90,178)
    local spec ""
    local plans ""
    forvalues j=1/12 {
        local a=`base'+`j'
        local b=`a'+12
        local spec "`spec' str ab`j' `a'"
        local plans "`plans' str h`j' `b'"
    }
    infix str id 1-15 int refyr 16-19 `spec' `plans' using "$RAW/mbsf_`y'.txt", clear
    assert refyr==`y'
    merge m:1 id using "$OUT/courses.dta", keep(match) keepusing(dx rt_start rt_end) nogen
    if _N==0 {
        continue
    }
    isid id refyr
    reshape long ab h, i(id) j(monthnum)
    gen m=ym(refyr,monthnum)
    keep if inrange(m,min(dx,mofd(rt_start-30)),mofd(rt_end))
    gen byte both=inlist(ab,"3","C")
    gen byte ffs=inlist(h,"0","4")
    gen byte ma=inlist(h,"1","2","A","B","C")
    gen byte atstart=ma if m==mofd(rt_start) & (ffs | ma)
    keep id m both ffs ma atstart
    if `started' {
        append using `years'
    }
    local started=1
    save `years', replace
}
isid id m
collapse (sum) covered=both ffsmonths=ffs mamonths=ma (max) atstart, by(id)
merge 1:1 id using "$OUT/courses.dta", assert(match using) nogen
gen needed=mofd(rt_end)-min(dx,mofd(rt_start-30))+1
gen byte continuous=covered==needed
gen byte known=continuous & ffsmonths+mamonths==needed
gen byte payer=cond(ffsmonths==needed,0,cond(mamonths==needed,1,2)) if known
label define pay 0 "FFS" 1 "MA" 2 "Mixed"
label values payer pay
gen byte complete_window=rt_start-30>=td(01jan2015)
gen byte eligible=known & complete_window
gen byte rt_match=cond(atstart==1,ma_rt,ffs_rt) if known
gen byte drug_match=cond(atstart==1,ma_drug,ffs_drug) if known
gen byte rt_found=1
preserve
collapse (sum) rt_found delivery_seen sustained continuous known eligible, by(year)
merge 1:1 year using "$OUT/flow.dta", assert(match using) nogen
foreach v in rt_found delivery_seen sustained continuous known eligible {
    replace `v'=0 if missing(`v')
}
sort year
export delimited using "$OUT/table1_flow.csv", replace
restore
keep if eligible
isid id
assert !missing(atstart)
save "$OUT/cohort.dta", replace
