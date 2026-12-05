# Offline tests for read_datasus_dbc() using synthetic dBase III files built
# by make_dbf() (helper-dbf.R).

rd <- function(path, ...) read_datasus_dbc(path, verbose = FALSE, ...)

pad <- function(x, n) formatC(x, width = n, flag = "-")
padl <- function(x, n) formatC(x, width = n)

basic_fields <- list(
  list(name = "NAME", type = "C", len = 5),
  list(name = "CNT", type = "N", len = 4),
  list(name = "VAL", type = "N", len = 6, dec = 2),
  list(name = "RATE", type = "F", len = 6),
  list(name = "DT", type = "D", len = 8),
  list(name = "OK", type = "L", len = 1)
)

basic_records <- c(
  paste0(" ", pad("ana", 5), padl("12", 4), padl("3.50", 6), padl("1.5", 6), "20240115", "T"),
  paste0(" ", pad("bruno", 5), padl("-7", 4), padl("10.25", 6), padl("2", 6), "20231231", "F"),
  paste0(" ", pad("", 5), padl("", 4), padl("", 6), padl("", 6), pad("", 8), "?")
)

test_that("happy path reads C/N/F/D/L fields with proper types", {
  p <- make_dbf(basic_fields, basic_records)
  x <- rd(p)
  expect_s3_class(x, "tbl_df")
  expect_equal(names(x), c("name", "cnt", "val", "rate", "dt", "ok"))
  expect_equal(nrow(x), 3L)
  expect_identical(x$name, c("ana", "bruno", ""))
  expect_identical(x$cnt, c(12L, -7L, NA))
  expect_identical(x$val, c(3.5, 10.25, NA))
  expect_type(x$rate, "double")
  expect_identical(x$rate, c(1.5, 2, NA))
  expect_identical(x$dt, c("20240115", "20231231", ""))
  expect_identical(x$ok, c(TRUE, FALSE, NA))
})

test_that("parse_dates, col_types, clean_names and n_max work", {
  p <- make_dbf(basic_fields, basic_records)

  x <- rd(p, parse_dates = TRUE)
  expect_s3_class(x$dt, "Date")
  expect_equal(x$dt, as.Date(c("2024-01-15", "2023-12-31", NA)))

  x <- rd(p, col_types = c(cnt = "character", Val = "integer", dt = "date"))
  expect_identical(x$cnt, c("12", "-7", ""))
  expect_identical(x$val, c(NA_integer_, NA_integer_, NA_integer_))
  expect_equal(x$dt, as.Date(c("2024-01-15", "2023-12-31", NA)))

  x <- rd(p, clean_names = FALSE)
  expect_equal(names(x), c("NAME", "CNT", "VAL", "RATE", "DT", "OK"))

  x <- rd(p, n_max = 2)
  expect_equal(nrow(x), 2L)
  expect_identical(x$name, c("ana", "bruno"))

  x <- rd(p, guess_types = FALSE)
  expect_type(x$cnt, "integer")
  expect_type(x$val, "double")
})

test_that("encoding is validated and aliases are accepted", {
  f <- list(list(name = "TXT", type = "C", len = 4))
  p <- make_dbf(f, " caf\xe9")
  expect_identical(rd(p)$txt, "caf\u00e9")
  expect_identical(rd(p, encoding = "ISO-8859-1")$txt, "caf\u00e9")
  expect_identical(rd(p, encoding = "Latin-1")$txt, "caf\u00e9")
  expect_identical(Encoding(rd(p, encoding = "LATIN1")$txt), "latin1")
  expect_no_error(rd(p, encoding = "utf-8"))
  expect_no_error(rd(p, encoding = "unknown"))
  expect_error(rd(p, encoding = "CP1252"), "Unsupported")
  expect_error(rd(p, encoding = "foo"), "Unsupported")
})

test_that("field lengths exceeding the record length are rejected (item 1)", {
  f <- list(
    list(name = "A", type = "C", len = 200),
    list(name = "B", type = "C", len = 200)
  )
  # record_len declared as 11 but fields sum to 400
  p <- make_dbf(f, strrep(" ", 11), record_len = 11L)
  expect_error(rd(p), "exceed the declared record length")

  f0 <- list(list(name = "A", type = "C", len = 0))
  p0 <- make_dbf(f0, " ", record_len = 1L)
  expect_error(rd(p0), "length 0")

  fl <- list(list(name = "A", type = "L", len = 0), list(name = "B", type = "C", len = 2))
  pl <- make_dbf(fl, "  x", record_len = 3L)
  expect_error(rd(pl), "length 0")
})

test_that("deleted records are skipped and n_max counts live records (item 4)", {
  f <- list(list(name = "ID", type = "N", len = 3))
  recs <- c("*  1", "   2", "*  3", "   4", "   5")
  p <- make_dbf(f, recs)
  expect_identical(rd(p)$id, c(2L, 4L, 5L))
  expect_identical(rd(p, n_max = 2)$id, c(2L, 4L))
  expect_identical(rd(p, n_max = 1)$id, 2L)

  pall <- make_dbf(f, c("*  1", "*  2"))
  x <- rd(pall)
  expect_equal(nrow(x), 0L)
  expect_named(x, "id")
})

test_that("integer overflow and INT_MIN fall back to double / NA (item 5)", {
  f <- list(list(name = "N", type = "N", len = 12))
  big <- make_dbf(f, c(paste0(" ", padl("2147483648", 12)), paste0(" ", padl("1", 12))))
  x <- rd(big)
  expect_type(x$n, "double")
  expect_identical(x$n, c(2147483648, 1))

  imin <- make_dbf(f, c(paste0(" ", padl("-2147483648", 12)), paste0(" ", padl("5", 12))))
  x <- rd(imin)
  expect_type(x$n, "double")
  expect_identical(x$n, c(-2147483648, 5))

  huge <- make_dbf(f, paste0(" ", padl("99999999999", 12)))
  x <- rd(huge, col_types = c(N = "integer"))
  expect_identical(x$n, NA_integer_)

  x <- rd(imin, col_types = c(N = "integer"))
  expect_identical(x$n, c(NA_integer_, 5L))

  imax <- make_dbf(f, paste0(" ", padl("2147483647", 12)))
  expect_identical(rd(imax)$n, 2147483647L)
})

test_that("trim_ws = FALSE only affects character fields (item 6)", {
  f <- list(
    list(name = "C", type = "C", len = 4),
    list(name = "N", type = "N", len = 5),
    list(name = "D", type = "N", len = 6, dec = 1),
    list(name = "L", type = "L", len = 1),
    list(name = "DT", type = "D", len = 10)
  )
  p <- make_dbf(f, paste0(" ", " ab ", "12   ", " 1.5  ", "T", " 20240229 "))
  x <- rd(p, trim_ws = FALSE, parse_dates = TRUE)
  expect_identical(x$c, " ab ")
  expect_identical(x$n, 12L)
  expect_identical(x$d, 1.5)
  expect_identical(x$l, TRUE)
  expect_equal(x$dt, as.Date("2024-02-29"))

  x <- rd(p, trim_ws = TRUE)
  expect_identical(x$c, "ab")
})

test_that("invalid calendar dates become NA (item 8)", {
  f <- list(list(name = "DT", type = "D", len = 8))
  p <- make_dbf(f, c(" 20240231", " 20230229", " 20240229", " 20000229",
                     " 19000229", " 20240431", " 20241231", " 2024130a"))
  x <- rd(p, parse_dates = TRUE)
  expect_equal(
    x$dt,
    as.Date(c(NA, NA, "2024-02-29", "2000-02-29", NA, NA, "2024-12-31", NA))
  )
})

test_that("declared record count larger than data warns (item 10)", {
  f <- list(list(name = "ID", type = "N", len = 3))
  p <- make_dbf(f, c("   1", "   2"), n_records = 5L)
  expect_warning(x <- rd(p), "declares 5 records but only 2 are present")
  expect_identical(x$id, c(1L, 2L))
})

test_that("select is case-insensitive and warns on unmatched names (item 11)", {
  f <- list(
    list(name = "Abc", type = "C", len = 2),
    list(name = "XYZ", type = "C", len = 2)
  )
  p <- make_dbf(f, " aaxx")
  x <- rd(p, select = "abc")
  expect_named(x, "abc")
  x <- rd(p, select = "ABC", clean_names = FALSE)
  expect_named(x, "Abc")
  expect_warning(x <- rd(p, select = c("xyz", "nope", "Other")), "nope")
  expect_named(x, "xyz")
  expect_no_warning(rd(p, select = c("xyz", "ABC")))
  x <- rd(p, col_types = c(abc = "integer"))
  expect_type(x$abc, "integer")
})

test_that("truncated plain DBF is read with a warning (item 12)", {
  f <- list(list(name = "ID", type = "N", len = 3))
  p <- make_dbf(f, c("   1", "   2", "   3", "   4"))
  raw <- readBin(p, "raw", file.info(p)$size)
  # header (32 + 32 + 1 = 65 bytes) + 2.5 records, no EOF marker
  cut <- tempfile(fileext = ".dbf")
  writeBin(raw[seq_len(65 + 4 * 2 + 2)], cut)
  expect_warning(x <- rd(cut), "declares 4 records but only 2 are present")
  expect_identical(x$id, c(1L, 2L))
})

test_that("garbage input errors cleanly", {
  junk <- tempfile(fileext = ".dbc")
  writeBin(as.raw(c(0xFF, 0x00, 0x13, 0x37, 0x42)), junk)
  expect_error(rd(junk))
  expect_error(rd(tempfile()), "not found")
})

test_that("a tiny DBC whose payload exceeds the record area is still decompressed", {
  # Literal-only PKWare DCL stream encoding one live record " X" (2 bytes):
  # 8-bit literal flag (0), 8-bit dictionary size (4), one raw literal per
  # byte (flag bit 0 + 8 data bits), then the end code (length 519).
  bits <- c(as.integer(intToBits(0))[1:8], as.integer(intToBits(4))[1:8])
  for (b in as.integer(charToRaw(" X"))) bits <- c(bits, 0L, as.integer(intToBits(b))[1:8])
  bits <- c(bits, 1L, rep(0L, 7), rep(1L, 8))
  bits <- c(bits, rep(0L, (-length(bits)) %% 8L))
  payload <- as.raw(colSums(matrix(bits, nrow = 8) * 2^(0:7)))
  expect_gt(length(payload), 2L) # compressed payload is larger than the record

  plain <- make_dbf(list(list(name = "X", type = "C", len = 1)), " A")
  hdr <- readBin(plain, "raw", 65L)

  with_crc <- tempfile(fileext = ".dbc")
  writeBin(c(hdr, raw(4), payload), with_crc)
  expect_equal(read_datasus_dbc(with_crc, verbose = FALSE)$x, "X")

  no_crc <- tempfile(fileext = ".dbc")
  writeBin(c(hdr, payload), no_crc)
  expect_equal(read_datasus_dbc(no_crc, verbose = FALSE)$x, "X")
})

test_that("n_max is floored to a whole number of rows", {
  p <- make_dbf(list(list(name = "X", type = "C", len = 1)), c(" A", " B", " C"))
  expect_equal(nrow(read_datasus_dbc(p, n_max = 1.5, verbose = FALSE)), 1L)
  expect_equal(nrow(read_datasus_dbc(p, n_max = 2, verbose = FALSE)), 2L)
  expect_error(read_datasus_dbc(p, n_max = 0.5, verbose = FALSE), "n_max")
})

test_that("arguments are validated before the file is read", {
  p <- make_dbf(list(list(name = "X", type = "C", len = 1)), " A")
  expect_error(read_datasus_dbc(NA_character_), "file")
  expect_error(read_datasus_dbc(c(p, p)), "file")
  expect_error(rd(p, select = 1L), "select")
  expect_error(rd(p, trim_ws = NA), "trim_ws")
  expect_error(rd(p, encoding = NA_character_), "encoding")
  expect_error(rd(p, guess_types = "yes"), "guess_types")
  expect_error(rd(p, col_types = c("double")), "named character vector")
  expect_error(rd(p, col_types = list(X = 1)), "named character vector")
  expect_error(rd(p, col_types = c(X = "factor")), "Invalid type")
  expect_error(rd(p, parse_dates = NA), "parse_dates")
  expect_error(read_datasus_dbc(p, verbose = NA), "verbose")
})

test_that("verbose = TRUE describes the container and the result", {
  fields <- list(list(name = "X", type = "C", len = 1))
  read_verbose <- function(path) {
    out <- NULL
    printed <- capture.output(
      msgs <- testthat::capture_messages(
        suppressWarnings(out <- read_datasus_dbc(path, verbose = TRUE))
      )
    )
    list(out = out, text = paste(c(printed, msgs), collapse = "\n"))
  }

  plain <- read_verbose(make_dbf(fields, c(" A", " B")))
  expect_equal(plain$out$x, c("A", "B"))
  expect_match(plain$text, "complete DBF file")
  expect_match(plain$text, "DBF rows: 2")
  expect_match(plain$text, "Read complete: 2 rows x 1 columns")

  # header announces 3 records, the file holds 2 and has no EOF marker
  full <- make_dbf(fields, c(" A", " B"), n_records = 3L)
  bytes <- readBin(full, "raw", file.size(full))
  short <- tempfile(fileext = ".dbf")
  writeBin(bytes[-length(bytes)], short)
  truncated <- read_verbose(short)
  expect_match(truncated$text, "truncated plain DBF")

  # literal-only PKWare DCL stream for one record " X" (see the test above)
  bits <- c(as.integer(intToBits(0))[1:8], as.integer(intToBits(4))[1:8])
  for (b in as.integer(charToRaw(" X"))) bits <- c(bits, 0L, as.integer(intToBits(b))[1:8])
  bits <- c(bits, 1L, rep(0L, 7), rep(1L, 8))
  bits <- c(bits, rep(0L, (-length(bits)) %% 8L))
  payload <- as.raw(colSums(matrix(bits, nrow = 8) * 2^(0:7)))
  hdr <- readBin(make_dbf(fields, " A"), "raw", 65L)
  dbc <- tempfile(fileext = ".dbc")
  writeBin(c(hdr, raw(4), payload), dbc)
  compressed <- read_verbose(dbc)
  expect_equal(compressed$out$x, "X")
  expect_match(compressed$text, "decompressed successfully")
})

test_that("a DBC is read in one pass: types and row count settle on the way", {
  fields <- list(
    list(name = "N", type = "N", len = 4),
    list(name = "C", type = "C", len = 1),
    list(name = "M", type = "N", len = 3),
    list(name = "D", type = "D", len = 8),
    list(name = "K", type = "N", len = 2)
  )
  records <- c(
    "    1a  720240115 1",
    "*   2b  820240116 2", # deleted
    "     c   20240230 3", # blank numbers, invalid date
    "  1.5d  920240117 4", # N needs a double from here on
    "    4e9e920240118 5", # M needs a double from here on
    "    5f 1020240119 6"
  )
  dbc <- make_dbc(fields, records)
  plain <- make_dbf(fields, records)

  x <- rd(dbc, parse_dates = TRUE)
  expect_equal(nrow(x), 5L)
  expect_type(x$n, "double")
  expect_equal(x$n, c(1, NA, 1.5, 4, 5))
  expect_type(x$m, "double")
  expect_equal(x$m, c(7, NA, 9, 9e9, 10))
  expect_type(x$k, "integer")
  expect_equal(x$k, c(1L, 3L, 4L, 5L, 6L))
  expect_s3_class(x$d, "Date")
  expect_equal(x$d, as.Date(c("2024-01-15", NA, "2024-01-17", "2024-01-18", "2024-01-19")))
  expect_equal(x$c, c("a", "c", "d", "e", "f"))

  # the compressed and the plain file give the same tibble, whatever the options
  expect_identical(x, rd(plain, parse_dates = TRUE))
  expect_identical(rd(dbc), rd(plain))
  expect_identical(rd(dbc, guess_types = FALSE), rd(plain, guess_types = FALSE))
  expect_identical(rd(dbc, select = c("m", "c")), rd(plain, select = c("m", "c")))
  for (n in 1:5) {
    expect_identical(rd(dbc, n_max = n), rd(plain, n_max = n))
  }
  # with n_max = 3 the value that needs a double is never reached
  expect_type(rd(dbc, n_max = 2)$n, "integer")
  expect_type(rd(dbc, n_max = 3)$n, "double")

  # a header announcing more records than the stream holds
  short <- make_dbc(fields, records, n_records = 9L)
  expect_warning(y <- rd(short), "declares 9 records but only 6")
  expect_identical(y, rd(dbc))

  # a stream cut short is an error, not a partial table
  bytes <- readBin(dbc, "raw", file.size(dbc))
  cut <- tempfile(fileext = ".dbc")
  writeBin(bytes[seq_len(length(bytes) - 12L)], cut)
  expect_error(rd(cut))
})

test_that("text columns with mostly distinct values are read without the dictionary", {
  fields <- list(
    list(name = "ID", type = "C", len = 5),
    list(name = "N", type = "N", len = 4)
  )
  ids <- sprintf("%05d", 1:3000)
  num <- rep("   1", 3000)
  # the value that needs a double ends the first batch after 1500 rows, all
  # distinct: from then on the column is read value by value
  num[1501] <- " 1.5"
  dbc <- make_dbc(fields, paste0(" ", ids, num))

  x <- rd(dbc)
  expect_equal(x$id, ids)
  expect_type(x$n, "double")
  expect_equal(x$n[1500:1502], c(1, 1.5, 1))
})

test_that("a file compressed as a whole, header included, is read", {
  fields <- list(list(name = "X", type = "C", len = 1), list(name = "N", type = "N", len = 2))
  plain <- make_dbf(fields, c(" A 1", " B 2"))
  whole <- tempfile(fileext = ".dbc")
  writeBin(dcl_literals(readBin(plain, "raw", file.size(plain))), whole)

  expect_identical(rd(whole), rd(plain))
  printed <- capture.output(
    suppressMessages(read_datasus_dbc(whole, verbose = TRUE))
  )
  expect_match(paste(printed, collapse = "\n"), "Whole-file DBC")
})

test_that("a stream that breaks after rows were read does not leave them behind", {
  fields <- list(list(name = "X", type = "C", len = 7))
  # 40,000 records in a stream with no end: the first 32,768 decompress and
  # are read before the reader finds out that the stream is broken
  body <- charToRaw(paste0(sprintf(" %07d", 1:40000), collapse = ""))
  stream <- dcl_literals(body, end = FALSE)
  plain <- make_dbf(fields, " 0000000", n_records = 100000L)
  header <- readBin(plain, "raw", 32L + 32L + 1L)
  broken <- tempfile(fileext = ".dbc")
  writeBin(c(header, as.raw(rep(0xFF, 4)), stream), broken)

  # the rows already read are dropped, the other layouts are tried and,
  # none fitting, the file is refused
  expect_error(rd(broken), "Failed to decompress DBC record area")
})
