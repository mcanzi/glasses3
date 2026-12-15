# List recordings

Searches a folder, such as the root of the Glasses 3 SD card, for
recording folders.

## Usage

``` r
list_g3_recordings(path, recursive = TRUE)
```

## Arguments

- path:

  Folder to search.

- recursive:

  Search subfolders.

## Value

A tibble with one row per recording, sorted by start time: `recording`
(the folder name, or the full path if two folders have the same name),
`path`, `name`, `participant`, `created` and `duration`. A recording
whose `recording.g3` cannot be read is listed with `NA` metadata and a
warning. Pass the tibble, or some of its rows, to
[`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md),
[`read_g3_imu()`](https://mcanzi.de/glasses3/reference/read_g3_imu.md)
or
[`read_g3_events()`](https://mcanzi.de/glasses3/reference/read_g3_events.md)
to read the recordings. They use its `recording` column as the names.

## Examples

``` r
recordings <- list_g3_recordings(dirname(g3_example()))
recordings
#> # A tibble: 1 × 6
#>   recording path                  name  participant created             duration
#>   <chr>     <chr>                 <chr> <chr>       <dttm>                 <dbl>
#> 1 recording /home/runner/work/_t… Exam… example     2025-01-01 12:00:00       30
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
