*==============================================================================
* 1_01 Outcome and exclusions
* Input:  NVDRS RAD file
* Output: $work/nvdrs_step1.dta
* FLOWCHART lines = numbers for S1 Fig
*==============================================================================

use "$nvdrs_file", clear

* Keep only variables needed
keep incidentid incidentyear personid sex age ///
     racewhite raceblack raceasian racepacificislander ///
     raceamericanindian raceunspecified raceother multiplerace_c ///
     country residencestate residencefips residencecitystate ///
     residencezip siteid abstractordeathmanner_c underlyingcausecode

count
display "FLOWCHART: raw = " r(N)

// COUNTRY
* drop non-US, blank and "N/A"
count if country != "United States"
display "FLOWCHART: dropped non US country = " r(N)
drop if country != "United States"

// OUTCOME
* abstractor manner of death - suicide and undetermined intent
* undetermined included because suicides in minority groups are more often
* classified as undetermined (Black ~29% vs Asian ~7% in final sample)
* 1 terrorism suicide - added to suicide
keep if inlist(abstractordeathmanner_c, "Suicide or intentional self-harm", ///
               "Undetermined intent", "Terrorism suicide")

gen outcome = .
replace outcome = 1 if abstractordeathmanner_c == "Suicide or intentional self-harm"
replace outcome = 1 if abstractordeathmanner_c == "Terrorism suicide"
replace outcome = 2 if abstractordeathmanner_c == "Undetermined intent"
label define outcome_lbl 1 "Suicide" 2 "Undetermined", replace
label values outcome outcome_lbl

count
display "FLOWCHART: suicide or undetermined = " r(N)
count if outcome == 1
display "FLOWCHART: n suicide = " r(N)
count if outcome == 2
display "FLOWCHART: n undetermined = " r(N)

* Cross check with ICD-10
* suicide X60-X84, Y87.0, U03 / undetermined Y10-Y34, Y87.2
gen icd3 = substr(underlyingcausecode, 1, 3)
gen icd_check = .
replace icd_check = 1 if outcome == 1 & regexm(icd3, "^(X6[0-9]|X7[0-9]|X8[0-4]|U03|Y87)")
replace icd_check = 1 if outcome == 2 & regexm(icd3, "^(Y1[0-9]|Y2[0-9]|Y3[0-4]|Y87)")
count if icd_check != 1 & underlyingcausecode != ""   // should be close to 0
drop icd3 icd_check

// YEARS
keep if incidentyear >= 2011 & incidentyear <= 2021
count
display "FLOWCHART: years 2011-2021 = " r(N)

// RESIDENCE STATE
* Florida - did not meet NVDRS completeness threshold
* territories - no data in ACS
* "Not applicable" and "Unknown" kept - zip can still be valid, checked later
count if inlist(residencestate, "Puerto Rico", "Guam", "U.S. Virgin Islands", "Florida", "")
display "FLOWCHART: dropped territories/Florida/missing state = " r(N)
drop if inlist(residencestate, "Puerto Rico", "Guam", "U.S. Virgin Islands", "Florida", "")
count
display "FLOWCHART: after territory exclusions = " r(N)

// MISSING ZIP CODES
* 99999 unknown, 88888 not applicable, 0/missing, one negative value, >99950 not valid
* South Carolina, Colorado, North Carolina, Ohio, Virginia - highest % missing
* South Carolina 2013 and 2014 - most of all missing zips in these two years
gen zip_invalid = 0
replace zip_invalid = 1 if residencezip == . | residencezip <= 0
replace zip_invalid = 1 if inlist(residencezip, 99999, 88888) | residencezip > 99950

* save % missing by state and year for validation (1_05)
preserve
collapse (count) n = personid, by(residencestate incidentyear zip_invalid)
save "$work/zip_missingness_by_state_year.dta", replace
restore

count if zip_invalid == 1
display "FLOWCHART: dropped invalid zip = " r(N)
drop if zip_invalid == 1
drop zip_invalid
count
display "FLOWCHART: after valid zip = " r(N)

save "$work/nvdrs_step1.dta", replace
