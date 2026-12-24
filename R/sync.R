#' Extract sync port pulses
#'
#' Turns the sync port signal changes in the event data into one row per
#' pulse, where a pulse runs from the signal going high (1) to it going low
#' (0) again. With several recordings, pulses are numbered within each
#' recording. Signal changes without a time or value are ignored.
#'
#' @param events Event data from [read_g3_events()].
#' @param direction `"in"` for the signal received from external equipment,
#'   such as stimulus onsets sent by a stimulus computer, or `"out"` for the
#'   signal the glasses send by themselves during every recording.
#'
#' @return A tibble with columns `recording` (if `events` has one), `pulse`
#'   (running number), `onset`, `offset` and `duration` (seconds). `offset`
#'   is `NA` if the recording ended while the signal was high. Groups of a
#'   grouped tibble are kept if their columns are still in the result.
#'
#' @examples
#' events <- read_g3_events(g3_example())
#' g3_syncport(events, direction = "out")
#' @export
g3_syncport <- function(events, direction = c("in", "out")) {
  direction <- match.arg(direction)
  pulses <- syncport_pulses(events, direction)
  restore_groups(pulses, events)
}

syncport_pulses <- function(events, direction) {
  check_df(events, c("time", "type", "direction", "value"), "events")
  by_recording(events, function(e, id) {
    p <- pulses_one(e, direction)
    if (is.null(id)) p else p |> add_recording(id)
  })
}

pulses_one <- function(events, direction) {
  s <- events |>
    dplyr::filter(type == "syncport", direction %in% .env$direction, !is.na(time),
                  !is.na(value)) |>
    dplyr::arrange(time) |>
    dplyr::mutate(previous = dplyr::lag(value, default = 0))
  onset <- s$time[s$value == 1 & s$previous != 1]
  offset <- s$time[s$value == 0 & s$previous == 1][seq_along(onset)]
  tibble::tibble(pulse = seq_along(onset), onset, offset, duration = offset - onset)
}

#' Extract API events
#'
#' Returns the events sent to the glasses through their API during the
#' recording, for example with the `send-event` call from an experiment
#' script. Each event has a tag and an object, which can hold any JSON value.
#'
#' @inheritParams g3_syncport
#'
#' @return A tibble with columns `recording` (if `events` has one), `onset`
#'   (seconds since the start of the recording), `tag` and `object` (the
#'   object as a JSON string, or `NA` if the event has none). Pass it to
#'   [g3_epochs()] to cut epochs at the events. Groups of a grouped tibble
#'   are kept if their columns are still in the result.
#'
#' @examples
#' events <- read_g3_events(g3_example())
#' g3_api_events(events)
#' @export
g3_api_events <- function(events) {
  check_df(events, c("time", "type", "data"), "events")
  e <- events |> drop_groups() |> dplyr::filter(type == "event")
  d <- e$data |> dplyr::coalesce("{}") |> parse_lines()
  if (is.null(d)) {
    stop("The `data` column of `events` holds text that is not JSON.", call. = FALSE)
  }
  e |>
    dplyr::select(dplyr::any_of("recording"), onset = time) |>
    dplyr::mutate(
      tag = pluck_chr(d, "tag"),
      object = d |> purrr::map_chr(json_object)
    ) |>
    restore_groups(events)
}

json_object <- function(data) {
  object <- if (is.list(data)) data[["object"]]
  if (is.null(object)) NA_character_ else to_json(object)
}

#' Add sync port information to samples
#'
#' Adds the sync port state and the most recent pulse to each sample of gaze
#' or IMU data. With several recordings, samples are matched to the pulses
#' of their own recording through the `recording` column.
#'
#' @param x A data frame with a `time` column, such as the output of
#'   [read_g3_gaze()] or [read_g3_imu()].
#' @inheritParams g3_syncport
#'
#' @return `x` with three added columns: `syncport` (1 while the signal is
#'   high, 0 otherwise), `pulse` (number of the most recent pulse onset, `NA`
#'   before the first one) and `pulse_time` (seconds since that onset). All
#'   three are `NA` for samples without a time. If `x` is a grouped tibble,
#'   the result has the same groups.
#'
#' @examples
#' rec <- read_g3(g3_example())
#' gaze <- g3_add_syncport(rec$gaze, rec$events, direction = "out")
#' gaze |>
#'   dplyr::filter(syncport == 1) |>
#'   dplyr::select(time, pulse, pulse_time)
#' @export
g3_add_syncport <- function(x, events, direction = c("in", "out")) {
  check_df(x, "time", "x")
  direction <- match.arg(direction)
  pulses <- syncport_pulses(events, direction)
  check_recordings(x, events)
  x |>
    drop_groups() |>
    dplyr::mutate(
      sync_state(time, pulses_for(.env$pulses, dplyr::cur_group()[["recording"]])),
      .by = dplyr::any_of("recording")
    ) |>
    restore_groups(x)
}

sync_state <- function(time, pulses) {
  last <- findInterval(time, pulses$onset) |> dplyr::na_if(0L)
  offset <- pulses$offset[last]
  high <- !is.na(last) & (is.na(offset) | time < offset)
  high[is.na(time)] <- NA
  tibble::tibble(syncport = as.integer(high), pulse = pulses$pulse[last],
                 pulse_time = time - pulses$onset[last])
}

#' Cut samples into epochs
#'
#' Returns the samples from `before` seconds before to `after` seconds after
#' each onset, for example to analyse pupil responses to stimuli. The onsets
#' are the sync port pulses in the event data, or any table of onsets, such
#' as the API events from [g3_api_events()] or the trial onsets of an
#' experiment. With several recordings, each recording is cut at its own
#' onsets.
#'
#' @inheritParams g3_add_syncport
#' @param events Event data from [read_g3_events()], to cut at the sync port
#'   pulses, or a data frame with an `onset` column in seconds since the
#'   start of the recording. With a `recording` column, each recording is
#'   cut at its own onsets; without one, every recording is cut at all
#'   onsets. Onsets that are `NA` or infinite are left out with a warning.
#'   The other columns of the data frame, such as a condition or the
#'   `tag` of an API event, are copied to the samples of each epoch, except
#'   `time`, `epoch` and `epoch_time`.
#' @param before,after Seconds to keep before and after each onset.
#' @param direction Sync port direction, used with event data; see
#'   [g3_syncport()].
#' @param pulses Which sync port pulses to use, as pulse numbers. Defaults
#'   to all. Numbers that match no pulse give a warning. To use some rows of
#'   a table of onsets, filter the table instead.
#'
#' @return The selected rows of `x`, sorted by time within each epoch, with
#'   added columns `epoch` (running number of the onset within the
#'   recording) and `epoch_time` (seconds relative to the onset). Epochs cut
#'   at sync port pulses also get `pulse`, the pulse number. Columns copied
#'   from a table of onsets replace columns of `x` with the same name.
#'   Samples can appear in more than one epoch if epochs overlap. Onsets
#'   without any samples around them give no epoch, with a warning. If `x`
#'   is a grouped tibble, the result has the same groups.
#'
#' @examples
#' rec <- read_g3(g3_example())
#' ep <- g3_epochs(rec$gaze, rec$events, before = 1, after = 5, direction = "out")
#' dplyr::count(ep, epoch)
#'
#' trials <- data.frame(onset = c(2, 12, 22), condition = c("a", "b", "a"))
#' ep <- g3_epochs(rec$gaze, trials, before = 0.5, after = 3)
#' dplyr::count(ep, epoch, condition)
#' @export
g3_epochs <- function(x, events, before = 0, after = 1,
                      direction = c("in", "out"), pulses = NULL) {
  check_df(x, "time", "x")
  check_number(before, "before", from = 0)
  check_number(after, "after", from = 0)
  direction <- match.arg(direction)
  onsets <- epoch_onsets(events, direction, pulses)
  check_recordings(x, events)
  extra <- setdiff(names(onsets), c("recording", "onset", "time", "epoch", "epoch_time"))
  out <- by_recording(x, function(xi, id) {
    p <- pulses_for(onsets, id) |> dplyr::arrange(onset)
    xi <- xi |>
      dplyr::filter(!is.na(time)) |>
      dplyr::arrange(time) |>
      dplyr::select(!dplyr::any_of(c(extra, "epoch", "epoch_time")))
    rows <- rows_between(xi$time, p$onset - before, p$onset + after)
    n <- pmax(rows$last - rows$first + 1L, 0L)
    epoch <- rep(seq_len(nrow(p)), n)
    cut <- xi[sequence(n, from = rows$first), ]
    cut$epoch <- epoch
    cut$epoch_time <- cut$time - p$onset[epoch]
    dplyr::bind_cols(cut, p[epoch, extra])
  })
  warn_empty_epochs(out, x, onsets)
  out |> restore_groups(x)
}

warn_empty_epochs <- function(epochs, x, onsets) {
  ids <- unique(x[["recording"]]) %||% list(NULL)
  wanted <- ids |> purrr::map_int(\(id) nrow(pulses_for(onsets, id))) |> sum()
  found <- epochs |> dplyr::distinct(dplyr::pick(dplyr::any_of(c("recording", "epoch")))) |> nrow()
  n <- wanted - found
  if (n > 0L) {
    warning(sprintf(ngettext(n, "%d onset has no samples around it and gets no epoch.",
                             "%d onsets have no samples around them and get no epoch."), n),
            call. = FALSE)
  }
}

epoch_onsets <- function(events, direction, pulses) {
  if (is.data.frame(events) && "onset" %in% names(events)) {
    if (!is.null(pulses)) {
      stop("`pulses` selects sync port pulses. Filter the table of onsets instead.",
           call. = FALSE)
    }
    if (!is.numeric(events$onset)) {
      stop("The `onset` column of `events` must be numeric.", call. = FALSE)
    }
    n <- sum(!is.finite(events$onset))
    if (n > 0L) {
      warning(sprintf(ngettext(n, "%d onset in `events` has no value and is left out.",
                               "%d onsets in `events` have no value and are left out."), n),
              call. = FALSE)
    }
    return(events |> drop_groups() |> dplyr::filter(is.finite(onset)))
  }
  if (!is.null(pulses) && (!is.numeric(pulses) || anyNA(pulses))) {
    stop("`pulses` must be pulse numbers.", call. = FALSE)
  }
  p <- syncport_pulses(events, direction)
  if (!is.null(pulses)) {
    unknown <- setdiff(pulses, p$pulse)
    if (length(unknown) > 0L) {
      warning("No sync port pulse numbered ", paste(unknown, collapse = ", "), ".",
              call. = FALSE)
    }
    p <- p |> dplyr::filter(pulse %in% pulses)
  }
  p |> dplyr::select(dplyr::any_of(c("recording", "pulse", "onset")))
}

#' Reshape pupil data to long format
#'
#' Reshapes the pupil columns of gaze data to one row per sample and eye,
#' which suits plotting and mixed-effects models.
#'
#' @param gaze Gaze data from [read_g3_gaze()], possibly with added columns.
#'
#' @return A tibble with the columns of `gaze` that do not belong to one eye
#'   (such as `recording`, `time`, `epoch` or `epoch_time`, if present, and
#'   columns you added), plus `eye` (`"left"` or `"right"`) and `pupil`.
#'   Groups of a grouped tibble are kept if their columns are still in the
#'   result.
#'
#' @examples
#' gaze <- read_g3_gaze(g3_example())
#' g3_pupil_long(gaze)
#' @export
g3_pupil_long <- function(gaze) {
  check_df(gaze, c("time", "left_pupil", "right_pupil"), "gaze")
  by_eye <- sample_columns() |> stringr::str_subset("^(left|right|valid)_")
  gaze |>
    drop_groups() |>
    dplyr::select(!dplyr::any_of(by_eye), left_pupil, right_pupil) |>
    tidyr::pivot_longer(c(left_pupil, right_pupil), names_to = "eye", values_to = "pupil",
                        names_pattern = "(.*)_pupil") |>
    restore_groups(gaze)
}

by_recording <- function(x, fun) {
  x <- drop_groups(x)
  if (!"recording" %in% names(x) || nrow(x) == 0L) {
    return(fun(x, x[["recording"]]))
  }
  ids <- unique(x$recording)
  x |>
    split(match(x$recording, ids)) |>
    unname() |>
    purrr::map2(ids, fun) |>
    purrr::list_rbind()
}

check_recordings <- function(x, events) {
  if (!"recording" %in% names(x)) {
    if (several_recordings(events)) {
      stop("`events` holds several recordings, but `x` has no `recording` ",
           "column to match them to.", call. = FALSE)
    }
    return(invisible())
  }
  if ("recording" %in% names(events)) {
    x$recording |> setdiff(events$recording) |> warn_recordings(what = "No events")
  }
  invisible()
}

pulses_for <- function(pulses, id) {
  if (is.null(id) || !"recording" %in% names(pulses)) {
    return(pulses)
  }
  pulses[pulses$recording %in% id, ]
}
