# Build a minimal dBase III (0x03) file in memory for tests.
# fields: list of list(name=, type=, len=, dec=)
# records: character vector; each element must be exactly 1 + sum(len) bytes
#          (first byte is the deletion flag: " " live, "*" deleted)
make_dbf <- function(fields, records, n_records = length(records),
                     record_len = NULL, path = tempfile(fileext = ".dbf")) {
  header_len <- 32L + 32L * length(fields) + 1L
  record_len <- record_len %||% (1L + sum(vapply(fields, `[[`, 0, "len")))
  le16 <- function(x) as.raw(c(x %% 256L, x %/% 256L))
  le32 <- function(x) as.raw(c(x %% 256L, (x %/% 256L) %% 256L,
                               (x %/% 65536L) %% 256L, x %/% 16777216L))
  hdr <- c(as.raw(0x03), as.raw(c(24L, 1L, 1L)), le32(n_records),
           le16(header_len), le16(record_len), raw(20))
  fd <- function(f) {
    n <- charToRaw(f$name)
    c(n, raw(11L - length(n)), charToRaw(f$type), raw(4),
      as.raw(f$len), as.raw(f$dec %||% 0L), raw(14))
  }
  body <- unlist(lapply(records, charToRaw))
  buf <- c(hdr, unlist(lapply(fields, fd)), as.raw(0x0D), body, as.raw(0x1A))
  writeBin(buf, path)
  path
}
`%||%` <- function(a, b) if (is.null(a)) b else a

# PKWare DCL stream that stores `bytes` as literals: 8-bit literal flag (0),
# 8-bit dictionary size (4), one raw literal per byte (flag bit 0 + 8 data
# bits), then the end code (length 519).  `end = FALSE` leaves the end code
# out, which makes the stream run out of input after the last byte.
dcl_literals <- function(bytes, end = TRUE) {
  b <- as.integer(bytes)
  lit <- outer(b, 0:7, function(x, k) bitwAnd(bitwShiftR(x, k), 1L))
  bits <- c(
    as.integer(intToBits(0))[1:8], as.integer(intToBits(4))[1:8],
    as.vector(rbind(0L, t(lit))),
    if (end) c(1L, rep(0L, 7), rep(1L, 8))
  )
  bits <- c(bits, rep(0L, (-length(bits)) %% 8L))
  as.raw(colSums(matrix(bits, nrow = 8) * 2^(0:7)))
}

# A DBC file (header, 4 CRC bytes, compressed record area) with the given
# fields and records; arguments as in make_dbf().
make_dbc <- function(fields, records, n_records = length(records),
                     path = tempfile(fileext = ".dbc")) {
  plain <- make_dbf(fields, records, n_records = n_records)
  header <- readBin(plain, "raw", 32L + 32L * length(fields) + 1L)
  body <- unlist(lapply(records, charToRaw))
  writeBin(c(header, raw(4), dcl_literals(body)), path)
  path
}
