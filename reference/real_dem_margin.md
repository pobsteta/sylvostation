# MNT élargi pour le calcul du relief

Le facteur `k` de `r.sun` (pente, exposition) est `NA` sur le pourtour
d'un MNT (fenêtre de pente) : calculé sur la seule emprise, il laissait
des cellules forestières du bord sans valeur (mission 043 : 750
cellules). Cette fonction rend le MNT à la maille de `grid`, sur
l'emprise de `grid` élargie de `marge` m (dans la limite de la
couverture de `dtm`), avec les mêmes valeurs que la couche `altitude` de
[`real_terrain()`](https://pobsteta.github.io/sylvostation/reference/real_terrain.md)
dans `grid`. On lui applique
[`solar_factor()`](https://pobsteta.github.io/sylvostation/reference/solar_factor.md)
puis on découpe sur `grid`
([`real_solar_factor()`](https://pobsteta.github.io/sylvostation/reference/real_solar_factor.md)).

## Usage

``` r
real_dem_margin(dtm, grid, marge = NULL)
```

## Arguments

- dtm:

  `SpatRaster` du MNT (EPSG:2154), par exemple de
  [`mosaic_tiles()`](https://pobsteta.github.io/sylvostation/reference/mosaic_tiles.md).

- grid:

  `SpatRaster` de
  [`real_grid()`](https://pobsteta.github.io/sylvostation/reference/real_grid.md)
  (la maille de sortie).

- marge:

  Marge en mètres, ou `NULL` : valeur de `dem_marge_m` de `config.yml`
  si elle est lue, sinon la valeur par défaut de
  [`dem_margin_value()`](https://pobsteta.github.io/sylvostation/reference/dem_margin_value.md)
  (provisoire).

## Value

Un `SpatRaster` à une couche `altitude`, aligné sur `grid`, couvrant
`grid` et sa marge.

## Examples

``` r
d <- terra::rast(xmin = 850000, xmax = 850600, ymin = 6686000, ymax = 6686600, resolution = 5,
                 crs = "EPSG:2154", vals = 1)
g <- build_grid(c(xmin = 850200, ymin = 6686200, xmax = 850400, ymax = 6686400), 20)
terra::ext(real_dem_margin(d, g, 100))
#> SpatExtent : 850100, 850500, 6686100, 6686500 (xmin, xmax, ymin, ymax)
```
