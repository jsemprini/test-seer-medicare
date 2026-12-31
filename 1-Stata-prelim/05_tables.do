version 17
use "$OUT/cohort.dta", clear
gen byte all_patients=1
gen rt_year=year(rt_start)
gen byte strong=sustained & rt_match
local measures cis carbo cetux other no_named uncertain rt_only switched cis_to_carbo combo ///
    admin confirmed misc rt_match drug_match ma_drug ffs_drug delivery_seen sustained
foreach group in all_patients year rural age75 payer atstart period q strong {
    preserve
    if "`group'"=="q" {
        keep if inrange(rt_year,2015,2019)
    }
    if _N {
        gen byte unit=1
        collapse (sum) n=unit `measures', by(`group')
        foreach v of local measures {
            gen pct_`v'=100*`v'/n
        }
        sort `group'
        export delimited using "$OUT/use_`group'.csv", replace
    }
    restore
}
preserve
contract year regimen, freq(n)
bysort year: egen total=total(n)
gen percent=100*n/total
export delimited using "$OUT/regimen.csv", replace
restore
preserve
collapse (sum) n=all_patients cis carbo cetux rt_only named ma_drug ffs_drug ma_rt ffs_rt ///
    (mean) ip_medpar ip_ma_ip, by(rt_year payer)
export delimited using "$OUT/visibility.csv", replace
restore
keep if inrange(rt_year,2015,2019)
if _N==0 {
    di as error "No eligible 2015-2019 RT starts"
    exit 2000
}
collapse (sum) n=all_patients cis, by(q)
tempfile observed
save `observed'
clear
set obs 20
gen q=yq(2015,1)+_n-1
merge 1:1 q using `observed', assert(master match) nogen
format q %tq
gen pct=100*cis/n
local left=qofd(td(25jun2015))-.5+(td(25jun2015)-td(01apr2015))/91
local right=qofd(td(18dec2018))-.5+(td(19dec2018)-td(01oct2018))/92
twoway (function y=100, range(`left' `right') recast(area) base(0) color(gs14) lwidth(none)) ///
    (connected pct q, sort cmissing(n) mcolor(navy) lcolor(navy)), ///
    xlabel(220(4)236, format(%tq) labsize(small)) ylabel(0(20)100, angle(horizontal)) ///
    xtitle("Quarter of first radiation service") ytitle("Patients with J9060 (%)") ///
    legend(off) title("Cisplatin detected during the radiation window") ///
    note("Shading marks ASHP listing, 25 Jun 2015 to 18 Dec 2018. Internal use only.") ///
    graphregion(color(white))
graph export "$OUT/figure1.png", width(2400) replace
