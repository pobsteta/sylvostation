# Appliquer la règle azonale à la carte des types

Priorité (règle de Pascal, journal du 2026-11-22), cellule par cellule
et **seulement sous forêt** (cellules non vides de `type_map`) : (1)
`tourbeuse` prend le pas ; (2) `alluviale` prend le pas sur le type ;
(3) sinon le type est gardé et reçoit des **annotations**
(`terrasse_cone`, `foret_humide`, `eboulis`, qui peuvent se cumuler).
Une classe n'entre dans la légende que si une couche en contient sous
forêt (la tourbe est vide en D11 : le rapport le dit). Les modèles,
gradients, seuils et fusions des types zonaux ne changent pas : les
cellules azonales sont retirées du type, pas les seuils.

## Usage

``` r
apply_azonal(type_map, layers, type_legend = NULL)
```

## Arguments

- type_map:

  Liste de
  [`type_raster()`](https://pobsteta.github.io/sylvostation/reference/type_raster.md)
  (`raster`, `legend`).

- layers:

  `SpatRaster`
  d'[`azonal_layers()`](https://pobsteta.github.io/sylvostation/reference/azonal_layers.md)
  sur la même grille.

- type_legend:

  Légende des types
  ([`real_type_legend()`](https://pobsteta.github.io/sylvostation/reference/real_type_legend.md),
  `id`, `type`, `azonal`...) ; à défaut `type_map$legend` avec
  `azonal = FALSE`.

## Value

Une liste : `raster` (codes de types, plus un code par classe azonale
présente), `legend` (la légende + les classes azonales, `azonal = TRUE`,
colonne `annotation`), `annotation` (`SpatRaster` entier : 0 = aucune,
sinon somme des `bit` de
[`azonal_families()`](https://pobsteta.github.io/sylvostation/reference/azonal_families.md)
; `NA` hors forêt) et `surfaces` (une ligne par famille : surface dans
l'emprise et sous forêt).

## Examples

``` r
tpl <- terra::rast(nrows = 2, ncols = 2, xmin = 1007000, xmax = 1007040, ymin = 6790000,
                   ymax = 6790040, crs = "EPSG:2154", vals = 1)
tm <- type_raster(tpl, 1:4, c("a", "a", "b", "b"))
ly <- c(tpl * 0, tpl * 0, tpl * 0, tpl * 0, tpl * 0)
names(ly) <- azonal_families()$code
ly[["alluviale"]][1] <- 1
apply_azonal(tm, ly)$legend
#>   id      type azonal      libelle_court
#> 1  1         a  FALSE               <NA>
#> 2  2         b  FALSE               <NA>
#> 3  3 alluviale   TRUE alluviale · azonal
#>                                                                                              libelle_long
#> 1                                                                                                    <NA>
#> 2                                                                                                    <NA>
#> 3 alluviale (fond de vallée actif, BD Charm-50) · station azonale, prend le pas sur le type des gradients
#>                                                                     libelle_statut
#> 1                                                                             <NA>
#> 2                                                                             <NA>
#> 3 règle azonale du 2026-11-22 ; polygones 1/50 000 (BD Charm-50) et 1/10 000 (ZDH)
#>                                      annotation
#> 1                                          <NA>
#> 2                                          <NA>
#> 3 alluviale (fond de vallée actif, BD Charm-50)
```
