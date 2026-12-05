# datasusr

**datasusr** provides fast, in-memory reading of DATASUS `.dbc` files
and a complete workflow for discovering, downloading, caching, and
reading Brazilian public health data from the DATASUS FTP.

It reads a `.dbc` file straight into a tibble, without writing a
temporary `.dbf` to disk, and is the fastest of the R readers we
measured (see [How it compares](#how-it-compares)). The reader is the
Rust crate
[`datasus-core`](https://github.com/StrategicProjects/datasus-rs), also
used by the `datasus` command-line tool and the Python package
`datasuspy`, so the three return the same values.

[TABLE]

## Installation

\
`# Released version, from CRAN`\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"datasusr"``)`\
\
`# Development version, from GitHub (needs Rust: https://rust-lang.org/tools/install/)`\
`# install.packages("remotes")`\
`remotes``::`[`install_github`](https://remotes.r-lib.org/reference/install_github.html)`(``"StrategicProjects/datasusr"``)`

## Quick start

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`datasusr`](https://strategicprojects.github.io/datasusr/)`)`\
\
`# One-step: list, download, and read SIH data for Pernambuco`\
`df`` ``<-`` `[`datasus_fetch`](https://strategicprojects.github.io/datasusr/reference/datasus_fetch.md)`(`\
`  source    ``=`` ``"SIHSUS"``,`\
`  file_type ``=`` ``"RD"``,`\
`  year      ``=`` ``2024``,`\
`  month     ``=`` ``1``,`\
`  uf        ``=`` ``"PE"`\
`)`\
\
`df`

## Step-by-step workflow

For more control, use the individual functions:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`datasusr`](https://strategicprojects.github.io/datasusr/)`)`\
\
`# 1. Explore the catalog`\
[`datasus_sources`](https://strategicprojects.github.io/datasusr/reference/datasus_sources.md)`(``)`\
[`datasus_file_types`](https://strategicprojects.github.io/datasusr/reference/datasus_file_types.md)`(``source ``=`` ``"SIHSUS"``)`\
\
`# 2. List available files on the FTP`\
`files`` ``<-`` `[`datasus_list_files`](https://strategicprojects.github.io/datasusr/reference/datasus_list_files.md)`(`\
`  source    ``=`` ``"SIHSUS"``,`\
`  file_type ``=`` ``"RD"``,`\
`  year      ``=`` ``2024``,`\
`  month     ``=`` ``1``:``3``,`\
`  uf        ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"PE"``, ``"PB"``)`\
`)`\
\
`# 3. Download (with automatic caching)`\
`downloads`` ``<-`` `[`datasus_download`](https://strategicprojects.github.io/datasusr/reference/datasus_download.md)`(``files``, use_cache ``=`` ``TRUE``)`\
\
`# 4. Read a DBC file into a tibble`\
`x`` ``<-`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(``downloads``$``local_file``[[``1``]``]``)`\
\
`# 5. Read with column selection and type control`\
`x`` ``<-`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(`\
`  ``downloads``$``local_file``[[``1``]``]``,`\
`  select     ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"uf_zi"``, ``"ano_cmpt"``, ``"dt_inter"``, ``"val_tot"``)``,`\
`  col_types  ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``dt_inter ``=`` ``"date"``, val_tot ``=`` ``"double"``)``,`\
`  parse_dates ``=`` ``TRUE`\
`)`

## Cache management

Downloads are cached by default so repeated runs do not hit the DATASUS
FTP:

\
[`datasus_cache_info`](https://strategicprojects.github.io/datasusr/reference/datasus_cache_info.md)`(``)`\
[`datasus_cache_list`](https://strategicprojects.github.io/datasusr/reference/datasus_cache_list.md)`(``)`\
\
`# Prune old files`\
[`datasus_cache_prune`](https://strategicprojects.github.io/datasusr/reference/datasus_cache_prune.md)`(``older_than_days ``=`` ``90``)`\
\
`# Or clear everything`\
[`datasus_cache_clear`](https://strategicprojects.github.io/datasusr/reference/datasus_cache_clear.md)`(``)`

You can configure the cache directory via the `DATASUSR_CACHE_DIR`
environment variable, the `datasusr.cache_dir` R option, or the
`cache_dir` argument.

## Data sources

![DATASUS data sources supported by
datasusr](reference/figures/sources.svg)

## Main functions

| Function | Purpose |
|----|----|
| [`datasus_fetch()`](https://strategicprojects.github.io/datasusr/reference/datasus_fetch.md) | List + download + read in one call |
| [`read_datasus_dbc()`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md) | Read `.dbc` / `.dbf` files into a tibble |
| [`datasus_sources()`](https://strategicprojects.github.io/datasusr/reference/datasus_sources.md) | Browse data sources in the catalog |
| [`datasus_file_types()`](https://strategicprojects.github.io/datasusr/reference/datasus_file_types.md) | Browse file types by source |
| [`datasus_list_files()`](https://strategicprojects.github.io/datasusr/reference/datasus_list_files.md) | List candidate files (optionally validated against FTP) |
| [`datasus_download()`](https://strategicprojects.github.io/datasusr/reference/datasus_download.md) | Download files with caching support |
| [`datasus_get_territory()`](https://strategicprojects.github.io/datasusr/reference/datasus_get_territory.md) | Download territorial reference tables (municipalities, etc.) |
| [`datasus_docs_url()`](https://strategicprojects.github.io/datasusr/reference/datasus_docs_url.md) | Find FTP paths for documentation and data dictionaries |
| [`datasus_ftp_ls()`](https://strategicprojects.github.io/datasusr/reference/datasus_ftp_ls.md) | Raw FTP directory listing |
| `datasus_cache_*()` | Cache management helpers |

## How it compares

Two other CRAN packages read DATASUS files:
[`healthbR`](https://github.com/SidneyBissoli/healthbR) and
[`microdatasus`](https://github.com/rfsaldanha/microdatasus). Both
decompress the `.dbc` to a temporary `.dbf` and parse it with
[`foreign::read.dbf()`](https://rdrr.io/pkg/foreign/man/read.dbf.html).
`datasusr` decompresses and parses in one pass over a stream, in
compiled code.

Reading a whole file, every column (median of three runs, each in a
fresh R process; macOS arm64, R 4.6.0; datasusr 0.2.1, healthbR 0.4.0,
microdatasus 3.0.0):

| File | Rows × columns |  | datasusr | healthbR | microdatasus |
|:---|---:|:---|---:|---:|---:|
| `RDPE2401.dbc` (SIH) | 50,175 × 113 | seconds | **0.27** | 0.38 | 0.51 |
|  |  | peak memory, MB | 163 | 140 | 160 |
| `PFPE2402.dbc` (CNES) | 207,921 × 40 | seconds | **0.68** | 1.11 | 1.21 |
|  |  | peak memory, MB | 247 | 207 | 222 |
| `DOSP2022.dbc` (SIM) | 354,056 × 87 | seconds | **1.70** | 2.50 | 2.88 |
|  |  | peak memory, MB | 451 | 390 | 394 |
| `SPPE2601.dbc` (SIH) | 792,024 × 37 | seconds | **1.05** | 2.45 | 2.56 |
|  |  | peak memory, MB | 351 | 366 | 372 |
| `PAPE2401.dbc` (SIA) | 1,281,691 × 60 | seconds | **2.86** | 6.61 | 6.79 |
|  |  | peak memory, MB | 757 | 774 | 827 |

`datasusr` is 1.4 to 2.3 times faster than `healthbR` and 1.7 to 2.4
times faster than `microdatasus`; the gap grows with the file. Its peak
memory is up to 19% above `healthbR`’s on the three smaller files and
slightly below on the two larger. Reading three of the 60 columns of the
largest file with `select` takes 0.8 s and peaks at 159 MB, because
columns that are not selected are never built. The script is in
[`benchmarks/readers.R`](https://github.com/StrategicProjects/datasusr/blob/main/benchmarks/readers.R).

What each package offers beyond reading:

- **datasusr**: a catalog of 17 DATASUS sources and 88 file types,
  including ones the others do not cover (CIH, CIHA, PCE, RESP,
  SISPRENATAL, e-SUS Notifica, the Oncology Panel); listing checked
  against the FTP; a cache with pruning by age and size; column
  selection, column types, date parsing and a row limit applied while
  the file is read; preliminary files that give way to the final ones.
- **healthbR**: value labels and variable dictionaries for seven DATASUS
  systems, plus sources outside the DATASUS FTP (VIGITEL, PNS, PNAD
  Contínua, POF, Census, SISAB, ANS, ANVISA).
- **microdatasus**: the `process_*()` functions, which label and recode
  SIM, SINASC, SIH, SIA, CNES and seven SINAN diseases.

`datasusr` returns the fields as DATASUS publishes them and does not
label values. If you need labels, read with `datasusr` and label with
one of the others, or use them directly. The [comparison
article](https://strategicprojects.github.io/datasusr/articles/comparison.html)
has the details.

## Progress messages

All functions emit `cli` progress messages by default. Suppress them
with `verbose = FALSE`.

## License

MIT
