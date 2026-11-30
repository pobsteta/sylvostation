# Nombre de cellules renseignées par maille SAFRAN, dans le polygone

Pour chaque maille SAFRAN (la plus proche du centre de la cellule, comme
[`hydric_stress_grid()`](https://pobsteta.github.io/sylvostation/reference/hydric_stress_grid.md)),
compte les cellules de `r` qui ont une valeur et sont dans `masque`
([`polygon_mask()`](https://pobsteta.github.io/sylvostation/reference/polygon_mask.md)).

## Usage

``` r
mesh_cell_counts(r, masque, mailles)
```

## Arguments

- r:

  `SpatRaster` (une couche), EPSG:2154.

- masque:

  `SpatRaster` de
  [`polygon_mask()`](https://pobsteta.github.io/sylvostation/reference/polygon_mask.md)
  ou `NULL`.

- mailles:

  Noms de mailles `"LAMBX_LAMBY"` (une par ligne du résultat).

## Value

Un vecteur entier, dans l'ordre de `mailles`.

## Examples

``` r
r <- terra::rast(xmin = 1015000, xmax = 1015100, ymin = 6793000, ymax = 6793100,
                 resolution = 20, crs = "EPSG:2154", vals = 1)
mesh_cell_counts(r, NULL, "9640_23690")
#> [1] 0
```
