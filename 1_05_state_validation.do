*==============================================================================
* 1_05 State validation
* For each state and year:
*   1. NVDRS suicide counts (my cleaned data) vs CDC WISQARS
*   2. ACS population vs WISQARS population and Census 2020 (minus age 0-9)
*   3. % missing zip
* Findings - VALIDATION_NOTES.md
*
* Results saved as % only in $out, not shared (RAD - national analyses only,
* some state-years are small)
*
* Input:  $work/nvdrs_step2.dta, $work/zip_missingness_by_state_year.dta
*         $work/coverage_state_year.dta, 1_04b_county_filter.do
*         $xwalk/zcta_state_county.dta (one row per zcta, main county)
*         $acs/acs_population_long.dta
*         $ext/wisqars_nvdrs_suicide_10plus.csv (state year wisqars_deaths wisqars_pop)
*         $ext/census2020_state_pop.csv (state pop_total share_0_9)
* Output: $out/validation_state_year.xlsx
*==============================================================================

// 0. COVERAGE TABLE vs WHAT IS ACTUALLY IN THE DATA

use "$work/nvdrs_step2.dta", clear
rename incidentyear year
merge m:1 zip using "$xwalk/zcta_state_county.dta", keep(master match) keepusing(state) nogen
collapse (count) n = personid, by(state year)
collapse (min) first_data = year, by(state)
tempfile firstdata
save `firstdata'

use "$work/coverage_state_year.dta", clear
collapse (min) first_cov = year, by(state)
merge 1:1 state using `firstdata', nogen

gen diff = first_data - first_cov
di _n "=== states where the coverage table and the data disagree ==="
list state first_cov first_data diff if diff != 0 & !missing(first_data), clean noobs
count if diff < 0 & !missing(first_data)
display "states with deaths BEFORE coverage starts = " r(N)
count if missing(first_data)
display "states in coverage table with no deaths at all = " r(N)

// 1. MISSING ZIP BY STATE AND YEAR
use "$work/zip_missingness_by_state_year.dta", clear
rename residencestate state
rename incidentyear year

* collapse instead of keeping zip_invalid == 1 - a state-year with no missing
* zips has no zip_invalid == 1 row at all, and would come out missing
* instead of 0
gen n_invalid = n * (zip_invalid == 1)
collapse (sum) n_all = n n_invalid, by(state year)
gen pct_zip_missing = n_invalid / n_all * 100

keep state year pct_zip_missing
tempfile zipmiss
save `zipmiss'

// 2. NVDRS COUNTS
* suicide only, age 10+, covered areas - same as WISQARS NVDRS module
use "$work/nvdrs_step2.dta", clear
rename incidentyear year

* state from zcta - fixes "Unknown" residence state and wrong states
merge m:1 zip using "$xwalk/zcta_state_county.dta", keep(master match) keepusing(state county) nogen
replace county = lower(trim(subinstr(county, " County", "", .)))
merge m:1 state year using "$work/coverage_state_year.dta", keep(match) nogen
do "$code/1_nvdrs_preparation/1_04b_county_filter.do"

replace age = "" if age == "Unknown"
destring age, replace
keep if age >= 10 & age != . & outcome == 1

gen nvdrs_deaths = 1
collapse (sum) nvdrs_deaths, by(state year)
tempfile nvdrs
save `nvdrs'

// 3. ACS POPULATION FOR COVERED AREAS
use "$acs/acs_population_long.dta", clear
merge m:1 zip using "$xwalk/zcta_state_county.dta", keep(match) keepusing(state county) nogen
replace county = lower(trim(subinstr(county, " County", "", .)))
merge m:1 state year using "$work/coverage_state_year.dta", keep(match) nogen
do "$code/1_nvdrs_preparation/1_04b_county_filter.do"
collapse (sum) acs_pop = pop, by(state year)
tempfile acspop
save `acspop'

// 4. COMPARE WITH CDC AND CENSUS
import delimited using "$ext/wisqars_nvdrs_suicide_10plus.csv", clear varnames(1)
merge 1:1 state year using "$work/coverage_state_year.dta", keep(match) nogen
merge 1:1 state year using `nvdrs', keep(master match) nogen
merge 1:1 state year using `acspop', keep(master match) nogen
merge 1:1 state year using `zipmiss', keep(master match) nogen

gen pct_diff_deaths = (nvdrs_deaths - wisqars_deaths) / wisqars_deaths * 100
gen pct_diff_pop    = (acs_pop - wisqars_pop) / wisqars_pop * 100

* Census 2020 - total minus 0-9 year olds (my population starts at age 10)
* rough check, ACS is 5 year average
preserve
import delimited using "$ext/census2020_state_pop.csv", clear varnames(1)
gen census_10plus = pop_total * (1 - share_0_9)
gen year = 2020
keep state year census_10plus
tempfile census
save `census'
restore
merge 1:1 state year using `census', keep(master match) nogen
gen pct_diff_census = (acs_pop - census_10plus) / census_10plus * 100 if year == 2020 & county_only == 0

* checked closely if more than 5% difference
gen flag_deaths = abs(pct_diff_deaths) > 5 & pct_diff_deaths != .
gen flag_pop    = abs(pct_diff_pop) > 5 & pct_diff_pop != .

sum pct_diff_deaths, detail
sum pct_diff_pop, detail
sum pct_diff_census
tab flag_deaths
tab flag_pop

keep state year county_only pct_diff_deaths pct_diff_pop pct_diff_census pct_zip_missing flag_deaths flag_pop
format pct_* %6.1f
export excel using "$out/validation_state_year.xlsx", firstrow(variables) replace
