test_that("g3_syncport pairs onsets and offsets", {
  ev <- fake_events(c(1, 2, 5, 6.5, 9), c(1, 0, 1, 0, 1))
  p <- g3_syncport(ev)
  expect_equal(p$onset, c(1, 5, 9))
  expect_equal(p$offset, c(2, 6.5, NA))
  expect_equal(p$duration, c(1, 1.5, NA))
  expect_equal(g3_syncport(ev[c(3, 1, 5, 2, 4), ]), p)
})

test_that("g3_syncport reads one direction, in by default, and ignores repeated values", {
  ev <- rbind(
    fake_events(c(1, 1.5, 2), c(1, 1, 0)),
    fake_events(c(3, 4), c(1, 0), direction = "out")
  )
  expect_equal(g3_syncport(ev)$onset, 1)
  expect_equal(g3_syncport(ev)$offset, 2)
  expect_equal(g3_syncport(ev, "out")$onset, 3)
})

test_that("g3_add_syncport labels samples", {
  ev <- fake_events(c(1, 2, 5, 6), c(1, 0, 1, 0))
  x <- data.frame(time = c(0.5, 1, 1.5, 2, 3, 5.5, 7))
  out <- g3_add_syncport(x, ev)
  expect_equal(out$syncport, c(0, 1, 1, 0, 0, 1, 0))
  expect_equal(out$pulse, c(NA, 1, 1, 1, 1, 2, 2))
  expect_equal(out$pulse_time, c(NA, 0, 0.5, 1, 2, 0.5, 2))
})

test_that("g3_epochs cuts windows around onsets", {
  ev <- fake_events(c(1, 2, 5, 6), c(1, 0, 1, 0))
  x <- data.frame(time = seq(0, 8, by = 0.5))
  ep <- g3_epochs(x, ev, before = 0.5, after = 1)
  expect_equal(as.vector(table(ep$epoch)), c(4, 4))
  expect_equal(ep$epoch_time[ep$epoch == 2], c(-0.5, 0, 0.5, 1))
  expect_equal(nrow(g3_epochs(x, ev, pulses = 2, after = 0)), 1)
  expect_error(g3_epochs(x, ev, before = -1), "`before` must be a single non-negative number")
  expect_error(g3_epochs(x, ev, before = NA), "non-negative")
  expect_error(g3_epochs(x, ev, after = c(1, 2)), "non-negative")
  expect_error(g3_epochs(x, ev, after = Inf), "non-negative")
})

test_that("g3_pupil_long reshapes", {
  gaze <- read_g3_gaze(g3_example())
  long <- g3_pupil_long(gaze)
  expect_equal(nrow(long), 2 * nrow(gaze))
  expect_setequal(unique(long$eye), c("left", "right"))
  expect_false(any(grepl("^left_|^right_", names(long))))
})

test_that("events from several recordings need a recording column in x", {
  root <- two_recordings()
  ev <- read_g3_events(list_g3_recordings(root))
  x <- data.frame(time = seq(0, 5, by = 0.02))
  expect_error(g3_add_syncport(x, ev), "several recordings")
  expect_error(g3_epochs(x, ev), "several recordings")
  gaze <- read_g3_gaze(g3_example())
  gaze$recording <- "other"
  expect_warning(g3_epochs(gaze, ev), "No events for recording")
})

test_that("sync port events without a value are ignored", {
  ev <- fake_events(c(1, 2, 3, 4), c(1, NA, 1, 0))
  p <- g3_syncport(ev)
  expect_equal(p$onset, 1)
  expect_equal(p$offset, 4)
})

test_that("g3_epochs cuts at the onsets of a table", {
  x <- data.frame(time = seq(0, 8, by = 0.5), participant = "P01")
  onsets <- data.frame(onset = c(6, 2, NA), condition = c("b", "a", "c"))
  expect_warning(ep <- g3_epochs(x, onsets, before = 0.5, after = 1), "1 onset in `events`")
  expect_equal(as.vector(table(ep$epoch)), c(4, 4))
  expect_equal(ep$condition[ep$epoch == 1], rep("a", 4))
  expect_equal(ep$epoch_time[ep$epoch == 2], c(-0.5, 0, 0.5, 1))
  expect_false("onset" %in% names(ep))
  expect_equal(unique(ep$participant), "P01")
  expect_error(g3_epochs(x, onsets, pulses = 1), "Filter the table")
  expect_error(g3_epochs(x, data.frame(onset = "a")), "numeric")
})

test_that("g3_epochs matches a table of onsets to each recording", {
  recs <- list_g3_recordings(two_recordings())
  gaze <- read_g3_gaze(recs)
  onsets <- data.frame(recording = c("rec_a", "rec_b", "rec_b"), onset = c(5, 5, 10),
                       condition = c("x", "y", "z"))
  ep <- g3_epochs(gaze, onsets, after = 1)
  expect_equal(dplyr::n_distinct(ep$epoch[ep$recording == "rec_b"]), 2)
  expect_equal(unique(ep$condition[ep$recording == "rec_a"]), "x")
  expect_error(g3_epochs(data.frame(time = 1:10), onsets), "several recordings")
  shared <- g3_epochs(gaze, data.frame(onset = 5, time = 99), after = 1)
  expect_equal(dplyr::n_distinct(shared$recording), 2)
  expect_false(any(shared$time == 99))
})

test_that("columns from the onsets replace columns of x", {
  rec <- read_g3(g3_example())
  tagged <- g3_add_syncport(rec$gaze, rec$events, "out")
  ep <- g3_epochs(tagged, rec$events, before = 0.5, after = 1, direction = "out")
  expect_equal(sum(names(ep) == "pulse"), 1)
  expect_true(all(ep$pulse == ep$epoch))
  again <- g3_epochs(ep, data.frame(onset = 7.5), after = 1)
  expect_equal(sum(names(again) == "epoch"), 1)
})

test_that("g3_api_events reads tags and objects", {
  ev <- tibble::tibble(
    recording = "r",
    time = c(2, 1, 3),
    type = c("event", "event", "syncport"),
    direction = c(NA, NA, "in"),
    value = c(NA, NA, 1),
    data = c('{"tag":"stim","object":{"id":3,"name":"cat"}}', '{"tag":"start"}',
             '{"direction":"in","value":1}')
  )
  api <- g3_api_events(ev)
  expect_equal(names(api), c("recording", "onset", "tag", "object"))
  expect_equal(api$tag, c("stim", "start"))
  expect_equal(api$object, c('{"id":3,"name":"cat"}', NA))
  expect_equal(nrow(g3_api_events(read_g3_events(g3_example()))), 0)
  ep <- g3_epochs(data.frame(recording = "r", time = seq(0, 4, by = 0.5)), api, after = 0.5)
  expect_equal(unique(ep$tag), c("start", "stim"))
})

test_that("by_recording keeps the order in which recordings appear", {
  x <- data.frame(recording = c("b", "b", "a", NA), time = 1:4)
  out <- glasses3:::by_recording(x, function(xi, id) xi)
  expect_equal(out$recording, c("b", "b", "a", NA))
})

test_that("g3_epochs keeps the samples on both edges of the window on a regular grid", {
  onsets <- data.frame(onset = 1:390 + 0.3)
  for (rate in c(50, 100)) {
    x <- data.frame(time = (0:(400 * rate)) / rate)
    ep <- g3_epochs(x, onsets, before = 0.2, after = 1)
    expect_equal(unique(tabulate(ep$epoch)), 1.2 * rate + 1)
  }
})

test_that("g3_epochs warns about onsets without samples", {
  x <- data.frame(recording = rep(c("a", "b"), c(101, 51)), time = c(0:100, 0:50) / 50)
  expect_warning(ep <- g3_epochs(x, data.frame(onset = c(500, 1500))), "4 onsets have no samples")
  expect_equal(nrow(ep), 0)
  expect_warning(ep <- g3_epochs(x, data.frame(onset = c(0.2, 1.5)), after = 0.2),
                 "1 onset has no samples")
  expect_equal(dplyr::count(ep, recording, epoch)$n, c(11, 11, 11))
  expect_no_warning(g3_epochs(x, data.frame(onset = 0.2)))
})

test_that("g3_add_syncport keeps the order of the rows", {
  events <- dplyr::bind_rows(a = fake_events(1:2, 1:0), b = fake_events(2:3, 1:0), .id = "recording")
  x <- data.frame(recording = rep(c("a", "b"), 4), time = rep(0:3, each = 2), row = 1:8)
  out <- g3_add_syncport(x, events)
  expect_equal(out$row, 1:8)
  expect_equal(out$syncport, c(0, 0, 1, 0, 0, 1, 0, 0))
  expect_equal(out$pulse_time, c(NA, NA, 0, NA, 1, 0, 2, 1))
})

test_that("samples without a time have no sync port state", {
  out <- g3_add_syncport(data.frame(time = c(0.5, 1.5, NA)), fake_events(1:2, 1:0))
  expect_identical(out$syncport, c(0L, 1L, NA))
})

test_that("g3_pupil_long keeps columns you added that start with left or right", {
  gaze <- read_g3_gaze(g3_example()) |>
    dplyr::mutate(Right_handed = TRUE, left_context = "a") |>
    g3_gaze_angles() |>
    g3_gaze_velocity()
  expect_equal(names(g3_pupil_long(gaze)),
               c("recording", "time", "gaze2d_x", "gaze2d_y", "gaze3d_x", "gaze3d_y", "gaze3d_z",
                 "valid", "Right_handed", "left_context", "vergence", "eye", "pupil"))
})

test_that("numbers and nulls in API events are kept", {
  file <- file.path(withr::local_tempdir(), "eventdata.gz")
  objects <- c('{"unix":1735041600.123456,"ms":1735041600123,"x":0.1,"none":null}', "null", "{}",
               "[43.2]", "0.12345678901234568")
  write_gz(sprintf('{"type":"event","timestamp":%d,"data":{"tag":"a","object":%s}}',
                   seq_along(objects), objects), file)
  events <- read_g3_events(file)
  expect_equal(events$data, sprintf('{"tag":"a","object":%s}', objects))
  expect_equal(g3_api_events(events)$object, c(objects[1], NA, objects[3:5]))
  write_gz('{"type":"event","timestamp":1,"data":{"tag":"a","object":1e999}}', file)
  expect_equal(g3_api_events(read_g3_events(file))$object, "\"Inf\"")
})
