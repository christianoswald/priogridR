# Getting started with priogridR

`priogridR` provides utilities and general spatial converters for
PRIO-GRID. The package delegates grid construction, configuration, and
core raster alignment to the official `priogrid` package while providing
a consistent `pg_` interface for common input formats.

``` r

library(priogridR)
```

## Configure a grid

Every spatial operation uses a
[`priogrid::pg_config()`](http://prio-data.github.io/priogrid/reference/pg_config.md)
object. This vignette uses a coarse global grid so that the complete
workflow is quick to render and the cells remain visible on the map.

``` r

config <- priogrid::pg_config(
  nrow = 6,
  ncol = 12,
  verbose = FALSE
)
```

PRIO-GRID identifiers start in the south-western cell and increase
eastward, then northward. Coordinate pairs can be assigned to cells, and
cell centres can be recovered from their identifiers.

``` r

locations <- data.frame(
  place = c("west", "central", "east"),
  longitude = c(-75, 15, 105),
  latitude = c(15, 45, -15)
)

locations$pgid <- pg_id_from_coords(
  locations$longitude,
  locations$latitude,
  config = config
)

locations
#>     place longitude latitude pgid
#> 1    west       -75       15   40
#> 2 central        15       45   55
#> 3    east       105      -15   34
pg_coords_from_id(locations$pgid, config = config)
#>   pgid xcoord ycoord
#> 1   40    -75     15
#> 2   55     15     45
#> 3   34    105    -15
```

## Create and inspect cell-level data

Treat the locations as synthetic event records. Repeat one location to
see that two records in the same cell become one row with a count of
two. We leave unrepresented cells missing because this input does not
establish where monitoring took place.

``` r

events <- locations[c(1, 2, 2, 3), c("longitude", "latitude")]
cell_data <- pg_from_points(
  events, "event_count", longitude = "longitude", latitude = "latitude",
  aggregation = "count", config = config
)
pg_validate_data(cell_data, config = config)
#> PRIO-GRID validation: valid
#> Rows: 3; observed cells: 3
#>                 check    severity  n
#>  missing_combinations information 69
cell_data
#>   pgid event_count
#> 1   34           1
#> 2   40           1
#> 3   55           2
sum(cell_data$event_count) == nrow(events)
#> [1] TRUE
```

Use
[`pg_neighbors()`](https://christianoswald.github.io/priogridR/reference/pg_neighbors.md)
for a quick vector of first-order queen neighbors. For reusable neighbor
tables, weights, and spatial lags, see
[`vignette("spatial-context", package = "priogridR")`](https://christianoswald.github.io/priogridR/articles/spatial-context.md).

``` r

pg_neighbors(
  locations$pgid[2],
  nrow = 6,
  ncol = 12,
  wrap_longitude = TRUE
)
#> [1] 66 67 68 54 56 42 43 44
```

## Reproducible data paths

[`pg_paths()`](https://christianoswald.github.io/priogridR/reference/pg_paths.md)
constructs conventional project paths without changing the working
directory:

``` r

pg_paths(root = tempdir())
#> $root
#> [1] "/tmp/RtmpPD5Hpt"
#> 
#> $raw
#> [1] "/tmp/RtmpPD5Hpt/data/raw"
#> 
#> $processed
#> [1] "/tmp/RtmpPD5Hpt/data/processed"
#> 
#> $temporary
#> [1] "/tmp/RtmpPD5Hpt/data/temp"
```

Pass `create = TRUE` when the directories should be created.

Decide where you can interpret the absence of records as zero before
requesting a complete grid. A file with no records for a cell cannot by
itself distinguish no events from no monitoring.

## Conversion results

Conversion functions can return:

- a data frame with `return = "data"`;
- a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  with `return = "raster"`; or
- a `pg_result` containing data, raster, and metadata with
  `return = "result"`.

Use
[`pg_write_result()`](https://christianoswald.github.io/priogridR/reference/pg_write_result.md)
to save supported tabular or raster outputs. See the
conversion-workflows vignette for format-specific examples.

## Map and customize the result

[`pg_plot()`](https://christianoswald.github.io/priogridR/reference/pg_plot.md)
joins cell-level values to configured polygons. It returns an ordinary
`ggplot2` object, so titles, labels, captions, and theme components can
be added directly.
[`pg_theme()`](https://christianoswald.github.io/priogridR/reference/pg_theme.md)
supplies the map-oriented default theme.

``` r

pg_plot(
  cell_data,
  variable = "event_count",
  border_color = "white",
  config = config
) +
  ggplot2::labs(
    title = "From event records to grid-cell counts",
    subtitle = "Grey cells have no count in the output",
    fill = "Records",
    caption = "Synthetic events on a coarse illustrative grid"
  ) +
  pg_theme(legend.position = "bottom")
```

![](getting-started_files/figure-html/map-1.png)

The next steps depend on the source data. See the conversion-workflows
vignette to choose a converter, and the reproducible-workflows vignette
for metadata, coverage, missingness, compatibility, comparison, and
export.
