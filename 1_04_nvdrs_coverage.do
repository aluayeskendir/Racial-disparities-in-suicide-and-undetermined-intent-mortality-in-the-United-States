*==============================================================================
* 1_04 NVDRS coverage
* NVDRS states joined in different years and 5 states collected data only in
* some counties in some years -> population (denominator) must follow the
* same coverage, otherwise rates are too low
* Source: CDC MMWR NVDRS surveillance summaries, WISQARS (S1 Table)
*
* 49 states and DC. Florida is not here - excluded in 1_01 (completeness).
* Cumulative number of states in this table: 17 in 2011, 18 in 2014, 27 in
* 2015, 32 in 2016, 37 in 2017, 41 in 2018, 44 in 2019, 50 in 2020.
* These are lower than the state counts CDC reports for NVDRS, which include
* Florida and count funded states rather than state-years present in the RAD
* file. Use the numbers from this table in S1 Table, not the CDC ones.
*
* Checked in 1_05 (section 0): no state has deaths in a year before its
* first_year here, so nothing is lost by the keep(match) merge in 1_06.
*
* Output: $work/coverage_state_year.dta
*         1_04b_county_filter.do - used in 1_05 and 1_06
*==============================================================================

// STATES AND YEARS
clear
input str25 state int(first_year last_year)
"Alabama"               2018 2021
"Alaska"                2011 2021
"Arizona"               2015 2021
"Arkansas"              2020 2021
"California"            2017 2021
"Colorado"              2011 2021
"Connecticut"           2015 2021
"Delaware"              2017 2021
"District of Columbia"  2017 2021
"Georgia"               2011 2021
"Hawaii"                2015 2019
"Idaho"                 2020 2021
"Illinois"              2016 2021
"Indiana"               2016 2021
"Iowa"                  2016 2021
"Kansas"                2015 2021
"Kentucky"              2011 2021
"Louisiana"             2018 2021
"Maine"                 2015 2021
"Maryland"              2011 2021
"Massachusetts"         2011 2021
"Michigan"              2014 2021
"Minnesota"             2015 2021
"Mississippi"           2020 2021
"Missouri"              2018 2021
"Montana"               2019 2021
"Nebraska"              2018 2021
"Nevada"                2017 2021
"New Hampshire"         2015 2021
"New Jersey"            2011 2021
"New Mexico"            2011 2021
"New York"              2015 2021
"North Carolina"        2011 2021
"North Dakota"          2019 2021
"Ohio"                  2011 2021
"Oklahoma"              2011 2021
"Oregon"                2011 2021
"Pennsylvania"          2016 2021
"Rhode Island"          2011 2021
"South Carolina"        2011 2021
"South Dakota"          2020 2021
"Tennessee"             2020 2021
"Texas"                 2020 2021
"Utah"                  2011 2021
"Vermont"               2015 2021
"Virginia"              2011 2021
"Washington"            2016 2021
"West Virginia"         2017 2021
"Wisconsin"             2011 2021
"Wyoming"               2019 2021
end

expand last_year - first_year + 1
bysort state: gen year = first_year + _n - 1
drop first_year last_year

drop if state == "New York" & year == 2019              // 2019 not in RAD file
drop if state == "Hawaii" & (year == 2017 | year == 2018) // only 2015, 2016, 2019

* years with only some counties
gen county_only = 0
replace county_only = 1 if state == "California"   & year >= 2017 & year <= 2021
replace county_only = 1 if state == "Illinois"     & year >= 2016 & year <= 2019
replace county_only = 1 if state == "Pennsylvania" & year >= 2016 & year <= 2019
replace county_only = 1 if state == "Texas"        & year >= 2020 & year <= 2021
replace county_only = 1 if state == "Washington"   & year >= 2016 & year <= 2017

* check number of years by state with S1 Table
bysort state: gen n_years = _N
tab state n_years
drop n_years

save "$work/coverage_state_year.dta", replace
