# Clear cached DATASUS files

Removes files from the cache directory. By default all cached files are
removed; pass a character vector to `files` to remove specific paths.

## Usage

``` r
datasus_cache_clear(cache_dir = NULL, files = NULL, verbose = TRUE)
```

## Arguments

- cache_dir:

  Optional cache directory.

- files:

  Optional character vector of file paths to remove. When `NULL`, all
  cached files are removed.

- verbose:

  Logical. Emit progress messages (default `TRUE`).

## Value

A tibble with columns `path` and `removed`.

## Examples

``` r
# A throwaway cache with two files.
cache <- file.path(tempdir(), "datasusr-example-clear")
dir.create(cache, showWarnings = FALSE)
writeBin(raw(10), file.path(cache, "a.dbc"))
writeBin(raw(10), file.path(cache, "b.dbc"))

# Remove one file, then everything that is left.
datasus_cache_clear(cache, files = file.path(cache, "a.dbc"))
#> ℹ Removing 1 cached file.
#> ✔ Removed 1 cached file.
#> # A tibble: 1 × 2
#>   path                                                                   removed
#>   <chr>                                                                  <lgl>  
#> 1 /private/var/folders/j9/7g_srh2x0d71c5q0pbj5mxh40000gn/T/RtmprTAdwC/d… TRUE   
datasus_cache_clear(cache)
#> ℹ Removing 1 cached file.
#> ✔ Removed 1 cached file.
#> # A tibble: 1 × 2
#>   path                                                                   removed
#>   <chr>                                                                  <lgl>  
#> 1 /private/var/folders/j9/7g_srh2x0d71c5q0pbj5mxh40000gn/T/RtmprTAdwC/d… TRUE   

unlink(cache, recursive = TRUE)
```
