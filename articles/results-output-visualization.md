# Results, output, and visualization

``` r

library(priogridR)
```

The conversion functions can return ordinary data frames, rasters, or a
structured `pg_result`. The workflow helpers make it easier to organize,
inspect, save, and visualize those outputs consistently.

## Reproducible project paths

[`pg_paths()`](https://christianoswald.github.io/priogridR/reference/pg_paths.md)
constructs conventional raw, processed, and temporary data paths without
changing the working directory.

``` r

project_root <- tempfile("priogridR-vignette-")
paths <- pg_paths(project_root, create = TRUE)
paths
#> $root
#> [1] "/tmp/RtmpozAzTc/priogridR-vignette-39ed4f8db857"
#> 
#> $raw
#> [1] "/tmp/RtmpozAzTc/priogridR-vignette-39ed4f8db857/data/raw"
#> 
#> $processed
#> [1] "/tmp/RtmpozAzTc/priogridR-vignette-39ed4f8db857/data/processed"
#> 
#> $temporary
#> [1] "/tmp/RtmpozAzTc/priogridR-vignette-39ed4f8db857/data/temp"
```

The returned list can be passed directly to
[`file.path()`](https://rdrr.io/r/base/file.path.html) when creating
input or output filenames.

## Structured conversion results

Request `return = "result"` when both the converted data and its
metadata are useful.

``` r

events <- data.frame(
  longitude = c(
    -145, -142, -75, -72, -68, -15, -12, 12, 15,
    18, 42, 45, 75, 78, 105, 108, 135, 138
  ),
  latitude = c(
    -45, -42, 15, 18, 21, 45, 48, -15, -12,
    -9, 15, 18, 45, 48, -15, -12, 15, 18
  )
)

config <- priogrid::pg_config(nrow = 6, ncol = 12, verbose = FALSE)

event_result <- pg_from_points(
  events,
  variable = "event_count",
  longitude = "longitude",
  latitude = "latitude",
  aggregation = "count",
  keep_empty = TRUE,
  return = "result",
  config = config
)

event_result
#> <pg_result>
#>   Rows: 72
#>   Raster layers: 1
#>   Variable: event_count
pg_metadata(event_result)
#> <pg_metadata>
#>   Object: pg_result
#>   Grid: 6 x 12 (72 cells)
#>   Variables: event_count
```

The ordinary tabular representation is available through
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html).

``` r

event_data <- as.data.frame(event_result)
head(event_data)
#>   pgid event_count
#> 1   54           2
#> 2   57           2
#> 3   40           3
#> 4   44           2
#> 5   47           2
#> 6   31           3
```

## Write outputs

[`pg_write_result()`](https://christianoswald.github.io/priogridR/reference/pg_write_result.md)
selects the writer from the filename extension. Data frames and tabular
`pg_result` objects support CSV, RDS, and—when `arrow` is
installed—Parquet. Rasters support TIFF and VRT.

``` r

csv_file <- file.path(paths$temporary, "event-counts.csv")
pg_write_result(event_result, csv_file, overwrite = TRUE)
written_data <- utils::read.csv(csv_file)
head(written_data)
#>   pgid event_count
#> 1   54           2
#> 2   57           2
#> 3   40           3
#> 4   44           2
#> 5   47           2
#> 6   31           3
sum(written_data$event_count)
#> [1] 18
```

Use explicit overwrite permission in reproducible scripts when replacing
an earlier output is intended.

The filename extension determines which component is written. A tabular
extension requires tabular data, while a raster extension requires a
raster component; incompatible or unsupported extensions produce an
error. Raster construction also requires a unique row for every
cell-period combination, so duplicate keys should be resolved before
requesting raster output.

``` r

raster_file <- file.path(paths$temporary, "event-counts.tif")
pg_write_result(event_result, raster_file, overwrite = TRUE)
file.exists(raster_file)
#> [1] TRUE
```

The writer exports one component, not the full result object. If a
collaborator needs to reopen the table and reconstruct its grid, save
the metadata and grid configuration separately. This example uses RDS
for a round trip within R.

``` r

table_file <- file.path(paths$temporary, "event-counts.rds")
metadata_file <- file.path(paths$temporary, "event-counts-metadata.rds")
pg_write_result(event_result, table_file, overwrite = TRUE)
provenance <- list(metadata = pg_metadata(event_result), config = config)
saveRDS(provenance, metadata_file)

restored_data <- readRDS(table_file)
restored_provenance <- readRDS(metadata_file)
stopifnot(identical(as.data.frame(restored_data), event_data))
stopifnot(identical(restored_provenance$metadata, provenance$metadata))
```

When using real inputs, record the source and version with the output as
well; the result metadata does not substitute for that record.

## Plot grid data

For a single map, use
`pg_plot(event_data, "event_count", config = config)`. To compare two
coverage assumptions, use the same cell geometries and one shared fill
scale:

``` r

covered <- event_data
unknown <- pg_from_points(
  events, "event_count", longitude = "longitude", latitude = "latitude",
  aggregation = "count", keep_empty = FALSE, config = config
)
comparison_data <- rbind(
  transform(covered, coverage = "Complete monitoring assumed"),
  transform(unknown, coverage = "Unrepresented cells left unknown")
)
coverage_levels <- unique(comparison_data$coverage)
cells <- pg_geometry(config = config)
map_data <- do.call(rbind, lapply(coverage_levels, function(scenario) {
  counts <- comparison_data[comparison_data$coverage == scenario, ]
  out <- cells
  out$event_count <- counts$event_count[match(out$pgid, counts$pgid)]
  out$coverage <- factor(scenario, levels = coverage_levels)
  out
}))

map <- ggplot2::ggplot(map_data) +
  ggplot2::geom_sf(ggplot2::aes(fill = event_count), color = "white") +
  ggplot2::facet_wrap(~ coverage) +
  ggplot2::scale_fill_viridis_c(na.value = "grey90")
```

Add layers or replace theme components as with any other ggplot.
[`pg_theme()`](https://christianoswald.github.io/priogridR/reference/pg_theme.md)
can also be used independently.

``` r

map +
  ggplot2::labs(
    title = "Synthetic event counts by grid cell",
    subtitle = "The event records are identical; only the coverage assumption changes",
    fill = "Events",
    caption = "Synthetic events for illustration only"
  ) +
  pg_theme(legend.position = "bottom")
```

![](results-output-visualization_files/figure-html/customize-1.png)

The left panel assigns zeros on the assumption that every cell was
monitored. The right panel leaves unrepresented cells unknown (grey). It
is built from the original event records, not by deleting zeros. If a
separate coverage mask establishes that a cell was monitored, retain its
genuine zero count. An absence of records alone does not justify
choosing the left panel.

Temporary example files are removed when the R session ends. In a real
project, use a persistent project root and keep raw and processed data
in separate directories.
