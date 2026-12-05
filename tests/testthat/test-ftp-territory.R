# Offline tests for datasus_ftp_ls(), datasus_get_territory() and the small
# catalog accessors. The FTP is never contacted: the network call of
# datasus_ftp_ls() is replaced, and the territorial ZIP comes from
# fixtures/territorio.zip (TB_UF.CSV with ";" and a latin1 name, tb_regiao.csv
# with ",", tb_micro.dbf and tb_uf_layout.txt).

fresh_dir <- function() {
  d <- tempfile("datasusr-test-")
  dir.create(d)
  d
}

# ---- datasus_ftp_ls ----------------------------------------------------------

test_that("datasus_ftp_ls builds the URL and parses the listing", {
  seen <- new.env()
  local_mocked_bindings(
    .datasus_ftp_fetch = function(url, handle) {
      seen$url <- url
      list(content = charToRaw("RDPE2401.dbc\r\n  RDPB2401.dbc \r\n\r\n"))
    },
    .package = "datasusr"
  )

  out <- datasus_ftp_ls("/SIHSUS/200801_/Dados/", verbose = FALSE)
  expect_equal(seen$url, "ftp://ftp.datasus.gov.br/dissemin/publicos/SIHSUS/200801_/Dados/")
  expect_equal(out$entry, c("RDPE2401.dbc", "RDPB2401.dbc"))
  expect_equal(unique(out$ftp_url), seen$url)

  expect_message(
    out <- datasus_ftp_ls("ftp://example.org/dir/", verbose = TRUE),
    "2 entries found"
  )
  expect_equal(seen$url, "ftp://example.org/dir/")
})

test_that("datasus_ftp_ls validates path and reports connection failures", {
  expect_error(datasus_ftp_ls(NA_character_), "path")
  expect_error(datasus_ftp_ls(c("a", "b")), "path")

  local_mocked_bindings(
    .datasus_ftp_fetch = function(url, handle) stop("Timeout was reached"),
    .package = "datasusr"
  )
  expect_error(
    datasus_ftp_ls("SIM/", verbose = FALSE),
    "Could not connect to the DATASUS FTP"
  )
})

# ---- datasus_get_territory ---------------------------------------------------

# A cache whose territory/<year> directory already holds the ZIP, so that only
# the directory listing (mocked) is needed.
local_territory_cache <- function(year = 2024, zip_name = "territorio_2024.zip") {
  cache <- fresh_dir()
  dest <- file.path(cache, "territory", year)
  dir.create(dest, recursive = TRUE)
  file.copy(test_path("fixtures", "territorio.zip"), file.path(dest, zip_name))
  cache
}

mock_territory_listing <- function(entries, env = parent.frame()) {
  local_mocked_bindings(
    datasus_ftp_ls = function(path, ...) tibble::tibble(ftp_url = path, entry = entries),
    .package = "datasusr",
    .env = env
  )
}

test_that("datasus_get_territory extracts and reads a CSV table", {
  cache <- local_territory_cache()
  mock_territory_listing(c("LEIA-ME.txt", "territorio_2024.zip"))

  uf <- datasus_get_territory("tb_uf", year = 2024, cache_dir = cache, verbose = FALSE)
  expect_s3_class(uf, "tbl_df")
  expect_named(uf, c("co_uf", "ds_sigla", "ds_nome"))
  expect_equal(uf$ds_sigla, c("PE", "SP"))
  # latin1 bytes of the file are decoded
  expect_equal(uf$ds_nome[[2]], "São Paulo")
  # the member is TB_UF.CSV; it is stored under the requested spelling
  expect_true("tb_uf.csv" %in% list.files(file.path(cache, "territory", "2024")))
})

test_that("datasus_get_territory falls back to comma-separated files", {
  cache <- local_territory_cache()
  mock_territory_listing("territorio_2024.zip")

  reg <- datasus_get_territory("tb_regiao", year = 2024, cache_dir = cache, verbose = FALSE)
  expect_named(reg, c("co_regiao", "ds_nome"))
  expect_equal(reg$ds_nome, c("Nordeste", "Sudeste"))
})

test_that("datasus_get_territory reads DBF tables", {
  cache <- local_territory_cache()
  mock_territory_listing("territorio_2024.zip")

  micro <- datasus_get_territory("tb_micro", year = 2024, format = "dbf",
                                 cache_dir = cache, verbose = FALSE)
  expect_equal(micro$co_micro, c("26017", "35061"))
  expect_equal(micro$ds_nome, c("Recife", "Santos"))
})

test_that("datasus_get_territory reuses the extracted table without the FTP", {
  cache <- local_territory_cache()
  mock_territory_listing("territorio_2024.zip")
  expect_message(
    first <- datasus_get_territory("tb_uf", year = 2024, cache_dir = cache),
    "Extracted"
  )

  # From here on any listing attempt fails: the cached table must be enough.
  local_mocked_bindings(
    datasus_ftp_ls = function(path, ...) stop("the FTP must not be contacted"),
    .package = "datasusr"
  )
  expect_message(
    second <- datasus_get_territory("tb_uf", year = 2024, cache_dir = cache),
    "Using cached"
  )
  expect_identical(second, first)
})

test_that("datasus_get_territory reports missing tables, ZIPs and listings", {
  cache <- local_territory_cache()
  mock_territory_listing("territorio_2024.zip")
  expect_error(
    datasus_get_territory("tb_nope", year = 2024, cache_dir = cache, verbose = FALSE),
    "not found in the ZIP"
  )
  # the layout file is not offered as a table
  err <- tryCatch(
    datasus_get_territory("tb_nope", year = 2024, cache_dir = cache, verbose = FALSE),
    error = function(e) conditionMessage(e)
  )
  expect_match(err, "tb_regiao")
  expect_no_match(err, "tb_uf_layout")

  expect_error(
    datasus_get_territory("tb_uf", format = "xlsx", cache_dir = cache, verbose = FALSE),
    "arg"
  )

  mock_territory_listing(c("LEIA-ME.txt", "tabelas.pdf"))
  expect_error(
    datasus_get_territory("tb_uf", year = 2023, cache_dir = cache, verbose = FALSE),
    "No ZIP file found"
  )

  local_mocked_bindings(
    datasus_ftp_ls = function(path, ...) stop("Timeout was reached"),
    .package = "datasusr"
  )
  expect_error(
    datasus_get_territory("tb_uf", year = 2022, cache_dir = cache, verbose = FALSE),
    "Could not list territorial tables for year 2022"
  )
})

# ---- catalog accessors -------------------------------------------------------

test_that("catalog accessors return consistent tibbles", {
  src <- datasus_sources()
  expect_s3_class(src, "tbl_df")
  expect_true(all(c("SIHSUS", "SIM", "SINASC", "CNES") %in% src$source))
  expect_false(anyDuplicated(src$source) > 0L)

  expect_s3_class(datasus_modalities(), "tbl_df")
  expect_gt(nrow(datasus_modalities()), 0L)
  expect_gt(nrow(datasusr:::.datasus_programs_tbl()), 0L)

  # every file type belongs to a known source
  ft <- datasus_file_types()
  expect_true(all(ft$source %in% src$source))
  expect_equal(nrow(datasus_file_types("SIHSUS", "RD")), 1L)
})

test_that("datasus_docs_url lists documentation paths and filters by source", {
  docs <- datasus_docs_url()
  expect_named(docs, c("source", "docs_url"))
  expect_true(all(grepl("^ftp://", docs$docs_url)))
  expect_equal(docs$source, toupper(docs$source))

  one <- datasus_docs_url("cnes")
  expect_equal(one$source, "CNES")
  expect_equal(nrow(datasus_docs_url("NOPE")), 0L)
})

test_that("every file type in the catalog yields candidate file names", {
  ft <- datasus_file_types()
  for (i in seq_len(nrow(ft))) {
    nm <- datasusr:::.datasus_candidate_file_names(
      ft$source[[i]], ft$file_type[[i]], year = 2020, month = 1, uf = "PE"
    )
    label <- paste(ft$source[[i]], ft$file_type[[i]])
    expect_gt(nrow(nm), 0L, label = label)
    expect_true(all(grepl("^[A-Z0-9_]+\\.dbc$", nm$file_name)), label = label)
  }
  expect_error(
    datasusr:::.datasus_candidate_file_names("NOPE", "XX", year = 2020),
    "unique file type"
  )
})

test_that("unknown source/file_type combinations are rejected", {
  expect_error(datasus_build_path("NOPE", "XX", year = 2020), "No FTP template")
  expect_error(
    datasus_list_files("NOPE", "XX", year = 2020, verbose = FALSE),
    "No valid source/file_type"
  )
})
