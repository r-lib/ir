ir_test_write_pkg <- function(lib, pkg, namespace, code,
                              version = "0.0.1",
                              built = as.character(getRversion())) {
  path <- file.path(lib, pkg)
  dir.create(file.path(path, "R"), recursive = TRUE, showWarnings = FALSE)

  description <- c(
    Package = pkg,
    Version = version,
    Title = pkg,
    Description = paste0(pkg, "."),
    License = "MIT"
  )

  if (!is.null(built)) {
    built_field <- paste0(
      "R ", built, "; ; 2026-01-01 00:00:00 UTC; ", .Platform$OS.type
    )
    description <- c(description, Built = built_field)
  }

  writeLines(paste(names(description), description, sep = ": "),
             file.path(path, "DESCRIPTION"))
  writeLines(namespace, file.path(path, "NAMESPACE"))
  writeLines(code, file.path(path, "R", pkg))

  if (!is.null(built)) {
    dir.create(file.path(path, "Meta"), recursive = TRUE, showWarnings = FALSE)
    saveRDS(
      list(
        DESCRIPTION = description,
        Built = list(
          R = package_version(built),
          Platform = "",
          Date = "2026-01-01 00:00:00 UTC",
          OStype = .Platform$OS.type
        ),
        Depends = NULL,
        Imports = NULL,
        LinkingTo = NULL,
        Suggests = NULL
      ),
      file.path(path, "Meta", "package.rds")
    )
  }
}

ir_test_renv_code <- function() {
  paste(
    "restore <- function(lockfile, library, repos, ...) {",
    "  for (record in lockfile$Packages) {",
    "    path <- file.path(library, record$Package)",
    "    dir.create(file.path(path, 'Meta'), recursive = TRUE, showWarnings = FALSE)",
    "    desc <- c(Package = record$Package, Version = record$Version)",
    "    writeLines(paste(names(desc), desc, sep = ': '), file.path(path, 'DESCRIPTION'))",
    "    saveRDS(list(DESCRIPTION = desc, Built = list(R = getRversion(), Platform = R.version$platform)), file.path(path, 'Meta/package.rds'))",
    "  }",
    "  invisible(TRUE)",
    "}",
    sep = "\n"
  )
}

ir_test_write_renv <- function(lib, code = ir_test_renv_code(),
                               version = "1.2.0",
                               built = as.character(getRversion())) {
  namespace <- "export(use)"
  if (grepl("restore <-", code, fixed = TRUE)) {
    # The fixture restores into the target library without consulting .Library.
    code <- paste("use <- function(library, isolate, sandbox) invisible()", code, sep = "\n")
    namespace <- c(namespace, "export(restore)")
  }
  # This fixture materializes libraries directly and has no package cache.
  namespace <- c(namespace, "export(config)")
  code <- paste("config <- list(cache.enabled = function() FALSE)", code,
                sep = "\n")
  ir_test_write_pkg(lib, "renv", namespace, code,
                    version = version, built = built)
}

ir_test_write_secretbase <- function(lib, marker = NULL, hash = "privatehash",
                                     built = as.character(getRversion())) {
  on_load <- character()
  if (!is.null(marker))
    on_load <- paste0(".onLoad <- function(...) writeLines('loaded', ",
                      deparse(marker), ")")
  ir_test_write_pkg(
    lib,
    "secretbase",
    "export(sha256)",
    paste(c(on_load, paste0("sha256 <- function(x) '", hash, "'")),
          collapse = "\n"),
    built = built
  )
}

ir_test_wrong_minor_version <- function() {
  r_parts <- strsplit(as.character(getRversion()), ".", fixed = TRUE)[[1]]
  wrong_minor <- if (identical(r_parts[[2]], "0")) "1" else "0"
  paste(r_parts[[1]], wrong_minor, "0", sep = ".")
}
