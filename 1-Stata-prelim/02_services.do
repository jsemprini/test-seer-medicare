version 17
* Annual files. Read only necessary columns and filter before merging.
tempfile pooled
local init=1
forvalues y=2015/2020 {
    foreach f in carrier outpatient ma_carrier ma_outpatient {
        local spec "str stamp 146-153 str code 162-166 str mods 167-176"
        if "`f'"=="outpatient" local spec "str stamp 58-65 str code 91-95 str mods 96-115"
        if "`f'"=="ma_carrier" local spec "str stamp 82-89 str code 98-102 str mods 103-110"
        if "`f'"=="ma_outpatient" local spec "str stamp 60-67 str code 84-88 str mods 89-96"
        infix str id 1-15 `spec' using "$RAW/`f'_`y'.txt", clear
        keep if inlist(code,"J9060","J9045","J9055","J9171","J9267","J9190") | ///
            inlist(code,"J9999","J3490","J3590","96409","96411","96413","96415","96416","96417") | ///
            inlist(code,"77427","77385","77386","77402","77407","77412") | ///
            regexm(code,"^G60(0[3-9]|1[0-5])$")
        drop if strpos(mods,"JW")
        gen day=daily(stamp,"YMD")
        count if missing(day)
        drop if missing(day)
        drop mods stamp
        gen byte ma_line=substr("`f'",1,3)=="ma_"
        gen byte office=strpos("`f'","carrier")>0
        merge m:1 id using "$OUT/candidates.dta", keepusing(dx) keep(match) nogen
        keep if inrange(day,dofm(dx)-30,dofm(dx+12)-1)
        drop dx
        if !`init' {
            append using `pooled'
        }
        local init=0
        save `pooled', replace
    }
}
format day %td
gen byte ffs_line=1-ma_line
gen byte facility=1-office
collapse (max) ma_line ffs_line office facility, by(id day code)
isid id day code
save "$OUT/services.dta", replace

* Optional inpatient sources. Require a complete series for each enabled source.
foreach f in medpar ma_ip {
    capture confirm file "$RAW/`f'_2015.txt"
    local active=(_rc==0)
    if `active' {
        forvalues y=2015/2020 {
            if "`f'"=="medpar" {
                infix str id 1-15 str kind 106 str a 149-156 str b 157-164 using "$RAW/`f'_`y'.txt", clear
                keep if inlist(kind,"S","L")
            }
            else {
                infix str id 1-15 str a 206-213 str b 222-229 using "$RAW/`f'_`y'.txt", clear
            }
            merge m:1 id using "$OUT/candidates.dta", keep(match) keepusing(dx) nogen
            gen admit=daily(a,"YMD")
            gen discharge=daily(b,"YMD")
            keep if admit<=discharge & discharge<.
            keep id admit discharge
            if `y'>2015 {
                append using `pooled'
            }
            save `pooled', replace
        }
        save "$OUT/`f'.dta", replace
    }
}
