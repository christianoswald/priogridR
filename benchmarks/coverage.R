# Run against each installed version in a separate R library:
# Rscript benchmarks/coverage.R regional
# Rscript benchmarks/coverage.R global
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1L, args %in% c("regional", "global"))
cells <- seq_len(if (args == "regional") 2000L else 259200L)
periods <- 1990:2020
# Eight observed periods per cell; the reference spans 31 periods.
x <- expand.grid(pgid = cells, year = periods[seq_len(8L)])
x$value <- ifelse(x$pgid %% 10L == 0L, NA_real_, 1)
cat("priogridR", as.character(utils::packageVersion("priogridR")),
    "|", args, "|", nrow(x), "observed rows\n")
print(system.time({
  result <- priogridR::pg_coverage(
    x, time = "year", variables = "value", by = "cell",
    reference_ids = cells, reference_time = periods
  )
}))
stopifnot(nrow(result) == length(cells),
          sum(result$n_present) == nrow(x),
          sum(result$n_observed_missing) == sum(is.na(x$value)))
