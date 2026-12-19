test_that("crosswalk identifier names cannot overwrite output columns", {
  for (name in c("pgid", "overlap_area_km2", "allocation_area_km2",
                 "cell_fraction", "target_fraction")) {
    for (assignment in c("centroid", "largest", "fractional")) {
      expect_error(pg_crosswalk(NULL, name, assignment = assignment),
                   "reserved for a crosswalk output column")
    }
  }
})

test_that("resolution comparisons allow missing values but not infinities", {
  reference <- data.frame(pgid = 1:3, value = c(1, NA_real_, 3))
  for (detail in c("summary", "cells")) {
    for (infinite in c(Inf, -Inf)) {
      candidate <- transform(reference, value = c(1, 2, infinite))
      expect_error(pg_compare_resolutions(reference, candidate, "value",
                                          detail = detail), "infinite values")
      expect_error(pg_compare_resolutions(candidate, reference, "value",
                                          detail = detail), "infinite values")
    }
  }
  expect_equal(pg_compare_resolutions(reference, reference, "value")$n_matched, 2)
})

test_that("separators inside labels do not combine distinct tuples", {
  data <- data.frame(
    pgid = 1L, a = c("A\rB", "A"), b = c("C", "B\rC"), value = c(10, 20)
  )
  expect_equal(pg_aggregate(data, "value", by = c("a", "b"))$value, c(10, 20))
  cw <- data.frame(pgid = 1L, region = "r", overlap_area_km2 = 1, cell_fraction = 1)
  weighted <- pg_area_weight(data, cw, "value", "region", "extensive",
                             group = c("a", "b"))
  expect_equal(nrow(weighted), 2)
  expect_equal(weighted$value[match(data$a, weighted$a)], data$value)
  expect_equal(weighted$value_coverage, c(1, 1))

  panel <- data.frame(pgid = 1L, year = 2020:2021,
                      a = c("A.B", "A"), b = c("C", "B.C"), value = c(10, 20))
  lagged <- pg_temporal_lag(panel, "value", time = "year", group = c("a", "b"),
                            config = test_config())
  expect_true(all(is.na(lagged$value_lag1)))
})

test_that("large decay powers yield finite standardized weights", {
  neighbors <- data.frame(pgid = c(1L, 1L, 2L), neighbor_pgid = c(2L, 3L, 1L),
                          distance_km = c(0.1, 10, 100))
  weights <- pg_weights(neighbors, "inverse_distance", power = 1000)
  expect_equal(weights$weight, c(1, 0, 1))
  expect_error(pg_weights(neighbors, "inverse_distance", row_standardize = FALSE,
                          power = 1000), "not finite")
})
