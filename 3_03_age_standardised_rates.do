*==============================================================================
* 3_03 Age-standardized rates
* Direct standardization, 2020 US Census weights (7 age groups)
* Table 2 / Fig 1 - suicide + undetermined (total_deaths)
* S2 Table        - suicide only
* By race; race x sex; race x year; race x each SES quintile
*
* Variance (from original analysis):
*   rate_var_pop   = (deaths/pop^2)^2 * pop_se^2 * 100000^2   (ACS MOE)
*   rate_var_count = (deaths/pop^2) * 100000^2                (Poisson)
*   weighted_var   = weight^2 * (rate_var_pop + rate_var_count)
*   pop_se = sqrt(moe_sq)/1.645    (ACS MOE is a 90% interval)
*
* 1.645 because ACS margins of error are 90% intervals.
*
* Input:  $work/analytic_file.dta, $acs/census2020_std_weights.dta (age_7 weight)
* Output: $out/rates_total_deaths.xlsx, $out/rates_suicide.xlsx
*==============================================================================

foreach outc in total_deaths suicide {

    local first = 1
    foreach byvar in none sex_num year cat_edu_q5 cat_unempl_q5 cat_pov_q5 {

        use "$work/analytic_file.dta", clear
        if "`byvar'" == "none" local byvar ""
        if "`byvar'" != "" drop if `byvar' == .

        gen moe_sq = moe^2
        collapse (sum) deaths = `outc' pop moe_sq, by(race_num `byvar' age_7)
        merge m:1 age_7 using "$acs/census2020_std_weights.dta", keepusing(weight) nogen

        gen pop_se         = sqrt(moe_sq)/1.645
        gen age_rate       = (deaths/pop)*100000
        gen rate_var_pop   = (deaths/pop^2)^2 * pop_se^2 * (100000)^2
        gen rate_var_count = (deaths/pop^2) * (100000)^2
        gen age_rate_var   = rate_var_pop + rate_var_count
        gen weighted_rate  = age_rate * weight
        gen weighted_var   = (weight^2) * age_rate_var

        collapse (sum) weighted_rate weighted_var deaths, by(race_num `byvar')
        rename weighted_rate age_adj_rate
        gen age_adj_se    = sqrt(weighted_var)
        gen age_adj_lower = max(0, age_adj_rate - 1.96*age_adj_se)
        gen age_adj_upper = age_adj_rate + 1.96*age_adj_se
        format age_adj_rate age_adj_lower age_adj_upper %9.1f

        * <20 deaths - not reported
        replace age_adj_rate  = . if deaths < 20
        replace age_adj_lower = . if deaths < 20
        replace age_adj_upper = . if deaths < 20

        di _n "=== `outc' - race `byvar' ==="
        list race_num `byvar' age_adj_rate age_adj_lower age_adj_upper, sepby(race_num) noobs

        * data for Fig 1 (R)
        if "`outc'" == "total_deaths" & "`byvar'" == "year" {
            export delimited race_num year age_adj_rate age_adj_lower age_adj_upper ///
                using "$out/fig1_data.csv", replace
        }

        local sheet = cond("`byvar'" == "", "race", "race_`byvar'")
        keep race_num `byvar' age_adj_rate age_adj_lower age_adj_upper
        if `first' == 1 {
            export excel using "$out/rates_`outc'.xlsx", sheet("`sheet'") firstrow(variables) replace
        }
        else {
            export excel using "$out/rates_`outc'.xlsx", sheet("`sheet'", replace) firstrow(variables)
        }
        local first = 0
    }
}

// AGE-SPECIFIC RATES BY RACE (crude, for text)
use "$work/analytic_file.dta", clear
gen moe_sq = moe^2
collapse (sum) total_deaths pop moe_sq, by(race_num age_7)
gen pop_se       = sqrt(moe_sq)/1.645
gen rate         = (total_deaths/pop)*100000
gen rate_var_pop = (total_deaths/pop^2)^2 * pop_se^2 * (100000)^2
gen rate_var_cnt = (total_deaths/pop^2) * (100000)^2
gen rate_se      = sqrt(rate_var_pop + rate_var_cnt)
gen ci_lo        = max(0, rate - 1.96*rate_se)
gen ci_hi        = rate + 1.96*rate_se
format rate ci_lo ci_hi %9.1f
list race_num age_7 rate ci_lo ci_hi if total_deaths >= 20, sepby(race_num) noobs
