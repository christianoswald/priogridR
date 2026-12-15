#' Summarize observed missing values
#'
#' Missingness is calculated only among rows present in `x`; structurally
#' absent cell-periods are handled by [pg_coverage()]. Missing grouping keys
#' are retained as groups. Grouping names cannot collide with summary columns.
#'
#' @param x A data frame or `pg_result` with a tabular component.
#' @param variables Columns to summarize. By default, all non-key and
#'   non-grouping columns are used.
#' @param id Cell identifier column.
#' @param time Optional temporal column.
#' @param group_columns Optional grouping columns.
#' @param by Summary dimension: variable, cell, time, or group.
#' @return A data frame with observed, missing, non-missing, and missing-share
#'   columns.
#' @examples
#' x <- data.frame(pgid = 1:3, value = c(1, NA, 3))
#' pg_missingness(x)
#' @export
pg_missingness <- function(x, variables = NULL, id = "pgid", time = NULL,
                           group_columns = NULL,
                           by = c("variable", "cell", "time", "group")) {
  by <- match.arg(by)
  data <- pg_data_component(x)
  validate_columns(data, c(id, time, group_columns))
  variables <- pg_selected_variables(data, variables, id, time, group_columns)
  if (!length(variables)) stop("No variables are available to summarize.", call. = FALSE)
  if (by == "cell") group <- id else if (by == "time") {
    if (is.null(time)) stop("`time` is required for `by = \"time\"`.", call. = FALSE)
    group <- time
  } else if (by == "group") {
    if (!length(group_columns)) stop("`group_columns` is required for `by = \"group\"`.", call. = FALSE)
    group <- group_columns
  } else group <- NULL

  reserved <- c("variable", "n_observed", "n_missing", "n_non_missing", "missing_share")
  collisions <- intersect(group, reserved)
  if (length(collisions)) {
    stop("Grouping columns conflict with summary names: ",
         paste(collisions, collapse = ", "), ". Rename them first.", call. = FALSE)
  }

  if (!length(group)) {
    groups <- list(seq_len(nrow(data)))
    representatives <- data.frame(variable = NA_character_, stringsAsFactors = FALSE)
  } else {
    # Encode each column independently; NA has its own code, and
    # separator characters in labels cannot collide with encoded keys.
    codes <- lapply(data[group], function(z) match(z, unique(z)))
    key <- do.call(paste, c(unname(codes), list(sep = ":", recycle0 = TRUE)))
    first <- !duplicated(key)
    representatives <- data[first, group, drop = FALSE]
    groups <- split(seq_len(nrow(data)), factor(key, levels = key[first]))
  }

  out <- do.call(rbind, lapply(variables, function(variable) {
    missing <- is.na(data[[variable]])
    result <- representatives
    result$variable <- rep(variable, length(groups))
    result$n_observed <- lengths(groups, use.names = FALSE)
    result$n_missing <- vapply(groups, function(i) sum(missing[i]), numeric(1),
                                USE.NAMES = FALSE)
    result
  }))
  out$n_non_missing <- out$n_observed - out$n_missing
  out$missing_share <- rep(NA_real_, nrow(out))
  observed <- out$n_observed > 0L
  out$missing_share[observed] <- out$n_missing[observed] / out$n_observed[observed]
  rownames(out) <- NULL
  out
}

