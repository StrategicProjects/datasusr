# Authors and Citation

## Authors

- **André Leite**. Author, maintainer.
  [](https://orcid.org/0000-0002-4718-9766)

- **Marcos Wasiliew**. Author. [](https://orcid.org/0009-0004-4694-3159)

- **Hugo Vasconcelos**. Author.
  [](https://orcid.org/0000-0001-6249-0920)

- **Carlos Amorim**. Author. [](https://orcid.org/0000-0001-6315-8305)

- **Diogo Bezerra**. Author. [](https://orcid.org/0000-0002-1216-8674)

- **Júlia Nascimento Barreto**. Author.
  [](https://orcid.org/0009-0004-2851-7770)

- **Hortênsia Nunes Braz de Oliveira**. Author.
  [](https://orcid.org/0009-0002-3638-7211)

- **Mark Adler**. Contributor, copyright holder.\
  Author of blast.c from zlib contrib/blast, which the bundled Rust
  decompressor is a port of

## Citation

Source:
[`DESCRIPTION`](https://github.com/StrategicProjects/datasusr/blob/HEAD/DESCRIPTION)

Leite A, Wasiliew M, Vasconcelos H, Amorim C, Bezerra D, Nascimento
Barreto J, Nunes Braz de Oliveira H (2026). *datasusr: Fast Access to
Brazilian Public Health Data from 'DATASUS'*. R package version 0.2.1,
<https://strategicprojects.github.io/datasusr/>.

@Manual{,\
  title = {datasusr: Fast Access to Brazilian Public Health Data from 'DATASUS'},\
  author = {André Leite and Marcos Wasiliew and Hugo Vasconcelos and Carlos Amorim and Diogo Bezerra and Júlia {Nascimento Barreto} and Hortênsia {Nunes Braz de Oliveira}},\
  year = {2026},\
  note = {R package version 0.2.1},\
  url = {https://strategicprojects.github.io/datasusr/},\
}

## Additional details

The R package datasusr bundles the source of the Rust crate below (in\
src/rust/vendor.tar.xz); the compiled library contains code from it. Its\
authors and license, as declared by the crate:\
\
datasus-core 0.3.0\
  Authors:    André Leite\
  License:    MIT\
  Repository: https://github.com/StrategicProjects/datasus-rs\
\
The module src/blast.rs of datasus-core is a Rust port of blast.c 1.3 from\
zlib contrib/blast, Copyright (C) 2003, 2012, 2013 Mark Adler, distributed\
under the zlib license. The license text is kept at the top of that file.
