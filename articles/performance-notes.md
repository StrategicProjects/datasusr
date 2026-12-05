# Performance notes

This vignette collects practical advice for reading large DATASUS files
efficiently with `datasusr`.

## Column selection

The single most effective way to speed up reads is to select only the
columns you need. The reader skips over unneeded fields at the byte
level, so fewer columns means less allocation and less parsing. Three of
the 60 columns of `PAPE2401.dbc` (1.3 million rows) take 0.8 s and 159
MB, against 2.9 s and 757 MB for the whole file:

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

When `guess_types = TRUE` (the default), a numeric field becomes an
integer column if every value fits in one and a double column otherwise.
The reader decides this while it reads, so inference costs almost
nothing: on `PAPE2401.dbc` the read takes the same time with and without
it.

`guess_types = FALSE` takes the type from the DBF field definition alone
(a numeric field with decimals is a double, one without is an integer).
Use it when you want the types to depend only on the file’s header, not
on its values, for example so that the same field has the same type in
every monthly file:

\
`x`` ``<-`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(``"RDPE2401.dbc"``, guess_types ``=`` ``FALSE``)`

A value that does not fit the type taken from the header (a number above
2,147,483,647 in a field declared without decimals) becomes `NA` in this
mode, so prefer the default unless you know the fields. Character fields
stay character either way.

## Explicit types

When you know exactly which types you need, `col_types` lets you specify
them upfront:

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
