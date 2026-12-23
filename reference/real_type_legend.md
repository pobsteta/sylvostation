# Légende des types du mode réel

Ajoute à la légende de
[`type_raster()`](https://pobsteta.github.io/sylvostation/reference/type_raster.md)
la colonne logique `azonal`. Les types issus des gradients sont
`azonal = FALSE` ; les classes azonales (alluviale, tourbeuse) sont
ajoutées ensuite par
[`apply_azonal()`](https://pobsteta.github.io/sylvostation/reference/apply_azonal.md)
(mission 055). Tout type de moins de 1 % est fusionné par
[`merge_rare()`](https://pobsteta.github.io/sylvostation/reference/merge_rare.md)
avant ce retrait.

## Usage

``` r
real_type_legend(legend, labels = NULL)
```

## Arguments

- legend:

  `data.frame` (`id`, `type`).

- labels:

  Libellés de
  [`type_labels()`](https://pobsteta.github.io/sylvostation/reference/type_labels.md)
  (`type`, `libelle_court`, `libelle_long`, `libelle_statut`), joints
  par `type` ; `NULL` : sans libellé.

## Value

`legend` avec `azonal` et, si `labels` est donné, les colonnes de
libellé.

## Examples

``` r
real_type_legend(data.frame(id = 1:2, type = c("T1-H1-B1", "T2-H1-B1")))
#>   id     type azonal
#> 1  1 T1-H1-B1  FALSE
#> 2  2 T2-H1-B1  FALSE
```
