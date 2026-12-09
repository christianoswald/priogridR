# Converting raster data

``` r

library(priogridR)
```

[`pg_from_raster()`](https://christianoswald.github.io/priogridR/reference/pg_from_raster.md)
accepts a
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
or one or more raster-file paths. It aligns the source to a configured
PRIO-GRID and can return a raster, a cell-level table, or both.

Raster transformation uses the working directory managed by `priogrid`.
In a real project, configure a persistent location once with, for
example, the following code before running the conversion examples:

``` r

priogrid::pg_set_rawfolder("data/priogrid")
```

The conversion chunks are not evaluated while the vignette is built
because the working directory is a persistent, user-specific setting.

## A small raster example

``` r

config <- priogrid::pg_config(
  nrow = 18,
  ncol = 36,
  temporal_resolution = "1 year",
  start_date = as.Date("2020-12-31"),
  end_date = as.Date("2021-12-31"),
  verbose = FALSE
)

fixture <- new.env()
sys.source(system.file("examples", "raster-fixture.R", package = "priogridR"),
           envir = fixture)
temperature <- fixture$pg_example_raster()
```

Convert the raster and request tabular output. In an aligned, nested
grid like this one, a manual 2-by-2 mean is a useful check on the
conversion. Run this example locally in a fresh R process with a
configured temporary working directory if you do not want to change your
project settings.

``` r

temperature_pg <- pg_from_raster(
  x = temperature,
  variable = "temperature",
  aggregation = "mean",
  return = "data",
  config = config
)

head(temperature_pg)
centres <- pg_coords_from_id(temperature_pg$pgid, config = config)
expected <- 2.5 + 10 * (centres$xcoord > 0)
stopifnot(nrow(temperature_pg) == 648L,
          isTRUE(all.equal(temperature_pg$temperature, expected,
                           tolerance = 1e-6)))
```

## Choosing an aggregation rule

Each target cell averages source values 1, 2, 3, and 4, with 10 added to
each value in the east. The expected means are 2.5 and 12.5. The real
raster integration test uses this same fixture.

The source raster above has four times as many cells as the target grid,
so the conversion genuinely aggregates a finer surface rather than
simply renaming already aligned cells.

Available rules are `sum`, `mean`, `min`, `max`, `median`, and `modal`.
Choose the rule based on the variable’s meaning:

- use `mean` for continuous surfaces such as temperature;
- use `sum` for quantities that should accumulate across source cells;
- use `modal` for categorical rasters; and
- use minima, maxima, or medians only when those summaries answer the
  research question.

`sum` is appropriate only when source-cell values are additive
quantities. Summing a density, rate, or per-area measurement generally
does not produce a meaningful target-cell value, and unequal source-cell
areas may require an explicit area-weighted workflow.

When the source raster is coarser than the target grid, `disagg_method`
controls interpolation. Nearest-neighbor interpolation is appropriate
for categories. Bilinear or cubic interpolation may suit a continuous
surface, but both introduce values that were not directly observed and
should be treated as analytical choices.

## Multiple layers and time

Multi-layer rasters require one date or year per layer unless dates are
handled by
[`pg_from_netcdf()`](https://christianoswald.github.io/priogridR/reference/pg_from_netcdf.md).
Dates are mapped to configured interval ends. Aggregate layers before
conversion if multiple layers belong to one interval.

``` r

temperature_series <- c(temperature, temperature + 1)

temperature_time <- pg_from_raster(
  x = temperature_series,
  variable = "temperature",
  aggregation = "mean",
  time = c(2020, 2021),
  config = config
)

head(temperature_time)
```

Use `layer` to select a subset before conversion and `na_values` to
translate source sentinel values, such as `-9999`, to `NA`.

## Return and write results

``` r

result <- pg_from_raster(
  x = temperature,
  variable = "temperature",
  aggregation = "mean",
  return = "result",
  config = config
)

result
```

``` r

pg_write_result(result, "temperature.csv")
pg_write_result(result, "temperature.tif")
```

For NetCDF variables and automatic layer-time extraction, see
[`vignette("pg_from_netcdf", package = "priogridR")`](https://christianoswald.github.io/priogridR/articles/pg_from_netcdf.md).
