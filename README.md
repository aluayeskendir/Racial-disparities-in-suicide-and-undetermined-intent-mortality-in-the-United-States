# Racial disparities in suicide and undetermined-intent mortality in the United States: neighbourhood socioeconomic conditions, 2011–2021

Code for:

> *Racial disparities in suicide and undetermined-intent mortality in the United States: examining the role of neighborhood socioeconomic conditions in a nationwide study, 2011–2021.*

Deaths from the CDC National Violent Death Reporting System (NVDRS) were linked to ZCTA population and SES data from the American Community Survey (ACS). The analysis looks at how neighborhood poverty, low education and unemployment relate to racial differences in suicide and undetermined-intent deaths.

Most of the work was preparing NVDRS: checking it against CDC numbers, cleaning residential zip codes, and making sure the population matches NVDRS coverage in each state and year. This part is the most detailed.

## What is in here

```
00_master.do                        runs everything in order

1_nvdrs_preparation/
  1_01_outcome_and_exclusions.do    outcome definition, years, states, invalid ZIPs
  1_02_zip_to_zcta.do               ZIP corrections, USPS boundary changes, ZIP -> ZCTA
  1_03_demographics_and_strata.do   age, sex, race; deaths added up into strata
  1_04_nvdrs_coverage.do            which states and years NVDRS covered
  1_04b_county_filter.do            counties for states with partial coverage
  1_05_state_validation.do          counts vs CDC WISQARS, ACS vs Census, missing ZIPs
  1_06_population_denominators.do   full population grid, zero-population strata
  VALIDATION_NOTES.md               what I found

2_acs/
  ACS_data_construction.md          ACS tables, numerators and denominators (no code)

3_analysis/
  3_01_neighbourhood_ses.do         race- and sex-specific SES within ZCTA, quintiles
  3_02_table1_and_ses_distribution.do   Table 1, S3 Table (and Fig 2 numbers)
  3_03_age_standardised_rates.do    Table 2, S2 Table, Fig 1 numbers
  3_04_negative_binomial_models.do  Table 3, S4–S6 Tables, Figs 3–4 numbers
  3_05_figures.R                    Figures 1–4
```

`1_04b_county_filter.do` is not called from `00_master.do`. It runs from inside `1_05` and `1_06`, after state, county and coverage have been merged.

## Sample

| Step
|---|---|
| Suicide and undetermined-intent deaths in NVDRS, 2011–2021
| Excluded: US territories, Florida, missing residence state
| Excluded: missing or invalid ZIP code
| Excluded: ZIP could not be matched to a ZCTA
| Excluded: missing demographic information (age under 10 or unknown, sex unknown, race unknown)
| Excluded: no matching ACS population
| Excluded: Native Hawaiian/Other Pacific Islander and "other" race
| **Analytic sample** | **307,088**

## Data

**No data are included in this repository, and none can be shared by me.**

NVDRS Restricted Access Data (RAD) can only be obtained from CDC under a data sharing agreement: https://www.cdc.gov/nvdrs/

ACS 5-year estimates are public. `2_acs/ACS_data_construction.md` lists exactly which tables are used and how they are combined.

The ZIP–ZCTA crosswalk is from the National Neighborhood Data Archive (NaNDA) / UDS Mapper. ZIP boundary changes are from Bailey AK, Helmuth AS, *National ZIP Code Crosswalk (1990–2020)*. Validation figures are from CDC WISQARS (NVDRS module) and the 2020 Decennial Census.

## Things deliberately left out

To stay within the NVDRS data sharing agreement:

- No individual-level information. Nothing here lists or describes individual deaths.
- No case-level ZIP corrections. I corrected entry errors and USPS boundary changes record by record, and because each correction points to a specific death they sit in a private file. The method is described in `1_02_zip_to_zcta.do` and S1 Methods. Setting `apply_zip_fixes` to 0 in `00_master.do` runs the code without that file.
- No small cells. The code suppresses rates based on fewer than 20 deaths, and no exported table reports a cell under 10.
- No state-by-year NVDRS counts. Validation results are described in percentages and words only (`VALIDATION_NOTES.md`), because the RAD file is licensed for national analyses.
- No logs, outputs or file paths from the secure environment.

## Software

Stata 19 for data preparation and analysis, built-in commands only. R 4.x for the figures, using tidyverse, ggplot2, forcats and cowplot, and for the ACS download, using tidycensus.

## Disclaimer

The National Violent Death Reporting System (NVDRS) is administered by the Centers for Disease Control and Prevention (CDC) by participating NVDRS jurisdictions. The findings and conclusions of this study are those of the authors alone and do not necessarily represent the official position of the CDC or of participating NVDRS jurisdictions.
