# Set data.table threads for the calling function

Sets the number of threads data.table uses until the calling function
exits, then restores the previous number.

## Usage

``` r
local_dt_threads(threads, envir = parent.frame())
```

## Arguments

- threads:

  integer. Number of threads.

- envir:

  environment whose exit restores the previous number.

## Value

the previous number of threads, invisibly

## Examples

``` r
f <- function() {
    local_dt_threads(1)
    data.table::getDTthreads()
}
f()
```
