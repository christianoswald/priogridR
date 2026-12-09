# Converting vector data

``` r

library(priogridR)
```

[`pg_from_vector()`](https://christianoswald.github.io/priogridR/reference/pg_from_vector.md)
converts homogeneous point, line, or polygon data supplied as `sf`,
`SpatVector`, or a vector-file path. Geometry type is detected by
default, and the available aggregation rules depend on that type.

## Configuration

``` r

config <- priogrid::pg_config(
  nrow = 18,
  ncol = 36,
  temporal_resolution = "1 year",
  start_date = as.Date("2020-12-31"),
  end_date = as.Date("2021-12-31"),
  verbose = FALSE
)
```

## Points

Point geometries support counts, presence indicators, sums, means,
minima, and maxima. For coordinate tables,
[`pg_from_points()`](https://christianoswald.github.io/priogridR/reference/pg_from_points.md)
is usually more convenient.

``` r

points <- sf::st_as_sf(
  data.frame(
    value = c(2, 3, 5),
    event_type = c("A", "A", "B"),
    event_date = as.Date(c("2020-03-01", "2020-07-15", "2021-02-01")),
    x = c(10, 10.5, 20),
    y = c(50, 50.5, 60)
  ),
  coords = c("x", "y"),
  crs = 4326
)

point_totals <- pg_from_vector(
  x = points,
  variable = "point_total",
  value = "value",
  aggregation = "sum",
  config = config
)

point_totals
#>   pgid point_total
#> 1  488           2
#> 2  524           3
#> 3  525           5
```

## Lines

Line geometries support total length in metres, length density, distinct
feature counts, and presence.

``` r

roads <- sf::st_sf(
  road_id = 1:2,
  geometry = sf::st_sfc(
    sf::st_linestring(matrix(c(8, 48, 14, 52), ncol = 2, byrow = TRUE)),
    sf::st_linestring(matrix(c(18, 58, 23, 62), ncol = 2, byrow = TRUE)),
    crs = 4326
  )
)

road_length <- pg_from_vector(
  x = roads,
  variable = "road_length_m",
  aggregation = "length",
  config = config
)

head(road_length)
#>   pgid road_length_m
#> 1  487     217419.95
#> 2  488      90616.64
#> 3  524     534502.68
#> 4  525      35523.43
#> 5  561     263563.13
```

## Polygons

Polygon rules include area, cell coverage, feature count, presence,
ordinary value summaries, area-weighted means, and area-weighted
allocation of totals.

``` r

region <- sf::st_polygon(list(matrix(
  c(5, 45, 15, 45, 15, 55, 5, 55, 5, 45),
  ncol = 2,
  byrow = TRUE
)))
regions <- sf::st_sf(value = 100, geometry = sf::st_sfc(region, crs = 4326))

coverage <- pg_from_vector(
  x = regions,
  variable = "region_coverage",
  aggregation = "coverage",
  config = config
)

head(coverage)
#>   pgid region_coverage
#> 1  487       0.2390021
#> 2  488       0.2390021
#> 3  523       0.2656660
#> 4  524       0.2656660
```

Overlapping polygons require a choice. The `area` rule adds feature
areas within each cell, whereas `coverage` measures the area of their
union as a fraction of the cell. Duplicate the same polygon to see that
summed area doubles while coverage stays the same:

``` r

covered_twice <- rbind(regions, regions)
area_once <- pg_from_vector(regions, "area_once", aggregation = "area",
                            config = config)
area_twice <- pg_from_vector(covered_twice, "area_twice", aggregation = "area",
                             config = config)
coverage_twice <- pg_from_vector(covered_twice, "coverage_twice",
                                 aggregation = "coverage", config = config)
area_comparison <- pg_join(area_once, area_twice, by = "pgid")
area_comparison$area_ratio <- area_comparison$area_twice / area_comparison$area_once
pg_join(area_comparison[c("pgid", "area_ratio")],
        pg_join(coverage, coverage_twice, by = "pgid"), by = "pgid")
#>   pgid area_ratio region_coverage coverage_twice
#> 1  487          2       0.2390021      0.2390021
#> 2  488          2       0.2390021      0.2390021
#> 3  523          2       0.2656660      0.2656660
#> 4  524          2       0.2656660      0.2656660
```

Use `weighted_mean` when overlap areas should weight a rate or
continuous attribute. Use `weighted_sum` to allocate a source polygon
total in proportion to overlap with each cell.

## Groups, dates, and output

`time` assigns one date or year to every feature, while `time_column`
maps a feature-level date column to configured intervals.
`group_columns` retains separate summaries but limits output to
`return = "data"`.

Area and length calculations on longitude/latitude geometries require
the s2 engine. The package stops with an informative error rather than
silently using planar degree-based measurements.

Length outputs are measured in metres, polygon area outputs in square
metres, and coverage is a unitless share of a target cell. A footprint
describes where supplied features overlap the grid; it does not
establish that the remaining area was surveyed. A grouped temporal point
summary can be requested explicitly:

``` r

point_counts <- pg_from_vector(
  points,
  variable = "point_count",
  aggregation = "count",
  time_column = "event_date",
  group_columns = "event_type",
  config = config
)

point_counts
#>   pgid measurement_date event_type point_count
#> 1  488       2020-12-31          A           1
#> 2  524       2020-12-31          A           1
#> 3  525       2021-12-31          B           1
```

See
[`vignette("pg_from_table", package = "priogridR")`](https://christianoswald.github.io/priogridR/articles/pg_from_table.md)
when values are stored in a separate table indexed by polygon
identifiers.
