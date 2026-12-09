*==============================================================================
* 1_03 Age, sex, race and collapse to strata
* Input:  $work/nvdrs_step2.dta
* Output: $work/deaths_by_stratum.dta (zip x year x age_7 x sex x race)
*==============================================================================

use "$work/nvdrs_step2.dta", clear

// AGE
replace age = "" if age == "Unknown"
destring age, replace

* 7 age groups - same as ACS poverty table by race and sex and 2020 Census weights
* <10 dropped (mostly infants in undetermined deaths)
gen age_7 = .
replace age_7 = 1 if age >= 10 & age <= 14
replace age_7 = 2 if age >= 15 & age <= 24
replace age_7 = 3 if age >= 25 & age <= 34
replace age_7 = 4 if age >= 35 & age <= 44
replace age_7 = 5 if age >= 45 & age <= 54
replace age_7 = 6 if age >= 55 & age <= 64
replace age_7 = 7 if age >= 65 & age != .
label define age_7_lbl 1 "10-14" 2 "15-24" 3 "25-34" 4 "35-44" 5 "45-54" 6 "55-64" 7 "65+", replace
label values age_7 age_7_lbl

// SEX
gen sex_num = .
replace sex_num = 1 if sex == "Female"
replace sex_num = 2 if sex == "Male"
label define sex_lbl 1 "Female" 2 "Male", replace
label values sex_num sex_lbl

count if age_7 == . | sex_num == .
display "FLOWCHART: dropped missing age (<10/unknown) or sex = " r(N)
drop if age_7 == . | sex_num == .
count
display "FLOWCHART: after age sex clean = " r(N)

// RACE
* from individual race variables, >1 race = multiracial
* Hispanic ethnicity not used - kept in their race group (ACS zcta tables by
* age and sex do not have race x ethnicity)
foreach var in racewhite raceblack raceasian racepacificislander ///
               raceamericanindian raceunspecified raceother {
    gen `var'_n = (`var' == "Yes")
}
gen multirace_n = (!missing(multiplerace_c) & trim(multiplerace_c) != "")

gen race = ""
replace race = "white"           if racewhite_n==1 & raceblack_n==0 & raceasian_n==0 & racepacificislander_n==0 & raceamericanindian_n==0 & raceunspecified_n==0 & raceother_n==0
replace race = "black"           if raceblack_n==1 & racewhite_n==0 & raceasian_n==0 & racepacificislander_n==0 & raceamericanindian_n==0 & raceunspecified_n==0 & raceother_n==0
replace race = "asian"           if raceasian_n==1 & racewhite_n==0 & raceblack_n==0 & racepacificislander_n==0 & raceamericanindian_n==0 & raceunspecified_n==0 & raceother_n==0
replace race = "native_hawaiian" if racepacificislander_n==1 & racewhite_n==0 & raceblack_n==0 & raceasian_n==0 & raceamericanindian_n==0 & raceunspecified_n==0 & raceother_n==0
replace race = "american_indian" if raceamericanindian_n==1 & racewhite_n==0 & raceblack_n==0 & raceasian_n==0 & racepacificislander_n==0 & raceunspecified_n==0 & raceother_n==0
replace race = "other"           if raceother_n==1 & racewhite_n==0 & raceblack_n==0 & raceasian_n==0 & racepacificislander_n==0 & raceamericanindian_n==0 & raceunspecified_n==0
replace race = "mixed"           if multirace_n==1
replace race = "mixed"           if (racewhite_n + raceblack_n + raceasian_n + racepacificislander_n + raceamericanindian_n + raceother_n) > 1

count if race == ""
display "FLOWCHART: dropped missing race = " r(N)
drop if race == ""
* NHPI and other dropped at the end (1_06)

// COLLAPSE TO STRATA
gen suicide      = (outcome == 1)
gen undetermined = (outcome == 2)
gen total_deaths = 1

rename incidentyear year
collapse (sum) suicide undetermined total_deaths, by(zip year age_7 sex_num race)

* check totals preserved
egen check = total(total_deaths)
display "FLOWCHART: deaths after demographic exclusions = " check
drop check

save "$work/deaths_by_stratum.dta", replace
