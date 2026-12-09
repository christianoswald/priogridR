# Shared by the worked examples and opt-in real raster checks.
pg_example_raster <- function() {
  r <- terra::rast(nrows = 36, ncols = 72, xmin = -180, xmax = 180,
                   ymin = -90, ymax = 90, crs = "EPSG:4326")
  cells <- seq_len(terra::ncell(r))
  xy <- terra::xyFromCell(r, cells)
  row <- terra::rowFromCell(r, cells)
  col <- terra::colFromCell(r, cells)
  # Each 2x2 block contains 1, 2, 3, 4, with 10 added in the east.
  terra::values(r) <- 1 + 2 * ((row - 1) %% 2) + (col - 1) %% 2 +
    10 * (xy[, 1] > 0)
  r
}
