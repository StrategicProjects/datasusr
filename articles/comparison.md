# Comparison with healthbR and microdatasus

Three R packages on CRAN read the files DATASUS publishes on its FTP:
`datasusr`, [`healthbR`](https://github.com/SidneyBissoli/healthbR)
(Sidney Bissoli) and
[`microdatasus`](https://github.com/rfsaldanha/microdatasus) (Saldanha,
Bastos & Barcellos, 2019). They overlap in the middle and differ at the
edges. This article says where, with numbers, so that you can pick one
or combine them. It describes `datasusr` 0.2.1, `healthbR` 0.4.0 and
`microdatasus` 3.0.0.

## In short

- **`datasusr`** is the reader and the FTP layer. It turns a `.dbc` into
  a tibble faster than the other two, lets you choose columns, types and
  rows while the file is read, knows where 88 file types of 17 DATASUS
  sources live on the FTP, and keeps a cache you can prune. It returns
  the fields as DATASUS publishes them: no value labels.
- **`healthbR`** adds meaning and breadth. For seven DATASUS systems
  (SIM, SINASC, SIH, SIA, SINAN, CNES, SI-PNI) it has variable lists,
  dictionaries and typed columns, and it reaches sources outside the
  DATASUS FTP: VIGITEL, PNS, PNAD Contínua, POF, the Census, SISAB, ANS
  and ANVISA.
- **`microdatasus`** downloads SIM, SINASC, SIH, SIA, CNES and eight
  SINAN diseases and has the `process_*()` functions, which label and
  recode the variables of most of them.

## Reading a DBC file

A `.dbc` is a dBase file whose records are compressed with the PKWare
Data Compression Library. All three packages decompress it with code
derived from Mark Adler’s `blast`. What differs is what happens next.

- `healthbR` and `microdatasus` each bundle a C routine that writes the
  uncompressed `.dbf` to a temporary file, read that file with
  [`foreign::read.dbf()`](https://rdrr.io/pkg/foreign/man/read.dbf.html)
  and convert every column to character. `microdatasus` exports this as
  `read_dbc()`; in `healthbR` it is an internal step of the
  `<module>_data()` functions, which then convert the columns to the
  types listed in the module’s metadata.
- `datasusr` decompresses the file once, in a stream, and parses the
  records, a batch at a time, into the R vectors of the result. No
  temporary file is written and the uncompressed file is never held in
  memory. Columns left out by `select` are not built, numeric fields
  become integer or double as their values require, and `col_types` and
  `parse_dates` are applied in the same pass. The reader is the Rust
  crate
  [`datasus-core`](https://github.com/StrategicProjects/datasus-rs),
  shared with the `datasus` command-line tool and the Python package
  `datasuspy`.

### Time and memory

Each number is the median of three reads of the whole file, every
column, each in a fresh R process, with the peak resident memory
reported by the operating system (macOS arm64, 16 GB, R 4.6.0, December
2026).

| File | Rows × columns |  | datasusr | healthbR | microdatasus |
|:---|---:|:---|---:|---:|---:|
| `RDPE2401.dbc` (SIH, 3.7 MB) | 50,175 × 113 | seconds | 0.27 | 0.38 | 0.51 |
|  |  | peak memory, MB | 163 | 140 | 160 |
| `PFPE2402.dbc` (CNES, 10.5 MB) | 207,921 × 40 | seconds | 0.68 | 1.11 | 1.21 |
|  |  | peak memory, MB | 247 | 207 | 222 |
| `DOSP2022.dbc` (SIM, 28.6 MB) | 354,056 × 87 | seconds | 1.70 | 2.50 | 2.88 |
|  |  | peak memory, MB | 451 | 390 | 394 |
| `SPPE2601.dbc` (SIH, 15.5 MB) | 792,024 × 37 | seconds | 1.05 | 2.45 | 2.56 |
|  |  | peak memory, MB | 351 | 366 | 372 |
| `PAPE2401.dbc` (SIA, 44.2 MB) | 1,281,691 × 60 | seconds | 2.86 | 6.61 | 6.79 |
|  |  | peak memory, MB | 757 | 774 | 827 |

`datasusr` is 1.4 to 2.3 times faster than `healthbR` and 1.7 to 2.4
times faster than `microdatasus`, and the gap grows with the file. Its
peak memory is 16 to 19% above `healthbR`’s on the three smaller files
and 2 to 4% below on the two larger. An R session with any of the three
packages loaded and no file read takes about 90 MB.

For `healthbR` the function timed is the internal `.read_dbc()`, which
is what its `<module>_data()` functions call for each file; for the
others, the exported readers with default arguments. The script is
[`benchmarks/readers.R`](https://github.com/StrategicProjects/datasusr/blob/main/benchmarks/readers.R)
in the repository.

Reading part of a file is where the difference is largest. Three of the
60 columns of `PAPE2401.dbc`:

\
[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(``"PAPE2401.dbc"``, select ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"pa_coduni"``, ``"pa_proc_id"``, ``"pa_qtdapr"``)``)`

takes 0.8 s and peaks at 159 MB. `microdatasus::read_dbc()` has no
column argument, so the same three columns cost a full read: 6.8 s and
827 MB.

## What each package covers

|  | datasusr | healthbR | microdatasus |
|----|----|----|----|
| DATASUS sources | 17 sources, 88 file types | 7 systems | 6 systems, 43 file types |
| Only here | CIH, CIHA, PCE, RESP, SISPRENATAL, e-SUS Notifica, Oncology Panel, territorial tables | SI-PNI |  |
| Outside the DATASUS FTP | No | VIGITEL, PNS, PNAD Contínua, POF, Census, SISAB, ANS, ANVISA | No |
| Value labels and dictionaries | No | `*_variables()`, `*_dictionary()` | `process_*()` |
| Column selection | `select`, applied while reading | `vars` | `vars` |
| Column types | Inferred or set with `col_types`, while reading | From the module metadata, or `col_types` | Character; recoded by `process_*()` |
| Row limit | `n_max` | No | No |
| Read a local `.dbc` | [`read_datasus_dbc()`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md) | Internal | `read_dbc()` |
| Cache of downloads | On disk, any directory, pruned by age or size | On disk, per module | No |
| Preliminary files | Listed apart; give way to the final file |  |  |
| License | MIT | MIT | MIT |

A blank cell means we did not find the feature in the package’s
documentation, not that we tested for its absence.

## The same request in each package

Deaths registered in Acre in 2022:

\
`# datasusr`\
`obitos`` ``<-`` ``datasusr``::`[`datasus_fetch`](https://strategicprojects.github.io/datasusr/reference/datasus_fetch.md)`(``"SIM"``, ``"DO"``, year ``=`` ``2022``, uf ``=`` ``"AC"``)`\
\
`# healthbR`\
`obitos`` ``<-`` ``healthbR``::``sim_data``(``year ``=`` ``2022``, uf ``=`` ``"AC"``)`\
\
`# microdatasus`\
`obitos`` ``<-`` ``microdatasus``::``fetch_datasus``(`\
`  year_start ``=`` ``2022``, year_end ``=`` ``2022``, uf ``=`` ``"AC"``,`\
`  information_system ``=`` ``"SIM-DO"`\
`)`\
`obitos`` ``<-`` ``microdatasus``::``process_sim``(``obitos``)`

`datasusr` also exposes each step, for when the one-call form is not
enough:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`datasusr`](https://strategicprojects.github.io/datasusr/)`)`\
\
`# What exists`\
[`datasus_sources`](https://strategicprojects.github.io/datasusr/reference/datasus_sources.md)`(``)`\
[`datasus_file_types`](https://strategicprojects.github.io/datasusr/reference/datasus_file_types.md)`(``source ``=`` ``"SINAN"``)`\
\
`# What is on the FTP right now`\
`files`` ``<-`` `[`datasus_list_files`](https://strategicprojects.github.io/datasusr/reference/datasus_list_files.md)`(``source ``=`` ``"SINAN"``, file_type ``=`` ``"DENG"``, year ``=`` ``2020``:``2024``)`\
\
`# Download into the cache`\
`downloads`` ``<-`` `[`datasus_download`](https://strategicprojects.github.io/datasusr/reference/datasus_download.md)`(``files``, cache_dir ``=`` `[`tempdir`](https://rdrr.io/r/base/tempfile.html)`(``)``)`\
\
`# Read some columns, with the types you want`\
`df`` ``<-`` `[`read_datasus_dbc`](https://strategicprojects.github.io/datasusr/reference/read_datasus_dbc.md)`(`\
`  ``downloads``$``local_file``[[``1``]``]``,`\
`  select      ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"dt_notific"``, ``"id_municip"``, ``"classi_fin"``)``,`\
`  col_types   ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``dt_notific ``=`` ``"date"``)``,`\
`  parse_dates ``=`` ``TRUE`\
`)`

## Using them together

`datasusr` does not label values, and the other two do it well, so the
packages combine. `microdatasus::process_*()` takes a data frame with
the original DATASUS column names in upper case, which is what
`clean_names = FALSE` returns. Two things differ from what
`microdatasus` reads itself: `datasusr` returns a blank character field
as `""`, not `NA`, and numeric DBF fields as numbers, not text.

For SIM, whose fields are all character, converting the blanks is
enough. On `DOSP2022.dbc` this gives the same result as `microdatasus`
alone:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`dplyr`](https://dplyr.tidyverse.org)`)`\
[`library`](https://rdrr.io/r/base/library.html)`(`[`microdatasus`](https://github.com/rfsaldanha/microdatasus)`)`\
\
`sim`` ``<-`` ``datasusr``::`[`datasus_fetch`](https://strategicprojects.github.io/datasusr/reference/datasus_fetch.md)`(``"SIM"``, ``"DO"``, year ``=`` ``2022``, uf ``=`` ``"SP"``, clean_names ``=`` ``FALSE``)`` ``|>`\
`  `[`mutate`](https://dplyr.tidyverse.org/reference/mutate.html)`(`[`across`](https://dplyr.tidyverse.org/reference/across.html)`(`[`where`](https://tidyselect.r-lib.org/reference/where.html)`(``is.character``)``, ``~`` `[`na_if`](https://dplyr.tidyverse.org/reference/na_if.html)`(``.x``, ``""``)``)``)`` ``|>`\
`  ``process_sim``(``)`

For systems with numeric fields, such as SIH, check the result of
`process_*()` before relying on it.

Municipality and region names are available without another package,
from the territorial tables:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`dplyr`](https://dplyr.tidyverse.org)`)`\
`mun`` ``<-`` `[`datasus_get_territory`](https://strategicprojects.github.io/datasusr/reference/datasus_get_territory.md)`(``"tb_municip"``, cache_dir ``=`` `[`tempdir`](https://rdrr.io/r/base/tempfile.html)`(``)``)`

## Which one

- You want a DATASUS file as a data frame, quickly, or only part of it,
  or it is a system the others do not catalog: `datasusr`.
- You want labelled, analysis-ready SIM, SINASC, SIH, SIA, SINAN or CNES
  data: `healthbR` or `microdatasus`, or `datasusr` to read and one of
  them to label.
- You want surveys or regulatory data next to DATASUS data: `healthbR`.
