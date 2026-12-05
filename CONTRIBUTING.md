# Contributing to datasusr

Thanks for your interest in improving **datasusr**. This document
explains how to propose changes and what we expect from contributions.

## Filing an issue

- **Bugs**: please include a minimal reproducible example (consider
  [reprex](https://reprex.tidyverse.org)) and the output of
  [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html). For a
  file that is read wrongly, name the file as DATASUS publishes it (for
  example `RDPE2401.dbc`) or the call to
  [`datasus_fetch()`](https://strategicprojects.github.io/datasusr/reference/datasus_fetch.md)
  that downloads it; please do not attach health microdata to the issue.
- **A file that is missing from the catalog**: tell us the source, the
  directory on the DATASUS FTP and one file name. The catalog lives in
  `R/datasus_catalog.R`.
- **Feature requests**: describe the use case first; the interface
  follows from it.

## Pull requests

1.  Fork the repository and create a branch from `main`.

2.  Make your changes:

    - Follow the existing style: native pipe `|>`, `cli` for every
      message, warning and error.
    - Document with roxygen2 (markdown enabled) and run
      [`devtools::document()`](https://devtools.r-lib.org/reference/document.html);
      do not edit `man/*.Rd` or `NAMESPACE` by hand.

3.  Add tests. We use testthat (3rd edition), and the suite runs
    **offline**:

    - `tests/testthat/helper-dbf.R` builds synthetic dBase files
      (`make_dbf()`) and compressed ones (`make_dbc()`);
    - catalog, download and cache tests use `file://` URLs and
      `local_mocked_bindings()`.

    Please do not add a test that needs the DATASUS FTP.

4.  Run `R CMD check` on a built tarball. Building needs `cargo` and
    `rustc` 1.81 or later. Do not test compiled code with
    [`pkgload::load_all()`](https://pkgload.r-lib.org/reference/load_all.html):
    a stale object file in `src/` gives misleading crashes. Build and
    install instead:

    ``` sh
    R CMD build .
    R CMD INSTALL -l /tmp/lib datasusr_*.tar.gz
    R CMD check --as-cran datasusr_*.tar.gz
    ```

5.  Update `NEWS.md` under the development version heading.

## Where the code lives

- `R/read_datasus_dbc.R`: the reader’s R interface and argument checks.
- `src/datasusr.c`: R glue. It allocates the R vectors and creates the R
  strings; it does not parse files.
- `src/rust/`: a small static library that calls the reader, the Rust
  crate
  [`datasus-core`](https://strategicprojects.github.io/datasus-rs/),
  whose source is bundled in `src/rust/vendor.tar.xz` so that the
  package builds without network access.
- `R/datasus_catalog.R`: catalog of sources and file types, FTP listing,
  downloads and cache.

**A change to how files are decoded belongs in
[`datasus-rs`](https://github.com/StrategicProjects/datasus-rs)**, which
is also used from Python and from the command line; this package then
bundles the new version of the crate. `DESIGN.md` explains the split.

## Code of conduct

This project is released with a [Contributor Code of
Conduct](https://ropensci.org/code-of-conduct/). By participating you
agree to abide by its terms.
