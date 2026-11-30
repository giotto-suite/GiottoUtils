# Python functionalities to make available across Giotto packages.
# Not restricted to giotto_env conda env, but will use whichever environment
# is currently active.
#
# Note, however that running any python function for the first time in the R
# session will likely lock it to a specific python env (either set on purpose or
# it picks a default)

#' @title Active python environment
#' @name py_active_env
#' @description Check for an active python environment without initialization.
#' If none initialized, `FALSE` is returned. If an initialized environment
#' is found, the env name based on [reticulate::conda_list()] will be returned.
#' The following options will also be updated with information about the active
#' environment:
#' 
#' * `"giotto.py_active_env"` _(envname)_
#' * `"giotto.py_active_ver"` _(python version)_
#' * `"giotto.py_active_path"` _(path to python)_
#' @returns boolean
#' @examples
#' py_active_env()
#' @export
py_active_env <- function() {
    # declare data.table variables to avoid code check NOTE
    name <- python <- NULL

    if (!reticulate::py_available()) {
        options("giotto.py_active_env" = FALSE)
        return(FALSE)
    }

    env_cache <- getOption("giotto.py_active_env", FALSE)
    if (is.character(env_cache)) {
        return(env_cache)
    }

    py_conf <- reticulate::py_config()
    py_path <- py_conf$python
    py_ver <- py_conf$version
    py_tab <- data.table::setDT(reticulate::conda_list())
    py_name <- py_tab[dirname(python) == dirname(py_path), name]

    # if no name found (this is not a miniconda), return path instead
    if (length(py_name) == 0) py_name <- py_path

    options("giotto.py_active_env" = py_name)
    options("giotto.py_active_ver" = py_ver)
    options("giotto.py_active_path" = py_path)
    return(py_name)
}
