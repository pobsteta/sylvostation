# Masque forestier lu dans un fichier de polygones

Variante de
[`forest_mask()`](https://pobsteta.github.io/sylvostation/reference/forest_mask.md)
(mission 195) pour une zone dont le masque forestier est fourni
(polygones, EPSG:2154) : une cellule de `grid` est forestière si les
polygones en couvrent au moins `min_share`. Ne lit aucune hauteur : le
masque fourni prime sur le MHC. Le fichier est lu, jamais écrit.

## Usage

``` r
forest_mask_file(path, grid, layer = NULL, min_share = 0.5)
```

## Arguments

- path:

  Fichier de polygones (GeoPackage).

- grid:

  `SpatRaster` modèle (EPSG:2154).

- layer:

  Couche à lire (`NULL` : la première).

- min_share:

  Part minimale de la cellule couverte (0,5, provisoire).

## Value

Un `SpatRaster` sur `grid` : `foret` (1 ou `NA`) et `part_couvert` (0 à
1).

## Examples

``` r
f <- tempfile(fileext = ".gpkg")
p <- sf::st_sfc(sf::st_polygon(list(rbind(c(846000, 6686000), c(846100, 6686000), c(846100, 6686100),
                                          c(846000, 6686100), c(846000, 6686000)))),
                crs = 2154)
sf::st_write(sf::st_sf(synthetic = TRUE, geometry = p), f, quiet = TRUE)
forest_mask_file(f, build_grid(c(846000, 6686000, 846200, 6686100), 20))
#> class       : SpatRaster
#> size        : 5, 10, 2  (nrow, ncol, nlyr)
#> resolution  : 20, 20  (x, y)
#> extent      : 846000, 846200, 6686000, 6686100  (xmin, xmax, ymin, ymax)
#> coord. ref. : RGF93 v1 / Lambert-93 (EPSG:2154)
#> source(s)   : memory
#> names       : foret, part_couvert
#> min values  :     1,            0
#> max values  :     1,            1
```
