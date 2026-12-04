#' Compare PRIO-GRID datasets
#'
#' Compares configuration, keys, missingness, types, and selected values while
#' keeping absent keys distinct from observed missing values.
#'
#' @param x,y Data frames or `pg_result` objects.
#' @param id Cell identifier column.
#' @param time Optional temporal column.
#' @param variables Variables to compare. Common non-key columns are used by
#'   default.
#' @param tolerance Numeric equality tolerance.
#' @param config_x,config_y Optional configurations for the two objects.
#' @return A `pg_comparison` object. `compatible` is `NA` if the grid cannot
#'   be verified; comparisons then use the supplied keys only. Known
#'   incompatibility suppresses matching. Factors are compared by label;
#'   difference summaries use finite numeric pairs only.
#' @examples
#' config <- priogrid::pg_config(nrow = 2, ncol = 3, verbose = FALSE)
#' x <- data.frame(pgid = 1:3, value = 1:3)
#' y <- data.frame(pgid = 2:4, value = c(2, 3, 5))
#' pg_compare(x, y, config_x = config, config_y = config)
#' @export
pg_compare <- function(x, y, id = "pgid", time = NULL, variables = NULL,
                       tolerance = sqrt(.Machine$double.eps),
                       config_x = NULL, config_y = NULL) {
  if (!is.numeric(tolerance) || length(tolerance) != 1L || !is.finite(tolerance) || tolerance < 0) {
    stop("`tolerance` must be one non-negative number.", call. = FALSE)
  }
  a <- pg_data_component(x); b <- pg_data_component(y)
  if (is.null(time) && (!is.null(pg_detect_time_column(a)) || !is.null(pg_detect_time_column(b)))) {
    stop("Supply `time` explicitly when comparing temporal data.", call. = FALSE)
  }
  keys <- c(id, time)
  pg_key_frame(a, id, time); pg_key_frame(b, id, time)
  if (anyDuplicated(a[keys]) || anyDuplicated(b[keys])) stop("Inputs must have unique comparison keys.", call. = FALSE)
  if (is.null(variables)) variables <- intersect(setdiff(names(a), keys), setdiff(names(b), keys))
  variables <- pg_selected_variables(a, variables, id, time)
  validate_columns(b, variables)
  metadata <- list(pg_metadata(x, config_x, id, time),
                   pg_metadata(y, config_y, id, time))
  unknown_grid <- any(vapply(metadata, function(z) is.null(z$grid), logical(1)))
  checks <- if (unknown_grid) "time" else c("grid", "crs", "time")
  problems <- pg_compatibility_problems(metadata, checks)
  if (!identical(lapply(a[keys], class), lapply(b[keys], class))) {
    problems <- c(problems, "Key columns have different classes.")
  }
  compatibility <- if (length(problems)) FALSE else if (unknown_grid) NA else TRUE
  compatibility_error <- if (length(problems)) {
    paste(problems, collapse = " ")
  } else if (unknown_grid) {
    "Grid compatibility cannot be established; comparisons are by supplied keys only."
  } else NULL

  if (identical(compatibility, FALSE)) {
    key_summary <- data.frame(shared = NA_integer_, x_only = NA_integer_,
                              y_only = NA_integer_)
    ix <- iy <- integer()
  } else {
    a_keys <- a[keys]; b_keys <- b[keys]
    x_row <- unique_helper_name(a_keys, ".pg_x_row")
    y_row <- unique_helper_name(b_keys, ".pg_y_row")
    a_keys[[x_row]] <- seq_len(nrow(a))
    b_keys[[y_row]] <- seq_len(nrow(b))
    matched <- merge(a_keys, b_keys, by = keys, all = TRUE, sort = FALSE)
    shared <- !is.na(matched[[x_row]]) & !is.na(matched[[y_row]])
    ix <- matched[[x_row]][shared]
    iy <- matched[[y_row]][shared]
    key_summary <- data.frame(shared = sum(shared),
                              x_only = sum(is.na(matched[[y_row]])),
                              y_only = sum(is.na(matched[[x_row]])))
  }
  comparison_variables <- if (identical(compatibility, FALSE)) character() else variables
  variable_summary <- do.call(rbind, lapply(comparison_variables, function(variable) {
    left <- a[[variable]][ix]; right <- b[[variable]][iy]
    if (!is.atomic(left) || !is.atomic(right) ||
        is.complex(left) || is.complex(right) ||
        !is.null(dim(a[[variable]])) || !is.null(dim(b[[variable]]))) {
      stop("Unsupported comparison column: ", variable, ".", call. = FALSE)
    }
    paired_missing <- is.na(left) & is.na(right)
    one_missing <- xor(is.na(left), is.na(right))
    comparable <- !is.na(left) & !is.na(right)
    equal <- rep(FALSE, length(left))
    differences <- numeric()
    if (is.numeric(left) && is.numeric(right) &&
        identical(is.object(left), is.object(right)) &&
        (!is.object(left) || identical(class(left), class(right)))) {
      finite <- comparable & is.finite(left) & is.finite(right)
      differences <- as.double(left[finite]) - as.double(right[finite])
      equal[finite] <- abs(differences) <= tolerance
      nonfinite <- comparable & !finite
      equal[nonfinite] <- left[nonfinite] == right[nonfinite]
    } else {
      l <- if (is.factor(left)) as.character(left) else left
      r <- if (is.factor(right)) as.character(right) else right
      if (identical(class(l), class(r))) {
        equal[comparable] <- l[comparable] == r[comparable]
      }
    }
    data.frame(
      variable = variable, class_x = class(left)[[1L]], class_y = class(right)[[1L]],
      n_shared_keys = length(left), n_equal = sum(equal), n_unequal = sum(comparable & !equal),
      n_paired_missing = sum(paired_missing), n_one_sided_missing = sum(one_missing),
      mean_difference = if (length(differences)) mean(differences) else NA_real_,
      max_abs_difference = if (length(differences)) max(abs(differences)) else NA_real_,
      stringsAsFactors = FALSE
    )
  }))
  if (is.null(variable_summary)) {
    variable_summary <- data.frame(
      variable = character(), class_x = character(), class_y = character(),
      n_shared_keys = integer(), n_equal = integer(), n_unequal = integer(),
      n_paired_missing = integer(), n_one_sided_missing = integer(),
      mean_difference = numeric(), max_abs_difference = numeric()
    )
  }
  structure(list(
    compatible = compatibility, compatibility_error = compatibility_error,
    keys = key_summary,
    missingness_x = if (length(variables)) pg_missingness(a, variables, id, time) else data.frame(),
    missingness_y = if (length(variables)) pg_missingness(b, variables, id, time) else data.frame(),
    variables = variable_summary,
    metadata_x = metadata[[1L]],
    metadata_y = metadata[[2L]]
  ), class = "pg_comparison")
}

#' @rdname pg_compare
#' @param ... Additional arguments, currently unused.
#' @export
print.pg_comparison <- function(x, ...) {
  cat("<pg_comparison>\n")
  cat("  Compatible: ", if (is.na(x$compatible)) "unverified" else if (x$compatible) "yes" else "no", "\n", sep = "")
  cat("  Keys: ", x$keys$shared, " shared; ", x$keys$x_only, " x-only; ", x$keys$y_only, " y-only\n", sep = "")
  cat("  Variables compared: ", nrow(x$variables), "\n", sep = "")
  invisible(x)
}

