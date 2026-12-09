# Converting NetCDF data

``` r

library(priogridR)
```

[`pg_from_netcdf()`](https://christianoswald.github.io/priogridR/reference/pg_from_netcdf.md)
accepts a NetCDF path or an already opened
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html).
It can select a NetCDF subdataset, choose layers, recover raster time
metadata, replace sentinel values, and then use the same alignment
workflow as
[`pg_from_raster()`](https://christianoswald.github.io/priogridR/reference/pg_from_raster.md).

The underlying raster transformation requires a `priogrid` working
directory. Configure a persistent project location before running the
conversion examples:

``` r

priogrid::pg_set_rawfolder("data/priogrid")
```

The conversion chunks are not evaluated while the vignette is built
because the working directory is a persistent, user-specific setting.

## An in-memory example

Using a `SpatRaster` makes this example independent of platform-specific
NetCDF drivers while exercising the complete conversion path.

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
first_layer <- fixture$pg_example_raster()
precipitation <- c(first_layer, first_layer + 20)
```

Supply explicit dates when the object does not contain reliable time
metadata:

``` r

precipitation_pg <- pg_from_netcdf(
  x = precipitation,
  variable = "precipitation",
  aggregation = "mean",
  time = c(2020, 2021),
  config = config
)

head(precipitation_pg)
```

## Reading a NetCDF file

To try file-based conversion offline, run this optional example in a
fresh R session with a temporary `priogrid` working directory. Creating
this fixture requires NetCDF write support and the `ncdf4` package. This
example is not run during the documentation build.

``` r

raw_dir <- tempfile("priogrid-netcdf-")
dir.create(raw_dir)
priogrid::pg_set_rawfolder(raw_dir)
dates <- as.Date(c("2020-12-31", "2021-12-31"))
terra::time(precipitation) <- dates
nc_file <- file.path(raw_dir, "precipitation.nc")
terra::writeCDF(precipitation, nc_file, varname = "precipitation")
terra::time(terra::rast(nc_file))

inferred <- pg_from_netcdf(nc_file, "precipitation", aggregation = "mean",
                           config = config)
overridden <- pg_from_netcdf(nc_file, "precipitation", aggregation = "mean",
                             time = dates, config = config)
stopifnot(isTRUE(all.equal(inferred, overridden)))
centres <- pg_coords_from_id(inferred$pgid, config = config)
expected <- 2.5 + 10 * (centres$xcoord > 0) +
  20 * (as.Date(inferred$measurement_date) == dates[2])
stopifnot(isTRUE(all.equal(inferred$precipitation, expected, tolerance = 1e-6)))
head(inferred)
```

Only override dates after verifying the file’s metadata and source
documentation; the example supplies the same dates to check equivalence.

When a file contains one main variable, pass its path directly. This
example assumes that the selected variable has two annual layers but
does not have reliable time metadata, so the dates are supplied
explicitly:

``` r

precipitation_pg <- pg_from_netcdf(
  x = "data/raw/precipitation.nc",
  variable = "precipitation",
  aggregation = "mean",
  time = c(2020, 2021),
  config = config
)
```

For files with multiple subdatasets, identify the required one with
`source_variable`:

``` r

temperature_pg <- pg_from_netcdf(
  x = "data/raw/climate.nc",
  source_variable = "temperature",
  variable = "temperature",
  aggregation = "mean",
  layer = 1:2,
  time = c(2020, 2021),
  config = config
)
```

Inspect available subdatasets with
[`terra::sds()`](https://rspatial.github.io/terra/reference/sds.html) or
the file metadata before choosing `source_variable`.

## Time, layers, and missing values

If valid time metadata are present, the function uses them
automatically. If the metadata are incomplete or not calendar dates,
supply one explicit `time` value per selected layer. Dates must map to
distinct configured periods; combine layers first if several
observations belong to one period. The `layer` argument can select
layers by position or name before time validation.

NetCDF calendars and time encodings vary between providers. Inspect the
layer names,
[`terra::time()`](https://rspatial.github.io/terra/reference/time.html)
result, units, calendar, and source documentation before conversion. For
monthly data, define a monthly `pg_config()` and supply one date per
selected month when automatic time recovery is incomplete.

For a concrete monthly example, read the configured intervals first and
check what the labels represent. Here the two source timestamps are
inside the last two configured intervals, and the output uses their end
dates.

``` r

monthly <- priogrid::pg_config(
  nrow = 18, ncol = 36, temporal_resolution = "1 month",
  start_date = as.Date("2020-01-31"), end_date = as.Date("2020-04-30"),
  verbose = FALSE
)
intervals <- tail(priogrid::pg_date_intervals(config = monthly), 2)
monthly_labels <- as.Date(lubridate::int_end(intervals))
source_dates <- monthly_labels - 1
data.frame(source_date = source_dates, measurement_date = monthly_labels)
#>   source_date measurement_date
#> 1  2020-03-30       2020-03-31
#> 2  2020-04-29       2020-04-30
```

``` r

monthly_data <- pg_from_netcdf(
  precipitation, "precipitation", aggregation = "mean",
  time = source_dates, config = monthly
)
sort(unique(monthly_data$measurement_date))
```

If two observations belong to one month, aggregate them before
conversion using a rule appropriate to the variable; changing a
timestamp to force two output rows would misrepresent the source.

Use `na_values` for encoded missing values:

``` r

precipitation_pg <- pg_from_netcdf(
  x = "data/raw/precipitation.nc",
  variable = "precipitation",
  aggregation = "mean",
  na_values = c(-9999, 9.96921e+36),
  config = config
)
```

Choose aggregation and disaggregation rules according to whether the
variable is continuous, cumulative, or categorical. See
[`vignette("pg_from_raster", package = "priogridR")`](https://christianoswald.github.io/priogridR/articles/pg_from_raster.md)
for detailed guidance.
