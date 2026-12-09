# NVDRS validation - what I found

Notes from checking NVDRS state by state before linking to ACS (code in `1_01`–`1_06`). Only words and % here. No state-year NVDRS counts, because RAD is for national analyses and some state-years are small.

## Coverage

States joined NVDRS in different years, so the denominator has to change with coverage. Counting state-years as they appear in the RAD file and leaving Florida out, the table in `1_04` has 17 states in 2011, 27 in 2015, 32 in 2016, 37 in 2017, 41 in 2018 and all 49 states plus DC by 2020. These are lower than the counts CDC reports for NVDRS as a whole, which include Florida and count funded states rather than state-years actually present in the data. The jumps in deaths in 2015 and 2017 are new states, not more deaths.

I checked the coverage table against the data rather than against the CDC summaries alone (`1_05`, section 0): no state has deaths in a year before its first year in the table, so the population and the deaths cover the same state-years and nothing is dropped by the coverage merge.

Five states collected data in some counties only in some years - California, Illinois, Pennsylvania, Texas and Washington. Population is taken only for those counties (`1_04b_county_filter.do`).

For California 2017 the two CDC sources disagree. One lists Los Angeles, Riverside, San Francisco and Santa Clara; the other lists Los Angeles, Sacramento, Shasta and Siskiyou. The NVDRS records fit the second list, so I used it.

Two gaps in the file itself: New York 2019 is not in the RAD extract, and Hawaii has 2015, 2016 and 2019 only.

## Zip codes

Missing and unknown zips (99999, 88888, 0) are not random. South Carolina, Colorado, North Carolina, Ohio and Virginia have the highest %; in all other states it is below 3%.

South Carolina 2013 and 2014 hold most of all the missing zips in the data. After dropping them the counts for those two years are much lower than WISQARS. This is a recording problem, not fewer deaths.

Some zip prefixes are shared - 99 by Alaska and Washington, 20 by Maryland and DC. When filtering Alaska a large group of Washington residents came in, so city and county were checked for these. For DC I kept only residential zips; the others are PO boxes and federal buildings with no population in ACS.

Entry errors were first digits lost, swapped digits, wrong first or second digit, and missing digits. Each was checked against city and county before changing, and left alone if I was not sure (examples in S1 Methods). Separately, 42 zips were merged, split or redrawn between 2011 and 2020 (Bailey & Helmuth crosswalk).

The corrections themselves are linked to individual deaths, so they are not in this repository.

## NVDRS counts vs CDC WISQARS

Most state-years are within about ±3%. The differences come from my exclusions (zip, age, sex) and from WISQARS counting by state of injury while I use state of residence.

The bigger differences:

- South Carolina 2013–2014, from the missing zips above.
- Mississippi 2020, its first year, is much lower.
- New York is lower in some years.
- Pennsylvania is very low until the county filter is applied, then it is fine.

Connecticut is always a few % higher than WISQARS and I did not find one reason for it.

## Population vs real population

Two checks: ACS population for the covered area against WISQARS population, and for 2020 against the Census total minus 0–9 year olds.

ACS is mostly 0–4% lower, which is expected from a 5-year average. Washington 2020 is the other way round, with ACS higher than the Census-based number.

In a first version I took population only for zips with a suicide, and the rates came out much too high - all the deaths were counted but part of the population was missing. The final file has all zcta × age × sex × race strata in covered areas, most of them with 0 deaths.

Some deaths fall in strata where ACS gives a population of 0. These are small groups in small zctas, where the real population is not 0 but is too small for ACS to estimate. Population was imputed for these (mixed model by state) and state totals changed by less than 0.1%.

## Race

Race is taken from the individual race variables, and more than one race means multiracial. Hispanic people stay in their race group, because the ACS zcta tables by age and sex do not cross race with ethnicity.

Multiracial rates fall a lot over time. This is most likely about how multiracial is recorded rather than a real change.

NHPI and "other" are dropped - NHPI deaths are too few, and "other" was removed from NVDRS in 2015.

The % of deaths classified as undetermined is very different by race, about 29% in Black and about 7% in Asian decedents. This is why undetermined deaths are part of the outcome.
