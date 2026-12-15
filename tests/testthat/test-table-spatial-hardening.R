test_that("missing grouping keys are retained and reserved names are refused", {
  x <- data.frame(pgid = 1:4, a = c("x.y", "x", NA, NA),
                  b = c("z", "y.z", "z", "z"), value = c(1, NA, NA, 2))
  groups <- pg_missingness(x, "value", group_columns = c("a", "b"), by = "group")
  expect_equal(nrow(groups), 3L)
  expect_equal(sum(groups$n_observed), 4L)
  expect_equal(sum(groups$n_missing), 2)
  expect_equal(groups$n_observed[is.na(groups$a)], 2L)
  x$a[] <- NA_character_
  all_unknown <- pg_missingness(x, "value", group_columns = "a", by = "group")
  expect_true(is.na(all_unknown$a))
  expect_equal(all_unknown$n_observed, 4L)
  expect_equal(nrow(pg_missingness(x[FALSE, ], "value",
                                  group_columns = "a", by = "group")), 0L)
  x$variable <- x$a
  expect_error(pg_missingness(x, "value", group_columns = "variable",
                              by = "group"), "conflict")
})

test_that("variable binding widens consistently and rejects incompatible columns", {
  a <- data.frame(pgid = 1L, value = 2L)
  b <- data.frame(pgid = 2L, value = 2.5)
  config <- test_config()
  for (policy in c("first", "last")) {
    actual <- pg_bind(a, b, along = "variables", conflict = policy, config = config)
    expect_identical(actual$value, c(2, 2.5))
    expect_error(pg_bind(a, transform(b, value = "text"), along = "variables",
                         conflict = policy, config = config), "Incompatible types")
  }
})

test_that("completing an empty panel retains column types and validates fills", {
  config <- test_config()
  empty <- data.frame(pgid = integer(), year = integer(), n = integer(),
                      date = as.Date(character()), status = factor(levels = "open"))
  complete <- function(fill = NULL) pg_complete_panel(
    empty, time = "year", cells = 1:2, times = 2000:2001, fill = fill, config = config
  )
  expect_identical(complete()$n, rep(NA_integer_, 4L))
  expect_s3_class(complete()$date, "Date")
  filled <- complete(list(n = 0, date = as.Date("2000-12-31"), status = "open"))
  expect_identical(filled$n, rep(0L, 4L))
  expect_identical(filled$date, rep(as.Date("2000-12-31"), 4L))
  expect_identical(filled$status, factor(rep("open", 4L)))
  expect_error(complete(list(n = 0.5)), "Incompatible")
  expect_error(complete(list(status = "closed")), "Incompatible")
  expect_error(complete(list(date = "2000-12-31")), "Incompatible")
})

test_that("spatial summaries cannot overwrite keys or input columns", {
  config <- test_config()
  x <- data.frame(pgid = 1:2, value = c(2, 3))
  expect_error(pg_spatial_lag(x, "value", name = "pgid", config = config),
               "already exists")
  expect_error(pg_buffer_summary(x, "value", radius = 0, name = "value",
                                 config = config), "already exists")
})
