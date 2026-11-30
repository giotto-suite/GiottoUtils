#' @name suite_packages
#' @title Giotto Suite Packages
#' @description Returns character vector of Giotto Suite's packages. Only the
#' core packages are returned by default.
#' @param type character. Type of module to return. Current choices are `"core"`
#' for the packages needed for Giotto to run, `"extensions"` for extending
#' packages such as *GiottoData*, and `"all"` for all current modules to be
#' returned.
#' @returns character
#' @examples
#' suite_packages()
#' suite_packages("core")
#' suite_packages("extensions")
#' suite_packages("all")
#' @export
suite_packages <- function(type = "core") {
    type <- match.arg(type, c("core", "extensions", "all"))
    suite_pkgs <- list(
        "core" = c("GiottoUtils", "GiottoClass", "GiottoVisuals", "Giotto"),
        "extensions" = c(
            "GiottoData", "GiottoDB", "GiottoDisk", "GiottoConnect",
            "GiottoLens"
        )
    )
    switch(type,
        "core" = suite_pkgs$core,
        "extensions" = suite_pkgs$extensions,
        "all" = c(suite_pkgs$core, suite_pkgs$extensions)
    )
}

#' @name suite_install
#' @title Giotto Suite GitHub Installation
#' @description
#' `r lifecycle_badge("experimental")`\cr
#' Installation convenience function. Helps with Giotto Suite installation from
#' the GitHub website by ensuring modules are installed in the correct order.
#' Also automatically switches to the R4.4.0 version when user R version is
#' lower than 4.4.1.\cr
#'
#' This utility will do a full reinstall of the specified Giotto Suite modules
#' but non-Suite dependencies will never prompt to be updated.
#' @param modules character. Which modules to install. Defaults to the core
#' packages needed for Giotto to run.
#' @param suite_deps logical. Whether to install any potential Giotto Suite
#' dependency modules
#' @param ref character. Currently one of "main", "R4.4.0", "R4.1.0", "dev",
#' "disk", or "disk_full". These determine which branches to install. See
#' details.
#' @param dry_run logical. When `TRUE`, only print the install commands instead
#' of actually running them.
#' @param install_arrow logical or `NULL`. Whether to (re)install *arrow* with
#' zstd support when `"arrow"` is in `modules` and the installed version is
#' missing or lacks zstd. `NULL` (default) errors with the install command,
#' `TRUE` runs it, `FALSE` skips it. See the *Non-suite packages* section.
#' @param \dots additional params to pass to `remotes::install_github()`
#' @section ref `"main"`:
#' Installs the main Giotto version. This version is expected to chase the
#' highest R version.
#' @section ref `"R4.4.0"`, `r440`, or `440`:
#' Mirrors the main branch, but locks the R version at 4.4.0 (lowest version
#' supported by all dependencies)
#' @section ref `"R4.1.0"`, `r410`, or `410`:
#' Mirrors the main branch, but locks the R version at 4.1.0. This version
#' requires installation of \{Matrix\} 1.6-5
#' @section ref `"dev"`:
#' This version is ahead of the main version and also chases the latest R
#' version.
#' @section ref `"disk"`, `giottodisk`, or `gsource`:
#' The on-disk build set. Installs the `gsource` branches that *GiottoDisk*
#' builds against, *GiottoDisk* and *GiottoConnect* from their `dev` branches,
#' and *GiottoLens* from its default branch. This is the only ref *GiottoDisk*,
#' *GiottoConnect* and *GiottoLens* are compatible with, so requesting any of
#' them with another ref switches to this one.\cr
#' *GiottoData* and *GiottoDB* have no `gsource` branch. *GiottoData* installs
#' from its `dev` branch, which tracks the `gsource` packages, and *GiottoDB*
#' from its default branch. Neither is part of the *GiottoDisk* dependency
#' chain, so they are only installed when asked for by name.
#' @section ref `"disk_full"`:
#' The whole on-disk pipeline, from the same branches as `"disk"`. Adds
#' *GiottoData*, *GiottoDisk*, *GiottoConnect*, *GiottoLens* and the optional
#' packages that speed up or extend it (*GiottoKernels*, *GiottoIngest*,
#' *smotif*, *smotifrs*, *edgeicg*, *edgeicgrs*, *cosmxscan*, *spatialDWLS*,
#' *spatialHMRF*, *lrmap*, *lrmaprs*, *sedonadb* and *blosc*, which reads zarr
#' archives) to `modules`. This is everything the Giotto Suite tutorials use.
#' @section Non-suite packages:
#' *arrow*, *tilework* and the optional packages listed under `"disk_full"` can
#' be requested as `modules` under any ref. With `suite_deps = TRUE`, *arrow*
#' and *tilework* are only added automatically for *GiottoDisk*.\cr
#' All but *arrow* install from their r-universe, which serves binaries for
#' macOS, Windows and Ubuntu. Other Linux systems build them from source, and
#' the Rust packages then need `cargo` and access to crates.io.\cr
#' *arrow* installs from source through r-universe with zstd enabled, since
#' zstd is needed for 10x parquet files. This build can take a long time, so it
#' only runs when *arrow* is missing or lacks zstd and `install_arrow = TRUE`.
#' @returns `TRUE` if install succeeds
#' @examples
#' if (FALSE) {
#'     # install core packages
#'     suite_install()
#'     suite_install("GiottoClass", ref = "dev")
#'
#'     # install the on-disk build set
#'     suite_install("GiottoDisk", ref = "disk", install_arrow = TRUE)
#'
#'     # install the whole on-disk pipeline, with the viewer and speed-ups
#'     suite_install(ref = "disk_full", install_arrow = TRUE)
#'
#'     # install ONLY Giotto, ignoring module dependencies
#'     # (i.e. GiottoVisuals, GiottoClass, etc)
#'     suite_install("Giotto", suite_deps = FALSE)
#' }
#' @export
suite_install <- function(
        modules = suite_packages(),
        suite_deps = TRUE,
        ref = "main",
        dry_run = FALSE,
        install_arrow = NULL,
        ...) {
    package_check("remotes", repository = "CRAN")

    ref <- .guess_ref(ref)

    # disk_full is the disk branches with the whole pipeline as install list
    if (identical(ref, "disk_full")) {
        modules <- c(modules, .disk_full_modules)
        ref <- "disk"
    }

    # GiottoDisk, GiottoConnect and GiottoLens only build against the disk ref
    disk_only <- intersect(c("GiottoDisk", "GiottoConnect", "GiottoLens"), modules)
    if (length(disk_only) && !identical(ref, "disk")) {
        vmsg(sprintf(
            "%s requested. Switching to the \"disk\" ref",
            paste(disk_only, collapse = " and ")
        ))
        ref <- "disk"
    }

    # switch to R4.4.0 branch if user version low
    if (identical(ref, "main") && .rver() < "4.4.1") {
        ref <- "R4.4.0"
    }

    not_module <- !modules %in% c(suite_packages("all"), names(.auxrefs))
    if (any(not_module)) {
        stop(sprintf(
            "The following are not Giotto Suite modules:\n\'%s\'",
            paste(modules[not_module], collapse = "\', \'")
        ))
    }

    # handle module deps
    if (suite_deps) {
        if (any(c("GiottoDisk", "Giotto") %in% modules)) {
            modules <- c(
                "Giotto", "GiottoVisuals", "GiottoClass", "GiottoUtils", modules
            )
            if ("GiottoDisk" %in% modules) {
                modules <- c("arrow", "tilework", modules)
            }
        } else if ("GiottoVisuals" %in% modules) {
            modules <- c("GiottoVisuals", "GiottoClass", "GiottoUtils", modules)
        } else if (any(c("GiottoData", "GiottoConnect") %in% modules)) {
            modules <- c("GiottoClass", "GiottoUtils", modules)
        } else if ("GiottoDB" %in% modules) {
            modules <- c("GiottoClass", "GiottoUtils", modules)
        } else if ("GiottoClass" %in% modules) {
            modules <- c("GiottoUtils", modules)
        }
    }

    modules <- unique(modules)
    # establish install order
    match_res <- match(.module_inst_order, modules)
    match_res <- match_res[!is.na(match_res)]
    modules <- modules[match_res]

    vmsg(.is_debug = TRUE, paste0(modules, collapse = "\n"), .prefix = "")

    # pick set of repo references
    ref <- match.arg(ref, c("main", "dev", "disk", "R4.4.0", "R4.1.0"))
    fullrefs <- switch(ref,
        "main" = .mainrefs,
        "dev" = .devrefs,
        "disk" = .diskrefs,
        "R4.4.0" = .r440refs,
        "R4.1.0" = .r410refs
    )
    fullrefs <- c(.auxrefs, fullrefs)

    # decide on arrow before anything installs so a NULL install_arrow fails
    # fast instead of partway through the list
    if ("arrow" %in% modules) {
        do_arrow <- .arrow_install_plan(.arrow_status(), install_arrow)
    }

    repos <- fullrefs[modules]
    vmsg(.is_debug = TRUE, "\n")
    vmsg(.is_debug = TRUE, paste0(repos, collapse = "\n"), .prefix = "")

    # install loop
    for (r in repos) {
        if (identical(r, "arrow")) {
            if (do_arrow) .install_arrow_zstd(dry_run = dry_run)
            next
        }
        if (startsWith(r, "r-universe:")) {
            .install_runiverse(sub("^r-universe:", "", r), dry_run = dry_run)
            next
        }
        if (isTRUE(dry_run)) {
            'remotes::install_github(repo = %s, upgrade = "never", ...)' %>%
                sprintf(r) %>%
                message()
        } else {
            remotes::install_github(repo = r, upgrade = "never", ...)
        }
    }
    return(invisible(TRUE))
}






# internals ####

# get the R version
.rver <- function() {
    paste(version$major, version$minor, sep = ".")
}

# setup ref aliases
.guess_ref <- function(ref) {
    x <- tolower(ref)
    if (x == "main") {
        return("main")
    } else if (x == "dev") {
        return("dev")
    } else if (x %in% c("disk", "giottodisk", "gsource")) {
        return("disk")
    } else if (x == "disk_full") {
        return("disk_full")
    } else if (x %in% c("r4.4.0", "r440", "440")) {
        return("R4.4.0")
    } else if (x %in% c("r4.1.0", "r410", "410")) {
        return("R4.1.0")
    } else {
        return(ref) # no change
    }
}

# non-suite packages installable under any ref. "arrow" is not a GitHub repo
# and is handled separately by .install_arrow_zstd(). The rest install from
# r-universe, whose registries build them from the same branches as the disk
# ref, so they need no per-ref entries.
# The drieslab registry builds tilework from dev until 1.0.1 is on CRAN: main
# lacks the tile-edge fix (drieslab/tilework#5) that GiottoDisk needs.
.auxrefs <- c(
    arrow = "arrow",
    tilework = "r-universe:drieslab/tilework",
    GiottoKernels = "r-universe:giotto-suite/GiottoKernels",
    GiottoIngest = "r-universe:giotto-suite/GiottoIngest",
    smotifrs = "r-universe:drieslab/smotifrs",
    smotif = "r-universe:drieslab/smotif",
    edgeicgrs = "r-universe:drieslab/edgeicgrs",
    edgeicg = "r-universe:drieslab/edgeicg",
    cosmxscan = "r-universe:drieslab/cosmxscan",
    spatialDWLS = "r-universe:drieslab/spatialDWLS",
    spatialHMRF = "r-universe:drieslab/spatialHMRF",
    lrmaprs = "r-universe:drieslab/lrmaprs",
    lrmap = "r-universe:drieslab/lrmap",
    sedonadb = "r-universe:apache/sedonadb",
    blosc = "r-universe:cran/blosc"
)

# added to `modules` by ref = "disk_full"
.disk_full_modules <- c(
    "GiottoData", "GiottoDisk", "GiottoConnect", "GiottoLens", "GiottoKernels",
    "GiottoIngest", "smotifrs", "smotif", "edgeicgrs", "edgeicg", "cosmxscan",
    "spatialDWLS", "spatialHMRF", "lrmaprs", "lrmap", "sedonadb", "blosc"
)

.mainrefs <- c(
    GiottoUtils = "giotto-suite/GiottoUtils",
    GiottoClass = "giotto-suite/GiottoClass",
    GiottoVisuals = "giotto-suite/GiottoVisuals",
    Giotto = "giotto-suite/Giotto",
    GiottoData = "giotto-suite/GiottoData",
    GiottoDB = "giotto-suite/GiottoDB"
)

.devrefs <- c(
    GiottoUtils = "giotto-suite/GiottoUtils@dev",
    GiottoClass = "giotto-suite/GiottoClass@dev",
    GiottoVisuals = "giotto-suite/GiottoVisuals@dev",
    Giotto = "giotto-suite/Giotto@suite_dev",
    GiottoData = "giotto-suite/GiottoData@dev",
    GiottoDB = "giotto-suite/GiottoDB@dev"
)

# on-disk build set. GiottoDisk's DESCRIPTION Remotes are authoritative for
# which upstream branches it needs; keep these in sync with it.
.diskrefs <- c(
    GiottoUtils = "giotto-suite/GiottoUtils@dev",
    GiottoClass = "giotto-suite/GiottoClass@gsource",
    GiottoVisuals = "giotto-suite/GiottoVisuals@gsource",
    Giotto = "giotto-suite/Giotto@gsource",
    GiottoData = "giotto-suite/GiottoData@dev", # no gsource branch
    GiottoDB = "giotto-suite/GiottoDB", # no gsource branch
    GiottoDisk = "giotto-suite/GiottoDisk@dev",
    GiottoConnect = "giotto-suite/GiottoConnect@dev",
    GiottoLens = "giotto-suite/GiottoLens"
)

.r440refs <- c(
    GiottoUtils = "giotto-suite/GiottoUtils@R4.4.0",
    GiottoClass = "giotto-suite/GiottoClass@R4.4.0",
    GiottoVisuals = "giotto-suite/GiottoVisuals@R4.4.0",
    Giotto = "giotto-suite/Giotto@R4.4.0",
    GiottoData = "giotto-suite/GiottoData@R4.1.0", # only R-locked branch
    GiottoDB = "giotto-suite/GiottoDB" # TODO
)

.r410refs <- c(
    GiottoUtils = "giotto-suite/GiottoUtils@R4.1.0",
    GiottoClass = "giotto-suite/GiottoClass@R4.1.0",
    GiottoVisuals = "giotto-suite/GiottoVisuals@R4.1.0",
    Giotto = "giotto-suite/Giotto@R4.1.0",
    GiottoData = "giotto-suite/GiottoData@R4.1.0",
    GiottoDB = "giotto-suite/GiottoDB" # TODO
)

.module_inst_order <- c(
    "arrow",
    "tilework",
    "GiottoUtils",
    "GiottoClass",
    "GiottoData",
    "GiottoDB",
    "GiottoVisuals",
    "Giotto",
    "GiottoKernels",
    "GiottoIngest",
    "smotifrs",
    "smotif",
    "edgeicgrs",
    "edgeicg",
    "cosmxscan",
    "spatialDWLS",
    "spatialHMRF",
    "lrmaprs",
    "lrmap",
    "sedonadb",
    "blosc",
    "GiottoDisk",
    "GiottoConnect",
    "GiottoLens"
)

# r-universe ####

# The suite's own universes are listed for every package, since their packages
# import each other across owners (GiottoIngest imports tilework). Another
# owner's universe is listed only for its own package, so the rest of what it
# serves does not shadow CRAN.
.suite_universes <- c("giotto-suite", "drieslab")

.runiverse_repos <- function(owner) {
    c(
        sprintf("https://%s.r-universe.dev", unique(c(owner, .suite_universes))),
        CRAN = "https://cloud.r-project.org"
    )
}

# location is "owner/package"
.install_runiverse <- function(location, dry_run = FALSE) {
    pkg <- sub(".*/", "", location)
    repos <- .runiverse_repos(sub("/.*", "", location))
    if (isTRUE(dry_run)) {
        message(sprintf(
            "install.packages(\"%s\", repos = c(%s))",
            pkg, paste0("\"", repos, "\"", collapse = ", ")
        ))
        return(invisible(TRUE))
    }
    install.packages(pkg, repos = repos)
    invisible(TRUE)
}

# arrow + zstd ####

.arrow_repos <- c(
    "https://apache.r-universe.dev",
    CRAN = "https://cloud.r-project.org"
)

.arrow_install_cmd <- paste(
    'Sys.setenv(ARROW_WITH_ZSTD = "ON")',
    'install.packages("arrow",',
    '    repos = c("https://apache.r-universe.dev", "https://cloud.r-project.org"),',
    '    type = "source"',
    ')',
    sep = "\n"
)

# "ok", "missing", or "no_zstd"
.arrow_status <- function() {
    if (!requireNamespace("arrow", quietly = TRUE)) {
        return("missing")
    }
    # See https://arrow.apache.org/docs/r/articles/install.html for details
    zstd <- arrow::arrow_info()$capabilities[["zstd"]]
    if (isTRUE(zstd)) "ok" else "no_zstd"
}

# TRUE when arrow should be (re)installed. Errors when an install is needed
# and install_arrow was left NULL.
.arrow_install_plan <- function(status, install_arrow = NULL) {
    if (!is.null(install_arrow) &&
        !(is.logical(install_arrow) && length(install_arrow) == 1L &&
            !is.na(install_arrow))) {
        stop("[suite_install] `install_arrow` must be NULL, TRUE, or FALSE",
            call. = FALSE
        )
    }
    if (identical(status, "ok")) {
        vmsg("arrow is already installed with zstd support. Skipping")
        return(FALSE)
    }
    problem <- switch(status,
        "missing" = "arrow is not installed.",
        "no_zstd" = "arrow is installed without zstd support."
    )
    if (is.null(install_arrow)) {
        stop(sprintf(paste0(
            "[suite_install] %s\n",
            "zstd compression is needed to read 10x parquet files. ",
            "Install arrow from r-universe with zstd enabled:\n\n%s\n\n",
            "This builds from source and may take a while.\n",
            "Set `install_arrow = TRUE` to run this automatically, ",
            "or `install_arrow = FALSE` to skip it."
        ), problem, .arrow_install_cmd), call. = FALSE)
    }
    if (!install_arrow) {
        vmsg(problem, "Skipping (install_arrow = FALSE)")
    }
    install_arrow
}

.install_arrow_zstd <- function(dry_run = FALSE) {
    if (isTRUE(dry_run)) {
        message(.arrow_install_cmd)
        return(invisible(TRUE))
    }
    old <- Sys.getenv("ARROW_WITH_ZSTD", unset = NA)
    on.exit({
        if (is.na(old)) {
            Sys.unsetenv("ARROW_WITH_ZSTD")
        } else {
            Sys.setenv(ARROW_WITH_ZSTD = old)
        }
    }, add = TRUE)
    Sys.setenv(ARROW_WITH_ZSTD = "ON")
    # arrow from r-universe, its dependencies (R6, vctrs, cpp11, ...) from CRAN.
    # With r-universe alone they are not found in a fresh library and the build
    # fails with only a warning.
    install.packages("arrow", repos = .arrow_repos, type = "source")
    if (isNamespaceLoaded("arrow")) {
        vmsg("arrow was loaded before reinstalling. Restart R to use the new build")
        return(invisible(TRUE))
    }
    status <- .arrow_status()
    if (!identical(status, "ok")) {
        stop(sprintf(paste0(
            "[suite_install] the arrow build did not give arrow with zstd ",
            "support (%s). See the install log above, and ",
            "https://arrow.apache.org/docs/r/articles/install.html"
        ), status), call. = FALSE)
    }
    invisible(TRUE)
}
