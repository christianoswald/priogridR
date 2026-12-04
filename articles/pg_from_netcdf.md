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

precipitation <- terra::rast(
  nrows = 36,
  ncols = 72,
  nlyrs = 2,
  xmin = -180,
  xmax = 180,
  ymin = -90,
  ymax = 90,
  crs = "EPSG:4326"
)
precipitation_xy <- terra::xyFromCell(
  precipitation[[1]],
  seq_len(terra::ncell(precipitation))
)
base_precipitation <-
  80 + 0.7 * (90 - abs(precipitation_xy[, "y"])) +
  0.08 * precipitation_xy[, "x"]
terra::values(precipitation) <- cbind(
  base_precipitation,
  base_precipitation + 12
)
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
