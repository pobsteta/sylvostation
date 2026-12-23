# Cellules du masque d'apprentissage

Retient, parmi les cellules du masque d'application (`cells`, colonne
`cell` = numéro de cellule du raster), celles que le masque
d'apprentissage (MHC \> 5 m) couvre : seules elles fixent les seuils
(mission 201, ADR 0009). Les seuils sont donc appris sur le
**recouvrement** du MHC \> 5 m et du masque d'application ; les cellules
au MHC \> 5 m hors du masque d'application (haies, parcs, jardins :
arbres hors forêt) sont écartées volontairement (décision de Pascal,
2026-12-07). Sans masque d'apprentissage (`NULL`), toutes.

## Usage

``` r
learning_cells(cells, masque)
```

## Arguments

- cells:

  Tableau des cellules du masque d'application (colonne `cell`).

- masque:

  `SpatRaster` du masque d'apprentissage (couche `foret`, `NA` hors
  forêt) ou `NULL`.

## Value

Le sous-tableau de `cells`.

## Examples

``` r
m <- terra::rast(nrows = 2, ncols = 2, vals = c(1, NA, 1, NA))
names(m) <- "foret"
learning_cells(data.frame(cell = 1:4, trophic = 1:4), m)
#>   cell trophic
#> 1    1       1
#> 3    3       3
```
