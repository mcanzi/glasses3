# Downsample to fixed time bins

Averages samples within bins of fixed width, for example to reduce 50 Hz
data to 100 ms bins before fitting a generalised additive mixed model.
Fewer samples make models faster to fit and reduce the autocorrelation
the model has to account for.

## Usage

``` r
g3_downsample(x, bin = 0.1, min_valid = 0.5, by = NULL)
```

## Arguments

- x:

  Gaze data from
  [`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md),
  epochs from
  [`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md),
  long pupil data from
  [`g3_pupil_long()`](https://mcanzi.de/glasses3/reference/g3_pupil_long.md)
  or IMU data from
  [`read_g3_imu()`](https://mcanzi.de/glasses3/reference/read_g3_imu.md).

- bin:

  Bin width in seconds.

- min_valid:

  Proportion of samples in a bin that must have a value. A numeric
  column is `NA` in bins where fewer of its samples are available, so
  that bins mostly lost to a blink do not get a value from the few
  samples left. It does not apply to IMU data, where each sensor writes
  its own lines, so a missing value only means that the sensor was not
  sampled at that time.

- by:

  Names of further columns to group by, such as a participant or
  condition column. They are kept in the result, so none can be called
  `samples`.

## Value

A tibble with one row per bin and group, starting with the grouping
columns. `samples` gives the number of samples in the bin. `pulse` and
`frame` columns get the value of the first sample in the bin. Other
numeric columns hold the mean of the available samples, and logical
columns, such as `valid`, the proportion of `TRUE` samples. All other
columns are dropped. A grouped tibble keeps its groups.

## Details

Bins are counted from time 0, or from the onset for epochs from
[`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md), so
that the onset falls on a bin boundary. Each bin is labelled with its
start time. Samples without a time are left out. Rows are grouped by the
`recording`, `epoch` and `eye` columns where these exist, so the
function works on the output of
[`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md),
[`read_g3_imu()`](https://mcanzi.de/glasses3/reference/read_g3_imu.md),
[`g3_add_syncport()`](https://mcanzi.de/glasses3/reference/g3_add_syncport.md),
[`g3_epochs()`](https://mcanzi.de/glasses3/reference/g3_epochs.md) and
[`g3_pupil_long()`](https://mcanzi.de/glasses3/reference/g3_pupil_long.md).
Columns named in `by` are added to these groups, and so are the groups
of a grouped tibble.

## Examples

``` r
gaze <- read_g3_gaze(g3_example())
g3_downsample(gaze, bin = 0.1)
#> # A tibble: 300 × 25
#>    recording  time samples gaze2d_x gaze2d_y gaze3d_x gaze3d_y gaze3d_z
#>    <chr>     <dbl>   <int>    <dbl>    <dbl>    <dbl>    <dbl>    <dbl>
#>  1 recording   0         5    0.567    0.613    -63.8    -60.5     450.
#>  2 recording   0.1       5    0.566    0.612    -63.1    -59.9     450.
#>  3 recording   0.2       5    0.566    0.614    -62.8    -60.9     450.
#>  4 recording   0.3       5    0.566    0.614    -62.6    -60.9     450.
#>  5 recording   0.4       5    0.566    0.615    -62.6    -61.5     450.
#>  6 recording   0.5       5    0.528    0.729    -28.6   -142.      514.
#>  7 recording   0.6       5    0.512    0.774    -13.1   -175.      538.
#>  8 recording   0.7       5    0.512    0.775    -13.1   -175.      538.
#>  9 recording   0.8       5    0.512    0.775    -13.4   -175.      538.
#> 10 recording   0.9       5    0.512    0.775    -13.8   -175.      538.
#> # ℹ 290 more rows
#> # ℹ 17 more variables: left_origin_x <dbl>, left_origin_y <dbl>,
#> #   left_origin_z <dbl>, left_direction_x <dbl>, left_direction_y <dbl>,
#> #   left_direction_z <dbl>, left_pupil <dbl>, right_origin_x <dbl>,
#> #   right_origin_y <dbl>, right_origin_z <dbl>, right_direction_x <dbl>,
#> #   right_direction_y <dbl>, right_direction_z <dbl>, right_pupil <dbl>,
#> #   valid_left <dbl>, valid_right <dbl>, valid <dbl>

rec <- read_g3(g3_example())
ep <- g3_epochs(rec$gaze, rec$events, before = 0.5, after = 3, direction = "out")
g3_downsample(g3_pupil_long(ep), bin = 0.1)
#> # A tibble: 350 × 14
#>    recording epoch eye   epoch_time samples  time gaze2d_x gaze2d_y gaze3d_x
#>    <chr>     <int> <chr>      <dbl>   <int> <dbl>    <dbl>    <dbl>    <dbl>
#>  1 recording     1 left        -0.5       5  1.54    0.510    0.755   -11.5 
#>  2 recording     1 left        -0.4       5  1.64    0.490    0.514    14.1 
#>  3 recording     1 left        -0.3       5  1.74    0.489    0.504    15.2 
#>  4 recording     1 left        -0.2       5  1.84    0.489    0.504    15.4 
#>  5 recording     1 left        -0.1       5  1.94    0.490    0.504    14.5 
#>  6 recording     1 left         0         5  2.04    0.512    0.622    -9.79
#>  7 recording     1 left         0.1       5  2.14    0.537    0.756   -33.8 
#>  8 recording     1 left         0.2       5  2.24    0.518    0.709   -15.3 
#>  9 recording     1 left         0.3       5  2.34    0.456    0.573    49.5 
#> 10 recording     1 left         0.4       5  2.44    0.456    0.573    49.6 
#> # ℹ 340 more rows
#> # ℹ 5 more variables: gaze3d_y <dbl>, gaze3d_z <dbl>, valid <dbl>, pulse <int>,
#> #   pupil <dbl>

gaze |>
  dplyr::mutate(participant = "P01") |>
  g3_downsample(bin = 0.1, by = "participant")
#> # A tibble: 300 × 26
#>    recording participant  time samples gaze2d_x gaze2d_y gaze3d_x gaze3d_y
#>    <chr>     <chr>       <dbl>   <int>    <dbl>    <dbl>    <dbl>    <dbl>
#>  1 recording P01           0         5    0.567    0.613    -63.8    -60.5
#>  2 recording P01           0.1       5    0.566    0.612    -63.1    -59.9
#>  3 recording P01           0.2       5    0.566    0.614    -62.8    -60.9
#>  4 recording P01           0.3       5    0.566    0.614    -62.6    -60.9
#>  5 recording P01           0.4       5    0.566    0.615    -62.6    -61.5
#>  6 recording P01           0.5       5    0.528    0.729    -28.6   -142. 
#>  7 recording P01           0.6       5    0.512    0.774    -13.1   -175. 
#>  8 recording P01           0.7       5    0.512    0.775    -13.1   -175. 
#>  9 recording P01           0.8       5    0.512    0.775    -13.4   -175. 
#> 10 recording P01           0.9       5    0.512    0.775    -13.8   -175. 
#> # ℹ 290 more rows
#> # ℹ 18 more variables: gaze3d_z <dbl>, left_origin_x <dbl>,
#> #   left_origin_y <dbl>, left_origin_z <dbl>, left_direction_x <dbl>,
#> #   left_direction_y <dbl>, left_direction_z <dbl>, left_pupil <dbl>,
#> #   right_origin_x <dbl>, right_origin_y <dbl>, right_origin_z <dbl>,
#> #   right_direction_x <dbl>, right_direction_y <dbl>, right_direction_z <dbl>,
#> #   right_pupil <dbl>, valid_left <dbl>, valid_right <dbl>, valid <dbl>
```
