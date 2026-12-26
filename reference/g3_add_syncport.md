# Add sync port information to samples

Adds the sync port state and the most recent pulse to each sample of
gaze or IMU data. With several recordings, samples are matched to the
pulses of their own recording through the `recording` column.

## Usage

``` r
g3_add_syncport(x, events, direction = c("in", "out"))
```

## Arguments

- x:

  A data frame with a `time` column, such as the output of
  [`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md)
  or
  [`read_g3_imu()`](https://mcanzi.de/glasses3/reference/read_g3_imu.md).

- events:

  Event data from
  [`read_g3_events()`](https://mcanzi.de/glasses3/reference/read_g3_events.md).

- direction:

  `"in"` for the signal received from external equipment, such as
  stimulus onsets sent by a stimulus computer, or `"out"` for the signal
  the glasses send by themselves during every recording.

## Value

`x` with three added columns: `syncport` (1 while the signal is high, 0
otherwise), `pulse` (number of the most recent pulse onset, `NA` before
the first one) and `pulse_time` (seconds since that onset). All three
are `NA` for samples without a time. If `x` is a grouped tibble, the
result has the same groups.

## Examples

``` r
rec <- read_g3(g3_example())
gaze <- g3_add_syncport(rec$gaze, rec$events, direction = "out")
gaze |>
  dplyr::filter(syncport == 1) |>
  dplyr::select(time, pulse, pulse_time)
#> # A tibble: 125 × 3
#>     time pulse pulse_time
#>    <dbl> <int>      <dbl>
#>  1  2.00     1    0.00132
#>  2  2.02     1    0.0213 
#>  3  2.04     1    0.0414 
#>  4  2.06     1    0.0614 
#>  5  2.08     1    0.0815 
#>  6  2.10     1    0.102  
#>  7  2.12     1    0.122  
#>  8  2.14     1    0.142  
#>  9  2.16     1    0.162  
#> 10  2.18     1    0.182  
#> # ℹ 115 more rows
```
