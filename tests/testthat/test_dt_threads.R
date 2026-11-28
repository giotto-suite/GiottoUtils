test_that("local_dt_threads() sets threads until the caller exits", {
    old <- data.table::getDTthreads()
    f <- function() {
        local_dt_threads(1)
        data.table::getDTthreads()
    }
    expect_identical(f(), 1L)
    expect_identical(data.table::getDTthreads(), old)
})

test_that("a sequential lapply_flex() leaves data.table threads alone", {
    op <- options(giotto.warn_sequential = FALSE)
    on.exit(options(op))
    future::plan(future::sequential)
    n <- data.table::getDTthreads()
    res <- lapply_flex(1:2, function(i) data.table::getDTthreads())
    expect_identical(unlist(res), c(n, n))
})

test_that("parallel workers use at most their share of the threads", {
    skip_on_cran()
    on.exit(future::plan(future::sequential))
    local_dt_threads(4)
    future::plan(future::multisession, workers = 2)
    res <- lapply_flex(1:2, function(i) data.table::getDTthreads())
    expect_identical(unlist(res), c(2L, 2L))
    expect_identical(data.table::getDTthreads(), 4L)

    # a function from the global environment still finds its globals
    assign(".dt_test_y", 10, envir = globalenv())
    on.exit(rm(".dt_test_y", envir = globalenv()), add = TRUE)
    f <- eval(quote(function(i) i + .dt_test_y), globalenv())
    expect_identical(unlist(lapply_flex(1:2, f)), c(11, 12))

    skip_if_not_installed("BiocParallel")
    res <- lapply_flex(1:2, function(i) data.table::getDTthreads(),
        method = "biocparallel", BPPARAM = BiocParallel::SnowParam(2))
    expect_identical(unlist(res), c(2L, 2L))
})

test_that("forked workers stay single-threaded", {
    skip_on_cran()
    skip_on_os("windows")
    on.exit(future::plan(future::sequential))
    future::plan(future::multicore, workers = 2)
    res <- lapply_flex(1:2, function(i) data.table::getDTthreads())
    expect_identical(unlist(res), c(1L, 1L))
})
