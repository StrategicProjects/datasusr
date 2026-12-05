# datasusr: Fast Access to Brazilian Public Health Data from 'DATASUS'

Provides fast, in-memory reading of 'DATASUS' 'DBC' files, along with a
catalog of public health data sources, 'FTP' file discovery, caching
downloads, and a high-level datasus_fetch() function that lists,
downloads, and reads files in a single call. The reader is the 'Rust'
crate 'datasus-core', bundled with the package: it decodes 'PKWare DCL'
compressed 'DBC' files with a port of the 'blast' decompressor from
'zlib' contrib/blast and parses 'DBF' records directly for efficient
import into tibbles. See the 'DATASUS' file transfer site
<https://datasus.saude.gov.br> and Adler (2003)
<https://github.com/madler/zlib/tree/master/contrib/blast> for details
on the underlying data and compression format.

## See also

Useful links:

- <https://strategicprojects.github.io/datasusr/>

- <https://github.com/StrategicProjects/datasusr>

- Report bugs at <https://github.com/StrategicProjects/datasusr/issues>

## Author

**Maintainer**: André Leite <leite@castlab.org>
([ORCID](https://orcid.org/0000-0002-4718-9766))

Authors:

- André Leite <leite@castlab.org>
  ([ORCID](https://orcid.org/0000-0002-4718-9766))

- Marcos Wasiliew <marcos.wasiliew@gmail.com>
  ([ORCID](https://orcid.org/0009-0004-4694-3159))

- Hugo Vasconcelos <hugo.vasconcelos@ufpe.br>
  ([ORCID](https://orcid.org/0000-0001-6249-0920))

- Carlos Amorim <carlos.agaf@ufpe.br>
  ([ORCID](https://orcid.org/0000-0001-6315-8305))

- Diogo Bezerra <diogo.bezerra@ufpe.br>
  ([ORCID](https://orcid.org/0000-0002-1216-8674))

- Júlia Nascimento Barreto <juliabarreto@gd.seplag.pe.gov.br>
  ([ORCID](https://orcid.org/0009-0004-2851-7770))

- Hortênsia Nunes Braz de Oliveira
  <hortensia.nunes@condepefidem.pe.gov.br>
  ([ORCID](https://orcid.org/0009-0002-3638-7211))

Other contributors:

- Mark Adler (Author of blast.c from zlib contrib/blast, which the
  bundled Rust decompressor is a port of) \[contributor, copyright
  holder\]
