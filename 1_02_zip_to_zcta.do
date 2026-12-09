*==============================================================================
* 1_02 ZIP to ZCTA
* NVDRS has residential zip, ACS data are by ZCTA
* Input:  $work/nvdrs_step1.dta
*         $private/zip_corrections.csv
*         ZIP_ZCTA_xwalk.dta (NaNDA)
* Output: $work/nvdrs_step2.dta
*==============================================================================

use "$work/nvdrs_step1.dta", clear

rename residencezip zip
format zip %05.0f

// MANUAL ZIP REVIEW
* Each state checked separately (Alaska example in S1 Methods):
* 1. keep obs if zip starts with state prefix OR siteid == state OR residencestate == state
* 2. check obs not belonging to state - zip, city, county (residencefips)
*    shared prefixes checked one by one (e.g. 99 Alaska/Washington, 20 Maryland/DC)
*    residencestate "Unknown" - assigned from zip, city and county
* 3. correct zip, e.g.:
*    801 -> 99801 (first digits lost)
*    95374 -> 85374 (first digit), 89351 -> 85351 (second digit)
*    68251 -> 85251 (first two digits), 87548 -> 85748 (swapped)
*    6007 -> 60067 (digit missing), 40105 -> 40104 (typo)
* if not sure - not changed

// USPS ZIP BOUNDARY CHANGES
* ZIP codes change over time (merged, split, redrawn), ZCTAs only with census
* zips missing in ACS for that year checked one by one with National ZIP Code
* Crosswalk 1990-2020 (Bailey & Helmuth) - zip cluster and year of change,
* and which zip ACS reports in that year
* 42 zips recoded for years 2011-2020

* Corrections are linked to individual deaths (zip + year), so they are kept
* in a private file and not shared
* file structure: zip_from, zip_to, year_from, year_to, type
* (type = entry_error / usps_boundary)
* set $apply_zip_fixes 0 in 00_master.do to run without this file

gen zip_fix = 0
if $apply_zip_fixes == 1 {
    preserve
    import delimited using "$private/zip_corrections.csv", clear varnames(1)
    local n_fix = _N
    forvalues i = 1/`n_fix' {
        local from`i' = zip_from[`i']
        local to`i'   = zip_to[`i']
        local y0`i'   = year_from[`i']
        local y1`i'   = year_to[`i']
    }
    restore

    forvalues i = 1/`n_fix' {
        quietly replace zip_fix = 1 if zip == `from`i'' & inrange(incidentyear, `y0`i'', `y1`i'')
        quietly replace zip = `to`i'' if zip == `from`i'' & inrange(incidentyear, `y0`i'', `y1`i'')
    }
    count if zip_fix == 1
    display "FLOWCHART: zip corrected = " r(N)
}

// ZIP - ZCTA CROSSWALK
merge m:1 zip using "$xwalk/ZIP_ZCTA_xwalk.dta", keep(master match) keepusing(zcta)

count if _merge == 1
display "FLOWCHART: dropped zip not matched to zcta = " r(N)
drop if _merge == 1
drop _merge

* Prepare harmonised zip/zcta identifier
rename zip zip_nvdrs
format zcta %05.0f
gen zcta_1 = zcta
replace zcta_1 = zip_nvdrs if zcta_1 == .    // few zips in crosswalk without zcta
count if missing(zcta_1)
display "FLOWCHART: still missing zcta after fallback = " r(N)
drop zcta
rename zcta_1 zip       // from here zip = zcta

count
display "FLOWCHART: after zcta match = " r(N)

save "$work/nvdrs_step2.dta", replace
