# Gaze angles and vergence

Converts the gaze direction of each eye to horizontal and vertical
angles and adds the vergence angle between the two eyes.

## Usage

``` r
g3_gaze_angles(gaze)
```

## Arguments

- gaze:

  Gaze data from
  [`read_g3_gaze()`](https://mcanzi.de/glasses3/reference/read_g3_gaze.md).

## Value

`gaze` with these columns added, in degrees:

- left_azimuth, right_azimuth:

  Horizontal angle, positive to the wearer's right.

- left_elevation, right_elevation:

  Vertical angle, positive up.

- vergence:

  Angle between the left and right gaze directions. Larger values mean
  the eyes converge on a closer point.

Samples without a direction for an eye get `NA`. The result is a tibble,
and if `gaze` is a grouped tibble, it has the same groups.

## Details

The glasses report gaze direction as a unit vector in a coordinate
system centred on the scene camera, where x points to the wearer's left,
y up and z forward (Tobii Pro Glasses 3 Developer Guide). Angles are
relative to the z axis, so (0, 0) is straight ahead of the glasses.

## References

Tobii AB (2023). Tobii Pro Glasses 3 Developer Guide, version 1.7.
<https://go.tobii.com/tobii-pro-glasses-3-developer-guide>

## Examples

``` r
gaze <- g3_gaze_angles(read_g3_gaze(g3_example()))
gaze |>
  dplyr::select(left_azimuth, left_elevation, vergence) |>
  summary()
#>   left_azimuth     left_elevation       vergence    
#>  Min.   :-10.847   Min.   :-19.531   Min.   :4.155  
#>  1st Qu.: -1.959   1st Qu.:-13.249   1st Qu.:4.926  
#>  Median :  2.020   Median : -6.545   Median :5.637  
#>  Mean   :  1.632   Mean   : -7.297   Mean   :5.690  
#>  3rd Qu.:  5.371   3rd Qu.: -2.549   3rd Qu.:6.308  
#>  Max.   : 21.638   Max.   :  8.764   Max.   :7.454  
#>  NAs    :137       NAs    :137       NAs    :231    
```
