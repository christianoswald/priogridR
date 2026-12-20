test_that("multi-column joins keep distinct tuples and preserve row order", {
  x <- data.frame(id = c("A\rB", "A", "shared"),
                  period = c("C", "B\rC", "D"), left = 1:3)
  y <- data.frame(id = c("shared", "A", "right"),
                  period = c("D", "B\rC", "E"), right = 4:6)
  by <- c("id", "period")
  joined <- pg_join(x, y, by = by, join = "full", relationship = "one-to-one")
  expect_identical(joined$id, c(x$id, "right"))
  expect_identical(joined$left, c(1:3, NA_integer_))
  expect_identical(joined$right, c(NA_integer_, 5L, 4L, 6L))
  expect_equal(nrow(pg_join(x, y, by = by, join = "inner")), 2)
  expect_error(pg_join(x, y, by = by, unmatched = "error"),
               "Unmatched keys detected")
  expect_equal(nrow(pg_join(x, y[0, ], by = by)), nrow(x))
})

test_that("comparisons do not pair keys with ambiguous concatenations", {
  x <- data.frame(id = c("A\rB", "shared"), period = c("C", "D"),
                  value = c(1, 2))
  y <- data.frame(id = c("A", "shared"), period = c("B\rC", "D"),
                  value = c(3, 5))
  counts <- pg_compare(x, y, id = "id", time = "period")$keys
  expect_equal(counts, data.frame(shared = 1, x_only = 1, y_only = 1))
  summary <- pg_compare_resolutions(x, y, "value", by = c("id", "period"))
  expect_equal(summary$n_matched, 1)
  expect_equal(summary$mean_difference, 3)
  cells <- pg_compare_resolutions(x, y, "value", by = c("id", "period"),
                                  detail = "cells")
  expect_equal(nrow(cells), 3)
  expect_equal(cells$value_difference[!is.na(cells$value_difference)], 3)
})

test_that("panel completion distinguishes subsecond timestamps", {
  t0 <- as.POSIXct("2024-01-01 12:00:00", tz = "UTC")
  data <- data.frame(pgid = 1L, instant = t0 + c(0.125, 0.25),
                     value = c(7, 8))
  completed <- pg_complete_panel(data, time = "instant", cells = 1L,
                                 config = test_config())
  expect_equal(completed$instant, data$instant)
  expect_equal(completed$value, data$value)
})

test_that("only nonzero weights can propagate missing spatial lag values", {
  x <- data.frame(pgid = 1:3, value = c(0, 8, NA_real_))
  weights <- data.frame(pgid = c(1L, 1L), neighbor_pgid = 2:3,
                        weight = c(0.5, 0))
  lag <- function(w, na_rm = FALSE, data = x) {
    pg_spatial_lag(data, "value", weights = w, na_rm = na_rm,
                   config = test_config())$value_spatial_lag[1L]
  }
  expect_equal(lag(weights), 4)
  expect_equal(lag(weights, data = x[1:2, ]), 4)
  weights$weight[2] <- 0.5
  expect_true(is.na(lag(weights)))
  expect_equal(lag(weights, na_rm = TRUE), 4)
  weights$weight[] <- 0
  expect_true(is.na(lag(weights)))
  expect_true(is.na(lag(weights, na_rm = TRUE)))
})
