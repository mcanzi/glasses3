# Angular gaze velocity

Adds the angular velocity of each eye: the angle between the gaze
directions of two consecutive samples, divided by the time between them.
The directions are relative to the glasses, so the velocity is that of
the eye in the head. It is not smoothed, and can be the starting point
for detecting fixations and saccades, for example with a velocity
threshold.

## Usage

``` r
g3_gaze_velocity(gaze)
```

## Arguments

- gaze:

  Gaze data from
  [`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md)
  or [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md).

## Value

`gaze` with columns `left_velocity` and `right_velocity` in degrees per
second. Each sample is compared with the previous sample of the same
recording and epoch. The first sample, and samples where either sample
of the pair has no direction, get `NA`. The result is a tibble, and if
`gaze` is a grouped tibble, it has the same groups.

## Details

Where samples are missing from the data, for example after damaged lines
were skipped, the velocity is the mean over the gap. Use
[`g3_fill_gaps()`](https://mcanzi.de/glasses3/reference/g3_fill_gaps.md)
first to get `NA` there.

## Examples

``` r
gaze <- g3_gaze_velocity(read_g3_gaze(g3_example()))
gaze |>
  dplyr::select(time, left_velocity, right_velocity) |>
  summary()
#>       time          left_velocity      right_velocity    
#>  Min.   : 0.01801   Min.   :  0.3178   Min.   :  0.1273  
#>  1st Qu.: 7.51297   1st Qu.:  5.1931   1st Qu.:  5.4509  
#>  Median :15.00795   Median :  8.3613   Median :  8.5496  
#>  Mean   :15.00792   Mean   : 30.2511   Mean   : 29.5513  
#>  3rd Qu.:22.50290   3rd Qu.: 12.8162   3rd Qu.: 13.1234  
#>  Max.   :29.99782   Max.   :456.9395   Max.   :458.8969  
#>                     NAs    :148        NAs    :186       
```
