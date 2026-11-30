# Masque du polygone de l'emprise sur la grille

Raster de 1 et de `NA` sur `grid` : 1 pour les cellules dont le
**centre** est dans `poly`. Sert à découper les **livrables** sur le
polygone de l'emprise (commune et tampon), alors que les cellules hors
du polygone ont servi au calcul (voisinage, interpolation entre nœuds,
relief).

## Usage

``` r
polygon_mask(grid, poly)
```

## Arguments

- grid:

  `SpatRaster` (EPSG:2154).

- poly:

  `sf`/`sfc` du polygone de l'emprise (EPSG:2154).

## Value

`SpatRaster` à une couche `dans_emprise` (1 ou `NA`).

## Examples

``` r
g <- build_grid(c(xmin = 1000000, ymin = 6800000, xmax = 1000100, ymax = 6800100), 20)
p <- sf::st_sfc(sf::st_polygon(list(rbind(c(1000000, 6800000), c(1000050, 6800000),
                c(1000050, 6800100), c(1000000, 6800100), c(1000000, 6800000)))), crs = 2154)
terra::values(polygon_mask(g, p), mat = FALSE)
#>  [1]   1   1   1 NaN NaN   1   1   1 NaN NaN   1   1   1 NaN NaN   1   1   1 NaN
#> [20] NaN   1   1   1 NaN NaN
```
