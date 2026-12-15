# Reproducible PRIO-GRID workflows

`priogridR` keeps data conversion, quality assessment, combination, and
export in one explicit workflow. This vignette uses small offline data
so that every step can run during package checks.

## Construct two cell-period datasets

The first source has one observed missing value and several structurally
absent cell-periods. These are different conditions and should not be
treated as interchangeable.

``` r

climate <- data.frame(
  pgid = c(1, 2, 1, 2),
  year = c(2020, 2020, 2021, 2021),
  temperature = c(21, NA, 22, 20)
)

population <- data.frame(
  pgid = c(1, 2, 1, 2),
  year = c(2020, 2020, 2021, 2021),
  population = c(100, 80, 103, 82)
)
```

## Inspect metadata and structure

[`pg_metadata()`](https://christianoswald.github.io/priogridR/reference/pg_metadata.md)
reports only information that is stored in or supplied with an object.
It does not invent source provenance for an ordinary data frame.

``` r

pg_metadata(climate, config = config, time = "year")
#> <pg_metadata>
#>   Object: data.frame
#>   Grid: 2 x 3 (6 cells)
#>   Variables: temperature
#>   Time: year (2 periods)
pg_describe(climate, time = "year", config = config)
#> <pg_description>
#>   Rows: 4; cells: 2; periods: 2
#>   Variables: 1; duplicate keys: 0
#>   Balanced over observed domain: yes
```

## Separate coverage from missingness

Coverage uses the six configured cells and two requested years as its
explicit reference. Add one missing-value row outside the requested
years and one row without a cell ID to see why the two summaries can
differ.

``` r

audit_input <- rbind(climate, data.frame(
  pgid = c(1, NA_real_), year = c(2019, 2020), temperature = NA_real_
))
pg_coverage(
  audit_input,
  time = "year",
  variables = "temperature",
  config = config,
  reference_time = 2020:2021
)
#>   n_expected n_present n_structurally_absent n_outside_reference
#> 1         12         4                     8                   1
#>   n_incomplete_keys n_observed_missing coverage_share
#> 1                 1                  1      0.3333333

pg_missingness(audit_input, variables = "temperature", time = "year")
#>      variable n_observed n_missing n_non_missing missing_share
#> 1 temperature          6         3             3           0.5
```

The coverage summary separates absent reference keys, missing
measurements on observed reference rows, rows outside the reference, and
incomplete keys. The missingness summary counts missing measurements
across the supplied rows.

An absent row does not imply a measured zero. Use
[`pg_complete_panel()`](https://christianoswald.github.io/priogridR/reference/pg_complete_panel.md)
only when a complete panel is substantively required, and provide `fill`
values only for variables with meaningful structural zeros.

## Check compatibility and combine sources

[`pg_assert_compatible()`](https://christianoswald.github.io/priogridR/reference/pg_assert_compatible.md)
checks grid, CRS, temporal, and key definitions.
[`pg_bind()`](https://christianoswald.github.io/priogridR/reference/pg_bind.md)
applies these safeguards before joining variables.

First, check how the comparison behaves if the two sources declare
different grids. Matching cell numbers alone is not enough:

``` r

other_grid <- priogrid::pg_config(nrow = 3, ncol = 3, verbose = FALSE)
pg_compare(climate, population, time = "year",
           config_x = config, config_y = other_grid)$compatibility_error
#> [1] "Grid definitions differ between object 1 and object 2."
```

Without stored or supplied grid definitions, the comparison can still
match keys, but compatibility is **unverified**, not confirmed.

``` r

unverified <- pg_compare(climate, population, time = "year")
unverified$compatible
#> [1] NA
unverified$compatibility_error
#> [1] "Grid compatibility cannot be established; comparisons are by supplied keys only."
```

For these fixtures, both source tables were actually constructed for the
same grid. Supply that known configuration below. For real data on
different grids, regrid first; do not make a check pass by relabeling
the grid.

``` r

pg_assert_compatible(
  climate,
  population,
  config = config,
  time = "year"
)

analysis_data <- pg_bind(
  climate,
  population,
  along = "variables",
  config = config,
  time = "year"
)
analysis_data
#>   pgid year temperature population
#> 1    1 2020          21        100
#> 2    2 2020          NA         80
#> 3    1 2021          22        103
#> 4    2 2021          20         82
```

Row-wise binding is also supported. Duplicate keys and conflicting
values fail by default; `conflict = "first"` or `"last"` must be
requested explicitly.

For a partially overlapping pair, an integer reading can safely widen to
double. An unknown source label remains a separate group in the audit.

``` r

left <- data.frame(pgid = 1:2, reading = c(2L, NA_integer_),
                   source = c("survey", NA_character_))
right <- data.frame(pgid = 2:3, reading = c(NA_real_, 3.5))
partial <- pg_bind(left, right, along = "variables", config = config)
partial
#>   pgid source reading
#> 1    1 survey     2.0
#> 2    2   <NA>      NA
#> 3    3   <NA>     3.5
typeof(partial$reading)
#> [1] "double"
grouped <- pg_missingness(partial, "reading", group_columns = "source",
                          by = "group")
overall <- pg_missingness(partial, "reading")
grouped
#>   source variable n_observed n_missing n_non_missing missing_share
#> 1 survey  reading          1         0             1           0.0
#> 2   <NA>  reading          2         1             1           0.5
stopifnot(sum(grouped$n_observed) == overall$n_observed,
          sum(grouped$n_missing) == overall$n_missing)
```

## Compare versions

[`pg_compare()`](https://christianoswald.github.io/priogridR/reference/pg_compare.md)
distinguishes keys found in only one dataset, paired missing values,
one-sided missing values, and unequal observed values.

``` r

revised <- climate
revised$temperature[revised$pgid == 1 & revised$year == 2021] <- 22.25

comparison <- pg_compare(
  climate,
  revised,
  time = "year",
  variables = "temperature",
  config_x = config,
  config_y = config
)
comparison
#> <pg_comparison>
#>   Compatible: yes
#>   Keys: 4 shared; 0 x-only; 0 y-only
#>   Variables compared: 1
comparison$variables
#>      variable class_x class_y n_shared_keys n_equal n_unequal n_paired_missing
#> 1 temperature numeric numeric             4       2         1                1
#>   n_one_sided_missing mean_difference max_abs_difference
#> 1                   0     -0.08333333               0.25
```

## Apply existing utilities and export

The checked result remains an ordinary data frame and can be passed
directly to temporal, spatial, plotting, and output functions.

``` r

analysis_data <- pg_temporal_lag(
  analysis_data,
  value = "temperature",
  time = "year",
  config = config
)

output_file <- file.path(tempdir(), "analysis-data.rds")
pg_write_result(analysis_data, output_file, overwrite = TRUE)
metadata_file <- file.path(tempdir(), "analysis-data-metadata.rds")
metadata <- pg_metadata(analysis_data, config = config, time = "year")
metadata$provenance$inputs <- c(climate = "synthetic-v1", population = "synthetic-v1")
metadata$provenance$transformations <- c("Bind on pgid and year", "Within-cell row lag")
saveRDS(metadata, metadata_file)

stopifnot(
  identical(readRDS(output_file), analysis_data),
  identical(readRDS(metadata_file), metadata)
)
readRDS(metadata_file)
#> <pg_metadata>
#>   Object: data.frame
#>   Grid: 2 x 3 (6 cells)
#>   Variables: temperature, population, temperature_lag1
#>   Time: year (2 periods)
```

For a reproducible analysis, record the input data release, grid
configuration, variable semantics, transformations, and package version
alongside the result.
[`pg_metadata()`](https://christianoswald.github.io/priogridR/reference/pg_metadata.md)
provides a common schema for this information, but it cannot recover
provenance that was never recorded.
