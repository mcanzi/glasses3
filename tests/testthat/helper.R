write_gz <- function(lines, file) {
  con <- gzfile(file, "w")
  writeLines(lines, con)
  close(con)
}

fake_zip <- function(file) {
  writeBin(c(as.raw(c(0x50, 0x4b, 0x03, 0x04)), as.raw(1:100)), file)
}

fake_events <- function(times, values, direction = "in") {
  data.frame(time = times, type = "syncport", direction = direction,
             value = values, data = "{}")
}

expect_draws <- function(plot) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_s3_class(plot, "ggplot")
  expect_no_warning(ggplot2::ggplotGrob(plot))
}

synthetic_gaps <- function(n) {
  missing <- seq_len(n) %% 37L == 0L
  list(missing = missing, left_only = seq_len(n) %% 23L == 0L & !missing)
}

synthetic_recording <- function(rate = 100, duration = 10, pulse_every = 1, pulse_width = 0.5,
                                dir = withr::local_tempdir(.local_envir = env),
                                env = parent.frame()) {
  withr::local_seed(rate)
  dir.create(file.path(dir, "meta"), recursive = TRUE)
  n <- round(duration * rate)
  time <- (seq_len(n) - 1) / rate + 0.002 + stats::runif(n, -0.0005, 0.0005)
  gaps <- synthetic_gaps(n)
  pupil_l <- 4 + 0.5 * sin(2 * pi * 0.2 * time)
  pupil_r <- pupil_l + 0.2
  eye <- function(origin, pupil) {
    sprintf('{"gazeorigin":[%s],"gazedirection":[0.01,-0.3,0.95],"pupildiameter":%.4f}',
            origin, pupil)
  }
  gaze <- ifelse(
    gaps$missing,
    sprintf('{"type":"gaze","timestamp":%.6f,"data":{}}', time),
    sprintf(paste0('{"type":"gaze","timestamp":%.6f,"data":{"gaze2d":[0.5,0.5],',
                   '"gaze3d":[0.0,-200.0,600.0],"eyeleft":%s,"eyeright":%s}}'),
            time,
            eye("32.1,-12.8,-31.7", pupil_l),
            ifelse(gaps$left_only, "{}", eye("-28.9,-11.5,-29.9", pupil_r)))
  )
  imu_time <- seq(0.005, duration, by = 0.01)
  imu <- sprintf(paste0('{"type":"imu","timestamp":%.6f,"data":{"accelerometer":',
                        '[0.1,-9.8,0.5],"gyroscope":[1.0,2.0,3.0]}}'), imu_time)
  onsets <- seq(0.5, duration - pulse_width, by = pulse_every)
  ev_time <- sort(c(onsets, onsets + pulse_width))
  ev_value <- rep(c(1, 0), length(onsets))
  events <- sprintf('{"type":"syncport","timestamp":%.6f,"data":{"direction":"in","value":%d}}',
                    ev_time, as.integer(ev_value))
  write_gz(gaze, file.path(dir, "gazedata.gz"))
  write_gz(imu, file.path(dir, "imudata.gz"))
  write_gz(events, file.path(dir, "eventdata.gz"))
  writeLines(sprintf(paste0(
    '{"uuid":"00000000-0000-4000-8000-000000000001","name":"Synthetic %d Hz",',
    '"meta-folder":"meta","version":2,"duration":%.1f,',
    '"created":"2025-01-01T12:00:00Z","timezone":"UTC",',
    '"gaze":{"file":"gazedata.gz","samples":%d,"valid-samples":%d},',
    '"events":{"file":"eventdata.gz"},"imu":{"file":"imudata.gz"}}'),
    as.integer(rate), duration, n, sum(!gaps$missing)), file.path(dir, "recording.g3"))
  writeLines('{"name":"synthetic"}', file.path(dir, "meta", "participant"))
  writeLines("1.0.0", file.path(dir, "meta", "RuVersion"))
  dir
}

synthetic_recordings <- function(..., env = parent.frame()) {
  root <- withr::local_tempdir(.local_envir = env)
  purrr::iwalk(list(...), \(args, id) {
    do.call(synthetic_recording, c(args, dir = file.path(root, id)))
  })
  root
}

copy_example <- function(root, id) {
  dir <- file.path(root, id)
  dir.create(dir)
  file.copy(list.files(g3_example(), full.names = TRUE), dir, recursive = TRUE)
  dir
}

two_recordings <- function(env = parent.frame()) {
  root <- withr::local_tempdir(.local_envir = env)
  for (id in c("rec_a", "rec_b")) {
    copy_example(root, id)
  }
  root
}
