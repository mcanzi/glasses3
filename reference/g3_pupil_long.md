# Reshape pupil data to long format

Reshapes the pupil columns of gaze data to one row per sample and eye,
which suits plotting and mixed-effects models.

## Usage

``` r
g3_pupil_long(gaze)
```

## Arguments

- gaze:

  Gaze data from
  [`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md),
  possibly with added columns.

## Value

A tibble with the columns of `gaze` that do not belong to one eye (such
as `recording`, `time`, `epoch` or `epoch_time`, if present, and columns
you added), plus `eye` (`"left"` or `"right"`) and `pupil`. Groups of a
grouped tibble are kept if their columns are still in the result.

## Examples

``` r
gaze <- read_g3_gaze(g3_example())
g3_pupil_long(gaze)
#> # A tibble: 2,994 × 10
#>    recording   time gaze2d_x gaze2d_y gaze3d_x gaze3d_y gaze3d_z valid eye  
#>    <chr>      <dbl>    <dbl>    <dbl>    <dbl>    <dbl>    <dbl> <lgl> <chr>
#>  1 recording 0.0180    0.568    0.614    -64.5    -60.8     451. TRUE  left 
#>  2 recording 0.0180    0.568    0.614    -64.5    -60.8     451. TRUE  right
#>  3 recording 0.0380    0.566    0.612    -62.7    -60.0     450. TRUE  left 
#>  4 recording 0.0380    0.566    0.612    -62.7    -60.0     450. TRUE  right
#>  5 recording 0.0581    0.567    0.611    -63.5    -59.5     451. TRUE  left 
#>  6 recording 0.0581    0.567    0.611    -63.5    -59.5     451. TRUE  right
#>  7 recording 0.0781    0.567    0.614    -63.5    -60.9     449. TRUE  left 
#>  8 recording 0.0781    0.567    0.614    -63.5    -60.9     449. TRUE  right
#>  9 recording 0.0982    0.568    0.615    -64.8    -61.2     450. TRUE  left 
#> 10 recording 0.0982    0.568    0.615    -64.8    -61.2     450. TRUE  right
#> # ℹ 2,984 more rows
#> # ℹ 1 more variable: pupil <dbl>
```
