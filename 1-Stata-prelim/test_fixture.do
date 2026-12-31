version 17
args raw out
do 00_run.do "`raw'" "`out'" AB
use "`out'/cohort.dta", clear
assert _N==5
isid id
assert inlist(id,"T1","T2","T3","T4","T5")
assert cis & carbo & cis_to_carbo & switched & ip_medpar if id=="T1"
assert payer==1 & age75 & cetux & ma_drug if id=="T2"
assert uncertain & !rt_only & !delivery_seen if id=="T3"
assert payer==2 & cis & rt_end==td(03jan2020) if id=="T4"
assert rt_only & !cis & rt_days==1 if id=="T5"
use "`out'/services.dta", clear
count if id=="T1" & code=="J9060"
assert r(N)==1
di as result "Synthetic pilot checks passed"
