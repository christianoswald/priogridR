#' Calculate PRIO-GRID coverage
#'
#' Distinguishes structurally absent keys from present rows containing missing
#' measurements relative to an explicit grid and temporal reference.
#'
#' @param x A data frame or `pg_result` with a tabular component.
#' @param id Cell identifier column.
#' @param time Optional temporal column.
#' @param variables Measurement columns used to count observed missing values.
#' @param config PRIO-GRID configuration defining reference cells.
#' @param reference_ids Optional explicit reference cell identifiers.
#' @param reference_time Optional explicit reference periods.
#' @param by Summary dimension.
#' @return A data frame with expected, present, structurally absent,
#'   outside-reference, incomplete-key, and in-reference missing-value counts.
#'   Grouped summaries attach an `unassigned_rows` count for excluded rows
#'   that cannot be assigned to a reference group.
#' @examples
#' config <- priogrid::pg_config(nrow = 2, ncol = 3, verbose = FALSE)
#' x <- data.frame(pgid = c(1, 3), value = c(1, NA))
#' pg_coverage(x, config = config)
#' @export
pg_coverage <- function(x, id = "pgid", time = NULL, variables = NULL,
                        config = pg_stored_config(x) %||% priogrid::pg_current_config(),
                        reference_ids = NULL, reference_time = NULL,
                        by = c("overall", "cell", "time", "variable")) {
  by <- match.arg(by)
  data <- pg_data_component(x)
  validate_columns(data, c(id, time))
  variables <- pg_selected_variables(data, variables, id, time)
  if (is.null(reference_ids)) {
    if (is.null(config)) stop("Supply `config` or `reference_ids`.", call. = FALSE)
    reference_ids <- pg_cell_lookup(config)$pgid
  }
  if (anyNA(reference_ids) || anyDuplicated(reference_ids)) {
    stop("`reference_ids` must contain unique, non-missing values.", call. = FALSE)
  }
  if (!is.null(time)) {
    if (is.null(reference_time)) reference_time <- sort(unique(data[[time]][!is.na(data[[time]])]))
    if (anyNA(reference_time) || anyDuplicated(reference_time)) {
      stop("`reference_time` must contain unique, non-missing values.", call. = FALSE)
    }
  } else if (!is.null(reference_time)) {
    stop("`reference_time` requires a `time` column.", call. = FALSE)
  }
  keys <- c(id, time)
  complete <- stats::complete.cases(data[keys])
  if (anyDuplicated(data[complete, keys, drop = FALSE])) {
    stop("`x` contains duplicate reference keys; summarize or resolve them first.",
         call. = FALSE)
  }
  in_reference <- complete & data[[id]] %in% reference_ids
  if (!is.null(time)) in_reference <- in_reference & data[[time]] %in% reference_time
  outside <- complete & !in_reference
  present_data <- data[in_reference, , drop = FALSE]
  periods <- if (is.null(time)) 1L else length(reference_time)
  expected_total <- as.double(length(reference_ids)) * periods

  make_row <- function(expected, subset, outside_reference, incomplete_keys,
                       selected = variables) {
    present <- nrow(subset)
    missing <- sum(vapply(subset[selected], function(z) sum(is.na(z)), numeric(1)))
    data.frame(
      n_expected = as.double(expected), n_present = as.integer(present),
      n_structurally_absent = max(0, expected - present),
      n_outside_reference = as.integer(outside_reference),
      n_incomplete_keys = as.integer(incomplete_keys),
      n_observed_missing = as.double(missing),
      coverage_share = if (expected) present / expected else NA_real_
    )
  }
  overall <- make_row(expected_total, present_data, sum(outside), sum(!complete))
  if (by == "overall") return(overall)
  if (by == "variable") {
    out <- overall[rep(1L, length(variables)), , drop = FALSE]
    out$variable <- variables
    out$n_observed_missing <- vapply(
      present_data[variables], function(z) sum(is.na(z)), numeric(1)
    )
    rownames(out) <- NULL
    return(out[c("variable", names(overall))])
  }
  reference <- if (by == "cell") reference_ids else reference_time
  column <- if (by == "cell") id else {
    if (is.null(time)) stop("`time` is required for `by = \"time\"`.", call. = FALSE)
    time
  }
  expected_each <- if (by == "cell") periods else length(reference_ids)
  group_index <- match(data[[column]], reference)
  groups <- split(seq_len(nrow(data)),
                  factor(group_index, levels = seq_along(reference)))
  rows <- lapply(groups, function(group) {
    make_row(expected_each, data[group[in_reference[group]], , drop = FALSE],
             sum(outside[group]), sum(!complete[group]))
  })
  out <- if (length(rows)) do.call(rbind, rows) else overall[FALSE, , drop = FALSE]
  rownames(out) <- NULL
  out[[column]] <- reference
  out <- out[c(column, names(overall))]
  attr(out, "unassigned_rows") <- c(
    n_outside_reference = sum(outside & is.na(group_index)),
    n_incomplete_keys = sum(!complete & is.na(group_index))
  )
  out
}

