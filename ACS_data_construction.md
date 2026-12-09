# ACS data - tables, numerators and denominators

All population and SES data are ACS 5-year estimates at ZCTA level, which are public. I downloaded them in R (`tidycensus`, `get_acs(geography = "zip code tabulation area", survey = "acs5")`) with Census API key. The download and reshaping code is not included. Below is what was used and how.

## Years

Each NVDRS year is matched with the 5-year estimate ending in that year: 2011 = 2007–2011, 2012 = 2008–2012 … 2021 = 2017–2021.

## Race tables

The race-iterated tables (letters) were used:

| Letter | Group |
|---|---|
| A | White alone |
| B | Black or African American alone |
| C | American Indian and Alaska Native alone |
| D | Asian alone |
| E | Native Hawaiian and Other Pacific Islander alone (dropped later) |
| F | Some other race alone (dropped later) |
| G | Two or more races (multiracial) |

H and I (not Hispanic White, Hispanic) were not used, because ethnicity cannot be crossed with the other race groups at ZCTA level.

## Population (denominators for rates) - B01001A–G, Sex by Age

The analysis uses seven age groups. `acs_population_long.dta` is stored with ten, because that is the finest cut B01001 allows at the boundaries I need; 1_06 adds them up to seven.

Ten groups as stored:

| Age group | Male | Female |
|---|---|---|
| 10–14 | _005 | _020 |
| 15–19 | _006, _007 | _021, _022 |
| 20–24 | _008 | _023 |
| 25–29 | _009 | _024 |
| 30–34 | _010 | _025 |
| 35–44 | _011 | _026 |
| 45–54 | _012 | _027 |
| 55–64 | _013 | _028 |
| 65–74 | _014 | _029 |
| 75+ | _015, _016 | _030, _031 |

Seven groups used in the analysis (1_06 combines 15–19 with 20–24, 25–29 with 30–34, and 65–74 with 75+):

| Age group | Male | Female |
|---|---|---|
| 10–14 | _005 | _020 |
| 15–24 | _006, _007, _008 | _021, _022, _023 |
| 25–34 | _009, _010 | _024, _025 |
| 35–44 | _011 | _026 |
| 45–54 | _012 | _027 |
| 55–64 | _013 | _028 |
| 65+ | _014, _015, _016 | _029, _030, _031 |

Two other denominators come from the same table:

- Total population by race and sex, all ages: `_002` (male) and `_017` (female).
- Population aged 25 and over by race and sex, the denominator for low education: male `_009`–`_016`, female `_024`–`_031`.

## SES measures - race and sex specific within each ZCTA

| Measure | Numerator | Denominator |
|---|---|---|
| Low education | C15002A–G: less than high school + high school graduate, male `_003 + _004`, female `_008 + _009` | population aged 25+ |
| Unemployment | C23002A–G: unemployed, male 16–64 `_008` + 65+ `_013`, female 16–64 `_021` + 65+ `_026` | civilian labor force 16+: male 16–64 `_006` + 65+ `_011`, female 16–64 `_019` + 65+ `_024` |
| Poverty | B17001A–G: income below poverty level `_002` (= male `_004`–`_016` + female `_018`–`_030`) | total population (B01001 `_002` / `_017`) |


## MOE

- **Sum of estimates:** MOE = √(Σ MOE²)
- **Proportion p = N/D:** MOE = (1/D) × √(MOE_N² − p² × MOE_D²). If the term under the square root is negative, use + instead of − (Census Bureau guidance).

## Quintiles

- **Proportions are calculated for each race and sex within each ZCTA and year.** People of different races in the same ZCTA do not share the same SES.
- **Quintiles use one set of cut points for all races, sexes and years.** They are population-weighted, with one row per ZCTA × race × sex × year, and use covered ZCTA-years only. Q1 is the least deprived and Q5 the most deprived.

## Standard population (2020 Census, C2020BR-06 Table 2)

| Age | Weight |
|---|---|
| 10–14 | 0.073836 |
| 15–24 | 0.150903 |
| 25–34 | 0.153062 |
| 35–44 | 0.144013 |
| 45–54 | 0.139523 |
| 55–64 | 0.148193 |
| 65+ | 0.190471 |

## Files used in Stata

| File | Content |
|---|---|
| `acs_population_long.dta` | zip, year, age (10 ACS groups), sex, race, pop, moe |
| `acs_ses_race_sex_long.dta` | zip, year, race, sex_num, es_edu, moe_edu, pop_25, moe_25, es_unemp, moe_unemp, clf_16, moe_clf_16, es_pov, moe_pov, total_pop, total_moe |
| `census2020_std_weights.dta` | age_7, weight |
