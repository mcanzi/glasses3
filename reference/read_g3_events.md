# Read event data

Parses `eventdata.gz`, which holds sync port signals and any events sent
to the glasses through the API during the recording. Lines that cannot
be parsed are skipped with a warning.

## Usage

``` r
read_g3_events(path)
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
`time` (seconds since the start of the recording), `type` (for example
`"syncport"`), `direction` and `value` (for sync port events; `NA`
otherwise), and `data`, the event payload as a JSON string, so that
other event types are kept. Its numbers are in double precision, so
whole numbers above 2^53 are rounded.

## Examples

``` r
read_g3_events(g3_example())
#> # A tibble: 10 × 6
#>    recording  time type     direction value data                                
#>    <chr>     <dbl> <chr>    <chr>     <dbl> <chr>                               
#>  1 recording  2.00 syncport out           1 "{\"direction\":\"out\",\"value\":1…
#>  2 recording  2.50 syncport out           0 "{\"direction\":\"out\",\"value\":0…
#>  3 recording  7.50 syncport out           1 "{\"direction\":\"out\",\"value\":1…
#>  4 recording  8.00 syncport out           0 "{\"direction\":\"out\",\"value\":0…
#>  5 recording 13.0  syncport out           1 "{\"direction\":\"out\",\"value\":1…
#>  6 recording 13.5  syncport out           0 "{\"direction\":\"out\",\"value\":0…
#>  7 recording 18.5  syncport out           1 "{\"direction\":\"out\",\"value\":1…
#>  8 recording 19.0  syncport out           0 "{\"direction\":\"out\",\"value\":0…
#>  9 recording 24.0  syncport out           1 "{\"direction\":\"out\",\"value\":1…
#> 10 recording 24.5  syncport out           0 "{\"direction\":\"out\",\"value\":0…
```
