# Seuils provisoires de discrétisation des gradients

Calcule, pour chaque gradient, des seuils par **quantiles** (classes de
même effectif). Ces seuils sont **provisoires** : ils ne sont pas
écologiquement lisibles et doivent être remplacés par des seuils fixés
avec Pascal avant le gel de la phase 1 (SER vosgiennes). L'objet renvoyé
porte l'attribut `provisoire = TRUE`.

## Usage

``` r
default_thresholds(
  gradients,
  n_classes = c(trophic = 4L, hydric = 4L, bioclim = 4L)
)
```

## Arguments

- gradients:

  Tableau de gradients (colonnes numériques).

- n_classes:

  Vecteur nommé : nombre de classes par gradient. Les noms sont ceux des
  colonnes de `gradients`. Défaut : 4 classes par gradient (mission 048,
  décision de Pascal du 2026-11-21).

## Value

Une liste nommée de vecteurs de seuils croissants (une classe de plus
que de seuils), avec l'attribut `provisoire = TRUE` et les attributs
`source` et `n` (vecteurs nommés : d'où viennent les seuils, sur combien
de lignes), lus par
[`thresholds_table()`](https://pobsteta.github.io/sylvostation/reference/thresholds_table.md).
Ces seuils sont ceux de la **démonstration** : quantiles des cellules de
l'emprise ; en mode réel, voir
[`greco_thresholds()`](https://pobsteta.github.io/sylvostation/reference/greco_thresholds.md).

## Examples

``` r
set.seed(1)
g <- data.frame(trophic = rnorm(100), hydric = rnorm(100), bioclim = rnorm(100))
default_thresholds(g)
#> $trophic
#> [1] -0.4942425  0.1139092  0.6915454
#> 
#> $hydric
#> [1] -0.6510460 -0.1772172  0.5008969
#> 
#> $bioclim
#> [1] -0.455148476 -0.001606084  0.698490772
#> 
#> attr(,"provisoire")
#> [1] TRUE
#> attr(,"source")
#>                               trophic                                hydric 
#> "quantiles des cellules de l'emprise" "quantiles des cellules de l'emprise" 
#>                               bioclim 
#> "quantiles des cellules de l'emprise" 
#> attr(,"n")
#> trophic  hydric bioclim 
#>     100     100     100 
```
