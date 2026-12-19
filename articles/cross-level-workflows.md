# Aggregation and cross-level workflows

``` r

library(priogridR)
```

Cross-level analysis is not a single neutral operation. A population
total may be divided between overlapping regions, whereas a rate should
normally be averaged using the area represented by each source
observation. The functions in this vignette require that distinction to
be stated explicitly.

## Grouped summaries

[`pg_aggregate()`](https://christianoswald.github.io/priogridR/reference/pg_aggregate.md)
provides ordinary grouped summaries without introducing a
package-specific data class.

``` r

cells <- data.frame(
  region = c("a", "a", "b"),
  events = c(1, 2, 4),
  population = c(100, 200, 150)
)

pg_aggregate(
  cells,
  values = c("events", "population"),
  by = "region",
  fun = "sum"
)
#>   region events population
#> 1      a      3        300
#> 2      b      4        150
```

Weights may be supplied for means. Weighted totals are handled
separately by
[`pg_area_weight()`](https://christianoswald.github.io/priogridR/reference/pg_area_weight.md)
because they require a substantive allocation rule.

## Construct a spatial crosswalk

The target polygons are supplied by the researcher. This makes the
source, date, and territorial definition of administrative or country
boundaries part of the reproducible workflow.

``` r

config <- priogrid::pg_config(nrow = 18, ncol = 36, verbose = FALSE)

make_rectangle <- function(xmin, xmax, ymin, ymax) {
  sf::st_polygon(list(matrix(
    c(
      xmin, ymin,
      xmax, ymin,
      xmax, ymax,
      xmin, ymax,
      xmin, ymin
    ),
    ncol = 2,
    byrow = TRUE
  )))
}

regions <- sf::st_sf(
  region_id = c("a", "b"),
  geometry = sf::st_sfc(
    make_rectangle(-10, 6, 0, 10),
    make_rectangle(6, 20, 0, 10),
    crs = 4326
  )
)

crosswalk <- pg_crosswalk(
  regions,
  target_id = "region_id",
  pgid = 342:344,
  assignment = "fractional",
  config = config
)

crosswalk
#>   pgid region_id overlap_area_km2 allocation_area_km2 cell_fraction
#> 1  342         a        1233204.7           1233204.7     1.0000000
#> 2  343         a         739695.2            739695.2     0.5998155
#> 3  343         b         492808.6            492808.6     0.3996162
#> 4  344         b        1233204.7           1233204.7     1.0000000
#>   target_fraction
#> 1       0.6225899
#> 2       0.3734390
#> 3       0.2847630
#> 4       0.7125911
```

The boundary at 6 degrees east cuts through the middle source cell. The
crosswalk therefore demonstrates a genuinely fractional allocation
rather than merely assigning complete cells to polygons.

``` r

source_cells <- pg_geometry(342:344, config = config)

ggplot2::ggplot() +
  ggplot2::geom_sf(
    data = source_cells,
    fill = "grey95",
    color = "white"
  ) +
  ggplot2::geom_sf(
    data = regions,
    ggplot2::aes(fill = region_id),
    color = "grey20",
    alpha = 0.55
  ) +
  ggplot2::labs(
    title = "A target boundary crossing a source cell",
    fill = "Target region",
    caption = "Synthetic boundaries for illustration only"
  ) +
  pg_theme(legend.position = "bottom")
```

![](cross-level-workflows_files/figure-html/crosswalk-map-1.png)

Repeated target identifiers are dissolved before intersection.
Fractional assignment returns every positive-area overlap.
`assignment = "largest"` assigns the whole source cell to the target
with its largest overlap, while `assignment = "centroid"` uses the cell
centre. Overlapping targets make a centroid assignment ambiguous and
therefore produce an error.

For mutually exclusive allocations, check that your target polygons do
not overlap. The per-cell check only detects allocation totals above
one. Suppose two targets each cover 30% of a cell and share an area
covering 10% of the cell: the allocation fractions sum to 60%, but their
union covers only 50%. The shared 10% is counted twice even though the
check passes.

The returned diagnostics distinguish:

- `overlap_area_km2`: the observed geometric intersection;
- `allocation_area_km2`: the area used to weight intensive values;
- `cell_fraction`: the share of an extensive cell total assigned to a
  target;
- `target_fraction`: the share of the target represented by the
  intersection.

## Extensive and intensive variables

An extensive variable is additive over space. Population counts and
event counts are common examples. An intensive variable describes a
local level or rate and should not normally be summed.

``` r

grid_data <- data.frame(
  pgid = 342:344,
  population = c(100, 200, 300),
  rate = c(0.1, 0.2, 0.4)
)

transferred <- pg_area_weight(
  grid_data,
  crosswalk,
  values = c("population", "rate"),
  target_id = "region_id",
  variable_type = c(
    population = "extensive",
    rate = "intensive"
  )
)

transferred
#>   region_id population population_coverage      rate rate_coverage
#> 1         a   219.9631                   1 0.1374928             1
#> 2         b   379.9232                   1 0.3428963             1
```

Each output variable receives a `_coverage` column. It is the share of
the relevant allocation weight represented by non-missing values. Do not
confuse this with the crosswalk’s `cell_fraction`: that fraction
allocates a source cell’s total, while `_coverage` measures data support
for the target estimate. A partially allocated source can still have
complete measurement coverage. With `na_rm = FALSE`, incomplete coverage
produces a missing estimate but the coverage diagnostic remains
available.

If the study covers only region A, do not renormalize its fractions to
one: doing so would assign populations outside the study area to region
A. Compare the original total with the part allocated under that
restriction.

``` r

study_crosswalk <- crosswalk[crosswalk$region_id == "a", ]
study <- pg_area_weight(grid_data, study_crosswalk, "population",
                        "region_id", "extensive")
total <- sum(grid_data$population)
allocated <- sum(study$population)
c(input = total, allocated = allocated, unallocated = total - allocated)
#>       input   allocated unallocated 
#>    600.0000    219.9631    380.0369
```

A missing input value is a different kind of gap. Compare the strict
estimate with the subtotal that uses only available values. Both report
the share of allocation weight backed by non-missing values.

``` r

partial_data <- grid_data
partial_data$population[2] <- NA_real_
strict <- pg_area_weight(partial_data, study_crosswalk, "population",
                         "region_id", "extensive")
available <- pg_area_weight(partial_data, study_crosswalk, "population",
                            "region_id", "extensive", na_rm = TRUE)
data.frame(
  policy = c("Require complete support", "Report observed subtotal"),
  population = c(strict$population, available$population),
  coverage = c(strict$population_coverage, available$population_coverage)
)
#>                     policy population  coverage
#> 1 Require complete support         NA 0.6250721
#> 2 Report observed subtotal        100 0.6250721
```

Use the strict estimate when you need a full total. Use the subtotal
only when you can report its coverage alongside it. The unallocated
amount in the preceding example can be computed because all source
totals are known; missing measurements do not count as zero.

## Aggregate to countries

[`pg_to_country()`](https://christianoswald.github.io/priogridR/reference/pg_to_country.md)
combines crosswalk construction and value transfer. It does not download
or bundle a particular country-boundary dataset.

``` r

country_result <- pg_to_country(
  grid_data,
  countries = regions,
  country_id = "region_id",
  values = "population",
  variable_type = "extensive",
  return_crosswalk = TRUE,
  config = config
)

country_result$data
#>   region_id population population_coverage
#> 1         a   219.9631                   1
#> 2         b   379.9232                   1
```

Setting `return_crosswalk = TRUE` makes the exact spatial allocation
available for inspection, storage, and reuse.

One boundary definition is used in each call. When a historical panel
spans territorial changes, split it into documented boundary vintages,
call
[`pg_to_country()`](https://christianoswald.github.io/priogridR/reference/pg_to_country.md)
separately for each vintage, and then combine the results. This prevents
the package from silently applying present-day borders to past
observations.

## Change grid resolution

Resolution changes use the same extensive-versus-intensive rules.

``` r

fine <- priogrid::pg_config(nrow = 18, ncol = 36, verbose = FALSE)
coarse <- priogrid::pg_config(nrow = 9, ncol = 18, verbose = FALSE)
fine_ids <- c(342L, 343L, 378L, 379L)
coordinates <- pg_coords_from_id(fine_ids, config = fine)

fine_data <- data.frame(
  pgid = fine_ids,
  population = rep(10, 4),
  rate = ifelse(coordinates$xcoord < 0, 2, 4)
)

coarse_data <- pg_change_resolution(
  fine_data,
  values = c("population", "rate"),
  from_config = fine,
  to_config = coarse,
  variable_type = c(
    population = "extensive",
    rate = "intensive"
  )
)

coarse_data
#>   pgid population population_coverage rate rate_coverage
#> 1   81  10.077138                   1    2             1
#> 2   82  10.077138                   1    4             1
#> 3   99   9.922862                   1    2             1
#> 4  100   9.922862                   1    4             1
```

Extensive totals are fractionally allocated, so a complete
transformation preserves their global sum apart from numerical
tolerance. Intensive values are averaged with allocated area as the
weight.

## Compare alternative representations

After two alternatives have been placed on the same grid,
[`pg_compare_resolutions()`](https://christianoswald.github.io/priogridR/reference/pg_compare_resolutions.md)
can return either row-level differences or compact diagnostics.

``` r

alternative <- coarse_data
alternative$rate <- alternative$rate +
  rep(c(0.1, -0.1), length.out = nrow(alternative))

pg_compare_resolutions(
  coarse_data,
  alternative,
  values = c("population", "rate")
)
#>     variable n_reference n_candidate n_matched reference_coverage
#> 1 population           4           4         4                  1
#> 2       rate           4           4         4                  1
#>   candidate_coverage mean_difference mean_absolute_difference rmse correlation
#> 1                  1               0                      0.0  0.0           1
#> 2                  1               0                      0.1  0.1           1

pg_compare_resolutions(
  coarse_data,
  alternative,
  values = "rate",
  detail = "cells"
)
#>   pgid rate_reference rate_candidate rate_difference rate_absolute_difference
#> 1   81              2            2.1             0.1                      0.1
#> 2   82              4            3.9            -0.1                      0.1
#> 3   99              2            2.1             0.1                      0.1
#> 4  100              4            3.9            -0.1                      0.1
#>   rate_relative_difference
#> 1                    0.050
#> 2                   -0.025
#> 3                    0.050
#> 4                   -0.025
```

The summary reports matching coverage, mean difference, mean absolute
difference, root mean squared error, and correlation. These diagnostics
do not decide which spatial representation is substantively preferable;
they expose the consequences of that choice.

When the reference is zero, a difference in the original units is still
meaningful, but a relative difference is undefined and reported as `NA`.

``` r

baseline <- data.frame(pgid = 1L, value = 0)
alternative <- transform(baseline, value = 2)
pg_compare_resolutions(baseline, alternative, values = "value", detail = "cells")
#>   pgid value_reference value_candidate value_difference
#> 1    1               0               2                2
#>   value_absolute_difference value_relative_difference
#> 1                         2                        NA
```
