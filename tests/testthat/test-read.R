test_that("read_g3 reads all streams of the example recording", {
  rec <- read_g3(g3_example())
  expect_s3_class(rec, "g3_recording")
  expect_equal(nrow(rec$gaze), rec$info$gaze_samples)
  expect_equal(sum(rec$gaze$valid), rec$info$gaze_valid_samples)
  expect_false(is.unsorted(rec$gaze$time))
  expect_true(all(c("accel_x", "gyro_z", "mag_y") %in% names(rec$imu)))
  expect_true(all(rec$events$type == "syncport"))
})

test_that("read_g3 can skip streams", {
  rec <- read_g3(g3_example(), data = "gaze")
  expect_null(rec$imu)
  expect_null(rec$events)
})

test_that("invalid samples are kept as NA", {
  gaze <- read_g3_gaze(g3_example())
  invalid <- gaze[!gaze$valid, ]
  expect_gt(nrow(invalid), 0)
  expect_true(all(is.na(invalid$gaze2d_x)))
  one_eye <- gaze[gaze$valid_left & !gaze$valid_right, ]
  expect_true(all(!is.na(one_eye$left_pupil)))
  expect_true(all(is.na(one_eye$right_pupil)))
})

test_that("files can be read directly", {
  f <- file.path(g3_example(), "gazedata.gz")
  expect_equal(read_g3_gaze(f), read_g3_gaze(g3_example()))
})

test_that("lines out of order are sorted by time", {
  file <- file.path(withr::local_tempdir(), "gazedata.gz")
  readLines(file.path(g3_example(), "gazedata.gz")) |> rev() |> write_gz(file)
  expect_equal(read_g3_gaze(file)[-1], read_g3_gaze(g3_example())[-1])
})

test_that("a participant that is not JSON is kept as text", {
  path <- copy_example(withr::local_tempdir(), "rec")
  writeLines("P07", file.path(path, "meta", "participant"))
  expect_equal(read_g3_info(path)$participant, "P07")
})

test_that("info is parsed", {
  info <- read_g3_info(g3_example())
  expect_s3_class(info, "g3_info")
  expect_s3_class(info$created, "POSIXct")
  expect_equal(info$participant, "example")
  expect_match(info$firmware, "^1\\.")
})

test_that("missing folders give clear errors", {
  expect_error(read_g3(tempfile()), "not found")
  expect_error(read_g3_info(tempdir()), "recording.g3")
})

test_that("list_g3_recordings finds the example", {
  recs <- list_g3_recordings(dirname(g3_example()))
  expect_equal(nrow(recs), 1)
  expect_equal(normalizePath(recs$path), normalizePath(g3_example()))
})

test_that("recordings are listed by start time", {
  root <- two_recordings()
  file <- file.path(root, "rec_b", "recording.g3")
  writeLines(sub("2025-01-01", "2024-01-01", readLines(file)), file)
  expect_equal(list_g3_recordings(root)$recording, c("rec_b", "rec_a"))
})

test_that("empty and partial lines are handled", {
  dir <- withr::local_tempdir()
  write_gz(c(
    '{"type":"gaze","timestamp":0.02,"data":{}}',
    '{"type":"gaze","timestamp":0.04,"data":{"eyeleft":{"pupildiameter":4.2},"eyeright":{}}}',
    ''
  ), file.path(dir, "gazedata.gz"))
  gaze <- read_g3_gaze(file.path(dir, "gazedata.gz"))
  expect_equal(nrow(gaze), 2)
  expect_equal(gaze$left_pupil, c(NA, 4.2))
  expect_equal(gaze$valid_left, c(FALSE, TRUE))
  expect_true(all(is.na(gaze$right_pupil)))
})

test_that("a cut-off file returns the intact samples with a warning", {
  dir <- withr::local_tempdir()
  src <- readLines(file.path(g3_example(), "gazedata.gz"))
  partial <- c(src[1:100], substr(src[101], 1, 60))
  write_gz(partial, file.path(dir, "gazedata.gz"))
  expect_warning(gaze <- read_g3_gaze(file.path(dir, "gazedata.gz")), "skipped 1 damaged line")
  expect_equal(nrow(gaze), 100)
  expect_equal(gaze[-1], read_g3_gaze(g3_example())[1:100, -1], ignore_attr = TRUE)
})

test_that("damaged lines in the middle are skipped", {
  dir <- withr::local_tempdir()
  src <- readLines(file.path(g3_example(), "imudata.gz"))
  src[c(10, 20)] <- "{\"type\":\"imu\",\"timestamp\":"
  write_gz(src, file.path(dir, "imudata.gz"))
  expect_warning(imu <- read_g3_imu(file.path(dir, "imudata.gz")), "skipped 2 damaged lines")
  expect_equal(nrow(imu), length(src) - 2)
})

test_that("a truncated gzip stream is read up to the cut", {
  dir <- withr::local_tempdir()
  raw <- readBin(file.path(g3_example(), "gazedata.gz"), "raw", 1e7)
  writeBin(raw[seq_len(length(raw) %/% 2)], file.path(dir, "gazedata.gz"))
  gaze <- suppressWarnings(read_g3_gaze(file.path(dir, "gazedata.gz")))
  expect_gt(nrow(gaze), 0)
  expect_lt(nrow(gaze), read_g3_info(g3_example())$gaze_samples)
})

test_that("missing streams and folders give clear errors", {
  rec <- read_g3(g3_example(), data = "imu")
  expect_error(summary(rec), "without gaze data")
  expect_error(plot_g3_pupil(rec), "without gaze data")
  expect_error(list_g3_recordings(tempfile()), "Folder not found")
  expect_error(list_g3_recordings(1), "`path` must be the path to a folder")
})

test_that("lines that are not JSON objects are ignored", {
  dir <- withr::local_tempdir()
  write_gz(c("1", "[2]", '{"type":"gaze","timestamp":1,"data":{}}'), file.path(dir, "gazedata.gz"))
  expect_equal(nrow(read_g3_gaze(file.path(dir, "gazedata.gz"))), 1)
})

test_that("binary meta files are kept as raw vectors", {
  root <- withr::local_tempdir()
  dir <- copy_example(root, "rec")
  writeBin(as.raw(c(0xff, 0xfe, 0x00, 0x41)), file.path(dir, "meta", "custom"))
  writeBin(as.raw(c(0x4d, 0xfc)), file.path(dir, "meta", "latin1"))
  dir.create(file.path(dir, "meta", "subfolder"))
  info <- read_g3_info(dir)
  expect_type(info$meta$custom, "raw")
  expect_type(info$meta$latin1, "raw")
  expect_false("subfolder" %in% names(info$meta))
  expect_equal(info$participant, "example")
  expect_equal(nrow(list_g3_recordings(root)), 1)
})

test_that("readers use the file names in recording.g3", {
  r <- synthetic_recording(duration = 2)
  file.rename(file.path(r, "gazedata.gz"), file.path(r, "gaze_renamed.gz"))
  rec_file <- file.path(r, "recording.g3")
  writeLines(sub('"file":"gazedata.gz"', '"file":"gaze_renamed.gz"', readLines(rec_file)),
             rec_file)
  expect_equal(nrow(read_g3_gaze(r)), 200)
  expect_equal(read_g3(r)$gaze, read_g3_gaze(r))
})

test_that("text in the files is read as UTF-8 in any locale", {
  root <- withr::local_tempdir()
  path <- copy_example(root, "my recording")
  writeLines('{"name":"M\u00fcller"}', file.path(path, "meta", "participant"), useBytes = TRUE)
  con <- gzfile(file.path(path, "eventdata.gz"), "wb")
  event <- enc2utf8('{"type":"event","timestamp":1,"data":{"tag":"caf\u00e9"}}\n')
  writeBin(charToRaw(event), con)
  close(con)
  rec <- read_g3(path)
  expect_equal(rec$info$participant, "M\u00fcller")
  expect_equal(g3_api_events(rec$events)$tag, "caf\u00e9")
  expect_equal(unique(rec$gaze$recording), "my recording")
})

test_that("folders with non-ASCII names are read", {
  skip_if_not(l10n_info()[["UTF-8"]])
  root <- withr::local_tempdir()
  path <- copy_example(root, "Pr\u00fcfung 1")
  expect_equal(unique(read_g3_gaze(path)$recording), "Pr\u00fcfung 1")
  expect_equal(list_g3_recordings(root)$recording, "Pr\u00fcfung 1")
})

test_that("a path ending in a slash is read", {
  path <- paste0(g3_example(), "/")
  expect_equal(read_g3(path)$gaze, read_g3_gaze(g3_example()))
  expect_equal(nrow(list_g3_recordings(path)), 1)
})

test_that("skipped lines are named by their number in the file", {
  file <- file.path(withr::local_tempdir(), "gazedata.gz")
  line <- '{"type":"gaze","timestamp":1,"data":{}}'
  write_gz(c("", line, "", '{"type"'), file)
  expect_warning(read_g3_gaze(file), "\\(line 4\\)")
  write_gz(rep("{", 6), file)
  expect_warning(read_g3_gaze(file), "\\(lines 1, 2, 3, 4, 5, ...\\)")
  write_gz(replace(rep(line, 20010), c(1, 20001, 20009), "{"), file)
  expect_warning(gaze <- read_g3_gaze(file), "skipped 3 damaged lines \\(lines 1, 20001, 20009\\)")
  expect_equal(nrow(gaze), 20007)
})

test_that("a line broken in two counts as damaged", {
  file <- file.path(withr::local_tempdir(), "gazedata.gz")
  write_gz(c('{"type":"gaze","timestamp":1,"data":{"gaze2d":[0.1', "0.2]}}",
             '{"type":"gaze","timestamp":2,"data":{}}'), file)
  expect_warning(gaze <- read_g3_gaze(file), "skipped 2 damaged lines \\(lines 1, 2\\)")
  expect_equal(gaze$time, 2)
})

test_that("long files are read completely and in order", {
  file <- file.path(withr::local_tempdir(), "gazedata.gz")
  time <- (0:20010) / 100
  lines <- sprintf('{"type":"gaze","timestamp":%.2f,"data":{"eyeleft":{"pupildiameter":%.2f}}}',
                   time, time + 1)
  write_gz(rev(lines), file)
  gaze <- read_g3_gaze(file)
  expect_equal(gaze$time, time)
  expect_equal(gaze$left_pupil, time + 1)
})
