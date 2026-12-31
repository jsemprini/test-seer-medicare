version 17
infix str id 1-15 str registry 16-17 byte age 28-29 str seq 34-35 ///
    byte dm 36-37 int year 38-41 str site 53-56 int hist 58-61 ///
    str behavior 62 str surg 201-202 str m7 336-338 str sg7 339-341 ///
    str rec7 342-344 str combined 382-386 str mc 397-401 ///
    str me 446-460 str eod 461-475 byte rucc 693-694 ///
    using "$RAW/seer.txt", clear
keep if inrange(year,2015,2019)
assert !missing(id)
gen dx=ym(year,dm) if inrange(dm,1,12)
format dx %tm
* Oropharynx includes base of tongue, lingual tonsil, soft palate and uvula.
gen byte subsite=1 if inlist(site,"C019","C024","C051","C052") | ///
    inlist(substr(site,1,3),"C09","C10")
replace subsite=2 if substr(site,1,3)=="C32"
replace subsite=3 if inlist(substr(site,1,3),"C12","C13")
gen byte hnc=subsite<. & behavior=="3" & inrange(hist,8050,8086)
gen byte first=hnc & inlist(seq,"00","01")
gen byte older=first & inrange(age,66,90) & dx<.
gen str15 stage=upper(strtrim(cond(year==2015,sg7,cond(year<=2017,combined,eod))))
gen str15 mets=upper(strtrim(cond(year==2015,m7,cond(year<=2017,mc,me))))
gen byte advanced=inlist(stage,"500","510","520","530","540","720","730") if year==2015
replace advanced=regexm(stage,"^(3|III)[ABC]?$|^(4|IV)[AB]$") if year>=2016
gen byte mzero=inlist(mets,"0","00","000","M0","CM0","PM0","C0","P0")
gen byte localadv=older & advanced & mzero
gen byte nonsurg=localadv & surg=="00"
preserve
keep if older
contract year registry stage mets rec7 surg advanced mzero, freq(n)
export delimited using "$OUT/stage_check.csv", replace
restore
preserve
gen long tumors=1
collapse (sum) tumors hnc first older localadv nonsurg, by(year)
save "$OUT/flow.dta", replace
restore
keep if nonsurg
isid id
gen byte rural=cond(inrange(rucc,1,3),0,cond(inrange(rucc,4,9),1,9))
gen byte age75=age>=75
save "$OUT/candidates.dta", replace
