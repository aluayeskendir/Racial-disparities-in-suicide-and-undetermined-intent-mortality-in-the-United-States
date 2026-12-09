*==============================================================================
* Racial disparities in suicide and undetermined-intent mortality in the US,
* 2011-2021: role of neighborhood socioeconomic conditions
*
* Data are not included (NVDRS RAD - CDC data sharing agreement)
*==============================================================================

clear all
set more off

* Change paths
global root    "PATH/TO/PROJECT"
global raw     "$root/01_data/NVDRS"
global private "$root/01_data/private"     // zip corrections, not shared - S1 Methods
global acs     "$root/01_data/ACS"
global xwalk   "$root/01_data/crosswalks"
global ext     "$root/01_data/external"    // WISQARS, Census 2020
global work    "$root/02_work"
global out     "$root/03_output"
global code    "$root/code"

global nvdrs_file "$raw/NVDRS_RAD.dta"

* manual zip corrections and USPS boundary changes (private file)
global apply_zip_fixes 1

// PART 1 - NVDRS
log using "$out/part1_nvdrs.log", text replace
do "$code/1_nvdrs_preparation/1_01_outcome_and_exclusions.do"
do "$code/1_nvdrs_preparation/1_02_zip_to_zcta.do"
do "$code/1_nvdrs_preparation/1_03_demographics_and_strata.do"
do "$code/1_nvdrs_preparation/1_04_nvdrs_coverage.do"
do "$code/1_nvdrs_preparation/1_05_state_validation.do"
do "$code/1_nvdrs_preparation/1_06_population_denominators.do"
log close

// PART 2 - ACS
* ACS downloaded in R (tidycensus, Census API), code not included - API and
* variable codes change over time, so tables and how variables were created
* are described in 2_acs/ACS_data_construction.md

// PART 3 - ANALYSIS
log using "$out/part3_analysis.log", text replace
do "$code/3_analysis/3_01_neighbourhood_ses.do"
do "$code/3_analysis/3_02_table1_and_ses_distribution.do"
do "$code/3_analysis/3_03_age_standardised_rates.do"
do "$code/3_analysis/3_04_negative_binomial_models.do"
log close

* Figures in R - 3_analysis/3_05_figures.R
