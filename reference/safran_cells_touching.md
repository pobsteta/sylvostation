# Mailles SAFRAN qui touchent une emprise

Garde les mailles dont le carré de 8 km **touche** l'emprise :
intersection non vide, y compris un simple contact par un bord ou un
coin. Sert au contour rouge des cartes du rapport (mission 044).

## Usage

``` r
safran_cells_touching(mailles, bbox)
```

## Arguments

- mailles:

  `sf` de
  [`safran_cell_polygons()`](https://pobsteta.github.io/sylvostation/reference/safran_cell_polygons.md)
  (EPSG:2154).

- bbox:

  Emprise : `bbox` de `sf` ou `SpatExtent` de `terra`, en **Lambert-93
  (EPSG:2154)**, x = est, y = nord.

## Value

Le `sf` filtré (mêmes colonnes ; zéro ligne si aucune maille ne touche).

## Examples

``` r
s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv",
                              package = "sylvostation"))
m <- safran_cell_polygons(s)
b <- sf::st_bbox(m[1, ])
safran_cells_touching(m, b)
#> Simple feature collection with 4 features and 1 field
#> Geometry type: POLYGON
#> Dimension:     XY
#> Bounding box:  xmin: 1002386 ymin: 6779264 xmax: 1018513 ymax: 6795390
#> Projected CRS: RGF93 v1 / Lambert-93
#>       maille                       geometry
#> 1 9560_23530 POLYGON ((1002386 6779402, ...
#> 2 9560_23610 POLYGON ((1002455 6787396, ...
#> 5 9640_23530 POLYGON ((1010380 6779333, ...
#> 6 9640_23610 POLYGON ((1010449 6787327, ...
```
