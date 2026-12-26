# Changelog

## glasses3 0.3.2

- [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md)
  keeps the samples on both edges of the window. Rounding errors could
  drop one of them when the times in the data are round numbers, such as
  0.02, so that epochs differed in length. The same holds for the window
  of the running median in
  [`plot_g3_pupil()`](https://mcanzi.de/glasses3/reference/plot_g3_pupil.md).
- [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md)
  warns about onsets without any samples around them, for example
  because they are in milliseconds.
- [`g3_add_syncport()`](https://mcanzi.de/glasses3/reference/g3_add_syncport.md)
  keeps the order of the rows when the samples of several recordings are
  mixed, and gives `NA` instead of 0 as the sync port state of samples
  without a time.
- [`g3_pupil_long()`](https://mcanzi.de/glasses3/reference/g3_pupil_long.md)
  keeps columns you added whose names start with `left_` or `right_`,
  such as `right_handed`.
- [`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
  leaves `pupil` empty in the new rows of long data, also when the pupil
  size is the same in all other rows.
- [`read_g3_events()`](https://mcanzi.de/glasses3/reference/read_g3_events.md)
  and
  [`g3_api_events()`](https://mcanzi.de/glasses3/reference/g3_api_events.md)
  keep numbers with more than 15 digits, such as the Unix time with
  microseconds. An object that is `null` stays `null` in the event data
  instead of becoming [`{}`](https://rdrr.io/r/base/Paren.html), and
  [`g3_api_events()`](https://mcanzi.de/glasses3/reference/g3_api_events.md)
  gives `NA` for it.
- The readers need less than a third of the memory for long recordings,
  and read long files with damaged lines faster. The warning about
  damaged lines counts blank lines, so that the numbers match the file,
  and a line broken in two counts as damaged.
- [`?g3_fill_gaps`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
  says that samples missing at the start or end of a recording or epoch
  are not filled, and
  [`?g3_gaze_velocity`](https://mcanzi.de/glasses3/reference/g3_gaze_velocity.md)
  what the velocity is after a gap.
- New hex logo: a photo of two brick walkways over shallow water,
  meeting in the distance.

## glasses3 0.3.1

- Columns you added to the data can have any name. Names such as `id`,
  `start`, `bin`, `n`, `p`, `from` and `to` used to be mistaken for
  values inside
  [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md),
  [`g3_add_syncport()`](https://mcanzi.de/glasses3/reference/g3_add_syncport.md),
  [`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md),
  [`g3_add_frame()`](https://mcanzi.de/glasses3/reference/g3_add_frame.md),
  [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  and the plots, which gave errors or wrong results. For example,
  [`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
  wrote a participant `id` into the `recording` column of the new rows.
- The readers take the `recording` column from the output of
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md).
  Reading some rows of the list now gives the same names as reading all
  of them, also when folders share a name, and you can change the names
  before reading.
- The readers warn about a data file of 0 bytes or holding only zeros,
  as an interrupted recording or copy can leave.
- Text in the data files is read as UTF-8 in every locale.
- [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  no longer drops bins that hold exactly the proportion in `min_valid`,
  such as 7 of 25 samples with `min_valid = 0.28`.
- [`g3_syncport()`](https://mcanzi.de/glasses3/reference/g3_syncport.md)
  keeps the `recording` column when there are no events,
  [`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
  accepts epochs without rows, and
  [`g3_add_clock_time()`](https://mcanzi.de/glasses3/reference/g3_add_clock_time.md)
  no longer warns about start times without a `recording` column.
- [`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
  is several times faster with many epochs.
- [`?read_g3_imu`](https://mcanzi.de/glasses3/reference/read_g3_imu.md)
  says that the axes of IMU data changed with firmware 1.29.
- The example recording is now simulated and replaces the recording of a
  real person.
  [`?g3_example`](https://mcanzi.de/glasses3/reference/g3_example.md)
  describes the model.
- [`g3_quality()`](https://mcanzi.de/glasses3/reference/g3_quality.md)
  and
  [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  give an error when a grouping column has the name of a column they
  add, such as `duration` or `samples`, instead of replacing its values.
- [`read_g3_info()`](https://mcanzi.de/glasses3/reference/read_g3_info.md)
  gives a clear error for a path that is missing, is not text or names
  several folders, like
  [`read_g3()`](https://mcanzi.de/glasses3/reference/read_g3.md).
- [`g3_syncport()`](https://mcanzi.de/glasses3/reference/g3_syncport.md),
  [`plot_g3_pupil()`](https://mcanzi.de/glasses3/reference/plot_g3_pupil.md)
  and
  [`plot_g3_gaze()`](https://mcanzi.de/glasses3/reference/plot_g3_gaze.md)
  give a clear error for input that is not a data frame.
- A `recording.g3` that is not UTF-8 gives only the error for damaged
  files, without a further warning.
- [`summary()`](https://rdrr.io/r/base/summary.html) of a recording
  without samples gives `NA` instead of `NaN` as the proportions of
  valid samples.
- Printing a recording with an unknown time zone shows the start time in
  UTC without a warning.
- [`read_g3()`](https://mcanzi.de/glasses3/reference/read_g3.md),
  [`read_g3_info()`](https://mcanzi.de/glasses3/reference/read_g3_info.md)
  and
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md)
  say so when `path` is a ZIP archive, as the readers already did for
  data files.
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md)
  checks `path` like
  [`read_g3()`](https://mcanzi.de/glasses3/reference/read_g3.md).
- [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  keeps the magnetometer of IMU data. `min_valid` no longer applies to
  IMU data, where each sensor writes its own lines; it made every
  magnetometer value `NA`.
- `before`, `after` and `smooth` must be finite, like the other numeric
  arguments.
- [`summary()`](https://rdrr.io/r/base/summary.html) of a recording with
  one sample gives a largest gap of 0, as
  [`g3_quality()`](https://mcanzi.de/glasses3/reference/g3_quality.md)
  does. Messages and printouts use the singular for one line, sample or
  recording.
- The help pages cite the Tobii Pro Glasses 3 Developer Guide with its
  address.
  [`?g3_add_frame`](https://mcanzi.de/glasses3/reference/g3_add_frame.md)
  now says that the guide puts the first frame of the scene video at
  time 0.
- The README and
  [`?read_g3_gaze`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md)
  say that 100 Hz data have only been tested with simulated recordings.

## glasses3 0.3.0

### New features

- [`g3_quality()`](https://mcanzi.de/glasses3/reference/g3_quality.md)
  summarises data quality per recording or epoch: the number of samples,
  the proportion with a gaze point and with data for each eye, and the
  longest time without a gaze point. It helps to find trials with too
  much missing data.
- [`g3_add_frame()`](https://mcanzi.de/glasses3/reference/g3_add_frame.md)
  adds the number of the scene video frame shown at each sample, for
  matching samples to codes made from the video.
  [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  keeps the frame of the first sample in each bin.

### Bug fixes

- [`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
  no longer fails on data with duplicated rows. The sampling rate, also
  shown by [`print()`](https://rdrr.io/r/base/print.html) and
  [`summary()`](https://rdrr.io/r/base/summary.html), is now worked out
  from the intervals between distinct timestamps. An infinite `rate`
  gives an error.
- [`plot_g3_pupil()`](https://mcanzi.de/glasses3/reference/plot_g3_pupil.md)
  and
  [`plot_g3_gaze()`](https://mcanzi.de/glasses3/reference/plot_g3_gaze.md)
  no longer fail when some samples have no time, and
  [`summary()`](https://rdrr.io/r/base/summary.html) now gives the
  largest gap for such data.
- A byte order mark at the start of a data file or of `recording.g3` is
  ignored.
- A damaged `recording.g3` gives a clear error in
  [`read_g3_info()`](https://mcanzi.de/glasses3/reference/read_g3_info.md)
  and [`read_g3()`](https://mcanzi.de/glasses3/reference/read_g3.md).
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md)
  lists such recordings without metadata, with a warning, and the
  readers use the usual file names for them.
- A data file that is a ZIP archive gives a clear error.
- Columns of the wrong type, such as a `time` column holding text, give
  an error naming the column.
- [`g3_add_clock_time()`](https://mcanzi.de/glasses3/reference/g3_add_clock_time.md)
  warns about recordings without a start time instead of returning `NA`
  without a warning.
- [`g3_api_events()`](https://mcanzi.de/glasses3/reference/g3_api_events.md)
  gives a clear error when the `data` column holds text that is not
  JSON, and is faster with many events.
- [`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
  fills each epoch from
  [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md) and
  each eye from
  [`g3_pupil_long()`](https://mcanzi.de/glasses3/reference/g3_pupil_long.md)
  separately. It used to fill the time between epochs with rows without
  an epoch, and gave long data one new row per missing time instead of
  one per eye. The new rows get `epoch`, `pulse` and `eye` where these
  are constant, and their `epoch_time` and `clock_time`.
- Lines whose `data` is not a JSON object, such as a string or a number,
  no longer stop the readers and
  [`g3_api_events()`](https://mcanzi.de/glasses3/reference/g3_api_events.md).
- Values of the wrong type in `recording.g3`, such as a duration given
  as text, give `NA` in
  [`read_g3_info()`](https://mcanzi.de/glasses3/reference/read_g3_info.md)
  instead of breaking [`print()`](https://rdrr.io/r/base/print.html) and
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md).
  A start time that cannot be read gives a warning. The duration is now
  always a double.
- The readers warn about lines without a valid timestamp, and say when
  no line of a file could be read.
- The readers check all paths before reading, and
  [`read_g3()`](https://mcanzi.de/glasses3/reference/read_g3.md) gives a
  clear error for a path that is not text.
- [`g3_add_clock_time()`](https://mcanzi.de/glasses3/reference/g3_add_clock_time.md)
  accepts duplicated rows in `recordings`, and gives a clear error when
  a recording has two start times.
- [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  leaves out samples without a time instead of putting them in a bin of
  their own.
- [`plot_g3_pupil()`](https://mcanzi.de/glasses3/reference/plot_g3_pupil.md)
  and
  [`plot_g3_gaze()`](https://mcanzi.de/glasses3/reference/plot_g3_gaze.md)
  give an error when `from` and `to` hold no samples, instead of an
  empty plot.
- [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md)
  warns about pulse numbers in `pulses` that match no pulse, and gives
  an error when `pulses` is not numeric. Onsets that are `NA` or
  infinite are left out with a warning instead of silently.
- The readers give an error when `path` names the same file twice, and
  warn when a file holds no data of the expected kind, such as
  `imudata.gz` read with
  [`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md).
  An error in one of several files is shown plainly. Lines that are not
  UTF-8 are named as such in the warning.
- [`read_g3()`](https://mcanzi.de/glasses3/reference/read_g3.md) and
  [`read_g3_info()`](https://mcanzi.de/glasses3/reference/read_g3_info.md)
  say so when `path` is a file instead of a folder.
- [`plot_g3_gaze()`](https://mcanzi.de/glasses3/reference/plot_g3_gaze.md)
  checks `bins`,
  [`theme_g3()`](https://mcanzi.de/glasses3/reference/theme_g3.md)
  checks `base_size`,
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md)
  checks `recursive` and
  [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  refuses an infinite `bin`. The help page of
  [`plot_g3_gaze()`](https://mcanzi.de/glasses3/reference/plot_g3_gaze.md)
  no longer says that `from` and `to` are relative to the onset for
  epochs.

### Other changes

- The pkgdown site loads the night theme from
  `https://mcanzi.de/css/pkgdown.css`, like silverback, instead of its
  own stylesheet.

## glasses3 0.2.0

### Breaking changes

- The sync port functions
  [`g3_syncport()`](https://mcanzi.de/glasses3/reference/g3_syncport.md),
  [`g3_add_syncport()`](https://mcanzi.de/glasses3/reference/g3_add_syncport.md),
  [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md) and
  [`plot_g3_pupil()`](https://mcanzi.de/glasses3/reference/plot_g3_pupil.md)
  now use `direction = "in"` by default, the pulses the glasses receive
  from other equipment such as a stimulus computer. Use
  `direction = "out"` for the pulses the glasses send.
- [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md)
  numbers the epochs in a new `epoch` column. Epochs cut at sync port
  pulses keep the `pulse` column with the pulse number.
  [`plot_g3_pupil()`](https://mcanzi.de/glasses3/reference/plot_g3_pupil.md),
  [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  and
  [`g3_gaze_velocity()`](https://mcanzi.de/glasses3/reference/g3_gaze_velocity.md)
  use `epoch` to keep epochs apart.

### New features

- [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md)
  also cuts epochs at the onsets in a data frame with an `onset` column,
  such as the trial onsets of an experiment. Its other columns, such as
  a condition, are copied to the samples of each epoch. Without a
  `recording` column, every recording is cut at all onsets.
- [`g3_api_events()`](https://mcanzi.de/glasses3/reference/g3_api_events.md)
  extracts the events sent to the glasses through their API, with their
  tag and object, ready to be passed to
  [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md).
- [`g3_gaze_velocity()`](https://mcanzi.de/glasses3/reference/g3_gaze_velocity.md)
  adds the angular velocity of each eye in degrees per second.
- [`g3_add_clock_time()`](https://mcanzi.de/glasses3/reference/g3_add_clock_time.md)
  adds the date and time of each sample from the start time of the
  recording.
- [`summary()`](https://rdrr.io/r/base/summary.html) of a recording
  counts the sync port pulses in both directions.

### Bug fixes

- [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  no longer splits a bin in two where a sync port pulse starts in data
  from
  [`g3_add_syncport()`](https://mcanzi.de/glasses3/reference/g3_add_syncport.md).
  The `pulse` column now gets the pulse of the first sample in the bin,
  and `samples` is an integer again.
- A file in the `meta` folder that is not UTF-8 text, as the API can
  write, no longer stops
  [`read_g3_info()`](https://mcanzi.de/glasses3/reference/read_g3_info.md),
  [`read_g3()`](https://mcanzi.de/glasses3/reference/read_g3.md) and
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md).
  Such files are returned as raw vectors, and folders inside `meta` are
  skipped.
- Sync port signal changes without a value no longer create a pulse
  without an onset.
- [`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md),
  [`read_g3_imu()`](https://mcanzi.de/glasses3/reference/read_g3_imu.md)
  and
  [`read_g3_events()`](https://mcanzi.de/glasses3/reference/read_g3_events.md)
  now take the names of the data files from `recording.g3`, as
  [`read_g3()`](https://mcanzi.de/glasses3/reference/read_g3.md) already
  did.

### Other changes

- [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  is several times faster, and functions that work per recording are
  faster with many recordings.
- Highlighted terms in the vignette and on the website are now shown
  with a highlighter.
- The help page titles of
  [`g3_pupil_long()`](https://mcanzi.de/glasses3/reference/g3_pupil_long.md)
  and
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md)
  are now “Reshape pupil data to long format” and “List recordings”.

## glasses3 0.1.0

- Initial release.
- Reads Tobii Pro Glasses 3 recording folders directly from the SD card:
  gaze and pupil data, IMU data, events and metadata. Lines that cannot
  be parsed, such as the cut-off last line of an incomplete file, are
  skipped with a warning. A file whose compressed data are damaged gives
  an error.
- The readers accept several recording folders, or the output of
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md),
  and add a `recording` column. Sync port, epoch and plotting functions
  work per recording.
- [`g3_syncport()`](https://mcanzi.de/glasses3/reference/g3_syncport.md),
  [`g3_add_syncport()`](https://mcanzi.de/glasses3/reference/g3_add_syncport.md)
  and [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md)
  align samples with sync port pulses, and
  [`g3_pupil_long()`](https://mcanzi.de/glasses3/reference/g3_pupil_long.md)
  reshapes pupil data to one row per eye.
- [`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
  inserts empty rows for missing samples. The `recording` column and
  columns you added that have one value per recording, such as a
  participant column, are copied into the new rows.
- [`g3_gaze_angles()`](https://mcanzi.de/glasses3/reference/g3_gaze_angles.md)
  adds azimuth, elevation and vergence angles.
- [`g3_downsample()`](https://mcanzi.de/glasses3/reference/g3_downsample.md)
  averages samples into fixed time bins, for example before fitting
  generalised additive mixed models. Its `by` argument keeps further
  grouping columns, such as participant or condition.
- [`plot_g3_pupil()`](https://mcanzi.de/glasses3/reference/plot_g3_pupil.md)
  and
  [`plot_g3_gaze()`](https://mcanzi.de/glasses3/reference/plot_g3_gaze.md)
  share one style, available as
  [`theme_g3()`](https://mcanzi.de/glasses3/reference/theme_g3.md) for
  other plots. The left eye is always slate blue and the right eye
  always Indian red, a pair checked for colour vision deficiencies.
  Given epochs,
  [`plot_g3_pupil()`](https://mcanzi.de/glasses3/reference/plot_g3_pupil.md)
  plots the time from the pulse onset, with one line per pulse and the
  mean. Its `smooth` argument draws a running median over the raw trace.
- Data are returned as tibbles, and grouped tibbles keep their groups.
  The internals use dplyr, tidyr, purrr and stringr.
- Gaze, pupil, IMU and sync port data were checked against Tobii Pro Lab
  exports of seven 50 Hz recordings and agree up to the rounding of the
  exports. 100 Hz data are covered by synthetic test recordings.
- `citation("glasses3")` gives the reference for the package, with the
  version number from DESCRIPTION.
