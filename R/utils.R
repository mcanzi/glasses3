read_rows <- function(file, to_rows, type = NULL) {
  stop_if_zip(file)
  con <- gzfile(file, open = "rt")
  on.exit(close(con))
  lines <- tryCatch(readLines(con, warn = FALSE, encoding = "UTF-8"), error = function(e) {
    stop("Could not read ", file, ": ", conditionMessage(e), ". The file may be damaged.",
         call. = FALSE)
  })
  not_utf8 <- !validUTF8(lines)
  lines[not_utf8] <- "invalid UTF-8"
  numbers <- grep("\\S", lines)
  if (length(numbers) == 0L) {
    if (!file_starts_with(file, c(0x1f, 0x8b))) {
      warning(file, " is empty. The recording or the copy may be incomplete.", call. = FALSE)
    }
    return(to_rows(list()))
  }
  lines[1] <- drop_bom(lines[1])
  blocks <- numbers |>
    split((seq_along(numbers) - 1L) %/% 20000L) |>
    purrr::map(\(block) read_block(lines, block, to_rows, type))
  damaged <- blocks |> purrr::map("damaged") |> purrr::list_c()
  if (length(damaged) > 0L) {
    warn_damaged(file, damaged, length(numbers), any(not_utf8))
  }
  rows <- blocks |> purrr::map("rows") |> purrr::list_rbind()
  if (nrow(rows) == 0L && any(purrr::map_int(blocks, "records") > 0L)) {
    warning(file, " holds no ", type, " data. Is it the right file?", call. = FALSE)
  }
  rows |> dplyr::arrange(time)
}

read_block <- function(lines, numbers, to_rows, type) {
  damaged <- integer(0)
  parsed <- parse_lines(lines[numbers])
  if (is.null(parsed)) {
    ok <- lines[numbers] |> purrr::map_lgl(\(l) isTRUE(jsonlite::validate(l)))
    damaged <- numbers[!ok]
    parsed <- parse_lines(lines[numbers[ok]])
  }
  recs <- parsed |> purrr::keep(is.list)
  wanted <- if (is.null(type)) recs else recs[pluck_chr(recs, "type") %in% type]
  list(rows = to_rows(wanted), records = length(recs), damaged = damaged)
}

warn_damaged <- function(file, bad, total, not_utf8) {
  n <- length(bad)
  shown <- bad |> utils::head(5L) |> paste(collapse = ", ")
  if (n > 5L) shown <- paste0(shown, ", ...")
  hint <- if (n == total) {
    "No line could be read. Is this a Glasses 3 data file in UTF-8?"
  } else if (not_utf8) {
    "Some lines are not valid UTF-8."
  } else {
    "The file may be incomplete."
  }
  warning(sprintf(
    ngettext(n, "%s: skipped %d damaged line (line %s). %s",
             "%s: skipped %d damaged lines (lines %s). %s"),
    file, n, shown, hint
  ), call. = FALSE)
}

parse_lines <- function(lines) {
  if (length(lines) == 0L) {
    return(list())
  }
  parsed <- tryCatch(
    paste0("[", paste(lines, collapse = ","), "]") |> jsonlite::parse_json(),
    error = function(e) NULL
  )
  if (length(parsed) == length(lines)) parsed
}

to_json <- function(x) {
  list(x) |>
    rapply(exact_number, classes = "numeric", how = "replace") |>
    purrr::pluck(1) |>
    jsonlite::toJSON(auto_unbox = TRUE, digits = NA, null = "null", json_verbatim = TRUE) |>
    as.character()
}

exact_number <- function(x) {
  if (is.infinite(x) || jsonlite::parse_json(sprintf("%.15g", x)) == x) {
    return(x)
  }
  structure(sprintf("%.17g", x), class = "json")
}

field <- function(x, name) {
  lapply(x, \(e) if (is.list(e)) e[[name]] else NULL)
}

holds_numbers <- function(v, n) lengths(v) == n & vapply(v, is.numeric, logical(1))

pluck_num <- function(x, name) {
  v <- field(x, name)
  out <- rep(NA_real_, length(v))
  ok <- holds_numbers(v, 1L)
  out[ok] <- v[ok] |> unlist(use.names = FALSE)
  out
}

pluck_chr <- function(x, name) {
  v <- field(x, name)
  out <- rep(NA_character_, length(v))
  ok <- lengths(v) == 1L
  out[ok] <- v[ok] |> unlist(use.names = FALSE) |> as.character()
  out
}

pluck_vec <- function(x, name, prefix, suffix = c("x", "y", "z")) {
  v <- x |> field(name) |> lapply(unlist, use.names = FALSE)
  ok <- holds_numbers(v, length(suffix))
  out <- matrix(NA_real_, nrow = length(v), ncol = length(suffix),
                dimnames = list(NULL, paste(prefix, suffix, sep = "_")))
  out[ok, ] <- v[ok] |> unlist() |> as.numeric() |> matrix(ncol = length(suffix), byrow = TRUE)
  tibble::as_tibble(out)
}

`%||%` <- function(a, b) if (is.null(a)) b else a

resolve_file <- function(path, stream, default) {
  if (!dir.exists(path)) {
    return(path)
  }
  rec <- tryCatch(read_recording_file(path), error = function(e) NULL)
  name <- purrr::pluck(rec, stream, "file")
  if (!is.character(name) || length(name) != 1L) {
    name <- default
  }
  file.path(path, name)
}

scalar_chr <- function(x) {
  if (is.atomic(x) && length(x) == 1L && !is.na(x)) as.character(x) else NA_character_
}

scalar_num <- function(x) {
  if (is.numeric(x) && length(x) == 1L) as.numeric(x) else NA_real_
}

is_number <- function(x) {
  is.numeric(x) && length(x) == 1L && !is.na(x)
}

read_recording_file <- function(path) {
  check_folder(path)
  file <- file.path(path, "recording.g3")
  if (!file.exists(file)) {
    stop("No recording.g3 in ", path, ". Is this a Glasses 3 recording folder?",
         call. = FALSE)
  }
  text <- readLines(file, warn = FALSE, encoding = "UTF-8") |> paste(collapse = "\n")
  rec <- if (validUTF8(text)) {
    tryCatch(text |> drop_bom() |> jsonlite::parse_json(simplifyVector = TRUE),
             error = function(e) NULL)
  }
  if (is.null(names(rec))) {
    stop("Could not read ", file, ". The file may be damaged.", call. = FALSE)
  }
  rec
}

drop_bom <- function(line) stringr::str_remove(line, "^\ufeff")

sampling_rate <- function(time) {
  steps <- time |> sort() |> diff()
  steps <- steps[steps > 0]
  if (length(steps) == 0L) {
    return(NA_real_)
  }
  1 / stats::median(steps)
}

rounding <- 1e-9

rows_between <- function(time, from, to) {
  list(first = findInterval(from - rounding, time, left.open = TRUE) + 1L,
       last = findInterval(to + rounding, time))
}

check_number <- function(x, what, above = -Inf, from = -Inf, to = Inf, unit = NULL) {
  if (is_number(x) && is.finite(x) && x > above && x >= from && x <= to) {
    return(invisible())
  }
  kind <- if (above == 0) {
    "positive number"
  } else if (from == 0 && to == 1) {
    "number between 0 and 1"
  } else if (from == 0) {
    "non-negative number"
  } else if (from > -Inf) {
    paste("number of at least", from)
  } else {
    "number"
  }
  stop("`", what, "` must be a single ", kind, if (!is.null(unit)) paste(" of", unit), ".",
       call. = FALSE)
}

check_folder <- function(path, folder = "recording folder") {
  if (!is.character(path) || length(path) != 1L || is.na(path)) {
    stop("`path` must be the path to a ", folder, ".", call. = FALSE)
  }
  if (file.exists(path) && !dir.exists(path)) {
    stop_if_zip(path)
    stop("`path` must be a ", folder, ", not a file: ", path, call. = FALSE)
  }
  if (!dir.exists(path)) {
    stop(stringr::str_to_sentence(folder), " not found: ", path, call. = FALSE)
  }
}

stop_if_zip <- function(file) {
  if (file_starts_with(file, c(0x50, 0x4b, 0x03, 0x04))) {
    stop(file, " is a ZIP archive. Unzip it first.", call. = FALSE)
  }
}

file_starts_with <- function(file, bytes) {
  identical(readBin(file, "raw", length(bytes)), as.raw(bytes))
}

warn_recordings <- function(what, ids) {
  if (length(ids) > 0L) {
    warning(what, ngettext(length(ids), " for recording: ", " for recordings: "),
            paste(ids, collapse = ", "), call. = FALSE)
  }
}

several_recordings <- function(d) {
  "recording" %in% names(d) && dplyr::n_distinct(d$recording) > 1L
}

validity_cols <- c("valid", "valid_left", "valid_right")

sample_columns <- function() {
  c(names(gaze_table(list())), "pupil", "inserted", "syncport", "pulse_time", "epoch_time",
    "clock_time", "frame", "left_azimuth", "right_azimuth", "left_elevation", "right_elevation",
    "vergence", "left_velocity", "right_velocity")
}

is_imu <- function(x) {
  any(c("accel_x", "gyro_x", "mag_x") %in% names(x))
}

get_gaze <- function(x) {
  if (!inherits(x, "g3_recording")) {
    return(x)
  }
  if (is.null(x$gaze)) {
    stop("This recording was read without gaze data. Use `read_g3()` with ",
         "\"gaze\" in `data`.", call. = FALSE)
  }
  x$gaze
}

check_df <- function(x, cols, what,
                     numeric = setdiff(cols, c("recording", "type", "direction", "data"))) {
  if (!is.data.frame(x) || !all(cols %in% names(x))) {
    stop("`", what, "` must be a data frame with columns: ",
         paste(cols, collapse = ", "), call. = FALSE)
  }
  wrong <- numeric |> purrr::discard(\(col) is.numeric(x[[col]]) || all(is.na(x[[col]])))
  if (length(wrong) > 0L) {
    stop("These columns of `", what, "` must be numeric: ",
         paste(wrong, collapse = ", "), call. = FALSE)
  }
}

restore_groups <- function(out, x) {
  vars <- x |> dplyr::group_vars() |> intersect(names(out))
  if (length(vars) == 0L) {
    return(out)
  }
  out |>
    dplyr::group_by(dplyr::across(dplyr::all_of(vars)), .drop = dplyr::group_by_drop_default(x))
}

drop_groups <- function(x) {
  x |> dplyr::ungroup() |> tibble::as_tibble()
}

utc_time <- function(x = character(0), ...) {
  as.POSIXct(x, tz = "UTC", ...)
}
