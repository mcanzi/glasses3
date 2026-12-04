# Read a Tobii Pro Glasses 3 recording

Reads a recording folder as written to the SD card by the Tobii Pro
Glasses 3. The folder contains `recording.g3`, `gazedata.gz`,
`imudata.gz`, `eventdata.gz` and a `meta` folder. The scene video is not
needed. All readers take the names of the data files from
`recording.g3`, and use these usual names if it does not give them.

## Usage

``` r
read_g3(path, data = c("gaze", "imu", "events"))
```

## Arguments

- path:

  Path to a recording folder.

- data:

  Which data streams to read. Any of `"gaze"`, `"imu"` and `"events"`.

## Value

An object of class `g3_recording`: a list with elements `info` (see
[`read_g3_info()`](https://mcanzi.de/glasses3/reference/read_g3_info.md)),
`gaze` (see
[`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md)),
`imu` (see
[`read_g3_imu()`](https://mcanzi.de/glasses3/reference/read_g3_imu.md))
and `events` (see
[`read_g3_events()`](https://mcanzi.de/glasses3/reference/read_g3_events.md)).
Streams not requested are `NULL`.

## Details

`read_g3()` reads one recording. To read several recordings into one
data frame, give their paths to
[`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md),
[`read_g3_imu()`](https://mcanzi.de/glasses3/reference/read_g3_imu.md)
or
[`read_g3_events()`](https://mcanzi.de/glasses3/reference/read_g3_events.md).

## See also

[`list_g3_recordings()`](https://mcanzi.de/glasses3/reference/list_g3_recordings.md)
to find recordings on an SD card.

## Examples

``` r
path <- g3_example()
rec <- read_g3(path)
rec
#> Tobii Pro Glasses 3 recording
#>   Name:        Example recording
#>   Participant: example
#>   Created:     2025-01-01 12:00:00 UTC
#>   Duration:    30.0 s
#>   Gaze:        1497 samples, 94.7% valid
#>   Firmware:    1.14.5+nudelsoppa
#>   Sampling:    50 Hz
#>   $gaze      1497 rows
#>   $imu       3842 rows
#>   $events    10 rows
summary(rec)
#> Duration: 30.0 s, 1497 samples at 50 Hz (largest gap 0.020 s)
#> Valid: 94.7% gaze point, 90.8% left, 88.4% right
#> Left pupil (mm):
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max.     NAs 
#>   3.817   4.023   4.112   4.162   4.288   4.669     137 
#> Right pupil (mm):
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max.     NAs 
#>   3.969   4.184   4.256   4.319   4.445   4.829     173 
#> Sync port pulses: 0 in, 5 out
rec$gaze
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
plot(rec, direction = "out")
```
