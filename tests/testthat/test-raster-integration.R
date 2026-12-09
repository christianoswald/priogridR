test_that("real alignment and file-backed NetCDF agree with known cell means", {
  skip_if(Sys.getenv("PRIOGRIDR_RUN_RASTER_INTEGRATION") != "true")
  skip_if_not_installed("ncdf4")
  folder <- tempfile("priogrid-integration-")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE))
  priogrid::pg_set_rawfolder(folder)
  fixture <- new.env()
  sys.source(system.file("examples", "raster-fixture.R", package = "priogridR"),
             envir = fixture)
  source <- fixture$pg_example_raster()
  config <- test_config()
  aligned <- pg_from_raster(source, "v", "mean", config = config)
  xy <- pg_coords_from_id(aligned$pgid, config = config)
  expect_equal(nrow(aligned), 648L)
  expect_equal(aligned$v, 2.5 + 10 * (xy$xcoord > 0), tolerance = 1e-6)

  dates <- as.Date(c("2000-12-31", "2001-12-31"))
  stack <- c(source, source + 20)
  terra::time(stack) <- dates
  nc <- file.path(folder, "fixture.nc")
  terra::writeCDF(stack, nc, varname = "surface")
  out <- pg_from_netcdf(
    nc, "v", aggregation = "mean", config = config, return = "result"
  )
  expect_equal(terra::time(out$raster), dates)
  expect_equal(sort(unique(as.Date(out$data$measurement_date))), dates)
  xy <- pg_coords_from_id(out$data$pgid, config = config)
  expect_equal(nrow(out$data), 1296L)
  expect_equal(out$data$v, 2.5 + 10 * (xy$xcoord > 0) +
                 20 * (as.Date(out$data$measurement_date) == dates[2]),
               tolerance = 1e-6)
})
