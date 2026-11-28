#' @title Set data.table threads for the calling function
#' @name local_dt_threads
#' @description
#' Sets the number of threads data.table uses until the calling function
#' exits, then restores the previous number.
#' @param threads integer. Number of threads.
#' @param envir environment whose exit restores the previous number.
#' @returns the previous number of threads, invisibly
#' @examples
#' f <- function() {
#'     local_dt_threads(1)
#'     data.table::getDTthreads()
#' }
#' f()
#' @export
local_dt_threads <- function(threads, envir = parent.frame()) {
    old <- data.table::setDTthreads(threads)
    do.call(on.exit, list(bquote(data.table::setDTthreads(.(old))),
        add = TRUE), envir = envir)
    invisible(old)
}

# Wrap FUN so that each of n_workers parallel workers uses at most its share
# of this session's data.table threads. A fresh worker session starts with
# data.table's default (half the cores), so n workers would run n times that;
# a forked worker already runs single-threaded and stays so.
.dt_share_threads <- function(FUN, n_workers) {
    if (n_workers <= 1) return(FUN)
    threads <- max(1L, data.table::getDTthreads() %/% n_workers)
    function(...) {
        local_dt_threads(min(data.table::getDTthreads(), threads))
        FUN(...)
    }
}
