version 17
use "$OUT/services.dta", clear
keep if inlist(substr(code,1,1),"7","G")
merge m:1 id using "$OUT/candidates.dta", keep(match) nogen
keep if day>=dofm(dx)
gen byte delivery=code!="77427"
collapse (max) delivery (firstnm) dx, by(id day)
by id (day), sort: gen rt_start=day[1]
keep if rt_start<dofm(dx+6)
by id (day), sort: gen episode=sum(_n>1 & day-day[_n-1]>14)
keep if episode==0 & day<=rt_start+90
gen byte one=1
collapse (min) rt_start (max) rt_end=day (sum) fractions_proxy=delivery rt_days=one, by(id)
gen byte delivery_seen=fractions_proxy>0
gen byte sustained=fractions_proxy>=20
format rt_start rt_end %td
tempfile courses
save `courses'
use "$OUT/services.dta", clear
merge m:1 id using `courses', keep(match) nogen
keep if inrange(day,rt_start-30,rt_end)
gen byte cis=code=="J9060"
gen byte carbo=code=="J9045"
gen byte cetux=code=="J9055"
gen byte other=inlist(code,"J9171","J9267","J9190")
gen byte misc=inlist(code,"J9999","J3490","J3590")
gen byte admin=substr(code,1,3)=="964"
gen byte named=cis | carbo | cetux | other
gen byte ma_drug=named & ma_line
gen byte ffs_drug=named & ffs_line
gen byte ma_rt=ma_line & inlist(substr(code,1,1),"7","G")
gen byte ffs_rt=ffs_line & inlist(substr(code,1,1),"7","G")
collapse (max) cis carbo cetux other misc admin named ma_drug ffs_drug ma_rt ffs_rt, by(id day)
gen byte confirmed=named & admin
* A switch signal requires distinct, unambiguous anchor days.
gen byte combo=cis+carbo+cetux>1
gen byte anchor=cis+2*carbo+3*cetux if cis+carbo+cetux==1
by id (day), sort: gen last=anchor
by id: replace last=last[_n-1] if missing(last) & _n>1
by id: gen byte switched=anchor<. & last[_n-1]<. & anchor!=last[_n-1]
by id: gen byte cis_to_carbo=anchor==2 & last[_n-1]==1
save "$OUT/days.dta", replace
collapse (max) cis carbo cetux other misc admin named ma_drug ffs_drug ma_rt ffs_rt ///
    confirmed combo switched cis_to_carbo, by(id)
merge 1:1 id using `courses', assert(match) nogen
gen byte no_named=!named
gen byte uncertain=no_named & (admin | misc)
gen byte rt_only=no_named & !uncertain
gen byte regimen=cond(cis,1,cond(carbo,2,cond(cetux,3,cond(other,4,cond(uncertain,5,6)))))
label define reg 1 "Cisplatin" 2 "Carboplatin" 3 "Cetuximab" 4 "Other named" 5 "Uncertain" 6 "Apparent RT only"
label values regimen reg
assert named+uncertain+rt_only==1
merge 1:1 id using "$OUT/candidates.dta", keep(match) nogen
gen q=qofd(rt_start)
format q %tq
gen byte listed=inrange(rt_start,td(25jun2015),td(18dec2018))
gen byte period=cond(listed,1,cond(year(rt_start)==2019,2,cond(rt_start<td(25jun2015),0,3)))
foreach f in medpar ma_ip {
    capture confirm file "$RAW/`f'_2015.txt"
    if !_rc {
        preserve
        joinby id using "$OUT/`f'.dta", unmatched(master)
        gen byte ip_`f'=admit<=rt_end & discharge>=rt_start-30 & discharge<.
        collapse (max) ip_`f', by(id)
        save `courses', replace
        restore
        merge 1:1 id using `courses', assert(match) nogen
    }
    else {
        gen byte ip_`f'=.
    }
}
save "$OUT/courses.dta", replace
