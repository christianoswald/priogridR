test_that("area weighting rejects generated column collisions", {
  data <- data.frame(pgid = 1L, value = 10, value_coverage = 5)
  cw <- data.frame(pgid = 1L, region = "a", overlap_area_km2 = 2,
                   cell_fraction = 0.5)
  expect_error(
    pg_area_weight(data, cw, c("value", "value_coverage"), "region", "extensive"),
    "Output column names collide: value_coverage"
  )
  expect_error(
    pg_area_weight(data, cw, "value", "region", "extensive",
                   group = "value_coverage"),
    "Output column names collide: value_coverage"
  )
})

test_that("matched crosswalk rows must have usable allocation weights", {
  data <- data.frame(pgid = 1:2, value = c(10, NA_real_))
  cw <- data.frame(pgid = 1:3, region = c("a", "a", NA),
                   overlap_area_km2 = c(5, 5, NA),
                   cell_fraction = c(0.5, 0.5, NA))
  allocated <- function(x, na_rm = FALSE) {
    pg_area_weight(data, x, "value", "region", "extensive", na_rm = na_rm)
  }
  for (bad in c(NA_real_, Inf, -1)) {
    invalid <- cw
    invalid$cell_fraction[2] <- bad
    expect_error(allocated(invalid), "matched rows: 2")
    invalid <- cw
    invalid$overlap_area_km2[2] <- bad
    expect_error(allocated(invalid), "matched rows: 2")
  }
  strict <- allocated(cw)
  available <- allocated(cw, na_rm = TRUE)
  expect_true(is.na(strict$value))
  expect_equal(available$value, 5)
  expect_equal(strict$value_coverage, 0.5)
  expect_equal(available$value_coverage, strict$value_coverage)
})

test_that("resolution comparisons reject ambiguous names", {
  x <- data.frame(pgid = 1L, value = 0, value_reference = "key")
  y <- transform(x, value = 2)
  for (detail in c("summary", "cells")) {
    expect_error(
      pg_compare_resolutions(x, y, "value", by = "value_reference", detail = detail),
      "Output column names collide: value_reference"
    )
  }
  expect_error(
    pg_compare_resolutions(x, y, "value", suffix = c("_difference", "_new"),
                           detail = "cells"),
    "Output column names collide: value_difference"
  )
  result <- pg_compare_resolutions(x, y, "value", detail = "cells")
  expect_equal(result$value_absolute_difference, 2)
  expect_true(is.na(result$value_relative_difference))
})

test_that("weighted means distinguish invalid, missing, and zero weights", {
  aggregate <- function(w, na_rm = FALSE) {
    data <- data.frame(region = "a", value = c(10, 20), w = w)
    pg_aggregate(data, "value", by = "region", fun = "mean",
                 weights = "w", na_rm = na_rm)$value
  }
  for (bad in c(Inf, -Inf, -1)) {
    expect_error(aggregate(c(1, bad), na_rm = TRUE), "finite, non-negative")
  }
  expect_true(is.na(aggregate(c(1, NA_real_))))
  expect_equal(aggregate(c(1, NA_real_), na_rm = TRUE), 10)
  expect_true(is.na(aggregate(c(0, 0), na_rm = TRUE)))
})
