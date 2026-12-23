# Discrétiser les gradients en classes et former les types

Pour chaque gradient, attribue une classe (1 = valeurs les plus basses)
selon des seuils, puis croise les classes : la combinaison est le
**type** (par exemple `T2-H1-B1`, préfixe = initiale du gradient). Une
valeur égale à un seuil tombe dans la classe supérieure. Une valeur
manquante donne une classe et un type `NA`.

## Usage

``` r
discretise(
  gradients,
  thresholds = default_thresholds(gradients),
  classes = NULL
)
```

## Arguments

- gradients:

  Tableau de gradients (colonnes numériques) ; un `sf` est accepté (la
  géométrie est ignorée).

- thresholds:

  Liste nommée de seuils par gradient (voir
  [`default_thresholds()`](https://pobsteta.github.io/sylvostation/reference/default_thresholds.md)).
  Défaut : seuils **provisoires** par quantiles.

- classes:

  `NULL` ou liste nommée de classes imposées (entiers, une par ligne)
  pour certains gradients, qui remplacent la classe tirée du seuil
  (mission 056 : classe hydrique la plus probable de
  [`class_probabilities()`](https://pobsteta.github.io/sylvostation/reference/class_probabilities.md),
  dont la valeur n'est pas celle du gradient continu). Le gradient doit
  aussi figurer dans `thresholds` (nombre de classes).

## Value

Un `data.frame` de même nombre de lignes que `gradients` : une colonne
entière `<gradient>_cl` par gradient seuillé et une colonne `type`
(caractère). Attributs : `thresholds`, `provisoire` (`TRUE` si les
seuils le sont) et `synthetic` (hérité de `gradients`).

## Examples

``` r
set.seed(1)
g <- data.frame(trophic = rnorm(200), hydric = rnorm(200), bioclim = rnorm(200))
head(discretise(g))
#>   trophic_cl hydric_cl bioclim_cl     type
#> 1          1         3          4 T1-H3-B4
#> 2          3         4          4 T3-H4-B4
#> 3          1         4          2 T1-H4-B2
#> 4          4         2          2 T4-H2-B2
#> 5          3         1          2 T3-H1-B2
#> 6          1         4          2 T1-H4-B2
```
