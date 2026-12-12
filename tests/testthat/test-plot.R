test_that("plots are ggplot objects", {
  rec <- read_g3(g3_example())
  expect_draws(plot_g3_pupil(rec))
  expect_draws(plot_g3_pupil(rec$gaze, eyes = "left", from = 5, to = 10))
  expect_draws(plot_g3_gaze(rec))
  expect_draws(plot_g3_gaze(rec, type = "density"))
})

test_that("print and summary work", {
  rec <- read_g3(g3_example())
  expect_output(print(rec), "1497 samples, 94.7% valid")
  expect_output(print(read_g3(g3_example(), data = "imu")), "\\$imu +[0-9]+ rows")
  expect_output(print(summary(rec)), "50 Hz")
})

test_that("epochs are plotted against time from the pulse onset", {
  rec <- read_g3(g3_example())
  ep <- g3_epochs(rec$gaze, rec$events, before = 0.2, after = 1, direction = "out")
  p <- plot_g3_pupil(ep)
  expect_draws(p)
  expect_match(deparse(p$mapping$x), "epoch_time")
  expect_draws(plot_g3_pupil(ep, eyes = "left"))
})

test_that("epoch plots draw the mean of each eye in its own panel", {
  ep <- expand.grid(epoch_time = 0:4 / 50, epoch = 1:3)
  ep$time <- 10 * ep$epoch + ep$epoch_time
  ep$left_pupil <- ep$epoch + ep$epoch_time
  ep$right_pupil <- ep$left_pupil + 10
  ep$left_pupil[ep$epoch == 3] <- NA
  p <- plot_g3_pupil(ep)
  left <- ggplot2::layer_data(p, 3)
  right <- ggplot2::layer_data(p, 4)
  expect_equal(left$x, 0:4 / 50)
  expect_equal(left$y, 1.5 + 0:4 / 50)
  expect_equal(right$y, 12 + 0:4 / 50)
  expect_equal(as.integer(unique(left$PANEL)), 1)
  expect_equal(as.integer(unique(right$PANEL)), 2)
})

test_that("plots hold the samples from `from` to `to`", {
  x <- data.frame(time = 0:10, left_pupil = 4, right_pupil = 5, gaze2d_x = 0.5, gaze2d_y = 0.5)
  expect_equal(range(plot_g3_pupil(x, from = 2, to = 5)$data$time), c(2, 5))
  points <- plot_g3_gaze(x, from = 2, to = 5)
  expect_s3_class(points$layers[[1]]$geom, "GeomPoint")
  expect_equal(points$data$time, 2:5)
  bins <- plot_g3_gaze(x, type = "density", from = 2, to = 5)
  expect_s3_class(bins$layers[[1]]$geom, "GeomTile")
  expect_equal(bins$data$samples, 4)
  expect_error(plot_g3_pupil(x, from = 5, to = 5), "before `to`")
})

test_that("gaze density bins are square in the video", {
  rec <- read_g3(g3_example())
  b <- glasses3:::gaze_bins(rec$gaze[rec$gaze$valid, ], 32)
  expect_equal(unique(b$width) * 1920, unique(b$height) * 1080)
  expect_equal(sum(b$samples), sum(rec$gaze$valid & rec$gaze$gaze2d_x >= 0 &
    rec$gaze$gaze2d_x <= 1 & rec$gaze$gaze2d_y >= 0 & rec$gaze$gaze2d_y <= 1))
})

test_that("an open pulse is shaded to the end of its own recording", {
  root <- synthetic_recordings(short = list(rate = 50, duration = 4),
                               long = list(rate = 50, duration = 10))
  write_gz('{"type":"syncport","timestamp":3.000000,"data":{"direction":"in","value":1}}',
           file.path(root, "short", "eventdata.gz"))
  recs <- list_g3_recordings(root)
  gaze <- read_g3_gaze(recs)
  p <- plot_g3_pupil(gaze, read_g3_events(recs))
  rects <- ggplot2::layer_data(p, 1)
  end_short <- max(gaze$time[gaze$recording == "short"])
  expect_equal(max(rects$xmax[rects$xmin == 3]), end_short)
  short <- gaze |> dplyr::filter(recording == "short") |> dplyr::select(!recording)
  p <- plot_g3_pupil(short, fake_events(3, 1))
  expect_equal(ggplot2::layer_data(p, 1)$xmax, end_short)
})

test_that("running median ignores short dips and keeps long gaps", {
  time <- seq(0, 10, by = 0.02)
  y <- rep(5, length(time))
  y[100:104] <- 2
  y[300:360] <- NA
  s <- glasses3:::running_median(time, y, 1)
  expect_equal(s[100:104], rep(5, 5))
  expect_true(all(is.na(s[320:340])))
  expect_equal(s[1], 5)
  expect_equal(glasses3:::running_median(c(0, 1), c(5, NA), 2), c(5, 5))
  expect_equal(glasses3:::running_median(c(0, 1, 2), c(5, NA, NA), 4), c(NA, NA, NA_real_))
})

test_that("the smoothed line does not depend on the order of the rows", {
  gaze <- read_g3_gaze(g3_example())
  smoothed <- function(x) ggplot2::layer_data(plot_g3_pupil(x, smooth = 1), 2)$y
  expect_equal(smoothed(gaze[rev(seq_len(nrow(gaze))), ]), smoothed(gaze))
})

test_that("plot_g3_pupil draws a smoothed line", {
  rec <- read_g3(g3_example())
  p <- plot_g3_pupil(rec, smooth = 1)
  expect_draws(p)
  expect_equal(sum(vapply(p$layers, function(l) inherits(l$geom, "GeomLine"), logical(1))), 2)
  ep <- g3_epochs(rec$gaze, rec$events, before = 0.2, after = 1, direction = "out")
  expect_draws(plot_g3_pupil(ep, smooth = 0.2))
  expect_error(plot_g3_pupil(rec, smooth = 0), "positive")
  expect_error(plot_g3_pupil(rec, smooth = c(1, 2)), "positive")
  expect_error(plot_g3_pupil(rec, smooth = Inf), "positive")
})

test_that("time windows are validated", {
  rec <- read_g3(g3_example())
  expect_error(plot_g3_pupil(rec, from = 10, to = 5), "before `to`")
  expect_error(plot_g3_gaze(rec, from = "a"), "single numbers")
  ep <- g3_epochs(rec$gaze, rec$events, before = 0.2, after = 1, direction = "out")
  expect_error(plot_g3_pupil(ep, from = 1, to = 0), "before `to`")
})
