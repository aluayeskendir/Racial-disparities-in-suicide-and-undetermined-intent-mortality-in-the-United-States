*==============================================================================
* 1_06 Population denominators
* All zcta x year x age_7 x sex x race strata in NVDRS covered areas with ACS
* population, then deaths merged in. Most strata have 0 deaths.
*
* Population includes all zctas in covered areas, also zctas with no deaths.
* Using only zctas with deaths makes rates too high (all deaths counted,
* but part of the population missing)
*
* Input:  $acs/acs_population_long.dta (zip year age(10 ACS groups) sex race pop moe)
*         $work/deaths_by_stratum.dta
*         $work/coverage_state_year.dta, 1_04b_county_filter.do
* Output: $work/analytic_grid.dta
*==============================================================================

// ACS POPULATION FOR COVERED AREAS
use "$acs/acs_population_long.dta", clear
merge m:1 zip using "$xwalk/zcta_state_county.dta", keepusing(state county)
count if _merge == 1
display "zcta not in state/county crosswalk = " r(N)
keep if _merge == 3
drop _merge
replace county = lower(trim(subinstr(county, " County", "", .)))
merge m:1 state year using "$work/coverage_state_year.dta", keep(match) nogen
do "$code/1_nvdrs_preparation/1_04b_county_filter.do"

* Missing MOE - mean by zip, age, sex, race; then by age, sex, race
egen mean_moe = mean(moe), by(zip age sex race)
replace moe = mean_moe if missing(moe)
drop mean_moe
egen mean_moe = mean(moe), by(age sex race)
replace moe = mean_moe if missing(moe)
drop mean_moe

* 10 ACS age groups -> 7 age groups
gen age_7 = .
replace age_7 = 1 if age == 1
replace age_7 = 2 if inlist(age, 2, 3)
replace age_7 = 3 if inlist(age, 4, 5)
replace age_7 = 4 if age == 6
replace age_7 = 5 if age == 7
replace age_7 = 6 if age == 8
replace age_7 = 7 if inlist(age, 9, 10)
rename sex sex_num

* labels again - this file starts from the ACS data, the labels from 1_03 are
* only in deaths_by_stratum
label define age_7_lbl 1 "10-14" 2 "15-24" 3 "25-34" 4 "35-44" 5 "45-54" 6 "55-64" 7 "65+", replace
label values age_7 age_7_lbl
label define sex_lbl 1 "Female" 2 "Male", replace
label values sex_num sex_lbl

* population summed, MOE = sqrt(sum of MOE^2)
gen moe_sq = moe^2
collapse (sum) pop moe_sq, by(zip state county year age_7 sex_num race)
gen moe = sqrt(moe_sq)
drop moe_sq

// MERGE DEATHS
merge 1:1 zip year age_7 sex_num race using "$work/deaths_by_stratum.dta"

* deaths without ACS stratum - outside covered counties/years or zcta not in ACS that year
sum total_deaths if _merge == 2
display "FLOWCHART: dropped no ACS population = " r(sum)
drop if _merge == 2
drop _merge

replace suicide = 0 if suicide == .
replace undetermined = 0 if undetermined == .
replace total_deaths = 0 if total_deaths == .

// 0 POPULATION WITH DEATHS
* Problem: for some small groups ACS gives population = 0 (e.g. 0 Asian women
* aged 65+ in a small rural zcta), but NVDRS has a death in this group.
* Real population is not 0 - group is too small for ACS to estimate.
* Population 0 does not work for rates (death / 0) or for models (log(0)),
* and dropping these deaths would lose real cases (more often in small racial
* groups) -> population imputed for these groups.
*
* First tried: median population of 25 (then 50) zips with closest zip
* numbers in the same state, same age, sex and race.
* Not used in the end - zips with close numbers are not always close on the map.
*
* Final method for each state:
*   1. mixed model on groups with population > 0:
*      pop ~ age + sex + year, random effects for zcta and race
*      (each zcta and each race can have its own level)
*   2. weighted by precision of ACS estimate: weight = 1/variance,
*      SE = MOE/1.645 (ACS MOE is 90% interval) -> groups ACS measured
*      better count more
*   3. if predicted population > 1 -> use prediction,
*      MOE = predicted SE * 1.645
*   4. if prediction <= 1 -> minimum non-zero population for the same age,
*      sex and race in that state; if none -> minimum for that race
*
* Check: state population totals before vs after imputation changed <0.1%
* (0.00-0.03%) - imputation only fills few empty groups, denominator almost
* the same

gen pop_0 = (pop == 0 & total_deaths > 0)
count if pop_0 == 1

levelsof state if pop_0 == 1, local(states)
foreach s of local states {
    preserve
    keep if state == "`s'"
    encode race, gen(race_id)
    gen variance = (moe/1.645)^2
    gen weight = 1/variance if pop > 0 & moe > 0

    capture noisily mixed pop i.age_7 i.sex_num i.year [pweight=weight] if pop > 0 || zip: || race_id:
    if _rc != 0 {
        mixed pop i.age_7 i.sex_num i.year i.race_id [pweight=weight] if pop > 0 || zip:
    }
    predict pop_pred, fitted
    predict pop_pred_se, stdp

    gen pop_imputed = pop
    gen moe_imputed = moe
    replace pop_imputed = pop_pred if pop_0 == 1 & pop_pred > 1
    replace moe_imputed = pop_pred_se * 1.645 if pop_0 == 1 & pop_pred > 1

    * min non-zero population - same age, sex, race; then race
    bysort age_7 sex_num race: egen min_pop_demo = min(cond(pop > 0, pop, .))
    bysort race: egen min_pop_race = min(cond(pop > 0, pop, .))
    replace pop_imputed = min_pop_demo if pop_0 == 1 & pop_imputed == 0 & min_pop_demo != .
    replace pop_imputed = min_pop_race if pop_0 == 1 & pop_imputed == 0
    bysort age_7 sex_num race: egen mean_moe_demo = mean(cond(pop > 0, moe, .))
    replace moe_imputed = mean_moe_demo if pop_0 == 1 & (moe_imputed == 0 | moe_imputed == .)

    keep if pop_0 == 1
    keep zip year age_7 sex_num race pop_imputed moe_imputed
    tempfile imp
    save `imp'
    restore

    merge 1:1 zip year age_7 sex_num race using `imp', nogen
    replace pop = pop_imputed if pop_imputed != .
    replace moe = moe_imputed if moe_imputed != .
    drop pop_imputed moe_imputed
}

count if pop == 0 & total_deaths > 0    // should be 0

* 0 population and no deaths - nothing to add
drop if pop == 0 & total_deaths == 0

// RACE
* "other" removed from NVDRS in 2015, NHPI too few deaths
sum total_deaths if inlist(race, "native_hawaiian", "other")
display "FLOWCHART: dropped NHPI and other = " r(sum)
drop if inlist(race, "native_hawaiian", "other")

gen race_num = .
replace race_num = 1 if race == "american_indian"
replace race_num = 2 if race == "asian"
replace race_num = 3 if race == "black"
replace race_num = 4 if race == "mixed"
replace race_num = 5 if race == "white"
label define race_lbl 1 "American Indian" 2 "Asian" 3 "Black" 4 "Mixed" 5 "White", replace
label values race_num race_lbl

gen log_pop = ln(pop)

// FINAL SAMPLE
egen final_total = total(total_deaths)
egen final_suicide = total(suicide)
egen final_undetermined = total(undetermined)
egen person_years = total(pop)
display "FLOWCHART: FINAL n combined = " final_total
display "FLOWCHART: FINAL n suicide = " final_suicide
display "FLOWCHART: FINAL n undetermined = " final_undetermined
display "FLOWCHART: person-years = " %15.0fc person_years
drop final_total final_suicide final_undetermined person_years
count

save "$work/analytic_grid.dta", replace
