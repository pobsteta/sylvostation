# Découper un raster sur le masque du polygone de l'emprise

Découper un raster sur le masque du polygone de l'emprise

## Usage

``` r
clip_raster(r, masque)
```

## Arguments

- r:

  `SpatRaster` ou `NULL`.

- masque:

  `SpatRaster` de
  [`polygon_mask()`](https://pobsteta.github.io/sylvostation/reference/polygon_mask.md)
  ou `NULL` (mode SER : rien n'est découpé).

## Value

`r` avec `NA` hors du masque ; `r` inchangé si `masque` ou `r` est
`NULL`. Les cellules du masque sont inchangées.

## Examples

``` r
r <- terra::rast(nrows = 2, ncols = 2, vals = 1:4)
clip_raster(r, NULL)
#> class       : SpatRaster
#> size        : 2, 2, 1  (nrow, ncol, nlyr)
#> resolution  : 180, 90  (x, y)
#> extent      : -180, 180, -90, 90  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : memory
#> name        : lyr.1
#> min value   :     1
#> max value   :     4
```
