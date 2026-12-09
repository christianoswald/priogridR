#' Assert compatibility of PRIO-GRID objects
#'
#' Checks all requested compatibility dimensions and reports detected problems
#' together rather than stopping at the first mismatch.
#'
#' @param ... Two or more data frames, `pg_result` objects, rasters, or
#'   configurations.
#' @param check Compatibility dimensions to check.
#' @param config Optional configuration applied to objects lacking retained
#'   grid metadata.
#' @param id Cell identifier column for data frames.
#' @param time Optional temporal column.
#' @return A compatibility report, invisibly. Incompatible inputs raise an error.
#' @examples
#' config <- priogrid::pg_config(nrow = 2, ncol = 3, verbose = FALSE)
#' x <- data.frame(pgid = 1:3, value = 1:3)
#' y <- data.frame(pgid = 4:6, value = 4:6)
#' pg_assert_compatible(x, y, config = config)
#' @export
pg_assert_compatible <- function(...,
                                 check = c("grid", "crs", "time", "keys"),
                                 config = NULL, id = "pgid", time = NULL) {
  objects <- list(...)
  if (length(objects) < 2L) stop("Supply at least two objects.", call. = FALSE)
  allowed <- c("grid", "crs", "time", "keys")
  if (!length(check) || any(!check %in% allowed) || anyDuplicated(check)) {
    stop("`check` must contain unique values from: grid, crs, time, keys.", call. = FALSE)
  }
  metadata <- lapply(objects, pg_metadata, config = config, id = id, time = time)
  problems <- pg_compatibility_problems(metadata, check)
  if ("keys" %in% check) {
    key_classes <- list()
    for (object in objects) {
      if (is.data.frame(object) || inherits(object, "pg_result")) {
        data <- pg_data_component(object)
        if (is.null(time) && length(pg_time_candidates(data)) > 1L) {
          stop("Supply `time` explicitly when temporal columns are ambiguous.", call. = FALSE)
        }
        keys <- pg_key_frame(data, id, time %||% pg_detect_time_column(data))
        key_classes[[length(key_classes) + 1L]] <- lapply(keys, class)
        if (anyDuplicated(keys)) problems <- c(problems, "Duplicate keys prevent compatibility.")
      }
    }
    if (length(key_classes) > 1L &&
        !all(vapply(key_classes[-1L], identical, logical(1), key_classes[[1L]]))) {
      problems <- c(problems, "Key columns have different classes or names.")
    }
  }
  if (length(problems)) {
    stop("PRIO-GRID objects are not compatible:\n- ",
         paste(unique(problems), collapse = "\n- "), call. = FALSE)
  }
  invisible(structure(
    list(compatible = TRUE, checks = check, problems = character(), metadata = metadata),
    class = "pg_compatibility"
  ))
}

pg_compatibility_problems <- function(metadata, check) {
  problems <- character()
  for (pair in utils::combn(seq_along(metadata), 2L, simplify = FALSE)) {
    reference <- metadata[[pair[1L]]]
    current <- metadata[[pair[2L]]]
    label <- paste0("object ", pair[1L], " and object ", pair[2L])
    if ("grid" %in% check) {
      if (is.null(reference$grid) || is.null(current$grid)) {
        problems <- c(problems, paste0("Grid compatibility cannot be established for ", label, "."))
      } else {
        fields <- c("nrow", "ncol", "n_cells", "resolution", "extent")
        if (!identical(reference$grid[fields], current$grid[fields])) {
          problems <- c(problems, paste0("Grid definitions differ between ", label, "."))
        }
      }
    }
    if ("crs" %in% check && !is.null(reference$grid) && !is.null(current$grid) &&
        !identical(reference$grid$crs, current$grid$crs)) {
      problems <- c(problems, paste0("Coordinate reference systems differ between ", label, "."))
    }
    if ("time" %in% check) {
      a <- reference$time; b <- current$time
      if (!identical(is.null(a$column), is.null(b$column))) {
        problems <- c(problems, paste0("One of ", label, " is temporal and the other is static."))
      } else if (!is.null(a$column) && (!identical(a$class, b$class) ||
                                        (!is.null(a$resolution) && !is.null(b$resolution) && !identical(a$resolution, b$resolution)))) {
        problems <- c(problems, paste0("Temporal classes or declared resolutions differ between ", label, "."))
      }
    }
  }
  unique(problems)
}

