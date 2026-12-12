# Read inertial measurement unit data

Parses `imudata.gz`. Accelerometer and gyroscope samples and
magnetometer samples are stored on separate lines at different rates, so
each row has `NA` for the sensors not sampled at that time. Lines that
cannot be parsed are skipped with a warning.

## Usage

``` r
read_g3_imu(path)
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

A tibble with columns `recording` (see
[`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md)),
`time` (seconds since the start of the recording), `accel_x`, `accel_y`,
`accel_z` (accelerometer), `gyro_x`, `gyro_y`, `gyro_z` (gyroscope) and
`mag_x`, `mag_y`, `mag_z` (magnetometer). Following the Tobii Pro
Glasses 3 Developer Guide, acceleration is in metres per second squared,
rotation in degrees per second and the magnetic field in microtesla.

## Details

From firmware 1.29 on, the glasses write IMU data in the coordinate
system of the gaze data. Older firmware uses the axes of the sensors,
and the Developer Guide gives the matrices to convert them. The values
are returned as recorded.
[`read_g3_info()`](https://mcanzi.de/glasses3/reference/read_g3_info.md)
shows the firmware of a recording.

## References

Tobii AB (2023). Tobii Pro Glasses 3 Developer Guide, version 1.7.
<https://go.tobii.com/tobii-pro-glasses-3-developer-guide>

## Examples

``` r
read_g3_imu(g3_example())
#> # A tibble: 3,842 × 11
#>    recording   time accel_x accel_y accel_z gyro_x gyro_y gyro_z mag_x mag_y
#>    <chr>      <dbl>   <dbl>   <dbl>   <dbl>  <dbl>  <dbl>  <dbl> <dbl> <dbl>
#>  1 recording 0.0034  NA       NA     NA      NA    NA     NA     -6.79  40.7
#>  2 recording 0.0119   0.340   -9.81  -0.906  -1.39  0.650 -0.818 NA     NA  
#>  3 recording 0.0204   0.307   -9.79  -0.899  -1.38  0.451 -0.733 NA     NA  
#>  4 recording 0.0288   0.330   -9.75  -0.891  -1.49  0.653 -0.981 NA     NA  
#>  5 recording 0.0373   0.333   -9.73  -0.933  -1.72  0.463 -0.848 NA     NA  
#>  6 recording 0.0457   0.322   -9.70  -0.962  -1.43  0.445 -0.896 NA     NA  
#>  7 recording 0.0542   0.338   -9.79  -0.926  -1.74  0.372 -0.772 NA     NA  
#>  8 recording 0.0626   0.342   -9.81  -0.877  -1.66  0.445 -0.684 NA     NA  
#>  9 recording 0.0711   0.302   -9.79  -0.884  -1.83  0.516 -0.731 NA     NA  
#> 10 recording 0.0795   0.349   -9.75  -0.881  -1.31  0.474 -0.910 NA     NA  
#> # ℹ 3,832 more rows
#> # ℹ 1 more variable: mag_z <dbl>
```
