# priogridR

`priogridR` provides a consistent interface for working with PRIO-GRID
data. It combines grid utilities with general converters that transfer
raster, vector, point-event, NetCDF, and geographically indexed tabular
data to a configurable PRIO-GRID. It also supports coordinate lookup,
geometry creation, spatial neighborhoods, weights, spatial and temporal
lags, rolling summaries, temporal changes, event timing, distances,
buffer summaries, spatial crosswalks, area-weighted aggregation,
resolution changes, metadata, coverage and missingness diagnostics,
compatibility checks, safe dataset combination and comparison, panel
validation and completion, safe joins, and rapid mapping.

The package builds on the official
[`priogrid`](https://prio-data.github.io/priogrid/) package for grid
definitions and raster transformations.

## Installation

The package is under active development and is not yet available from
CRAN. Install the development version from GitHub with:

``` r

# install.packages("pak")
pak::pak("christianoswald/priogridR")
```

## Public interface

All user-facing functions begin with `pg_` and use snake case:

- [`pg_from_raster()`](https://christianoswald.github.io/priogridR/reference/pg_from_raster.md)
  converts raster layers.
- [`pg_from_vector()`](https://christianoswald.github.io/priogridR/reference/pg_from_vector.md)
  converts point, line, or polygon features.
- [`pg_from_points()`](https://christianoswald.github.io/priogridR/reference/pg_from_points.md)
  is a convenience wrapper for event or coordinate data.
- [`pg_from_netcdf()`](https://christianoswald.github.io/priogridR/reference/pg_from_netcdf.md)
  converts NetCDF variables and layers.
- [`pg_from_table()`](https://christianoswald.github.io/priogridR/reference/pg_from_table.md)
  transfers geographically indexed tabular data.
- [`pg_create_indices()`](https://christianoswald.github.io/priogridR/reference/pg_create_indices.md)
  creates PRIO-GRID identifier matrices.
- [`pg_id_from_coords()`](https://christianoswald.github.io/priogridR/reference/pg_id_from_coords.md)
  and
  [`pg_coords_from_id()`](https://christianoswald.github.io/priogridR/reference/pg_coords_from_id.md)
  convert between locations and cell identifiers.
- [`pg_geometry()`](https://christianoswald.github.io/priogridR/reference/pg_geometry.md)
  creates cell polygons or centre points.
- [`pg_neighbors()`](https://christianoswald.github.io/priogridR/reference/pg_neighbors.md)
  returns first-order neighboring cells.
- [`pg_neighbor_table()`](https://christianoswald.github.io/priogridR/reference/pg_neighbor_table.md)
  creates reusable contiguity, distance-band, or nearest-neighbor
  relationships.
- [`pg_weights()`](https://christianoswald.github.io/priogridR/reference/pg_weights.md)
  constructs binary or inverse-distance spatial weights.
- [`pg_spatial_lag()`](https://christianoswald.github.io/priogridR/reference/pg_spatial_lag.md)
  calculates weighted neighboring-cell values.
- [`pg_temporal_lag()`](https://christianoswald.github.io/priogridR/reference/pg_temporal_lag.md)
  and
  [`pg_temporal_lead()`](https://christianoswald.github.io/priogridR/reference/pg_temporal_lead.md)
  shift observations within cells.
- [`pg_temporal_change()`](https://christianoswald.github.io/priogridR/reference/pg_temporal_change.md)
  calculates differences, percentage changes, or log differences.
- [`pg_rolling_summary()`](https://christianoswald.github.io/priogridR/reference/pg_rolling_summary.md)
  calculates explicitly aligned within-cell windows.
- [`pg_time_since()`](https://christianoswald.github.io/priogridR/reference/pg_time_since.md)
  measures periods or days since the latest event.
- [`pg_aggregate()`](https://christianoswald.github.io/priogridR/reference/pg_aggregate.md)
  creates explicit grouped summaries.
- [`pg_crosswalk()`](https://christianoswald.github.io/priogridR/reference/pg_crosswalk.md)
  constructs cell-to-polygon overlap tables.
- [`pg_area_weight()`](https://christianoswald.github.io/priogridR/reference/pg_area_weight.md)
  transfers extensive or intensive values using type-appropriate
  weights.
- [`pg_to_country()`](https://christianoswald.github.io/priogridR/reference/pg_to_country.md)
  aggregates cells to user-supplied country boundaries.
- [`pg_change_resolution()`](https://christianoswald.github.io/priogridR/reference/pg_change_resolution.md)
  transfers values between configured grids.
- [`pg_compare_resolutions()`](https://christianoswald.github.io/priogridR/reference/pg_compare_resolutions.md)
  reports differences, coverage, and agreement.
- [`pg_metadata()`](https://christianoswald.github.io/priogridR/reference/pg_metadata.md)
  and
  [`pg_describe()`](https://christianoswald.github.io/priogridR/reference/pg_describe.md)
  inspect provenance and data structure.
- [`pg_coverage()`](https://christianoswald.github.io/priogridR/reference/pg_coverage.md)
  and
  [`pg_missingness()`](https://christianoswald.github.io/priogridR/reference/pg_missingness.md)
  keep structural absence separate from missing values in observed rows.
- [`pg_assert_compatible()`](https://christianoswald.github.io/priogridR/reference/pg_assert_compatible.md)
  checks whether datasets can be safely combined.
- [`pg_bind()`](https://christianoswald.github.io/priogridR/reference/pg_bind.md)
  combines compatible datasets across rows or variables.
- [`pg_compare()`](https://christianoswald.github.io/priogridR/reference/pg_compare.md)
  compares keys, coverage, missingness, types, and values.
- [`pg_distance()`](https://christianoswald.github.io/priogridR/reference/pg_distance.md),
  [`pg_buffer_summary()`](https://christianoswald.github.io/priogridR/reference/pg_buffer_summary.md),
  and
  [`pg_nearest()`](https://christianoswald.github.io/priogridR/reference/pg_nearest.md)
  support common spatial-context workflows.
- [`pg_validate_data()`](https://christianoswald.github.io/priogridR/reference/pg_validate_data.md)
  checks cell and panel structure.
- [`pg_complete_panel()`](https://christianoswald.github.io/priogridR/reference/pg_complete_panel.md)
  creates complete cell or cell-time panels.
- [`pg_join()`](https://christianoswald.github.io/priogridR/reference/pg_join.md)
  performs relationship-checked joins.
- [`pg_plot()`](https://christianoswald.github.io/priogridR/reference/pg_plot.md)
  maps cell-level variables.
- [`pg_paths()`](https://christianoswald.github.io/priogridR/reference/pg_paths.md)
  constructs reproducible project paths.
- [`pg_theme()`](https://christianoswald.github.io/priogridR/reference/pg_theme.md)
  supplies a map-oriented ggplot2 theme.
- [`pg_write_result()`](https://christianoswald.github.io/priogridR/reference/pg_write_result.md)
  writes conversion outputs.

## Example

``` r

library(priogridR)

pg_create_indices(nrow = 3, ncol = 3)
```

``` R
##      [,1] [,2] [,3]
## [1,]    7    8    9
## [2,]    4    5    6
## [3,]    1    2    3
```

``` r

pg_neighbors(5, nrow = 3, ncol = 3)
```

``` R
## [1] 7 8 9 4 6 1 2 3
```

Point-event data can be aggregated using the temporal and spatial
settings in a PRIO-GRID configuration:

``` r

events <- data.frame(
  longitude = c(10, 10.1, 20),
  latitude = c(50, 50.1, 60),
  event_date = as.Date(c("2020-01-01", "2020-03-01", "2021-06-01"))
)

config <- priogrid::pg_config(
  temporal_resolution = "1 year",
  start_date = as.Date("2020-12-31"),
  end_date = as.Date("2021-12-31")
)

event_counts <- pg_from_points(
  x = events,
  variable = "event_count",
  longitude = "longitude",
  latitude = "latitude",
  aggregation = "count",
  time_column = "event_date",
  config = config
)
```

See
[`vignette("getting-started", package = "priogridR")`](https://christianoswald.github.io/priogridR/articles/getting-started.md)
and
[`vignette("conversion-workflows", package = "priogridR")`](https://christianoswald.github.io/priogridR/articles/conversion-workflows.md)
for an introduction and a guide to choosing a converter. The package
website also provides a focused article for every `pg_from_*()`
function.

Cross-level workflows deliberately require researchers to identify
variables as extensive totals or intensive rates. Country aggregation
also requires explicitly supplied boundaries, keeping the territorial
definition and date visible in the analysis. See
[`vignette("cross-level-workflows", package = "priogridR")`](https://christianoswald.github.io/priogridR/articles/cross-level-workflows.md).

The reproducibility tools can be used as a compact quality-control
sequence:

``` r

config <- priogrid::pg_config(nrow = 2, ncol = 3, verbose = FALSE)
x <- data.frame(
  pgid = c(1, 2, 1),
  year = c(2020, 2020, 2021),
  value = c(1, NA, 3)
)

pg_describe(x, time = "year", config = config)
```

``` R
## <pg_description>
##   Rows: 3; cells: 2; periods: 2
##   Variables: 1; duplicate keys: 0
##   Balanced over observed domain: no
```

``` r

pg_coverage(x, time = "year", config = config, reference_time = 2020:2021)
```

``` R
##   n_expected n_present n_structurally_absent n_outside_reference
## 1         12         3                     9                   0
##   n_incomplete_keys n_observed_missing coverage_share
## 1                 0                  1           0.25
```

``` r

pg_missingness(x, variables = "value", time = "year")
```

``` R
##   variable n_observed n_missing n_non_missing missing_share
## 1    value          3         1             2     0.3333333
```

See
[`vignette("reproducible-workflows", package = "priogridR")`](https://christianoswald.github.io/priogridR/articles/reproducible-workflows.md)
for an end-to-end workflow covering metadata, diagnostics,
compatibility, safe combination, comparison, and export.

## Package direction

Future convenience functions will build on the same principles:
reproducible inputs, explicit spatial and temporal configurations,
transparent transformations, and outputs that fit ordinary R workflows.
The aim is to reduce recurring data-management and spatial-processing
work for PRIO-GRID users while keeping aggregation rules, missing-data
decisions, neighborhood definitions, and other analytical choices
visible and under the researcher’s control.

Development will continue to complement the official
[`priogrid`](https://prio-data.github.io/priogrid/) package rather than
duplicate its data-access, configuration, metadata, and citation
infrastructure.

## AI-assisted development

This package has been developed with assistance from OpenAI’s ChatGPT
and Codex. AI tools have been used to support code drafting and
refactoring, test development, documentation, troubleshooting,
literature review, and discussion of package design.

All substantive design decisions, review of generated material, package
testing, and responsibility for the correctness and maintenance of
`priogridR` remain with the package author. AI-assisted contributions
are reviewed and validated through the package’s test suite, examples,
vignettes, continuous-integration workflows, and `R CMD check` before
release.

## Scope and attribution

`priogridR` is an independent community package. It is not affiliated
with or endorsed by the Peace Research Institute Oslo (PRIO) or the
developers of the official `priogrid` package.

`priogridR` does not redistribute official PRIO-GRID variables. Grid
definitions, official variables, and metadata remain available through
the official [`priogrid`](https://prio-data.github.io/priogrid/)
package. Data accessed, converted, or analyzed with `priogridR` remain
subject to their original providers’ licenses, documentation, citation
requirements, and terms of use.

Users should cite the original PRIO-GRID publication and all underlying
data sources relevant to their analyses. The citation and licensing
information provided by the official `priogrid` package remains
authoritative for official PRIO-GRID variables and source datasets.

## Contributing

Bug reports, feature requests, documentation improvements, and code
contributions are welcome. See `CONTRIBUTING.md` and
`CODE_OF_CONDUCT.md`.

## License

`priogridR` is licensed under GPL (\>= 3).
