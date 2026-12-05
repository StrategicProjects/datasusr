# Prune the datasusr cache

Selectively removes cached files based on age and/or total size. Older
and least-recently-accessed files are removed first.

## Usage

``` r
datasus_cache_prune(
  cache_dir = NULL,
  max_size_bytes = NULL,
  older_than_days = NULL,
  verbose = TRUE
)
```

## Arguments

- cache_dir:

  Optional cache directory.

- max_size_bytes:

  Maximum total cache size in bytes. When exceeded, the
  least-recently-accessed files are removed until the cache fits.

- older_than_days:

  Age threshold in days. Files with a modification time older than this
  are removed.

- verbose:

  Logical. Emit progress messages (default `TRUE`).

## Value

A tibble with columns `path`, `removed`, and `reason`.

## Examples

``` r
# A throwaway cache with one recent and one old file.
cache <- file.path(tempdir(), "datasusr-example-prune")
dir.create(cache, showWarnings = FALSE)
writeBin(raw(10), file.path(cache, "recent.dbc"))
writeBin(raw(10), file.path(cache, "old.dbc"))
Sys.setFileTime(file.path(cache, "old.dbc"), Sys.time() - 100 * 86400)

# Drop files older than 90 days, then keep the cache under 5 bytes.
datasus_cache_prune(cache, older_than_days = 90)
#> ℹ Pruning 1 cached file.
#> ✔ Removed 1 cached file.
#> # A tibble: 1 × 3
#>   path                                                            removed reason
#>   <chr>                                                           <lgl>   <chr> 
#> 1 /private/var/folders/j9/7g_srh2x0d71c5q0pbj5mxh40000gn/T/RtmpE… TRUE    older…
datasus_cache_prune(cache, max_size_bytes = 5)
#> ℹ Pruning 1 cached file.
#> ✔ Removed 1 cached file.
#> # A tibble: 1 × 3
#>   path                                                            removed reason
#>   <chr>                                                           <lgl>   <chr> 
#> 1 /private/var/folders/j9/7g_srh2x0d71c5q0pbj5mxh40000gn/T/RtmpE… TRUE    max_s…

unlink(cache, recursive = TRUE)
```
