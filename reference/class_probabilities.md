# Probabilité de chaque classe hydrique par cellule

Mission 056. L'indice -Istress croît avec la RU (BILJOU, à climat donné)
: l'Istress calculé pour `k` quantiles équiprobables de la RU
([`ru_residual_law()`](https://pobsteta.github.io/sylvostation/reference/ru_residual_law.md),
[`hydric_stress_grid()`](https://pobsteta.github.io/sylvostation/reference/hydric_stress_grid.md))
donne directement la loi du gradient hydrique de la cellule. La
probabilité d'une classe est la part des `k` quantiles qui y tombent
(bornes GRECO du pipeline ; une valeur égale à une borne tombe dans la
classe supérieure, comme
[`discretise()`](https://pobsteta.github.io/sylvostation/reference/discretise.md)).
La somme des probabilités vaut 1.

## Usage

``` r
class_probabilities(
  grad_q,
  bornes,
  prefixe = "H",
  egalite = c("seche", "humide", "mediane")
)
```

## Arguments

- grad_q:

  `SpatRaster` à `k` couches (ou matrice cellules x `k`) du gradient
  hydrique (-Istress, plus haut = plus humide) aux quantiles
  équiprobables de la RU.

- bornes:

  Bornes croissantes des classes (`thresholds$hydric`) ;
  `length(bornes) + 1` classes.

- prefixe:

  Préfixe des classes (`"H"`).

- egalite:

  Règle quand plusieurs classes ont la même probabilité maximale
  (mission 056) : `"seche"` (défaut : la plus sèche), `"humide"` (la
  plus humide) ou `"mediane"` (la classe ex aequo la plus proche de
  celle qui contient la RU médiane de la loi, c'est-à-dire du quantile
  central ; à distance égale, la plus sèche). Les probabilités ne
  changent pas.

## Value

Même forme que `grad_q` : `prob_H1`... `prob_Hn`, `classe_h` (classe la
plus probable, selon `egalite`), `fiabilite_h` (probabilité de cette
classe, de 1 / n à 1), `grad_hydrique_classe` (gradient moyen des
quantiles qui tombent dans la classe retenue : toujours dans les bornes
de la classe, donc jamais en contradiction avec elle). `SpatRaster` ou
`data.frame` ; `NA` hors des cellules calculées.

## Examples

``` r
g <- matrix(c(-40, -35, -30, -5, -4, -3), 2, 3, byrow = TRUE)
class_probabilities(g, c(-31.01, -18.29, -9.56))
#>     prob_H1   prob_H2 prob_H3 prob_H4 classe_h fiabilite_h grad_hydrique_classe
#> 1 0.6666667 0.3333333       0       0        1   0.6666667                -37.5
#> 2 0.0000000 0.0000000       0       1        4   1.0000000                 -4.0
```
