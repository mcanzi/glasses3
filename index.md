# glasses3

[![R-CMD-check](https://github.com/mcanzi/glasses3/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/mcanzi/glasses3/actions/workflows/R-CMD-check.yaml)

glasses3 reads recordings from the Tobii Pro Glasses 3 wearable eye
tracker into R. It works on the recording folder as it comes off the SD
card, so Tobii Pro Lab is not needed.

The glasses store each data stream as gzipped JSON with one record per
line (`gazedata.gz`, `imudata.gz` and `eventdata.gz`). glasses3 turns
gaze, pupil diameter, IMU and sync port data into tibbles and reads the
recording metadata. Samples are matched to sync port pulses, and the
data can be cut into epochs around pulses, API events or any other
stimulus onsets. Plots show pupil diameter over time and gaze position
in the scene camera image.

## Installation

Install glasses3 from CRAN:

``` r

install.packages("glasses3")
```

## Usage

``` r

library(glasses3)

rec <- read_g3("path/to/recording")
rec
summary(rec)

plot_g3_pupil(rec)
plot_g3_gaze(rec, type = "density")

epochs <- g3_epochs(rec$gaze, rec$events, before = 0.5, after = 5)
plot_g3_pupil(epochs)

trials <- data.frame(onset = c(2, 12, 22), condition = c("a", "b", "a"))
trial_epochs <- g3_epochs(rec$gaze, trials, before = 0.5, after = 5)
pupil <- g3_pupil_long(trial_epochs)
binned <- g3_downsample(pupil, bin = 0.1, by = "condition")

gaze <- g3_gaze_angles(rec$gaze)
gaze <- g3_gaze_velocity(gaze)
gaze <- g3_add_clock_time(gaze, rec)
gaze <- g3_add_frame(gaze)

g3_quality(epochs)
```

The sync port functions use the pulses the glasses receive from other
equipment (`direction = "in"`) by default. Epochs can also be cut at API
events from
[`g3_api_events()`](https://mcanzi.de/glasses3/reference/g3_api_events.md)
or at any table of onsets, whose other columns are copied to the epochs.

The package comes with a simulated 30-second example recording, found
with
[`g3_example()`](https://mcanzi.de/glasses3/reference/g3_example.md).

### Several recordings

[`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md)
finds every recording on an SD card or in any other folder. Pass its
output to a reader and you get one tibble for all of them, with a
`recording` column naming the recording each row comes from. The sync
port functions match each recording to its own pulses, and the plots get
one panel per recording.

``` r

recordings <- list_g3_recordings("path/to/sdcard")

gaze <- read_g3_gaze(recordings)
events <- read_g3_events(recordings)

epochs <- g3_epochs(gaze, events, before = 0.5, after = 5)
plot_g3_pupil(gaze, events)
```

The data come back as tibbles, so they work directly with dplyr and
ggplot2, and grouped tibbles keep their groups.

## Scope

glasses3 reads and organises the data. Lines that cannot be read, such
as the cut-off end of an incomplete file, are skipped with a warning,
and
[`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
puts empty rows where samples are missing between others.
[`g3_quality()`](https://mcanzi.de/glasses3/reference/g3_quality.md)
reports the share of valid samples and the longest gap in each recording
or epoch, and
[`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
averages the samples into time bins, for example before fitting
generalised additive mixed models. The package leaves pupil
preprocessing to other packages. Blink removal, interpolation and
baseline correction are available in packages such as
[PupillometryR](https://CRAN.R-project.org/package=PupillometryR),
[gazer](https://github.com/dmirman/gazer) or
[eyeris](https://CRAN.R-project.org/package=eyeris).

Gaze, pupil, IMU and sync port data were checked against Tobii Pro Lab
exports of seven 50 Hz recordings. Data at 100 Hz have only been tested
with simulated recordings. If a 100 Hz recording is read wrongly, please
[open an issue](https://github.com/mcanzi/glasses3/issues).

Tobii is a trademark of Tobii AB. glasses3 is not affiliated with or
endorsed by Tobii.

## AI usage disclosure

Generative AI was used in the development of this repository.

### Models and tools

- Claude Opus 5.5 (Anthropic), in Claude Code 2.1 and in Posit Assistant
  1.16 for RStudio 2026.11.0
- GLM 5.3 Flash (Z.ai), in Posit Assistant 1.16 for RStudio 2026.11.0

### Scope

Both models were used to refactor, debug and review the code, to write
tests and to draft the documentation. Some of this work was carried out
in agentic mode: the models edited files and ran code under the author’s
direction.

### Human oversight

The author made all primary architectural and design decisions, reviewed
and validated all AI-generated content before including it, and modified
it where necessary. The author takes full responsibility for the
accuracy, licensing and compliance of all content in this repository.
