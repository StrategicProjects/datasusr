# Time and peak memory of reading a DBC file with datasusr, healthbR and
# microdatasus.  Every read runs in a fresh R process, so the peak resident
# memory reported by the operating system belongs to that read alone.
#
#   Rscript benchmarks/readers.R RDPE2401.dbc DOSP2022.dbc PAPE2401.dbc
#
# Needs the three packages installed and `/usr/bin/time` (macOS or Linux).
# Prints the median of three runs per reader and file.

files <- commandArgs(trailingOnly = TRUE)
stopifnot(length(files) > 0L, all(file.exists(files)))

readers <- c(
  datasusr     = "datasusr::read_datasus_dbc(f, verbose = FALSE)",
  healthbR     = "healthbR:::.read_dbc(f)", # what its *_data() functions call
  microdatasus = "microdatasus::read_dbc(f)"
)

one_run <- function(package, call, file) {
  code <- sprintf(
    "loadNamespace('%s'); f <- '%s'; t <- system.time(x <- %s)[['elapsed']]; cat('RES', t, nrow(x), ncol(x), '\\n')",
    package, normalizePath(file), call
  )
  flag <- if (Sys.info()[["sysname"]] == "Darwin") "-l" else "-v"
  out <- suppressWarnings(system2(
    "/usr/bin/time", c(flag, "Rscript", "-e", shQuote(code)),
    stdout = TRUE, stderr = TRUE
  ))
  res <- strsplit(trimws(sub("^RES", "", grep("^RES", out, value = TRUE))), " +")[[1]]
  rss <- grep("maximum resident set size", out, ignore.case = TRUE, value = TRUE)
  rss <- as.numeric(gsub("[^0-9]", "", rss))
  # macOS reports bytes, Linux kilobytes
  mb <- if (flag == "-l") rss / 2^20 else rss / 2^10
  data.frame(seconds = as.numeric(res[[1]]), peak_mb = mb,
             rows = as.integer(res[[2]]), cols = as.integer(res[[3]]))
}

results <- do.call(rbind, lapply(files, function(file) {
  do.call(rbind, lapply(names(readers), function(package) {
    runs <- do.call(rbind, lapply(1:3, function(i) one_run(package, readers[[package]], file)))
    data.frame(
      file = basename(file), rows = runs$rows[[1]], cols = runs$cols[[1]],
      reader = package, version = as.character(utils::packageVersion(package)),
      seconds = stats::median(runs$seconds), peak_mb = round(stats::median(runs$peak_mb))
    )
  }))
}))

print(results, row.names = FALSE)
