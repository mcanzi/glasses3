# Path to the example recording

The package includes a simulated recording of 30 seconds at 50 Hz, in
the file format of the Glasses 3. It holds no data from a real person
and no scene video.

## Usage

``` r
g3_example()
```

## Value

Path to the example recording folder.

## Details

The gaze point moves between random targets 45 to 80 cm away, with
fixations of about half a second and fast saccades between them. The
gaze direction of each eye points from that eye to the gaze point, and
the position in the scene camera image is the projection of the gaze
point. Small random noise is added to the gaze point, the eye positions,
the directions and the pupils.

The pupil diameter is about 4 mm with slow fluctuations. After the onset
of each of the five sync port pulses it grows by up to 0.5 mm, with the
peak after one second. The right pupil is 0.15 mm larger than the left.
Ten blinks leave samples without data, and each eye is also lost for
short periods on its own.

The IMU data come from slow head turns that are independent of the gaze.
All values were chosen for illustration, and none are estimates from a
study. The script is `data-raw/example.R` in the GitHub repository.

## Examples

``` r
g3_example()
#> [1] "/home/runner/work/_temp/Library/glasses3/extdata/recording"
```
