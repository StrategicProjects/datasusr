# Design History and Architecture

This note records how `datasusr` came to have its current structure and
the decisions behind it. It is written for software review and for
future maintenance.

## Design history

DATASUS, the IT department of the Brazilian Ministry of Health,
publishes the microdata of the public health system (hospital
admissions, outpatient production, deaths, births, notifiable diseases,
health facilities) as thousands of `.dbc` files on an FTP server: one
file per system, state and month or year. A `.dbc` file is a dBase III
table whose record area is compressed with PKWare DCL. `datasusr` exists
to make the path from “which file do I need” to “a tibble in memory”
short and fast: a catalog of what is published, discovery on the FTP,
cached downloads, and a reader.

The package was developed in four stages.

**Before CRAN (versions 0.0.4 to 0.0.7, first half of 2026).** The
public repository starts in April 2026 with the package already working:
a reader written in C on top of `blast.c` (Mark Adler’s decompressor for
PKWare DCL, from zlib’s `contrib/`), the catalog and the download
functions. The ideas had been iterated in analysis scripts before the
repository existed, which is why the public history opens with a few
large commits rather than a long series of small ones. `NEWS.md` lists
these versions.

**First CRAN releases (0.1.0, then 0.1.1 in September 2026).** Version
0.1.0 answered the CRAN review. Version 0.1.1 followed a full audit of
the C reader and of the catalog code: bounds checks on every field of
the DBF header, deleted records dropped, downloads written to a `.part`
file and renamed on success, final files preferred over preliminary
ones, and a test suite that runs without the network.

**The reader moves to Rust (0.2.0, November 2026).** The reader was
ported to Rust as the crate `datasus-core`, in a repository of its own,
[`datasus-rs`](https://github.com/StrategicProjects/datasus-rs), where
it also serves a command-line tool and a Python package. The port was
checked against the C reader value by value, on synthetic files and on
real ones, before the C reader was removed. The R interface did not
change.

**Less memory, one pass, and review preparation (0.2.1, December
2026).** The reader stopped holding the uncompressed file in memory and
now reads a `.dbc` in a single pass. Test coverage went from 74% to 97%,
every exported function gained an example, and the comparison with the
other R packages that read these files was redone with measurements.

As disclosed in the submission, development since version 0.1.1 (the
audit of the C reader and of the catalog code, the port of the reader to
Rust, the streaming and single-pass reading, the expansion of the test
suite, the documentation and the comparison with other packages) was
assisted by LLM coding tools (Claude Code, Anthropic; and, in the 0.1.1
audit, Codex CLI, OpenAI), with all generated content reviewed, executed
and validated by the authors: code was verified with the package’s test
suite and `R CMD check`, the Rust reader was compared value by value
with the C reader it replaced, and every figure in the documentation
comes from a measurement that was run. The scope of the package, its R
interface and the catalog are human decisions that predate that
assistance.

## Architecture overview

    read_datasus_dbc()          R/read_datasus_dbc.R   argument checks, tibble
            │
    c_read_datasus_dbc()        src/datasusr.c         R vectors and R strings
            │
    dsr_open(), dsr_next_batch()  src/rust/src/lib.rs  C interface, text buffers
            │
    datasus_core::OnePass       crate datasus-core     decompression, DBF parsing

    datasus_fetch()
      ├─ datasus_list_files()   catalog → candidate names → FTP listing
      ├─ datasus_download()     cache lookup, download to .part, rename
      └─ read_datasus_dbc()     one tibble per file, row-bound

## Component map

| Component | Where | Role |
|----|----|----|
| Reader interface | `R/read_datasus_dbc.R` | Validates arguments, calls the compiled reader, returns a tibble |
| R glue | `src/datasusr.c` | Allocates vectors, creates strings, raises warnings and errors |
| C interface of the reader | `src/rust/src/lib.rs` | Static library `datasusrs`; text dictionary per batch |
| Reader | `datasus-core` (bundled) | PKWare DCL decompression, DBF header and records, type inference |
| Catalog | `R/datasus_catalog.R` | 17 sources, 88 file types, FTP path templates, file-name rules |
| Discovery and download | `R/datasus_catalog.R` | [`datasus_ftp_ls()`](https://strategicprojects.github.io/datasusr/reference/datasus_ftp_ls.md), [`datasus_list_files()`](https://strategicprojects.github.io/datasusr/reference/datasus_list_files.md), [`datasus_download()`](https://strategicprojects.github.io/datasusr/reference/datasus_download.md) |
| Cache | `R/datasus_catalog.R` | `datasus_cache_*()` |
| Territorial tables | `R/datasus_catalog.R` | [`datasus_get_territory()`](https://strategicprojects.github.io/datasusr/reference/datasus_get_territory.md) |

## Main design decisions

### The reader is a separate crate

Decoding a `.dbc` has nothing specific to R, and the same files are read
from Python and from the shell. Keeping the reader in `datasus-core`
means one implementation, tested once, with three front ends. The crate
has no dependencies, so bundling it adds 27 KB to the source package.
The cost is a release in two steps: a change to decoding is made and
released in `datasus-rs`, then bundled here.

### R glue in C, not extendr

The boundary between R and Rust is written in C (`src/datasusr.c`, about
300 lines) instead of using `extendr`. Rust never calls the R API:
numbers are written straight into the memory of the R vectors, and text
comes back per batch as byte ranges, which the C side turns into R
strings. This keeps the bundled sources to a single crate, which matters
because CRAN builds offline, and it keeps control of allocation, which
is where the time and the memory of a reader go. `extendr` would remove
the hand-written C at the cost of several more vendored crates and no
gain in speed or memory.

### One pass over a stream

The record area is decompressed once, in a stream, and parsed a batch of
65,536 rows at a time into the vectors of the result. The uncompressed
file never exists in memory or on disk. Because the row count and the
column types are not known before the end, the vectors are allocated for
the record count declared in the header (bounded by what the compressed
size can expand to), numeric columns start as integer and are converted
to double when a value requires it, and the vectors are shortened at the
end if records were deleted or missing.

### Strings are created once per distinct value and batch

Most of the time of reading into R is spent creating R strings. DATASUS
columns are mostly codes with few distinct values, so each batch builds
a dictionary of its distinct values per column and creates one R string
for each. A column where more than half of the values are distinct drops
the dictionary.

### Types: guessed conservatively, overridable

Character fields stay character: codes such as municipality or ICD-10
have leading zeros and are not numbers. Numeric fields become integer or
double. Dates are parsed only on request (`parse_dates`), and
`col_types` overrides any column. `select` and `n_max` are applied while
reading, so columns that are not selected are never built.

### Untrusted input

Files come from the network. Every size in the header is checked before
it is used, decompression is limited to 4 GiB, and allocation is bounded
by the size of the compressed file, not by what the header declares. A
file that does not decode is an error, never a partial table.

### The cache is temporary unless the user says otherwise

Following CRAN policy, the default cache is under
[`tempdir()`](https://rdrr.io/r/base/tempfile.html). A persistent cache
is opt-in (`DATASUSR_CACHE_DIR`, the `datasusr.cache_dir` option or the
`cache_dir` argument). Files are stored as
`<cache>/<source>/<file_type>/<period>/<file_name>`.

### Final files over preliminary ones

For systems that publish preliminary and final files,
[`datasus_fetch()`](https://strategicprojects.github.io/datasusr/reference/datasus_fetch.md)
prefers the final one. A final file that exists but fails to download
does not fall back to the preliminary file; this is documented as a
limitation.

### Offline tests

No test contacts the DATASUS FTP. The reader is tested with dBase files
built in memory, including compressed ones; the catalog, the downloads
and the cache with `file://` URLs and mocked listings.

## Relationship to other packages

`microdatasus` and `healthbR` also read DATASUS files. Both decompress
to a temporary `.dbf` and read it with `foreign`; `microdatasus` adds
labelling of the coded variables, `healthbR` adds dictionaries, typed
columns and sources of health data outside the DATASUS FTP. `datasusr`
does not label variables. Its scope is the catalog, the files and a
reader that selects columns and rows while reading. The article
“Comparison with other packages” gives measurements and shows how to
label the output of `datasusr` with `microdatasus`.

## Maintenance notes and known tradeoffs

- Installing from source requires `cargo` and `rustc` 1.81 or later.
- The catalog is a table in the package. When DATASUS adds a system or
  moves a directory, the catalog needs a release.
- Files above 2 GB have not been tested on Windows.
- Text is returned as Latin-1 or converted to UTF-8; on macOS and
  Windows, R converts Latin-1 as Windows-1252, so bytes `0x80` to `0x9F`
  differ from strict ISO-8859-1.
