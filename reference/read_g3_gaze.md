# Read gaze and pupil data

Parses `gazedata.gz` into one row per sample. Samples where the glasses
detected no gaze are kept, with `NA` values, so that the time series
stays complete. Lines that cannot be parsed, such as the cut-off last
line of an incomplete file, are skipped with a warning; see
[`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
to replace them with empty rows. A file whose compressed data are
damaged cannot be read and gives an error.

## Usage

``` r
read_g3_gaze(path)
```

## Arguments

- path:

  Path to a recording folder or directly to its data file. Several
  paths, or the output of
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md),
  read several recordings into one tibble. The output of
  [`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md)
  also gives their names, which you can change in its `recording`
  column.

## Value

A tibble with columns:

- recording:

  Name of the recording: the `recording` column of `path` if it has one,
  otherwise the name of the recording folder. If two folders in `path`
  have the same name, the full paths are used.

- time:

  Seconds since the start of the recording.

- gaze2d_x, gaze2d_y:

  Gaze point in normalised scene camera coordinates, with (0, 0) at the
  top left of the video frame and (1, 1) at the bottom right.

- gaze3d_x, gaze3d_y, gaze3d_z:

  Point where the gaze of the two eyes meets, in millimetres from the
  scene camera.

- left_origin_x, ..., right_direction_z:

  Position of each eye in millimetres from the scene camera, and its
  gaze direction as a unit vector.

- left_pupil, right_pupil:

  Pupil diameter for each eye in millimetres, the unit given in the
  Tobii Pro Glasses 3 Developer Guide.

- valid_left, valid_right:

  Whether the glasses reported data for that eye.

- valid:

  Whether the sample has a gaze point. The glasses can estimate one from
  a single eye, so this can be `TRUE` when one eye is invalid.

See the Tobii Pro Glasses 3 Developer Guide for the coordinate systems.

The glasses record gaze at 50 or 100 Hz, in the same file format. The
rate is not stored in the recording, so functions that need it work it
out from the timestamps. The package was checked with real recordings at
50 Hz, and with simulated ones at 100 Hz.

## References

Tobii AB (2023). Tobii Pro Glasses 3 Developer Guide, version 1.7.
<https://go.tobii.com/tobii-pro-glasses-3-developer-guide>

## Examples

``` r
gaze <- read_g3_gaze(g3_example())
gaze
#> # A tibble: 1,497 × 24
#>    recording   time gaze2d_x gaze2d_y gaze3d_x gaze3d_y gaze3d_z left_origin_x
#>    <chr>      <dbl>    <dbl>    <dbl>    <dbl>    <dbl>    <dbl>         <dbl>
#>  1 recording 0.0180    0.568    0.614    -64.5    -60.8     451.          31.0
#>  2 recording 0.0380    0.566    0.612    -62.7    -60.0     450.          31.0
#>  3 recording 0.0581    0.567    0.611    -63.5    -59.5     451.          31.0
#>  4 recording 0.0781    0.567    0.614    -63.5    -60.9     449.          31.0
#>  5 recording 0.0982    0.568    0.615    -64.8    -61.2     450.          31.0
#>  6 recording 0.118     0.567    0.610    -63.8    -58.9     449.          31.0
#>  7 recording 0.138     0.566    0.614    -62.9    -60.6     450.          31.0
#>  8 recording 0.158     0.567    0.612    -63.5    -60.2     451.          31.0
#>  9 recording 0.178     0.565    0.611    -62.3    -59.6     451.          31.0
#> 10 recording 0.198     0.567    0.613    -63.2    -60.4     450.          30.9
#> # ℹ 1,487 more rows
#> # ℹ 16 more variables: left_origin_y <dbl>, left_origin_z <dbl>,
#> #   left_direction_x <dbl>, left_direction_y <dbl>, left_direction_z <dbl>,
#> #   left_pupil <dbl>, right_origin_x <dbl>, right_origin_y <dbl>,
#> #   right_origin_z <dbl>, right_direction_x <dbl>, right_direction_y <dbl>,
#> #   right_direction_z <dbl>, right_pupil <dbl>, valid_left <lgl>,
#> #   valid_right <lgl>, valid <lgl>

recordings <- list_g3_recordings(dirname(g3_example()))
read_g3_gaze(recordings)
#> # A tibble: 1,497 × 24
#>    recording   time gaze2d_x gaze2d_y gaze3d_x gaze3d_y gaze3d_z left_origin_x
#>    <chr>      <dbl>    <dbl>    <dbl>    <dbl>    <dbl>    <dbl>         <dbl>
#>  1 recording 0.0180    0.568    0.614    -64.5    -60.8     451.          31.0
#>  2 recording 0.0380    0.566    0.612    -62.7    -60.0     450.          31.0
#>  3 recording 0.0581    0.567    0.611    -63.5    -59.5     451.          31.0
#>  4 recording 0.0781    0.567    0.614    -63.5    -60.9     449.          31.0
#>  5 recording 0.0982    0.568    0.615    -64.8    -61.2     450.          31.0
#>  6 recording 0.118     0.567    0.610    -63.8    -58.9     449.          31.0
#>  7 recording 0.138     0.566    0.614    -62.9    -60.6     450.          31.0
#>  8 recording 0.158     0.567    0.612    -63.5    -60.2     451.          31.0
#>  9 recording 0.178     0.565    0.611    -62.3    -59.6     451.          31.0
#> 10 recording 0.198     0.567    0.613    -63.2    -60.4     450.          30.9
#> # ℹ 1,487 more rows
#> # ℹ 16 more variables: left_origin_y <dbl>, left_origin_z <dbl>,
#> #   left_direction_x <dbl>, left_direction_y <dbl>, left_direction_z <dbl>,
#> #   left_pupil <dbl>, right_origin_x <dbl>, right_origin_y <dbl>,
#> #   right_origin_z <dbl>, right_direction_x <dbl>, right_direction_y <dbl>,
#> #   right_direction_z <dbl>, right_pupil <dbl>, valid_left <lgl>,
#> #   valid_right <lgl>, valid <lgl>
```
