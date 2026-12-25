# determine_cores

guesses how many cores to use

## Usage

``` r
determine_cores(
  cores = getOption("giotto.cores", default = NA),
  min_cores = 1,
  max_cores = 10
)
```

## Value

numeric

## Details

When `giotto.cores` is not set, the count starts from the cores the R
process may use: `parallelly::availableCores()` when *parallelly* is
installed, which respects scheduler allocations (SLURM, PBS, SGE, LSF),
container CPU limits and `mc.cores`; otherwise
[`parallel::detectCores()`](https://rdrr.io/r/parallel/detectCores.html),
which counts the machine's cores. Two are left free and the result is
capped at `max_cores`. Set `options(giotto.cores = n)` to choose the
count.

## Examples

``` r
determine_cores()
```
