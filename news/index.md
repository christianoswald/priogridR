# Changelog

## priogridR 0.9.7

- Match multi-column keys without mistaking distinct tuples for the same
  key in joins, comparisons, or panel completion.
- Ignore zero-weight neighbors in spatial lags, and return missing for
  cells without nonzero-weight neighbors. Clarify this in the spatial
  vignette.

## priogridR 0.9.6

- Reject reserved target ID names in crosswalks and infinite inputs in
  resolution comparisons.
- Keep distinct grouping keys separate even when labels contain
  separators.
- Stabilize row-standardized inverse-distance weights at large decay
  powers.
- Explain undetected partial target overlap and elapsed timestamp days.

## priogridR 0.9.5

- Reject malformed allocation weights on matched crosswalk rows and
  prevent coverage and comparison diagnostics from overwriting output
  columns.
- Reject infinite weights in grouped means.
- Add regression tests and clarify partial allocation, zero-base
  comparisons, and metadata-preserving export in the vignettes.

## priogridR 0.9.4

- Retain missing grouping keys in missingness summaries and reject
  collisions with summary column names.
- Reconcile shared column types before filling during variable-wise
  binding.
- Complete typed empty panels and validate fills without changing column
  types.
- Reject output column collisions in spatial lags and buffer summaries.
- Expand the reproducible workflows, grid foundations, and spatial
  vignettes.

## priogridR 0.9.3

- Preserve unordered factor labels when binding and reject incompatible
  ordered levels.
- Require explicit temporal keys for tables with conventional time
  columns.
- Reject join suffix collisions and group reference coverage without
  rescanning the input for every cell.
- Keep expected and structurally absent panel counts beyond the integer
  limit.
- Extend regression tests, raster integration checks, and worked
  vignette examples.

## priogridR 0.9.2

- Preserve stored grids in compatibility checks and report unverified
  comparisons.
- Validate raster layer dates against configured periods before
  alignment.
- Keep missing measurements, out-of-reference rows, and incomplete keys
  separate.
- Handle empty joins and compare categorical or infinite values safely.
- Rework vignette examples to show the effects of analytical choices.

## priogridR 0.9.1

### Documentation and examples

- Reworked the getting-started vignette around a complete,
  domain-specific PRIO-GRID workflow and removed the unrelated `mtcars`
  example.
- Improved mapping examples with denser synthetic data, meaningful
  legends, explicit zero-versus-missing-value guidance, and consistent
  presentation.
- Corrected incomplete or potentially misleading raster, NetCDF, point,
  vector, table, and output examples.
- Added more informative fractional-crosswalk and neighborhood
  illustrations and integrated the metadata and diagnostic functions
  into the conversion documentation.
- Made self-contained examples executable where practical and
  standardized vignette descriptions, terminology, output display, and
  cross-references.

## priogridR 0.9.0

### Metadata and diagnostics

- Added
  [`pg_metadata()`](https://christianoswald.github.io/priogridR/reference/pg_metadata.md)
  with a stable schema for grid, temporal, variable, transformation, and
  provenance information.
- Added
  [`pg_describe()`](https://christianoswald.github.io/priogridR/reference/pg_describe.md)
  for concise dataset structure, key, balance, and missingness
  diagnostics.
- Added
  [`pg_coverage()`](https://christianoswald.github.io/priogridR/reference/pg_coverage.md)
  to distinguish present observations, observed missing values,
  structurally absent cell-periods, and keys outside a reference.
- Added
  [`pg_missingness()`](https://christianoswald.github.io/priogridR/reference/pg_missingness.md)
  for variable-, cell-, time-, and group-level summaries among observed
  rows.

### Safe combination and comparison

- Added
  [`pg_assert_compatible()`](https://christianoswald.github.io/priogridR/reference/pg_assert_compatible.md)
  for grid, CRS, temporal, key-type, and duplicate-key checks across
  objects.
- Added
  [`pg_bind()`](https://christianoswald.github.io/priogridR/reference/pg_bind.md)
  for conservative row-wise and variable-wise combination of compatible
  PRIO-GRID data.
- Added
  [`pg_compare()`](https://christianoswald.github.io/priogridR/reference/pg_compare.md)
  for configuration, key, missingness, type, and value comparisons with
  explicit numeric tolerance.

### Documentation and quality

- Added an end-to-end reproducible-workflows vignette connecting
  conversion, metadata, diagnostics, compatibility checks, combination,
  comparison, and export.
- Added focused tests for empty, missing, duplicated, incompatible,
  partially covered, and conflicting inputs.
- Updated the function inventory, pkgdown navigation, README, citations,
  and JOSS paper draft for the new reproducibility layer.

## priogridR 0.8.1

### Reliability and validation

- Distinguished structurally empty cells from observed groups whose
  source values are all missing: meaningful empty counts and sums remain
  zero, while all-missing observed groups now return `NA`.
- Retained missing values in explicit grouping columns instead of
  silently dropping those observations.
- Added validation for missing coordinate reference systems, empty or
  invalid vector geometries, zero-area polygons, duplicate cell-period
  raster keys, and dates outside the configured PRIO-GRID intervals.
- Converted malformed character dates into clear package validation
  errors instead of exposing platform-dependent base R `charToDate()`
  failures.
- Preserved group-column types in empty conversion results and ignored
  zero-area polygon intersections.

### Tests and documentation

- Expanded tests for time normalization and interval boundaries, input
  readers, grouping and missing-value semantics, output paths,
  structured results, table and raster writers, geometry validation, and
  raster construction.
- Expanded the conversion and output vignettes with explicit
  missing-value, temporal-boundary, CRS, and output-format guidance.
- Added the reproducible `priogridR` hex sticker and removed the
  external Codecov workflow and badge while retaining the full test
  suite in R CMD check.

## priogridR 0.8.0

### New functionality

- Added
  [`pg_aggregate()`](https://christianoswald.github.io/priogridR/reference/pg_aggregate.md)
  for explicit grouped summaries and weighted means.
- Added
  [`pg_crosswalk()`](https://christianoswald.github.io/priogridR/reference/pg_crosswalk.md)
  for fractional, largest-overlap, and centroid assignment between
  PRIO-GRID cells and user-supplied polygons.
- Added
  [`pg_area_weight()`](https://christianoswald.github.io/priogridR/reference/pg_area_weight.md)
  for transferring extensive totals and intensive values with explicit,
  type-appropriate weights and coverage diagnostics.
- Added
  [`pg_to_country()`](https://christianoswald.github.io/priogridR/reference/pg_to_country.md)
  as a boundary-explicit country aggregation wrapper.
- Added
  [`pg_change_resolution()`](https://christianoswald.github.io/priogridR/reference/pg_change_resolution.md)
  for transferring extensive and intensive variables between configured
  grids.
- Added
  [`pg_compare_resolutions()`](https://christianoswald.github.io/priogridR/reference/pg_compare_resolutions.md)
  for cell-level differences and summary diagnostics across alternative
  representations.

### Documentation and quality

- Added a cross-level aggregation vignette and executable examples for
  every new function.
- Added synthetic tests for overlap fractions, discrete assignment,
  empty and unmatched geometries, mass preservation, intensive-variable
  weighting, missing-data coverage, resolution changes, and comparison
  diagnostics.
- Changed the author-role ordering in `DESCRIPTION` so pkgdown presents
  “Author, maintainer”.

## priogridR 0.7.0

### New functionality

- Added
  [`pg_temporal_lag()`](https://christianoswald.github.io/priogridR/reference/pg_temporal_lag.md)
  and
  [`pg_temporal_lead()`](https://christianoswald.github.io/priogridR/reference/pg_temporal_lead.md)
  for row-based shifts within cells and optional additional groups.
- Added
  [`pg_temporal_change()`](https://christianoswald.github.io/priogridR/reference/pg_temporal_change.md)
  for differences, percentage changes, and log differences over
  configurable lags.
- Added
  [`pg_rolling_summary()`](https://christianoswald.github.io/priogridR/reference/pg_rolling_summary.md)
  for trailing, centered, and forward rolling windows with explicit
  missing-value and minimum-observation rules.
- Added
  [`pg_time_since()`](https://christianoswald.github.io/priogridR/reference/pg_time_since.md)
  for periods or days since the most recent event.

### Documentation and quality

- Added a temporal-utilities vignette and focused tests for ordering,
  cell and group isolation, missing values, event resets, duplicate
  keys, and invalid arguments.
- Documented that shifts and windows are row based and that users should
  call
  [`pg_complete_panel()`](https://christianoswald.github.io/priogridR/reference/pg_complete_panel.md)
  first when calculations require calendar-complete periods.

### Development infrastructure

- Started the development cycle following the 0.6.0 release.
- Expanded offline tests for raster, NetCDF, vector, and geographically
  indexed table conversion, including geometry, temporal, return-type,
  and validation cases.
- Decoupled converter unit tests from `priogrid`’s process-global
  working directory cache while retaining explicit compatibility checks
  for the upstream transformation API. This keeps tests portable under
  `R CMD check` and coverage instrumentation.
- Standardized GitHub Actions on `actions/checkout@v6` and narrowed
  read-only workflow permissions.
- Kept the R-devel check visible but temporarily non-blocking while the
  upstream `terra` package adapts to R-devel’s changed
  [`median()`](https://rdrr.io/r/stats/median.html) generic; it should
  become mandatory again once upstream compatibility is restored.

### Breaking changes

- Removed the unused bundled `priogrid` data object. Use
  [`pg_geometry()`](https://christianoswald.github.io/priogridR/reference/pg_geometry.md)
  for configured cell polygons or centre points and the official
  `priogrid` package for official PRIO-GRID data and metadata.

### Documentation

- Expanded the JOSS paper draft with state-of-the-field,
  software-design, research-impact, and AI-usage-disclosure sections.

## priogridR 0.6.0

### New functionality

- Added
  [`pg_neighbor_table()`](https://christianoswald.github.io/priogridR/reference/pg_neighbor_table.md)
  for reusable queen, rook, distance-band, and k-nearest-neighbor
  definitions.
- Added
  [`pg_weights()`](https://christianoswald.github.io/priogridR/reference/pg_weights.md)
  for binary and inverse-distance spatial weights with optional row
  standardization.
- Added
  [`pg_spatial_lag()`](https://christianoswald.github.io/priogridR/reference/pg_spatial_lag.md)
  for cell-level and cell-period spatial lags without leakage across
  temporal groups.
- Added
  [`pg_distance()`](https://christianoswald.github.io/priogridR/reference/pg_distance.md)
  and
  [`pg_nearest()`](https://christianoswald.github.io/priogridR/reference/pg_nearest.md)
  for cell-centre distance and nearest neighbor workflows.
- Added
  [`pg_buffer_summary()`](https://christianoswald.github.io/priogridR/reference/pg_buffer_summary.md)
  for cell-level summaries within explicitly defined distance buffers.

### Documentation and quality

- Added a spatial-context vignette with end-to-end examples.
- Added tests for contiguity, antimeridian behavior, candidate
  restrictions, distance calculations, weight construction, temporal
  isolation, missing values, buffer summaries, and input validation.
- Linked the README license badge to the bundled license to avoid
  dependence on an external license page during URL checks.

## priogridR 0.5.1

### Documentation

- Added executable reference examples for the point, vector, and table
  converters, project paths, and result writing.
- Added guarded interactive examples for raster and NetCDF conversion,
  whose execution requires a configured `priogrid` working directory.
- Added focused vignettes for grid identifiers and neighborhoods, and
  for structured results, output, project paths, and visualization.
- Ensured that every public function has a reference example and that
  every public function group has focused vignette coverage.

## priogridR 0.5.0

### New functionality

- Added
  [`pg_id_from_coords()`](https://christianoswald.github.io/priogridR/reference/pg_id_from_coords.md)
  and
  [`pg_coords_from_id()`](https://christianoswald.github.io/priogridR/reference/pg_coords_from_id.md)
  for converting between coordinates and configured PRIO-GRID cell
  identifiers.
- Added
  [`pg_geometry()`](https://christianoswald.github.io/priogridR/reference/pg_geometry.md)
  for creating polygon or centre-point geometries.
- Added
  [`pg_validate_data()`](https://christianoswald.github.io/priogridR/reference/pg_validate_data.md)
  for checking identifiers, panel keys, duplicates, and completeness.
- Added
  [`pg_complete_panel()`](https://christianoswald.github.io/priogridR/reference/pg_complete_panel.md)
  for explicitly completing cells and cell-time combinations.
- Added
  [`pg_join()`](https://christianoswald.github.io/priogridR/reference/pg_join.md)
  for relationship-checked joins that guard against accidental
  many-to-many expansion.
- Added
  [`pg_plot()`](https://christianoswald.github.io/priogridR/reference/pg_plot.md)
  for quickly mapping cell-level variables.

### Improvements

- Added a grid-foundations vignette and comprehensive tests for the new
  API.
- Extended the function inventory and pkgdown reference organization.

## priogridR 0.4.1

### Improvements

- Made the raster and NetCDF vignettes portable across local, GitHub
  Actions, and CRAN build environments by avoiding changes to persistent
  `priogrid` configuration during rendering.

## priogridR 0.4.0

### Breaking changes

- Standardized the public API on the `pg_` prefix and snake case.
- Renamed `create_pg_indices()` to
  [`pg_create_indices()`](https://christianoswald.github.io/priogridR/reference/pg_create_indices.md).
- Renamed `pgneighbors()` to
  [`pg_neighbors()`](https://christianoswald.github.io/priogridR/reference/pg_neighbors.md).
- Renamed `pgtheme()` to
  [`pg_theme()`](https://christianoswald.github.io/priogridR/reference/pg_theme.md).
- Renamed `write_pg_result()` to
  [`pg_write_result()`](https://christianoswald.github.io/priogridR/reference/pg_write_result.md).

### New functionality

- Added converters for raster, vector, point-event, NetCDF, and
  geographically indexed tabular data.
- Added configurable temporal aggregation through PRIO-GRID
  configuration objects.
- Added structured conversion results and output helpers.
- Added tests, vignettes, continuous integration, and publication
  scaffolding.
- Added focused workflow vignettes for every `pg_from_*()` converter.

### Improvements

- Corrected polar behavior in neighborhood lookup while retaining
  optional longitudinal wrapping.
- Added validation for grid dimensions and function arguments.
- Added metric/geodesic handling for polygon areas and line lengths.
- Made raster and NetCDF vignettes self-contained by using temporary
  PRIO-GRID working directories during rendering.
- Improved documentation and package organization for eventual CRAN and
  JOSS submission.
