# Performance notes

This vignette collects practical advice for reading large DATASUS files
efficiently with `datasusr`.

## Column selection

The single most effective way to speed up reads is to select only the
columns you need. The C parser skips over unneeded fields at the byte
level, so fewer columns means less allocation and less parsing:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`datasusr`](https://strategicprojects.github.io/datasusr/)`)`\
\
`# Slow: reads all ~100+ columns`\
`x`` ``<-`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(``"RDPE2401.dbc"``)`\
\
`# Fast: reads only 4 columns`\
`x`` ``<-`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(`\
`  ``"RDPE2401.dbc"``,`\
`  select ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"uf_zi"``, ``"ano_cmpt"``, ``"munic_res"``, ``"val_tot"``)`\
`)`

## Type inference

When `guess_types = TRUE` (the default), the reader scans every value of
each numeric field to decide whether it fits in an integer or requires a
double. Disabling this skips the scan and relies on the DBF field
metadata alone:

\
`x`` ``<-`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(``"RDPE2401.dbc"``, guess_types ``=`` ``FALSE``)`

This is safe for most analyses and can save noticeable time on files
with millions of rows.

## Explicit types

When you know exactly which types you need, `col_types` lets you specify
them upfront and skip inference entirely:

\
`x`` ``<-`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(`\
`  ``"RDPE2401.dbc"``,`\
`  select      ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"uf_zi"``, ``"dt_inter"``, ``"val_tot"``)``,`\
`  col_types   ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``uf_zi ``=`` ``"character"``, dt_inter ``=`` ``"date"``, val_tot ``=`` ``"double"``)``,`\
`  parse_dates ``=`` ``TRUE``,`\
`  guess_types ``=`` ``FALSE`\
`)`

## Date parsing

Date parsing (`parse_dates = TRUE`) adds a small overhead per date
field. Only enable it when you actually need `Date` objects; otherwise
the raw `YYYYMMDD` character strings are often sufficient for filtering
and grouping.

## Benchmarking example

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`bench`](https://bench.r-lib.org/)`)`\
\
`file`` ``<-`` ``"RDPE2401.dbc"`\
\
`bench``::``mark``(`\
`  default    ``=`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(``file``)``,`\
`  no_guess   ``=`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(``file``, guess_types ``=`` ``FALSE``)``,`\
`  selected   ``=`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(``file``, select ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"uf_zi"``, ``"val_tot"``)``)``,`\
`  typed      ``=`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(`\
`    ``file``,`\
`    select      ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"uf_zi"``, ``"dt_inter"``, ``"val_tot"``)``,`\
`    col_types   ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``uf_zi ``=`` ``"character"``, dt_inter ``=`` ``"date"``, val_tot ``=`` ``"double"``)``,`\
`    parse_dates ``=`` ``TRUE``,`\
`    guess_types ``=`` ``FALSE`\
`  ``)``,`\
`  check      ``=`` ``FALSE``,`\
`  iterations ``=`` ``5`\
`)`

## Memory

`datasusr` never holds the uncompressed file in memory, and writes no
temporary file. The record area of a `.dbc` is decompressed once, in a
stream, and the R vectors are filled a batch of rows at a time. Peak
memory is therefore close to the size of the tibble you get back, plus
the compressed file.

The vectors are allocated before the file is read, for the number of
records its header declares, and numeric columns start as integer. A
column whose values turn out to need doubles is converted when the first
such value shows up, and the vectors are shortened at the end if the
file has deleted records (rare in DATASUS files); both cost one copy of
the column.

To use less memory, read fewer columns (`select`) or fewer rows
(`n_max`): columns that are not selected are never built. For very large
datasets (tens of millions of rows), process the files one at a time
instead of binding everything into a single data frame.
