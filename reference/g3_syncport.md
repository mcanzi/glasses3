# Extract sync port pulses

Turns the sync port signal changes in the event data into one row per
pulse, where a pulse runs from the signal going high (1) to it going low
(0) again. With several recordings, pulses are numbered within each
recording. Signal changes without a time or value are ignored.

## Usage

``` r
g3_syncport(events, direction = c("in", "out"))
```

## Arguments

- events:

  Event data from
  [`read_g3_events()`](https://mcanzi.de/glasses3/reference/read_g3_events.md).

- direction:

  `"in"` for the signal received from external equipment, such as
  stimulus onsets sent by a stimulus computer, or `"out"` for the signal
  the glasses send by themselves during every recording.

## Value

A tibble with columns `recording` (if `events` has one), `pulse`
(running number), `onset`, `offset` and `duration` (seconds). `offset`
is `NA` if the recording ended while the signal was high. Groups of a
grouped tibble are kept if their columns are still in the result.

## Examples

``` r
events <- read_g3_events(g3_example())
g3_syncport(events, direction = "out")
#> # A tibble: 5 × 5
#>   recording pulse onset offset duration
#>   <chr>     <int> <dbl>  <dbl>    <dbl>
#> 1 recording     1  2.00   2.50    0.500
#> 2 recording     2  7.50   8.00    0.500
#> 3 recording     3 13.0   13.5     0.499
#> 4 recording     4 18.5   19.0     0.501
#> 5 recording     5 24.0   24.5     0.500
```
