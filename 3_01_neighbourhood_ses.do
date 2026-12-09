*==============================================================================
* 3_01 Neighborhood SES quintiles
*
* Three SES measures: low education, unemployment, poverty.
*
* Each measure is calculated for each race separately within a zcta.
* Example: in one zcta, % in poverty is calculated for Black women, Black
* men, White women, White men, etc. - not one number for the whole zcta.
* Reason: people of different races (and sexes) living in the same zcta can
* have very different SES, one zcta number would hide this.
*
* Then each measure is split into 5 groups (quintiles), Q1 = least deprived,
* Q5 = most deprived. The same cut points are used for everyone (all races,
* both sexes, all years), weighted by population. So Q5 means the same level
* of poverty for every group - and the % of each race in Q5 can be different
* (S3 Table, Fig 2).
*
* Input:  $work/analytic_grid.dta
*         $acs/acs_ses_race_sex_long.dta (zip year race sex_num, numerators,
*         denominators and MOEs)
* Output: $work/analytic_file.dta
*==============================================================================

use "$acs/acs_ses_race_sex_long.dta", clear

// PROPORTIONS AND MOE
* MOE proportion = (1/D) * sqrt(MOE_N^2 - p^2 * MOE_D^2)
* if negative under sqrt -> + instead of -
* low education: es_edu / pop_25
gen prop_low_edu = es_edu / pop_25 if pop_25 > 0
gen temp = moe_edu^2 - (prop_low_edu^2 * moe_25^2)
gen moe_prop_low_edu = (1/pop_25) * sqrt(temp) if temp >= 0
replace moe_prop_low_edu = (1/pop_25) * sqrt(moe_edu^2 + (prop_low_edu^2 * moe_25^2)) if temp < 0
drop temp

* unemployment: unemployed 16+ / civilian labor force 16+
gen prop_unempl = es_unemp / clf_16 if clf_16 > 0
gen temp = moe_unemp^2 - (prop_unempl^2 * moe_clf_16^2)
gen moe_prop_unempl = (1/clf_16) * sqrt(temp) if temp >= 0
replace moe_prop_unempl = (1/clf_16) * sqrt(moe_unemp^2 + (prop_unempl^2 * moe_clf_16^2)) if temp < 0
drop temp

* poverty: es_pov / total_pop
gen prop_pov = es_pov / total_pop if total_pop > 0
gen temp = moe_pov^2 - (prop_pov^2 * total_moe^2)
gen moe_prop_pov = (1/total_pop) * sqrt(temp) if temp >= 0
replace moe_prop_pov = (1/total_pop) * sqrt(moe_pov^2 + (prop_pov^2 * total_moe^2)) if temp < 0
drop temp

sum prop_low_edu prop_unempl prop_pov    // all should be 0-1

keep zip year race sex_num prop_* moe_prop_*
tempfile ses
save `ses'

// QUINTILES
* remove age - one row per zcta x sex x race x year with total population
use "$work/analytic_grid.dta", clear
collapse (sum) pop, by(zip sex_num race year)
merge 1:1 zip year race sex_num using `ses', keep(master match) nogen

xtile cat_edu_q5    = prop_low_edu [pw=pop], nq(5)
xtile cat_unempl_q5 = prop_unempl  [pw=pop], nq(5)
xtile cat_pov_q5    = prop_pov     [pw=pop], nq(5)

label define q5_lbl 1 "Q1 (least deprived)" 2 "Q2" 3 "Q3" 4 "Q4" 5 "Q5 (most deprived)", replace
label values cat_edu_q5 cat_unempl_q5 cat_pov_q5 q5_lbl

* cut points
_pctile prop_low_edu [pw=pop], p(20 40 60 80)
di "EDUCATION: " %5.3f r(r1) "  " %5.3f r(r2) "  " %5.3f r(r3) "  " %5.3f r(r4)
_pctile prop_unempl [pw=pop], p(20 40 60 80)
di "UNEMPLOYMENT: " %5.3f r(r1) "  " %5.3f r(r2) "  " %5.3f r(r3) "  " %5.3f r(r4)
_pctile prop_pov [pw=pop], p(20 40 60 80)
di "POVERTY: " %5.3f r(r1) "  " %5.3f r(r2) "  " %5.3f r(r3) "  " %5.3f r(r4)

* missing - no population in denominator for this race/sex in zcta, not imputed
count if cat_edu_q5 == .
count if cat_unempl_q5 == .
count if cat_pov_q5 == .

drop pop
tempfile q5
save `q5'

// MERGE BACK
use "$work/analytic_grid.dta", clear
merge m:1 zip year race sex_num using `q5', keep(master match) nogen

save "$work/analytic_file.dta", replace
