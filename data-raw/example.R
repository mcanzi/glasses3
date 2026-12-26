library(dplyr)
library(purrr)

set.seed(2026)
duration <- 30
onsets <- c(2, 7.5, 13, 18.5, 24)
out_dir <- file.path("inst", "extdata", "recording")

ease <- function(progress) {
  progress <- pmin(pmax(progress, 0), 1)
  progress^2 * (3 - 2 * progress)
}

follow_targets <- function(time, onset, duration, target) {
  moves <- pmap(list(onset, duration, diff(target)),
                \(start, length, change) change * ease((time - start) / length))
  reduce(moves, `+`, .init = target[1])
}

during <- function(time, start, length) {
  map2(start, length, \(from, width) time >= from & time < from + width) |> reduce(`|`)
}

rotate <- function(vector, pitch, yaw, roll) {
  x <- vector[1] * cos(yaw) - vector[3] * sin(yaw)
  z <- vector[1] * sin(yaw) + vector[3] * cos(yaw)
  y <- vector[2] * cos(pitch) + z * sin(pitch)
  z <- z * cos(pitch) - vector[2] * sin(pitch)
  cbind(x * cos(roll) + y * sin(roll), y * cos(roll) - x * sin(roll), z)
}

noise <- function(values, sd) values + rnorm(length(values), sd = sd)

json_vector <- function(values, digits) {
  text <- formatC(values, format = "f", digits = digits)
  paste0("[", apply(text, 1, paste, collapse = ","), "]")
}

json_line <- function(type, time, data) {
  sprintf('{"type":"%s","timestamp":%.6f,"data":{%s}}', type, time, data)
}

write_stream <- function(lines, file) {
  con <- gzfile(file.path(out_dir, file), "w")
  writeLines(lines, con)
  close(con)
}

radians <- pi / 180
focal_length <- 910
resolution <- c(1920, 1080)

time <- seq(0.018, duration, by = 0.02004)
time <- time + runif(length(time), -0.00003, 0.00003)
n <- length(time)

fixations <- cumsum(rgamma(200, shape = 4, rate = 10) + 0.1)
fixations <- fixations[fixations < duration]
targets <- length(fixations) + 1
azimuth <- pmin(pmax(rnorm(targets, 0, 7), -20), 20)
elevation <- pmin(pmax(rnorm(targets, -8, 6), -22), 8)
distance <- runif(targets, 450, 800)
saccades <- 0.021 + 0.0022 * sqrt(diff(azimuth)^2 + diff(elevation)^2)

gaze_azimuth <- follow_targets(time, fixations, saccades, azimuth) * radians
gaze_elevation <- follow_targets(time, fixations, saccades, elevation) * radians
gaze_distance <- follow_targets(time, fixations, saccades, distance)
point <- gaze_distance * cbind(sin(gaze_azimuth) * cos(gaze_elevation), sin(gaze_elevation),
                               cos(gaze_azimuth) * cos(gaze_elevation))
point <- noise(point, 0.8)
image <- cbind(0.5 - focal_length * point[, 1] / point[, 3] / resolution[1],
               0.5 - focal_length * point[, 2] / point[, 3] / resolution[2])

response <- onsets |>
  map(\(onset) pmax(time - onset, 0)) |>
  map(\(elapsed) 0.5 * elapsed^2 * exp(2 * (1 - elapsed))) |>
  reduce(`+`)
pupil <- 4 + 0.12 * sin(2 * pi * 0.07 * time) + 0.06 * sin(2 * pi * 0.31 * time + 1) + response

blink_start <- seq(0.8, by = 3, length.out = 10) + runif(10, 0, 2)
blinks <- during(time, blink_start, runif(10, 0.1, 0.25))

eye <- function(origin, size, lost) {
  origin <- noise(matrix(origin, n, 3, byrow = TRUE), 0.05)
  direction <- point - origin
  direction <- noise(direction / sqrt(rowSums(direction^2)), 0.001)
  direction <- direction / sqrt(rowSums(direction^2))
  if_else(lost, "{}", sprintf(
    '{"gazeorigin":%s,"gazedirection":%s,"pupildiameter":%.4f}',
    json_vector(origin, 3), json_vector(direction, 6), noise(pupil + size, 0.015)
  ))
}

left <- eye(c(31, -11, -32), 0, during(time, c(5.2, 21.3), c(0.6, 0.9)))
right <- eye(c(-31, -11, -32), 0.15, during(time, c(10.6, 16.4, 27.1), c(0.8, 0.5, 0.7)))
gaze <- json_line("gaze", time, if_else(blinks, "", sprintf(
  '"gaze2d":%s,"gaze3d":%s,"eyeleft":%s,"eyeright":%s',
  json_vector(image, 6), json_vector(point, 3), left, right
)))

head_angle <- function(time, centre, sd) {
  start <- seq(1.5, duration - 2, by = 2.5)
  follow_targets(time, start, runif(length(start), 0.5, 1.2),
                 rnorm(length(start) + 1, centre, sd)) * radians
}

motion_time <- seq(0.0119, duration, by = 0.008456)
field_time <- seq(0.0034, duration, by = 0.1017)
head <- list(pitch = c(-8, 3), yaw = c(0, 8), roll = c(0, 1.5)) |>
  map(\(angle) head_angle(c(motion_time, field_time), angle[1], angle[2]))
moving <- seq_along(motion_time)

turning <- head |>
  map(\(angle) c(0, diff(angle[moving]) / diff(motion_time)) / radians) |>
  do.call(what = cbind)
turning <- sweep(turning, 2, c(-1.5, 0.5, -0.8), `+`)
gravity <- rotate(c(0, -9.81, 0), head$pitch, head$yaw, head$roll)[moving, ]
field <- rotate(c(-8, 43, 20), head$pitch, head$yaw, head$roll)[-moving, ]

imu <- tibble(
  time = c(motion_time, field_time),
  data = c(
    sprintf('"accelerometer":%s,"gyroscope":%s', json_vector(noise(gravity, 0.03), 4),
            json_vector(noise(turning, 0.15), 4)),
    sprintf('"magnetometer":%s', json_vector(noise(field, 0.3), 4))
  )
) |>
  arrange(time)

events <- tibble(time = c(onsets, onsets + 0.5), value = rep(1:0, each = length(onsets))) |>
  arrange(time) |>
  mutate(time = time + runif(n(), 0, 0.001))

recording <- list(
  uuid = "00000000-0000-4000-8000-000000000000",
  name = "Example recording",
  `meta-folder` = "meta",
  version = 2,
  duration = duration,
  created = "2025-01-01T12:00:00Z",
  timezone = "UTC",
  scenecamera = list(
    file = "scenevideo.mp4",
    snapshots = list(),
    `camera-calibration` = list(
      position = c(0, 0, 0),
      `focal-length` = c(focal_length, focal_length),
      rotation = diag(c(-1, -1, 1)),
      skew = 0,
      `principal-point` = resolution / 2,
      `radial-distortion` = c(0, 0, 0),
      `tangential-distortion` = c(0, 0),
      resolution = resolution
    ),
    `gaze-overlay` = FALSE
  ),
  eyecameras = NULL,
  gaze = list(file = "gazedata.gz", samples = n, `valid-samples` = sum(!blinks)),
  events = list(file = "eventdata.gz"),
  imu = list(file = "imudata.gz")
)

unlink(out_dir, recursive = TRUE)
dir.create(file.path(out_dir, "meta"), recursive = TRUE)
write_stream(gaze, recording$gaze$file)
write_stream(json_line("imu", imu$time, imu$data), recording$imu$file)
write_stream(json_line("syncport", events$time,
                       sprintf('"direction":"out","value":%d', events$value)),
             recording$events$file)
writeLines(jsonlite::toJSON(recording, auto_unbox = TRUE, digits = NA, null = "null"),
           file.path(out_dir, "recording.g3"))
c(HuSerial = "TG03G-000000000000", RuSerial = "TG03B-000000000000",
  RuVersion = "1.14.5+nudelsoppa", participant = '{"name":"example"}') |>
  iwalk(\(text, file) writeLines(text, file.path(out_dir, "meta", file)))
