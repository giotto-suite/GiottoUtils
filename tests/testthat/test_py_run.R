test_that("py_run() checks its arguments", {
    skip_if_not_installed("reticulate", minimum_version = "1.41")
    expect_error(py_run("not a function"))
    expect_error(py_run(function() 1, requirements = 1))
    expect_error(py_run(function() 1, isolate = FALSE, background = TRUE),
        "isolate")
})

test_that("a pinned RETICULATE_PYTHON is reported, not silently used", {
    old <- Sys.getenv(c("RETICULATE_PYTHON", "RETICULATE_PYTHON_ENV"),
        unset = NA)
    on.exit({
        for (v in names(old)) {
            if (is.na(old[[v]])) Sys.unsetenv(v) else
                do.call(Sys.setenv, as.list(old[v]))
        }
    }, add = TRUE)
    Sys.unsetenv(c("RETICULATE_PYTHON", "RETICULATE_PYTHON_ENV"))
    expect_no_warning(.py_warn_pinned("numpy", NULL))
    Sys.setenv(RETICULATE_PYTHON = "/my/python")
    expect_warning(.py_warn_pinned("numpy<2", NULL),
        "RETICULATE_PYTHON is set \\(/my/python\\).*numpy<2.*giotto.py_python")
    # nothing to install: nothing ignored
    expect_no_warning(.py_warn_pinned(character(), NULL))
    Sys.unsetenv("RETICULATE_PYTHON")
    Sys.setenv(RETICULATE_PYTHON_ENV = "myenv")
    expect_warning(.py_warn_pinned(character(), "3.11"),
        "RETICULATE_PYTHON_ENV is set \\(myenv\\).*Python 3.11")
})

test_that("an own Python is found per tool or for all tools", {
    old <- options(giotto.py_python = NULL)
    on.exit(options(old), add = TRUE)
    expect_null(.py_user_python("a"))
    options(giotto.py_python = "/my/python")
    expect_identical(.py_user_python("a"), "/my/python")
    expect_identical(.py_user_python(), "/my/python")
    options(giotto.py_python = list(a = "/py/a"))
    expect_identical(.py_user_python("a"), "/py/a")
    expect_null(.py_user_python("b"))
    expect_null(.py_user_python())
})

test_that("the first use of a set of requirements is announced once", {
    old <- Sys.getenv("R_USER_CACHE_DIR")
    on.exit(Sys.setenv(R_USER_CACHE_DIR = old), add = TRUE)
    Sys.setenv(R_USER_CACHE_DIR = tempfile())
    expect_message(first <- .py_first_use("scrublet", NULL, "scrublet"),
        "giotto.py_python = list\\(scrublet")
    expect_true(first)
    .py_mark_used("scrublet", NULL)
    expect_false(.py_first_use("scrublet", NULL, "scrublet"))
    expect_message(.py_first_use("scrublet", "3.11", NULL), "/path/to/python")
    expect_false(.py_first_use(character(), NULL))
})

test_that("py_run() runs Python in a worker and reports versions", {
    skip_on_cran()
    skip_if_offline()
    skip_if_not_installed("callr")
    skip_if_not_installed("reticulate", minimum_version = "1.41")
    v <- function() reticulate::import("numpy")$`__version__`
    old <- py_run(v, requirements = "numpy<2")
    new <- py_run(v, requirements = "numpy>=2")
    expect_true(numeric_version(old) < "2")
    expect_true(numeric_version(new) >= "2")
    expect_named(attr(new, "py_versions"), c("python", "numpy"))
    expect_false(reticulate::py_available(initialize = FALSE))
    p <- py_run(v, requirements = "numpy", background = TRUE)
    expect_identical(as.character(py_result(p)), as.character(new))
    expect_error(py_run(function() reticulate::import("not_a_module"),
        requirements = "numpy"), "not_a_module")
})

test_that("package = TRUE keeps a namespace and giotto options reach the worker", {
    skip_on_cran()
    skip_if_offline()
    skip_if_not_installed("callr")
    skip_if_not_installed("reticulate", minimum_version = "1.41")
    old <- options(giotto.py_testopt = "a")
    on.exit(options(old), add = TRUE)
    expect_identical(as.character(py_run(function() getOption("giotto.py_testopt"),
        requirements = "numpy")), "a")
    # .py_first_use() calls the internal .py_used_file()
    res <- suppressMessages(py_run(.py_first_use, args = list(
        requirements = "numpy", python_version = NULL), requirements = "numpy",
        package = TRUE))
    expect_type(as.vector(res), "logical")
})

test_that("py_run_cli() runs a program next to the worker's Python", {
    skip_on_cran()
    skip_if_offline()
    skip_if_not_installed("callr")
    skip_if_not_installed("reticulate", minimum_version = "1.41")
    prog <- if (.Platform$OS.type == "windows") "python" else "python3"
    expect_true(as.vector(py_run_cli(prog, c("-c", "print(1)"),
        requirements = "numpy")))
    log <- tempfile()
    expect_error(py_run_cli(prog, c("-c", "import sys; print('boom'); sys.exit(3)"),
        requirements = "numpy", log_file = log), "status 3.*boom")
})
