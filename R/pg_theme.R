#' A theme for plotting PRIO-GRID data
#'
#' @param legend.position Legend position accepted by [ggplot2::theme()].
#' @return A ggplot2 theme object.
#' @examples
#' cells <- expand.grid(x = 1:3, y = 1:2)
#' cells$value <- seq_len(nrow(cells))
#' ggplot2::ggplot(cells, ggplot2::aes(x, y, fill = value)) +
#'   ggplot2::geom_tile(color = "white") +
#'   ggplot2::coord_equal() +
#'   pg_theme()
#' @export
pg_theme <- function(legend.position = "right") {
  ggplot2::theme_light() +
    ggplot2::theme(
      axis.line = ggplot2::element_blank(),
      axis.ticks = ggplot2::element_blank(),
      axis.title = ggplot2::element_blank(),
      legend.position = legend.position,
      legend.key = ggplot2::element_blank(),
      legend.background = ggplot2::element_blank(),
      plot.background = ggplot2::element_blank(),
      panel.background = ggplot2::element_rect(color = "black", fill = NA),
      panel.border = ggplot2::element_blank(),
      panel.grid.major = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank()
    )
}
