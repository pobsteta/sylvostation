# Table des seuils de la typologie

Met en table les bornes de
[`default_thresholds()`](https://pobsteta.github.io/sylvostation/reference/default_thresholds.md)
ou
[`greco_thresholds()`](https://pobsteta.github.io/sylvostation/reference/greco_thresholds.md),
avec leur source et le nombre de lignes sur lesquelles elles sont
calculées : c'est la sortie `seuils_types.csv`, qui dit d'où viennent
les bornes.

## Usage

``` r
thresholds_table(thresholds)
```

## Arguments

- thresholds:

  Seuils (liste nommée avec attributs `source` et `n`).

## Value

Un `data.frame` : `gradient`, `n_classes`, `bornes` (valeurs séparées
par `" | "`, 6 chiffres significatifs), `source`, `n_placettes` (nombre
de lignes : placettes ou cellules selon la source, dite dans `source`).

## Examples

``` r
thresholds_table(default_thresholds(data.frame(trophic = 1:100, hydric = 1:100,
                                               bioclim = 1:100)))
#>   gradient n_classes                bornes                              source
#> 1  trophic         4 25.75 | 50.50 | 75.25 quantiles des cellules de l'emprise
#> 2   hydric         4 25.75 | 50.50 | 75.25 quantiles des cellules de l'emprise
#> 3  bioclim         4 25.75 | 50.50 | 75.25 quantiles des cellules de l'emprise
#>   n_placettes
#> 1         100
#> 2         100
#> 3         100
```
