# Emprise d'une commune avec tampon

Emprise d'une commune avec tampon

## Usage

``` r
commune_extent(commune, buffer_m = 0)
```

## Arguments

- commune:

  `sf` de
  [`get_commune()`](https://pobsteta.github.io/sylvostation/reference/get_commune.md).

- buffer_m:

  Tampon en mètres autour du contour (0 : le contour seul).

## Value

Un `sfc` (polygone) en EPSG:2154.

## Examples

``` r
f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
if (nzchar(f)) sf::st_bbox(commune_extent(get_commune("21200", source = "file", path = f), 500))
#>      xmin      ymin      xmax      ymax 
#>  843161.7 6683635.9  853802.7 6688923.0 
```
