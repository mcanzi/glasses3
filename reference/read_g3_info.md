# Read recording metadata

Reads `recording.g3` and the files in the `meta` folder.

## Usage

``` r
read_g3_info(path)
```

## Arguments

- path:

  Path to a recording folder.

## Value

A list of class `g3_info` with these elements:

- name, uuid:

  Name and identifier of the recording.

- created:

  Start time (POSIXct, UTC).

- timezone:

  Time zone of the glasses.

- duration:

  Duration in seconds.

- gaze_samples, gaze_valid_samples:

  Number of gaze samples and of valid ones, as counted by the glasses.

- participant:

  Participant, as entered when recording.

- firmware:

  Firmware version.

- recording_unit, head_unit:

  Serial numbers.

- files:

  Names of the data files and of the scene video.

- scene_camera:

  Calibration of the scene camera.

- meta:

  All files in the `meta` folder as character strings, or as raw vectors
  for files that are not UTF-8 text.

## Examples

``` r
read_g3_info(g3_example())
#> Tobii Pro Glasses 3 recording
#>   Name:        Example recording
#>   Participant: example
#>   Created:     2025-01-01 12:00:00 UTC
#>   Duration:    30.0 s
#>   Gaze:        1497 samples, 94.7% valid
#>   Firmware:    1.14.5+nudelsoppa
```
