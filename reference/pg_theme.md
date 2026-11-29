# A theme for plotting PRIO-GRID data

A theme for plotting PRIO-GRID data

## Usage

``` r
pg_theme(legend.position = "right")
```

## Arguments

- legend.position:

  Legend position accepted by
  [`ggplot2::theme()`](https://ggplot2.tidyverse.org/reference/theme.html).

## Value

A ggplot2 theme object.

## Examples

``` r
cells <- expand.grid(x = 1:3, y = 1:2)
cells$value <- seq_len(nrow(cells))
ggplot2::ggplot(cells, ggplot2::aes(x, y, fill = value)) +
  ggplot2::geom_tile(color = "white") +
  ggplot2::coord_equal() +
  pg_theme()
```
