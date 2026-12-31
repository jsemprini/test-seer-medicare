# Head and neck cancer pilot | SEER–Medicare

Estimate cohort size and document therapy signals around radiation for first primary invasive squamous cancers diagnosed in 2015–2019. The attached methods plan makes this a descriptive feasibility study. The pilot cannot identify which patients were clinically eligible for cisplatin, determine why a regimen changed, or estimate a causal shortage effect.

## Run on the approved system

Use a fresh Stata 17+ session with this directory as the working directory. The driver clears memory. Keep raw data, temporary files, logs and **all** results outside Git in approved storage. Set Stata's temporary directory before launch. Use a new output directory for each run. Results are unsuppressed and include individual records. Apply the governing disclosure rules, including complementary suppression, before releasing any table or figure.

    do 00_run.do "D:/secure/input" "D:/secure/run01" ABCD

Use AB as the final argument for the shorter MBSF layout. Supply uncompressed headerless fixed-width text with one record per line. Adapt filenames locally or stage aliases. YYYY means each calendar year 2015 through 2020, including 2020 follow-up. The first record width is checked for required files. Check that the **release** also matches the SAS layouts in [0-supplied](../0-supplied), particularly for files delivered before March 2025. Annual line files must fit in memory after column selection.

| Local name | Supplied layout and record | Bytes | Key columns (1-based inclusive) |
|---|---|---:|---|
| seer.txt | SEER.input.txt | 829 | See 01_registry.do and SEER-Medicare.Cancer.File.pdf |
| mbsf_YYYY.txt | MBSF.AB.txt or MBSF.ABCD.txt | 114 or 526 | Year 16–19, A/B 91–102 or 179–190, HMO 103–114 or 191–202 |
| carrier_YYYY.txt | nch.txt line | 557 | First expense 146–153, HCPCS 162–166 |
| outpatient_YYYY.txt | outpat.txt revenue | 439 | Service 58–65, HCPCS 91–95 |
| ma_carrier_YYYY.txt | nch.enc.txt line | 165 | First expense 82–89, HCPCS 98–102 |
| ma_outpatient_YYYY.txt | outpat.enc.txt revenue | 156 | From 60–67, HCPCS 84–88 |
| medpar_YYYY.txt | medpar.txt, optional | 2315 | S/L 106, admission 149–156, discharge 157–164 |
| ma_ip_YYYY.txt | inpatient.enc.txt base, optional | 860 | Admission 206–213, discharge 222–229 |

All sources use character patient ID 1–15. Dates are YYYYMMDD. A 2015 inpatient file enables its whole series. An absent series yields missing flags. Neither source assigns drugs. Part D is outside scope.

### Synthetic check

From this folder, use Python 3 once to create a **new** dummy input directory. Then run the Stata test with the same path and a separate output directory.

    python make_fixture.py D:/secure/dummy
    do test_fixture.do "D:/secure/dummy" "D:/secure/dummy_results"

Expect five included cases. The test checks duplicate billing, the inclusive 30-day boundary, sequential platinum agents, management-only RT, ambiguous chemotherapy, MA, a cross-year payer change, discarded drug, a later RT course, and exclusions. The generator has been run and input widths checked. Stata execution and validation against restricted data remain pending.

## Decisions and interpretation

1. **Registry.** Sequence 00/01 means first or only reportable in situ/malignant primary. Require invasive behavior 3, ICD-O-3 histology 8050–8086, C019/C024/C051/C052/C09/C10, C32 or C12/C13, known month, age 66–90+ and surgery 00. This is an inclusive working squamous definition. Review uncommon histologies and site boundaries. Primary-site surgery does not capture every possible operation.
2. **Staging.** Require III including substages, IVA or IVB and explicit M0. Exclude unqualified IV, IVC and unknown. Use AJCC 7 in 2015, combined stage/M in 2016–17 and derived EOD in 2018–19. Inspect stage_check.csv **before interpreting results**, especially later-year text codes, registry omissions and discordance with the 7th edition recode. The supplied layout flags unavailable fields for NY, MA, ID, IL and TX. Examine registry representation by year. Staging changes, especially for HPV-associated oropharynx, can change case mix near the comparison year.
3. **RT proxy.** Begin at first delivery or 77427 management date in diagnosis month through month +5. Month precision permits prediagnosis services in that first month. The first course ends at the last observed RT date before a gap over 14 days or after at most 90 elapsed days. These are pilot assumptions. Management alone qualifies under the notes. Review delivery_seen and repeat with strong=1 (at least 20 delivery dates and RT visible in the start payer's source). Neither establishes definitive intent.
4. **Coverage.** Require A+B (3/C) and classifiable plan in every month from the earlier of diagnosis and RT minus 30 days through RT end. January 2015 starts with incomplete lookback are excluded. FFS 0/4, MA 1/2/A/B/C. Stable FFS=0, stable MA=1, mixed=2. Also report start-month plan. Coverage through observed end can select on treatment duration. Inspect attrition and repeat with a common follow-up requirement if needed.
5. **Therapy.** Use both line sources and both payment systems, deduplicated by patient, service day and code. Exclude JW lines. Any J9060, J9045 or J9055 from RT minus 30 days through RT end inclusive counts toward the corresponding percentage. Other named drugs are J9171/J9267/J9190. Exclusive priority follows that order of drug groups, then uncertain (administration or J9999/J3490/J3590 alone), then apparent RT only. No named drug equals the last two groups combined. Same-day administration corroborates a code but is optional. A switch is a change between successive single-agent anchor days among cisplatin, carboplatin and cetuximab, ignoring ambiguous combination days. Inspect days.dta for sequences. Pre-RT induction, incomplete encounters, denied lines and unrelated treatment can misclassify receipt. Review payment/denial filters and annual CMS code validity before publication. No dose or concordance inference.
6. **Time.** Shading follows [ASHP](https://www.ashp.org/drug-shortages/current-shortages/drug-shortages-list?sort=1) from June 25, 2015 through December 18, 2018. Period 0 precedes listing, 1 is listed, 2 is calendar 2019 and 3 covers remaining starts including 2020. Listing dates do not establish local scarcity. There is little pre-listing history and no untreated control. Keep comparisons descriptive.

## Read the outputs

- table1_flow.csv gives annual sequential counts through nonsurgical disease, RT, coverage and eligibility. Initial rows count tumors. delivery_seen and sustained are parallel diagnostics among RT recipients.
- use_all_patients.csv, use_year.csv and regimen.csv give overall and diagnosis-year results. In use files n is the denominator, unprefixed measures are counts and pct_ columns are percentages. Drug percentages overlap.
- use_rural.csv (2013 RUCC 01–03 metro=0, 04–09 nonmetro=1, unknown=9), use_age75.csv (66–74=0, 75+=1), use_payer.csv and use_atstart.csv form Table 2. use_strong.csv provides the sensitivity split.
- visibility.csv shows source-specific capture by RT year and plan, with inpatient proportions when available. Compare MA and FFS capture before interpreting differences. The denominator already requires observed RT, so missing encounters can affect entry too.
- figure1.png and use_q.csv use RT start quarter in 2015–2019. Gaps denote empty quarters. use_period.csv uses exact start dates. Diagnosis-year outputs retain eligible 2020 starts.

Additional references include [CMS annual HCPCS files](https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system/alpha-numeric), [ResDAC plan codes](https://www.resdac.org/cms-data/variables/hmo-indicator), [NCI utilization files](https://healthcaredelivery.cancer.gov/seermedicare/medicare/base-utilization-files.html) and [NCI head and neck summaries](https://www.cancer.gov/types/head-and-neck/hp).
