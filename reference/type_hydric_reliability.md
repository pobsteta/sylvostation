# Fiabilité de la composante hydrique de chaque type

Mission 056. Pour chaque type, probabilité moyenne, sur ses cellules, de
**la classe H du type** (numéro lu dans le code du type, après fusions
de types rares) : c'est la fiabilité de la composante hydrique du type
tel qu'il est publié.

## Usage

``` r
type_hydric_reliability(proba, cells, types)
```

## Arguments

- proba:

  `SpatRaster` de
  [`class_probabilities()`](https://pobsteta.github.io/sylvostation/reference/class_probabilities.md)
  (couches `prob_H1`...).

- cells:

  Numéros de cellule de `proba` (une ligne par cellule typée).

- types:

  Type de chaque cellule (`"T2-H1-B3"`, même longueur que `cells`).

## Value

Vecteur nommé par type.

## Examples

``` r
p <- class_probabilities(matrix(c(-40, -40, -12, -5), 2, 2), c(-31.01, -18.29, -9.56))
r <- terra::rast(nrows = 1, ncols = 2, xmin = 0, xmax = 2, ymin = 0, ymax = 1,
                 crs = "EPSG:2154", nlyrs = ncol(p))
terra::values(r) <- as.matrix(p)
names(r) <- names(p)
type_hydric_reliability(r, 1:2, c("T1-H1-B1", "T1-H3-B1"))
#> T1-H1-B1 T1-H3-B1 
#>      0.5      0.0 
```
