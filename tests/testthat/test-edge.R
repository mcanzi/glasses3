test_that("NA in the recording column is kept as its own recording", {
  recs <- list_g3_recordings(two_recordings())
  gaze <- read_g3_gaze(recs)
  events <- read_g3_events(recs)
  gaze$recording[gaze$recording == "rec_b"] <- NA
  events$recording[events$recording == "rec_b"] <- NA
  one_gaze <- read_g3_gaze(g3_example())
  one_events <- read_g3_events(g3_example())
  filled <- g3_fill_gaps(gaze)
  expect_equal(sum(!filled$inserted), nrow(gaze))
  expect_equal(sum(is.na(filled$recording)), sum(filled$recording %in% "rec_a"))
  p <- g3_syncport(events, "out")
  expect_equal(nrow(p), 2 * nrow(g3_syncport(one_events, "out")))
  expect_equal(sum(is.na(p$recording)), nrow(p) / 2)
  tagged <- g3_add_syncport(gaze, events, "out")
  expect_equal(nrow(tagged), nrow(gaze))
  expect_equal(tagged$pulse[is.na(tagged$recording)], tagged$pulse[tagged$recording %in% "rec_a"])
  ep <- g3_epochs(gaze, events, after = 1, direction = "out")
  expect_equal(nrow(ep), 2 * nrow(g3_epochs(one_gaze, one_events, after = 1, direction = "out")))
})

test_that("g3_epochs keeps the samples within the window of each pulse", {
  rec <- read_g3(g3_example())
  ep <- g3_epochs(rec$gaze, rec$events, before = 0.5, after = 2, direction = "out")
  p <- g3_syncport(rec$events, "out")
  manual <- vapply(p$onset, function(o) {
    sum(rec$gaze$time >= o - 0.5 & rec$gaze$time <= o + 2)
  }, integer(1))
  expect_equal(as.vector(table(factor(ep$pulse, levels = p$pulse))), manual)
  expect_true(all(ep$epoch_time >= -0.5 - 1e-9 & ep$epoch_time <= 2 + 1e-9))
  withr::local_seed(1)
  shuffled <- rec$gaze[sample(nrow(rec$gaze)), ]
  expect_equal(g3_epochs(shuffled, rec$events, before = 0.5, after = 2, direction = "out"), ep)
  some <- g3_epochs(rec$gaze, rec$events, before = 0.5, after = 2, direction = "out",
                    pulses = c(2, 4))
  expect_equal(unique(some$pulse), c(2L, 4L))
})

test_that("functions accept data without rows", {
  gaze <- read_g3_gaze(g3_example())
  events <- read_g3_events(g3_example())
  g0 <- gaze[0, ]
  e0 <- events[0, ]
  expect_equal(nrow(g3_fill_gaps(g0)), 0)
  expect_equal(nrow(g3_fill_gaps(gaze[1, ])), 1)
  expect_equal(nrow(g3_gaze_angles(g0)), 0)
  expect_equal(nrow(g3_pupil_long(g0)), 0)
  expect_equal(nrow(g3_syncport(e0)), 0)
  expect_equal(names(g3_syncport(e0)), names(g3_syncport(events)))
  ep0 <- g3_epochs(g0, events)
  expect_equal(nrow(ep0), 0)
  expect_equal(names(g3_fill_gaps(ep0)), c(names(ep0), "inserted"))
  ds <- g3_downsample(g0)
  expect_equal(nrow(ds), 0)
  expect_true(all(c("time", "samples", "left_pupil") %in% names(ds)))
  expect_warning(ep <- g3_epochs(gaze, e0), "No events")
  expect_equal(nrow(ep), 0)
  expect_true(all(c("epoch", "epoch_time", "pulse") %in% names(ep)))
})

test_that("missing timestamps do not break the processing functions", {
  gaze <- read_g3_gaze(g3_example())
  gaze$time[5] <- NA
  filled <- g3_fill_gaps(gaze)
  expect_equal(sum(!filled$inserted), nrow(gaze))
  expect_true(is.na(utils::tail(filled$time, 1)))
  ep <- g3_epochs(gaze, read_g3_events(g3_example()), after = 1, direction = "out")
  expect_gt(nrow(ep), 0)
  expect_false(anyNA(ep$time))
  expect_true(is.na(glasses3:::sampling_rate(1)))
})

test_that("g3_fill_gaps uses the measured rate when it is not 50 or 100 Hz", {
  x <- data.frame(time = (0:119) / 60, left_pupil = 4, valid = TRUE)
  filled <- g3_fill_gaps(x[-30, ])
  expect_equal(sum(filled$inserted), 1)
  expect_equal(nrow(filled), 120)
})

test_that("input checks give clear errors", {
  rec <- read_g3(g3_example())
  expect_error(g3_fill_gaps(data.frame(x = 1)), "data frame with columns")
  expect_error(plot_g3_pupil(rec$gaze[1, ]), "at least two samples")
  expect_error(plot_g3_gaze(rec$gaze[1, ]), "at least two samples")
  expect_error(read_g3_gaze(1), "paths to recordings")
})

test_that("an empty folder lists no recordings", {
  recs <- list_g3_recordings(withr::local_tempdir())
  expect_equal(nrow(recs), 0)
  expect_equal(names(recs), c("recording", "path", "name", "participant", "created", "duration"))
  expect_s3_class(recs$created, "POSIXct")
  expect_type(recs$duration, "double")
})

test_that("empty, damaged and missing data files are handled", {
  full <- read_g3_gaze(g3_example())
  r1 <- synthetic_recording(duration = 2)
  write_gz(character(0), file.path(r1, "gazedata.gz"))
  empty <- read_g3_gaze(r1)
  expect_equal(nrow(empty), 0)
  expect_equal(names(empty), names(full))
  r2 <- synthetic_recording(duration = 2)
  write_gz(c("not json", "{broken"), file.path(r2, "gazedata.gz"))
  expect_warning(damaged <- read_g3_gaze(r2), "skipped 2 damaged lines")
  expect_equal(nrow(damaged), 0)
  r3 <- synthetic_recording(duration = 2)
  file.remove(file.path(r3, "gazedata.gz"))
  expect_error(read_g3(r3), "File not found")
  expect_null(read_g3(r3, data = "events")$gaze)
})

test_that("events without a payload are kept", {
  r <- synthetic_recording(duration = 2)
  lines <- c('{"type":"syncport","timestamp":0.5,"data":{"direction":"out","value":1}}',
             '{"type":"custom","timestamp":1.0}')
  write_gz(lines, file.path(r, "eventdata.gz"))
  ev <- read_g3_events(r)
  expect_equal(ev$type, c("syncport", "custom"))
  expect_equal(ev$data[2], "{}")
  expect_true(is.na(ev$value[2]))
})

test_that("plots work without a recording column and with missing data", {
  rec <- read_g3(g3_example())
  gaze <- rec$gaze
  gaze$recording <- NULL
  events <- rec$events
  events$recording <- NULL
  expect_draws(plot_g3_pupil(gaze, events))
  ep <- g3_epochs(gaze, events, before = 0.2, after = 1, direction = "out")
  expect_draws(plot_g3_pupil(ep))
  ep$left_pupil <- NA_real_
  ep$right_pupil <- NA_real_
  expect_draws(plot_g3_pupil(ep))
  off <- rec$gaze
  off$gaze2d_x <- 2
  expect_draws(plot_g3_gaze(off, type = "density"))
  grDevices::pdf(NULL)
  shown <- withVisible(plot(rec))
  grDevices::dev.off()
  expect_false(shown$visible)
  expect_identical(shown$value, rec)
})

test_that("read_g3 falls back to the default file names", {
  r <- synthetic_recording(duration = 2)
  writeLines('{"name":"Minimal","duration":2.0}', file.path(r, "recording.g3"))
  rec <- read_g3(r)
  expect_equal(nrow(rec$gaze), 200)
  expect_true(is.na(rec$info$files$gaze))
  expect_true(is.na(rec$info$gaze_samples))
})

test_that("damaged compressed data give a clear error", {
  r <- synthetic_recording(duration = 20)
  f <- file.path(r, "gazedata.gz")
  bytes <- readBin(f, "raw", file.size(f))
  mid <- seq(length(bytes) %/% 2, length.out = 40)
  bytes[mid] <- as.raw(255 - as.integer(bytes[mid]))
  writeBin(bytes, f)
  expect_error(suppressWarnings(read_g3_gaze(r)), "gazedata.gz.*The file may be damaged")
})

test_that("a data file that is not gzip is read as damaged lines", {
  r <- synthetic_recording(duration = 2)
  withr::local_seed(1)
  junk <- as.raw(c(sample(128:255, 3000, TRUE), 10, sample(128:255, 3000, TRUE), 10))
  writeBin(junk, file.path(r, "gazedata.gz"))
  expect_warning(gaze <- read_g3_gaze(r), "damaged line")
  expect_equal(nrow(gaze), 0)
})

test_that("a byte order mark is ignored", {
  bom <- as.raw(c(0xef, 0xbb, 0xbf))
  r <- synthetic_recording(duration = 2)
  f <- file.path(r, "gazedata.gz")
  con <- gzfile(f, "rb")
  bytes <- readBin(con, "raw", 1e7)
  close(con)
  con <- gzfile(f, "wb")
  writeBin(c(bom, bytes), con)
  close(con)
  rec_file <- file.path(r, "recording.g3")
  writeBin(c(bom, readBin(rec_file, "raw", file.size(rec_file))), rec_file)
  expect_no_warning(gaze <- read_g3_gaze(r))
  expect_equal(nrow(gaze), 200)
  expect_no_warning(info <- read_g3_info(r))
  expect_equal(info$duration, 2)
})

test_that("a ZIP archive gives a clear error", {
  r <- synthetic_recording(duration = 2)
  fake_zip(file.path(r, "gazedata.gz"))
  expect_error(read_g3_gaze(r), "gazedata.gz is a ZIP archive")
  zip <- file.path(r, "recording.zip")
  fake_zip(zip)
  expect_error(read_g3(zip), "recording.zip is a ZIP archive")
  expect_error(read_g3_info(zip), "ZIP archive")
  expect_error(list_g3_recordings(zip), "ZIP archive")
})

test_that("a damaged recording.g3 gives a clear error and is listed without metadata", {
  root <- two_recordings()
  writeLines('{"name":', file.path(root, "rec_b", "recording.g3"))
  expect_error(read_g3_info(file.path(root, "rec_b")), "Could not read")
  writeLines("[1, 2]", file.path(root, "rec_a", "recording.g3"))
  expect_error(read_g3_info(file.path(root, "rec_a")), "Could not read")
  expect_warning(recs <- list_g3_recordings(root), "Could not read recording.g3")
  expect_equal(nrow(recs), 2)
  expect_true(all(is.na(recs$name)))
  expect_equal(nrow(read_g3_gaze(recs)), 2 * nrow(read_g3_gaze(g3_example())))
})

test_that("duplicated rows do not break the sampling rate", {
  gaze <- read_g3_gaze(g3_example())
  doubled <- dplyr::bind_rows(gaze, gaze)
  expect_equal(glasses3:::sampling_rate(doubled$time), 50, tolerance = 0.01)
  filled <- g3_fill_gaps(doubled)
  expect_equal(sum(filled$inserted), 0)
  expect_error(g3_fill_gaps(gaze, rate = Inf), "single positive number")
})

test_that("columns of the wrong type give a clear error", {
  gaze <- read_g3_gaze(g3_example())
  events <- read_g3_events(g3_example())
  text_time <- gaze |> dplyr::mutate(time = as.character(time))
  expect_error(g3_fill_gaps(text_time), "must be numeric: time")
  expect_error(g3_downsample(text_time), "must be numeric: time")
  expect_error(g3_epochs(text_time, events, direction = "out"), "must be numeric: time")
  expect_error(g3_add_syncport(text_time, events, "out"), "must be numeric: time")
  expect_error(g3_gaze_velocity(text_time), "must be numeric: time")
  expect_error(plot_g3_pupil(text_time), "must be numeric: time")
  text_pupil <- gaze |> dplyr::mutate(left_pupil = as.character(left_pupil))
  expect_error(g3_pupil_long(text_pupil), "must be numeric: left_pupil")
  text_dir <- gaze |> dplyr::mutate(left_direction_x = as.character(left_direction_x))
  expect_error(g3_gaze_angles(text_dir), "must be numeric: left_direction_x")
  all_na <- gaze |> dplyr::mutate(left_pupil = NA)
  expect_equal(nrow(g3_pupil_long(all_na)), 2 * nrow(gaze))
})

test_that("plots ignore samples without a time", {
  rec <- read_g3(g3_example())
  gaze <- rec$gaze
  gaze$time[c(1, 50)] <- NA
  expect_draws(plot_g3_pupil(gaze, rec$events, direction = "out"))
  expect_draws(plot_g3_gaze(gaze))
  gaze$time <- NA_real_
  expect_error(plot_g3_pupil(gaze), "with a time")
  rec$gaze$time[5] <- NA
  expect_false(is.na(summary(rec)$max_gap))
})

test_that("a missing start time gives a warning", {
  rec <- read_g3(g3_example())
  info <- rec$info
  info$created <- as.POSIXct(NA, tz = "UTC")
  expect_warning(out <- g3_add_clock_time(rec$gaze, info), "No start time")
  expect_true(all(is.na(out$clock_time)))
  recs <- list_g3_recordings(dirname(g3_example()))
  recs$created <- as.POSIXct(NA, tz = "UTC")
  expect_warning(g3_add_clock_time(rec$gaze, recs), "No start time for recording: recording")
})

test_that("event data that are not JSON give a clear error", {
  events <- read_g3_events(g3_example())
  bad <- dplyr::bind_rows(events, tibble::tibble(recording = "recording", time = 1,
                                                 type = "event", data = "{broken"))
  expect_error(g3_api_events(bad), "not JSON")
  missing <- dplyr::bind_rows(events, tibble::tibble(recording = "recording", time = 1,
                                                     type = "event", data = NA_character_))
  api <- g3_api_events(missing)
  expect_true(is.na(api$tag))
  expect_true(is.na(api$object))
})

test_that("payloads that are not JSON objects do not stop the readers", {
  r <- synthetic_recording(duration = 2)
  write_gz(c('{"type":"event","timestamp":1,"data":"hello"}',
             '{"type":"event","timestamp":2,"data":5}'), file.path(r, "eventdata.gz"))
  write_gz(c('{"type":"gaze","timestamp":0,"data":{"gaze2d":[0.5,0.5]}}',
             '{"type":"gaze","timestamp":0.02,"data":"x"}',
             '{"type":"gaze","timestamp":0.04,"data":{"eyeleft":3}}',
             '{"type":"gaze","timestamp":0.06,"data":{"gaze2d":[0.5]}}',
             '{"type":"gaze","timestamp":0.08,"data":{"gaze2d":[null,null]}}',
             '{"type":"gaze","timestamp":0.1,"data":{"gaze2d":["a","b"]}}'),
           file.path(r, "gazedata.gz"))
  write_gz('{"type":"imu","timestamp":0,"data":[1,2]}', file.path(r, "imudata.gz"))
  ev <- read_g3_events(r)
  expect_equal(ev$data, c("\"hello\"", "5"))
  expect_true(all(is.na(ev$direction)))
  gaze <- read_g3_gaze(r)
  expect_equal(gaze$valid, c(TRUE, FALSE, FALSE, FALSE, FALSE, FALSE))
  expect_true(all(is.na(gaze$left_pupil)))
  expect_true(is.na(read_g3_imu(r)$accel_x))
  api <- g3_api_events(ev)
  expect_true(all(is.na(api$tag)))
  expect_true(all(is.na(api$object)))
})

test_that("event data that only parse when joined give a clear error", {
  ev <- tibble::tibble(time = 1:2, type = "event", data = c("1,2", '{"tag":"a"}'))
  expect_error(g3_api_events(ev), "not JSON")
})

test_that("values of the wrong type in recording.g3 give NA", {
  r <- synthetic_recording(duration = 2)
  writeLines(paste0('{"name":{"a":1},"duration":"abc","created":"yesterday",',
                    '"gaze":"gazedata.gz","meta-folder":["meta","x"]}'),
             file.path(r, "recording.g3"))
  expect_warning(info <- read_g3_info(r), "Could not read the start time \"yesterday\"")
  expect_true(is.na(info$name))
  expect_identical(info$duration, NA_real_)
  expect_identical(info$gaze_samples, NA_integer_)
  expect_true(is.na(info$files$gaze))
  expect_equal(info$participant, "synthetic")
  expect_output(print(info), "Duration:    NA s")
  expect_warning(recs <- list_g3_recordings(r),
                 "start time")
  expect_true(is.na(recs$duration))
  expect_equal(nrow(suppressWarnings(read_g3_gaze(r))), 200)
})

test_that("the duration is a number however recording.g3 writes it", {
  r <- synthetic_recording(duration = 2)
  writeLines('{"name":"x","duration":30}', file.path(r, "recording.g3"))
  expect_identical(read_g3_info(r)$duration, 30)
})

test_that("g3_fill_gaps fills each epoch and each eye separately", {
  rec <- read_g3(g3_example())
  ep <- g3_epochs(rec$gaze, rec$events, before = 0.5, after = 1, direction = "out")
  gappy <- ep[-c(10:12, 60:61), ]
  filled <- g3_fill_gaps(gappy)
  expect_equal(nrow(filled), nrow(ep))
  expect_equal(sum(filled$inserted), 5)
  expect_false(anyNA(filled$epoch))
  expect_false(anyNA(filled$pulse))
  expect_equal(filled$epoch, ep$epoch)
  offsets <- filled |> dplyr::summarise(r = diff(range(time - epoch_time)), .by = epoch)
  expect_true(all(offsets$r < 1e-9))
  long <- g3_pupil_long(rec$gaze)
  filled_long <- g3_fill_gaps(long[-(5:8), ])
  expect_equal(nrow(filled_long), nrow(long))
  expect_identical(filled_long$eye, long$eye)
})

test_that("g3_fill_gaps works out the clock time of the new rows", {
  rec <- read_g3(g3_example())
  x <- g3_add_clock_time(rec$gaze, rec)[-(5:6), ]
  filled <- g3_fill_gaps(x)
  expect_false(anyNA(filled$clock_time))
  expect_equal(as.numeric(filled$clock_time) - filled$time,
               rep(as.numeric(rec$info$created), nrow(filled)))
})

test_that("duplicated recordings in g3_add_clock_time are handled", {
  rec <- read_g3(g3_example())
  recs <- list_g3_recordings(dirname(g3_example()))
  expect_equal(nrow(g3_add_clock_time(rec$gaze, dplyr::bind_rows(recs, recs))),
               nrow(rec$gaze))
  later <- recs
  later$created <- later$created + 1
  expect_error(g3_add_clock_time(rec$gaze, dplyr::bind_rows(recs, later)),
               "more than one start time")
})

test_that("paths are checked before reading", {
  expect_error(read_g3(1), "path to a recording folder")
  expect_error(read_g3_gaze(NA_character_), "paths to recordings")
  missing <- file.path(tempdir(), "no_such_folder")
  expect_error(read_g3_gaze(c(g3_example(), missing)), "File not found")
})

test_that("lines without a valid timestamp give a warning", {
  r <- synthetic_recording(duration = 2)
  lines <- c('{"type":"gaze","timestamp":0,"data":{}}',
             '{"type":"gaze","timestamp":"abc","data":{}}',
             '{"type":"gaze","data":{}}')
  write_gz(lines, file.path(r, "gazedata.gz"))
  expect_warning(gaze <- read_g3_gaze(r), "2 lines have no valid timestamp")
  expect_equal(sum(is.na(gaze$time)), 2)
})

test_that("a file without any readable line says so", {
  r <- synthetic_recording(duration = 2)
  write_gz(c("time;x", "1;2"), file.path(r, "gazedata.gz"))
  expect_warning(read_g3_gaze(r), "No line could be read")
})

test_that("g3_downsample leaves out samples without a time", {
  gaze <- read_g3_gaze(g3_example())[1:10, ]
  gaze$time[3] <- NA
  ds <- g3_downsample(gaze, bin = 0.1)
  expect_false(anyNA(ds$time))
  expect_equal(sum(ds$samples), 9)
})

test_that("an empty plot window gives a clear error", {
  rec <- read_g3(g3_example())
  ep <- g3_epochs(rec$gaze, rec$events, before = 0.2, after = 1, direction = "out")
  expect_error(plot_g3_pupil(rec$gaze, from = 100, to = 200), "no samples between")
  expect_error(plot_g3_gaze(rec$gaze, from = 100, to = 200), "no samples between")
  expect_error(plot_g3_pupil(ep, from = 5, to = 6), "no samples between")
})

test_that("plot and theme arguments are checked", {
  gaze <- read_g3_gaze(g3_example())
  expect_error(plot_g3_gaze(gaze, type = "density", bins = 0), "`bins` must be")
  expect_error(plot_g3_gaze(gaze, type = "density", bins = NA), "`bins` must be")
  expect_error(plot_g3_gaze(gaze, type = "density", bins = "a"), "`bins` must be")
  expect_error(plot_g3_gaze(gaze, type = "density", bins = c(10, 20)), "`bins` must be")
  expect_draws(plot_g3_gaze(gaze, type = "density", bins = 1))
  expect_error(theme_g3("a"), "`base_size` must be")
  expect_error(theme_g3(NA), "`base_size` must be")
  expect_error(theme_g3(0), "`base_size` must be")
})

test_that("list_g3_recordings checks `recursive`", {
  root <- dirname(g3_example())
  expect_error(list_g3_recordings(root, recursive = NA), "`recursive` must be")
  expect_error(list_g3_recordings(root, recursive = "yes"), "`recursive` must be")
})

test_that("g3_epochs warns about pulses and onsets it cannot use", {
  rec <- read_g3(g3_example())
  expect_error(g3_epochs(rec$gaze, rec$events, pulses = "a", direction = "out"),
               "`pulses` must be pulse numbers")
  expect_error(g3_epochs(rec$gaze, rec$events, pulses = NA, direction = "out"),
               "`pulses` must be pulse numbers")
  expect_warning(ep <- g3_epochs(rec$gaze, rec$events, pulses = c(1, 99), direction = "out"),
                 "No sync port pulse numbered 99")
  expect_equal(unique(ep$pulse), 1L)
  onsets <- data.frame(onset = c(2, NA, Inf))
  expect_warning(ep <- g3_epochs(rec$gaze, onsets, after = 1), "2 onsets in `events` have no value")
  expect_equal(unique(ep$epoch), 1L)
})

test_that("a folder path that is a file gives a clear error", {
  file <- file.path(g3_example(), "gazedata.gz")
  expect_error(read_g3(file), "must be a recording folder, not a file")
  expect_error(read_g3_info(file.path(g3_example(), "recording.g3")),
               "must be a recording folder, not a file")
})

test_that("reading the same recording twice gives an error", {
  path <- g3_example()
  expect_error(read_g3_gaze(c(path, path)), "same file more than once")
  expect_error(read_g3_gaze(c(path, file.path(path, "gazedata.gz"))), "same file more than once")
})

test_that("reading the wrong data file gives a warning", {
  path <- g3_example()
  expect_warning(gaze <- read_g3_gaze(file.path(path, "imudata.gz")), "holds no gaze data")
  expect_equal(nrow(gaze), 0)
  expect_warning(imu <- read_g3_imu(file.path(path, "gazedata.gz")), "holds no imu data")
  expect_equal(nrow(imu), 0)
})

test_that("errors from one of several files are shown plainly", {
  root <- two_recordings()
  fake_zip(file.path(root, "rec_b", "gazedata.gz"))
  err <- tryCatch(read_g3_gaze(list_g3_recordings(root)), error = identity)
  expect_match(conditionMessage(err), "^.*gazedata.gz is a ZIP archive")
  expect_no_match(conditionMessage(err), "In index")
})

test_that("lines that are not UTF-8 are named as such", {
  r <- synthetic_recording(duration = 2)
  con <- gzfile(file.path(r, "eventdata.gz"), "wb")
  writeBin(c(charToRaw('{"type":"event","timestamp":1.0,"data":{"tag":"caf'), as.raw(0xe9),
             charToRaw('"}}\n{"type":"event","timestamp":2.0,"data":{"tag":"ok"}}\n')), con)
  close(con)
  expect_warning(events <- read_g3_events(r), "not valid UTF-8")
  expect_equal(nrow(events), 1)
})

test_that("grouping columns cannot have the name of a result column", {
  gaze <- read_g3_gaze(g3_example()) |> dplyr::mutate(duration = 1, samples = 1)
  expect_error(g3_quality(gaze, by = "duration"), "cannot include duration")
  expect_error(g3_quality(dplyr::group_by(gaze, samples)), "cannot include samples")
  expect_error(g3_downsample(gaze, by = "samples"), "cannot include samples")
  expect_equal(nrow(g3_downsample(gaze, by = "duration")), 300)
})

test_that("read_g3_info checks its path", {
  expect_error(read_g3_info(c("a", "b")), "`path` must be the path to a recording folder")
  expect_error(read_g3_info(NULL), "`path` must be the path to a recording folder")
  expect_error(read_g3_info("no/such/folder"), "Recording folder not found")
})

test_that("input that is not a data frame gives a clear error", {
  expect_error(g3_syncport(NULL), "`events` must be a data frame")
  expect_error(plot_g3_pupil(NULL), "`x` must be a data frame")
  expect_error(plot_g3_gaze(NULL), "`x` must be a data frame")
})

test_that("a recording.g3 that is not UTF-8 gives a clear error", {
  r <- synthetic_recording(duration = 2)
  writeBin(c(charToRaw("{\"name\":\"M"), as.raw(0xfc), charToRaw("ller\"}")),
           file.path(r, "recording.g3"))
  expect_no_warning(expect_error(read_g3_info(r), "The file may be damaged"))
})

test_that("recordings without samples or with an unknown time zone are printed", {
  rec <- read_g3(g3_example())
  rec$gaze <- rec$gaze[0, ]
  expect_identical(summary(rec)$valid, NA_real_)
  rec$info$timezone <- "Mars/Base"
  rec$info$gaze_samples <- 0L
  expect_no_warning(out <- capture.output(print(rec$info)))
  expect_match(out, "12:00:00 UTC", all = FALSE)
  expect_no_match(out, "NaN")
  rec$gaze <- read_g3_gaze(g3_example())[1, ]
  expect_equal(summary(rec)$max_gap, 0)
  expect_output(print(summary(rec)), "1 sample at")
})

test_that("columns you added do not get in the way, whatever their name", {
  rec <- read_g3(g3_example())
  added <- c("id", "p", "n", "lo", "hi", "idx", "last", "bin", "from", "to", "start", "fps",
             "starts", "window", "nx", "ny", "step", "smooth", "piece", "offset", "constant")
  values <- rep(3, length(added)) |> stats::setNames(added) |> as.list()
  more <- rec$gaze |> dplyr::mutate(!!!values)
  more_events <- rec$events |> dplyr::mutate(!!!values, wanted = "in")
  onsets <- data.frame(recording = "recording", onset = c(2, 12))
  more_onsets <- onsets |> dplyr::mutate(!!!values)
  same <- function(changed, plain) {
    expect_equal(dplyr::select(changed, dplyr::all_of(names(plain))), plain)
  }
  same(g3_syncport(more_events, "out"), g3_syncport(rec$events, "out"))
  same(g3_add_syncport(more, more_events, "out"), g3_add_syncport(rec$gaze, rec$events, "out"))
  same(g3_epochs(more, more_events, after = 2, direction = "out"),
       g3_epochs(rec$gaze, rec$events, after = 2, direction = "out"))
  same(g3_epochs(more, more_onsets, after = 2), g3_epochs(rec$gaze, onsets, after = 2))
  same(g3_fill_gaps(more[-(100:109), ]), g3_fill_gaps(rec$gaze[-(100:109), ]))
  same(g3_add_clock_time(more, rec), g3_add_clock_time(rec$gaze, rec))
  same(g3_add_frame(more, fps = 30, start = 1), g3_add_frame(rec$gaze, fps = 30, start = 1))
  same(g3_downsample(more, bin = 0.2), g3_downsample(rec$gaze, bin = 0.2))
  same(g3_quality(more), g3_quality(rec$gaze))
  drawn <- function(p) ggplot2::ggplot_build(p)$data
  expect_equal(drawn(plot_g3_pupil(more, from = 1, to = 9, smooth = 1)),
               drawn(plot_g3_pupil(rec$gaze, from = 1, to = 9, smooth = 1)))
  expect_equal(drawn(plot_g3_gaze(more, "density", from = 1, to = 9)),
               drawn(plot_g3_gaze(rec$gaze, "density", from = 1, to = 9)))
})

test_that("readers use the names in the output of list_g3_recordings", {
  root <- withr::local_tempdir()
  for (person in c("P01", "P02")) {
    dir.create(file.path(root, person))
    copy_example(file.path(root, person), "baseline")
  }
  recs <- list_g3_recordings(root)
  second <- read_g3_gaze(recs[2, ])
  expect_equal(unique(second$recording), recs$recording[2])
  expect_no_warning(clock <- g3_add_clock_time(second, recs))
  expect_false(anyNA(clock$clock_time))
  recs$recording <- c("P01", "P02")
  expect_equal(unique(read_g3_events(recs)$recording), c("P01", "P02"))
  recs$recording <- "P01"
  expect_error(read_g3_gaze(recs), "several recordings the same name")
})

test_that("a data file of 0 bytes or of zeros gives a warning", {
  dir <- withr::local_tempdir()
  f <- file.path(dir, "gazedata.gz")
  file.create(f)
  expect_warning(gaze <- read_g3_gaze(f), "gazedata.gz is empty")
  expect_equal(nrow(gaze), 0)
  writeBin(raw(5000), f)
  expect_warning(read_g3_gaze(f), "gazedata.gz is empty")
})

test_that("a start time without a recording column is used", {
  rec <- read_g3(g3_example())
  expect_no_warning(out <- g3_add_clock_time(rec$gaze, tibble::tibble(created = rec$info$created)))
  expect_equal(out, g3_add_clock_time(rec$gaze, rec))
})
