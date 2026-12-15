# Grid foundations

``` r

library(priogridR)
```

The foundation functions provide a consistent route from locations to
cells, from cells to geometries, and from incomplete observations to
analysis-ready PRIO-GRID panels. All functions accept a `priogrid`
configuration, so the same workflow can be used with alternative
resolutions and extents.

## Configure a small grid

The examples use a deliberately coarse global grid so they render
quickly.

``` r

config <- priogrid::pg_config(
  nrow = 6,
  ncol = 12,
  start_date = as.Date("2020-12-31"),
  end_date = as.Date("2021-12-31"),
  temporal_resolution = "1 year",
  verbose = FALSE
)
```

## Convert coordinates and cell IDs

[`pg_id_from_coords()`](https://christianoswald.github.io/priogridR/reference/pg_id_from_coords.md)
assigns longitude-latitude coordinates to configured cells. Coordinates
outside a regional grid return `NA` by default.

``` r

cells <- pg_id_from_coords(
  longitude = c(-75, -15, 45, 105),
  latitude = c(15, 45, -15, 15),
  config = config
)
cells
#> [1] 40 54 32 46
```

Cell centres can be recovered in any requested coordinate reference
system.

``` r

pg_coords_from_id(cells, config = config)
#>   pgid xcoord ycoord
#> 1   40    -75     15
#> 2   54    -15     45
#> 3   32     45    -15
#> 4   46    105     15
```

## Create spatial geometries

Use
[`pg_geometry()`](https://christianoswald.github.io/priogridR/reference/pg_geometry.md)
to create polygons for mapping or points for distance and
nearest-feature operations.

``` r

cell_polygons <- pg_geometry(cells, config = config)
cell_centres <- pg_geometry(cells, geometry = "point", config = config)
cell_centres
#> Simple feature collection with 4 features and 1 field
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -75 ymin: -15 xmax: 105 ymax: 45
#> Geodetic CRS:  +proj=longlat +datum=WGS84 +no_defs
#>   pgid       geometry
#> 1   40 POINT (-75 15)
#> 2   54 POINT (-15 45)
#> 3   32 POINT (45 -15)
#> 4   46 POINT (105 15)
```

## Validate and complete data

Validation reports missing or unknown IDs, missing time values,
duplicate panel keys, and—when requested—absent cell-time combinations.

``` r

observations <- data.frame(
  pgid = cells,
  year = c(2020L, 2020L, 2020L, 2021L),
  events = c(3L, 1L, 4L, NA_integer_)
)

pg_validate_data(
  observations,
  time = "year",
  config = config
)
#> PRIO-GRID validation: valid
#> Rows: 4; observed cells: 4
#>                 check    severity   n
#>  missing_combinations information 140
```

[`pg_complete_panel()`](https://christianoswald.github.io/priogridR/reference/pg_complete_panel.md)
makes missing combinations explicit. Fill values are applied only to
rows created by the function; existing `NA` values are left unchanged.
Here we assume all four cells were monitored in both years and absent
rows mean no events were recorded. The existing missing count in 2021
stays missing. If coverage is unknown, omit `fill` instead.

``` r

panel <- pg_complete_panel(
  observations,
  time = "year",
  cells = cells,
  times = 2020:2021,
  fill = list(events = 0L),
  config = config
)
panel
#>   pgid year events
#> 1   40 2020      3
#> 2   54 2020      1
#> 3   32 2020      4
#> 4   46 2020      0
#> 5   40 2021      0
#> 6   54 2021      0
#> 7   32 2021      0
#> 8   46 2021     NA
stopifnot(nrow(panel) == length(cells) * 2L,
          sum(is.na(panel$events)) == 1L)
```

Omitting `times` uses only the observed periods; it does not infer a
complete calendar. An empty table therefore needs an explicit period
reference. Keep its column types when creating the panel.

``` r

empty <- observations[FALSE, ]
unknown <- pg_complete_panel(empty, time = "year", cells = cells,
                             times = 2020:2021, config = config)
monitored <- pg_complete_panel(empty, time = "year", cells = cells,
                               times = 2020:2021, fill = list(events = 0L),
                               config = config)
head(data.frame(unknown = unknown$events, monitored = monitored$events))
#>   unknown monitored
#> 1      NA         0
#> 2      NA         0
#> 3      NA         0
#> 4      NA         0
#> 5      NA         0
#> 6      NA         0
```

Use the zero-filled version only if monitoring coverage is known and the
absence of records genuinely means no events.

## Join variables safely

The default relationship is many-to-one: the right-hand table must
contain at most one row for each inferred grid-time key. State another
relationship only when it is substantively intended.

``` r

cell_attributes <- data.frame(
  pgid = cells,
  region = c("west", "central", "east", "east")
)

panel <- pg_join(panel, cell_attributes, by = "pgid")
panel
#>   pgid year events  region
#> 1   40 2020      3    west
#> 2   54 2020      1 central
#> 3   32 2020      4    east
#> 4   46 2020      0    east
#> 5   40 2021      0    west
#> 6   54 2021      0 central
#> 7   32 2021      0    east
#> 8   46 2021     NA    east
```

## Plot a variable

[`pg_plot()`](https://christianoswald.github.io/priogridR/reference/pg_plot.md)
creates a `ggplot2` map and returns it for further customization. The
map uses the 2021 slice of the panel you just completed.

``` r

pg_plot(
  panel,
  variable = "events",
  time = "year",
  time_value = 2021L,
  border_color = "white",
  config = config
) +
  ggplot2::labs(
    title = "Completed event panel: 2021",
    subtitle = "Only selected cells were in the monitoring frame",
    fill = "Events",
    caption = "Synthetic values for illustration only"
  ) +
  pg_theme(legend.position = "bottom")
```

![](grid-foundations_files/figure-html/plot-1.png)

Cells outside the monitoring frame and the selected cell with an
existing `NA` both use `na_color`. The inserted zero counts use the
value scale.
