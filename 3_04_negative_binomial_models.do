*==============================================================================
* 3_04 Negative binomial regression models
* Outcome:  total_deaths (main) / suicide (sensitivity, S5 and S6 suicide only)
* Offset:   log_pop
* Cluster:  zip (zcta)
* Race:     race_num (1=AI/AN, 2=Asian, 3=Black, 4=Multiracial, 5=White - ref)
* SES:      cat_edu_q5, cat_unempl_q5, cat_pov_q5 (Q1 least deprived - ref)
*
* Model 0 (unadjusted) and Models 1-5 (Table 3, Fig 3, S4/S5), AIC/BIC
* Race x SES interaction - LR test
* Race-specific SES gradients - Q2-Q5 vs Q1 within each race (S6, Fig 4)
*
* Negative binomial - counts overdispersed (most strata 0 deaths)
* Input: $work/analytic_file.dta
*==============================================================================

foreach outc in total_deaths suicide {

use "$work/analytic_file.dta", clear
fvset base 5 race_num

* complete cases across all three SES measures
gen complete = !missing(cat_edu_q5, cat_unempl_q5, cat_pov_q5)
count if complete == 0
display "strata dropped = " r(N)
tabstat total_deaths if complete == 0, stat(sum)

di _n "==================== OUTCOME: `outc' ===================="

// MODELS 1-5
di "==================== MODEL 0: UNADJUSTED ===================="
nbreg `outc' ib5.race_num if complete, offset(log_pop) vce(cluster zip) irr
estimates store model0

di "==================== MODEL 1: DEMOGRAPHICS ONLY ===================="
nbreg `outc' i.age_7 i.sex_num ib5.race_num i.year if complete, offset(log_pop) vce(cluster zip) irr
estimates store model1

di "==================== MODEL 2: + LOW EDUCATION ===================="
nbreg `outc' i.age_7 i.sex_num ib5.race_num i.year i.cat_edu_q5 if complete, offset(log_pop) vce(cluster zip) irr
estimates store model2

di "==================== MODEL 3: + UNEMPLOYMENT ===================="
nbreg `outc' i.age_7 i.sex_num ib5.race_num i.year i.cat_unempl_q5 if complete, offset(log_pop) vce(cluster zip) irr
estimates store model3

di "==================== MODEL 4: + POVERTY ===================="
nbreg `outc' i.age_7 i.sex_num ib5.race_num i.year i.cat_pov_q5 if complete, offset(log_pop) vce(cluster zip) irr
estimates store model4

di "==================== MODEL 5: + ALL SES ===================="
nbreg `outc' i.age_7 i.sex_num ib5.race_num i.year i.cat_edu_q5 i.cat_unempl_q5 i.cat_pov_q5 if complete, offset(log_pop) vce(cluster zip) irr
estimates store model5

* model fit - lower AIC/BIC better
estimates stats model0 model1 model2 model3 model4 model5

* race IRRs across models (Fig 3)
estimates table model0 model1 model2 model3 model4 model5, keep(1.race_num 2.race_num 3.race_num 4.race_num) eform b(%5.2f) se(%5.3f)

* data for Fig 3 (R) - main outcome only
* Models 1-5 only - Fig 3 does not show the unadjusted model
if "`outc'" == "total_deaths" {
    tempname f3
    postfile `f3' model race_num irr lower_ci upper_ci using "$work/fig3_data", replace
    forvalues m = 1/5 {
        estimates restore model`m'
        forvalues r = 1/4 {
            quietly lincom `r'.race_num
            post `f3' (`m') (`r') (exp(r(estimate))) ///
                (exp(r(estimate) - invnormal(0.975)*r(se))) (exp(r(estimate) + invnormal(0.975)*r(se)))
        }
    }
    postclose `f3'
    preserve
    use "$work/fig3_data", clear
    export delimited using "$out/fig3_data.csv", replace
    restore
}

* data for Fig 4 (R) - gradients saved below
if "`outc'" == "total_deaths" {
    tempname f4
    postfile `f4' str15 ses_var race_num fifth irr ci_lower ci_upper using "$work/fig4_data", replace
}

// RACE x SES INTERACTIONS
* LR test model 5 vs model 5 + interaction
* force - models have clustered SE; LR statistic is the same (clustering
* changes only SE), testparm with clustered SE as check

* ---- EDUCATION x RACE ----
di "==================== MODEL 5A: EDUCATION x RACE ===================="
nbreg `outc' i.age_7 i.sex_num ib5.race_num i.year i.cat_edu_q5 i.cat_unempl_q5 i.cat_pov_q5 ///
    ib5.race_num#i.cat_edu_q5 if complete, offset(log_pop) vce(cluster zip) irr
estimates store model5A
lrtest model5 model5A, force
testparm ib5.race_num#i.cat_edu_q5

* gradients within each race: Qk vs Q1 for the same race
* White (ref) - main effect; other races - main effect + interaction
di "--- White ---"
forvalues q = 2/5 {
    lincom `q'.cat_edu_q5, irr
    quietly lincom `q'.cat_edu_q5
    if "`outc'" == "total_deaths" post `f4' ("Low education") (5) (`q') (exp(r(estimate))) (exp(r(estimate) - invnormal(0.975)*r(se))) (exp(r(estimate) + invnormal(0.975)*r(se)))
}
foreach race in 1 2 3 4 {
    if `race'==1 local lbl "AI/AN"
    if `race'==2 local lbl "Asian"
    if `race'==3 local lbl "Black"
    if `race'==4 local lbl "Multiracial"
    di "--- `lbl' ---"
    forvalues q = 2/5 {
        lincom `q'.cat_edu_q5 + `race'.race_num#`q'.cat_edu_q5, irr
        quietly lincom `q'.cat_edu_q5 + `race'.race_num#`q'.cat_edu_q5
        if "`outc'" == "total_deaths" post `f4' ("Low education") (`race') (`q') (exp(r(estimate))) (exp(r(estimate) - invnormal(0.975)*r(se))) (exp(r(estimate) + invnormal(0.975)*r(se)))
    }
}

* ---- UNEMPLOYMENT x RACE ----
di "==================== MODEL 5B: UNEMPLOYMENT x RACE ===================="
nbreg `outc' i.age_7 i.sex_num ib5.race_num i.year i.cat_edu_q5 i.cat_unempl_q5 i.cat_pov_q5 ///
    ib5.race_num#i.cat_unempl_q5 if complete, offset(log_pop) vce(cluster zip) irr
estimates store model5B
lrtest model5 model5B, force
testparm ib5.race_num#i.cat_unempl_q5

di "--- White ---"
forvalues q = 2/5 {
    lincom `q'.cat_unempl_q5, irr
    quietly lincom `q'.cat_unempl_q5
    if "`outc'" == "total_deaths" post `f4' ("Unemployment") (5) (`q') (exp(r(estimate))) (exp(r(estimate) - invnormal(0.975)*r(se))) (exp(r(estimate) + invnormal(0.975)*r(se)))
}
foreach race in 1 2 3 4 {
    if `race'==1 local lbl "AI/AN"
    if `race'==2 local lbl "Asian"
    if `race'==3 local lbl "Black"
    if `race'==4 local lbl "Multiracial"
    di "--- `lbl' ---"
    forvalues q = 2/5 {
        lincom `q'.cat_unempl_q5 + `race'.race_num#`q'.cat_unempl_q5, irr
        quietly lincom `q'.cat_unempl_q5 + `race'.race_num#`q'.cat_unempl_q5
        if "`outc'" == "total_deaths" post `f4' ("Unemployment") (`race') (`q') (exp(r(estimate))) (exp(r(estimate) - invnormal(0.975)*r(se))) (exp(r(estimate) + invnormal(0.975)*r(se)))
    }
}

* ---- POVERTY x RACE ----
di "==================== MODEL 5C: POVERTY x RACE ===================="
nbreg `outc' i.age_7 i.sex_num ib5.race_num i.year i.cat_edu_q5 i.cat_unempl_q5 i.cat_pov_q5 ///
    ib5.race_num#i.cat_pov_q5 if complete, offset(log_pop) vce(cluster zip) irr
estimates store model5C
lrtest model5 model5C, force
testparm ib5.race_num#i.cat_pov_q5

di "--- White ---"
forvalues q = 2/5 {
    lincom `q'.cat_pov_q5, irr
    quietly lincom `q'.cat_pov_q5
    if "`outc'" == "total_deaths" post `f4' ("Poverty") (5) (`q') (exp(r(estimate))) (exp(r(estimate) - invnormal(0.975)*r(se))) (exp(r(estimate) + invnormal(0.975)*r(se)))
}
foreach race in 1 2 3 4 {
    if `race'==1 local lbl "AI/AN"
    if `race'==2 local lbl "Asian"
    if `race'==3 local lbl "Black"
    if `race'==4 local lbl "Multiracial"
    di "--- `lbl' ---"
    forvalues q = 2/5 {
        lincom `q'.cat_pov_q5 + `race'.race_num#`q'.cat_pov_q5, irr
        quietly lincom `q'.cat_pov_q5 + `race'.race_num#`q'.cat_pov_q5
        if "`outc'" == "total_deaths" post `f4' ("Poverty") (`race') (`q') (exp(r(estimate))) (exp(r(estimate) - invnormal(0.975)*r(se))) (exp(r(estimate) + invnormal(0.975)*r(se)))
    }
}

if "`outc'" == "total_deaths" {
    postclose `f4'
    preserve
    use "$work/fig4_data", clear
    export delimited using "$out/fig4_data.csv", replace
    restore
}

* export Table 3 / S5
etable, estimates(model0 model1 model2 model3 model4 model5) eform ///
    cstat(_r_b, nformat(%5.2f)) cstat(_r_ci, cidelimiter(",") nformat(%5.2f)) ///
    mstat(N) mstat(aic) mstat(bic) export("$out/models_`outc'.xlsx", replace)

}
