test_that("binding preserves factor labels under both conflict policies", {
  config <- test_config()
  a <- data.frame(pgid = 1:3, label = factor(c("shared", NA, "left")))
  b <- data.frame(pgid = 1:3, label = factor(c("shared", "right", NA)))
  for (policy in c("error", "first", "last")) {
    out <- pg_bind(a, b, along = "variables", conflict = policy, config = config)
    expect_identical(as.character(out$label), c("shared", "right", "left"))
  }
  a$label <- ordered(a$label)
  b$label <- ordered(b$label)
  expect_error(pg_bind(a, b, along = "variables", config = config), "ordered factor")
  expect_error(pg_bind(a[1, ], b[2, ], config = config), "ordered factor")
})

test_that("ambiguous time cannot silently become a static key", {
  config <- test_config()
  a <- data.frame(pgid = 1:2, year = 2000L, month = 1:2, value = 2:3)
  expect_error(pg_bind(a, a, config = config), "Supply `time`")
  expect_error(pg_compare(a, a), "Supply `time`")
  expect_error(pg_assert_compatible(a, a, config = config), "ambiguous")
  repeated <- transform(a, pgid = 1L)
  expect_error(pg_bind(repeated, a, time = "year", conflict = "first",
                       config = config), "finer time key")
  expect_equal(pg_compare(repeated, repeated, time = "month",
                          config_x = config, config_y = config)$keys$shared, 2)
})

test_that("joins reject colliding output names and preserve empty schemas", {
  config <- test_config()
  a <- data.frame(pgid = 1L, value = 2, value.x = 3)
  b <- data.frame(pgid = 1L, value = 4)
  expect_error(pg_join(a, b), "names collide.*value.x")
  expect_error(pg_bind(a, b, along = "variables", config = config), "names collide")
  a <- data.frame(pgid = 1L, left = 2)
  b <- data.frame(pgid = 1L, right = "a")
  expect_identical(pg_join(a[FALSE, ], b, join = "full")$left, NA_real_)
  expect_identical(pg_join(a, b[FALSE, ])$right, NA_character_)
  expect_identical(pg_join(a[FALSE, ], b[FALSE, ]), pg_join(a, b)[FALSE, ])
})

test_that("fallback configs never conceal mismatched stored grids", {
  a <- data.frame(pgid = 1L, value = 2)
  fine <- test_config()
  coarse <- priogrid::pg_config(nrow = 9, ncol = 18, verbose = FALSE)
  x <- priogridR:::new_pg_result(a, metadata = list(config = fine))
  y <- priogridR:::new_pg_result(a, metadata = list(config = coarse))
  expect_error(pg_bind(x, y, config = fine), "Grid definitions differ")
  comparison <- pg_compare(x, y, config_x = fine, config_y = fine)
  expect_false(comparison$compatible)
  expect_true(is.na(comparison$keys$shared))
  expect_equal(nrow(comparison$variables), 0)
  expect_true(is.na(pg_compare(a, a)$compatible))
  expect_error(pg_bind(a, a), "cannot be established")
})

test_that("comparison separates factor labels, infinities and missing values", {
  x <- data.frame(pgid = 1:4, value = c(Inf, -Inf, 3, NA_real_),
                  label = factor(rep("a", 4), levels = c("b", "a")))
  y <- data.frame(pgid = 1:4, value = c(Inf, Inf, 2, NA_real_),
                  label = factor(rep("a", 4), levels = c("a", "c")))
  result <- pg_compare(x, y)$variables
  expect_equal(result$n_equal, c(1, 4))
  expect_equal(result$n_unequal, c(2, 0))
  expect_equal(result$n_paired_missing, c(1, 0))
  expect_equal(result$mean_difference[1], 1)
})

test_that("grouped coverage reconciles all exclusions", {
  x <- data.frame(pgid = c(1L, 2L, 3L, NA_integer_),
                  year = c(2000L, 2000L, 2000L, 2000L),
                  value = c(8, NA, NA, NA))
  measure <- function(by) {
    pg_coverage(x, time = "year", variables = "value",
                reference_ids = 1:2, reference_time = 2000:2001, by = by)
  }
  overall <- measure("overall")
  expect_equal(unname(unlist(overall[1:6])), c(4, 2, 2, 1, 1, 1))
  for (by in c("cell", "time")) {
    grouped <- measure(by)
    counts <- colSums(grouped[names(overall)[1:6]])
    excluded <- attr(grouped, "unassigned_rows")
    counts[names(excluded)] <- counts[names(excluded)] + excluded
    expect_equal(unname(counts), unname(unlist(overall[1:6])))
  }
  expect_equal(measure("variable")$n_observed_missing, 1)
})

test_that("sparse coverage counts beyond the integer limit", {
  x <- data.frame(pgid = 1L, period = 1L)
  out <- pg_coverage(x, time = "period", reference_ids = seq_len(50000),
                     reference_time = seq_len(50000))
  expect_identical(out$n_expected, 2500000000)
  expect_identical(out$n_structurally_absent, 2499999999)
})

test_that("raster dates are rejected before alignment", {
  r <- terra::rast(nrows = 2, ncols = 2, vals = 1:4)
  config <- test_config()
  expect_error(pg_from_raster(r, "v", "mean", time = 2099, config = config),
               "outside the configured intervals")
  expect_error(pg_from_raster(c(r, r), "v", "mean", time = c(2000, 2000),
                              config = config), "same configured interval")
  expect_error(pg_from_raster(c(r, r), "v", "mean",
                              time = as.Date(c("2000-12-31", NA)),
                              config = config), "missing dates")
  testthat::local_mocked_bindings(
    pg_read_raster_time = function(x) as.Date(c("2000-12-31", NA)),
    .package = "priogridR"
  )
  expect_error(pg_from_netcdf(c(r, r), "v", aggregation = "mean", config = config),
               "incomplete")
})

test_that("GeoTIFF export round-trips the grid and missing values", {
  r <- terra::rast(nrows = 2, ncols = 2, xmin = 10, xmax = 12,
                   ymin = 20, ymax = 22, crs = "EPSG:4326",
                   vals = c(1, NA, 3, 4))
  path <- tempfile(fileext = ".tif")
  on.exit(unlink(path))
  pg_write_result(r, path)
  actual <- terra::rast(path)
  expect_true(terra::compareGeom(actual, r, stopOnError = FALSE))
  expect_equal(as.numeric(terra::values(actual)), c(1, NA, 3, 4))
})

test_that("dateline neighbors remain geographically close", {
  config <- test_config()
  actual <- pg_distance(325L, 360L, config = config)
  expect_gt(actual$distance_km, 1000)
  expect_lt(actual$distance_km, 1120)
})

test_that("a polygon inside a cell receives only a partial source allocation", {
  config <- test_config()
  target <- test_square(342L, config = config)
  overlap <- pg_crosswalk(target, "source_id", pgid = 342L, config = config)
  expect_equal(nrow(overlap), 1L)
  expect_gt(overlap$cell_fraction, 0.03)
  expect_lt(overlap$cell_fraction, 0.06)
  expect_equal(overlap$target_fraction, 1, tolerance = 1e-6)
})

test_that("completing a gap changes what a one-row lag means", {
  config <- test_config()
  x <- data.frame(pgid = 1L, year = c(2000L, 2002L), value = c(10, 20))
  row_lag <- pg_temporal_lag(x, "value", time = "year", config = config)
  complete <- pg_complete_panel(x, time = "year", times = 2000:2002,
                                cells = 1L, config = config)
  calendar <- pg_temporal_lag(complete, "value", time = "year", config = config)
  expect_equal(row_lag$value_lag1[2], 10)
  expect_true(is.na(calendar$value_lag1[calendar$year == 2002]))
})
