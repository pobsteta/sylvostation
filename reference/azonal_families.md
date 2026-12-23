# Familles azonales : classes de la carte et annotations

Table de la regle azonale (decisions de Pascal, journal du 2026-11-22).
Deux familles sont des **classes** qui prennent le pas sur le type de la
cellule (`alluviale`, `tourbeuse`) ; trois sont des **annotations** : le
type est garde, un motif (hachures) le signale (`terrasse_cone`,
`foret_humide`, `eboulis`).

## Usage

``` r
azonal_families()
```

## Value

Un `data.frame` : `code`, `role` (`classe` ou `annotation`), `bit`
(valeur de l'annotation dans la couche des annotations, `NA` pour une
classe), `libelle`, `motif` (trame de l'annotation sur la carte),
`source`.

## Examples

``` r
azonal_families()[, c("code", "role", "bit")]
#>            code       role bit
#> 1     alluviale     classe  NA
#> 2     tourbeuse     classe  NA
#> 3 terrasse_cone annotation   1
#> 4  foret_humide annotation   2
#> 5       eboulis annotation   4
```
