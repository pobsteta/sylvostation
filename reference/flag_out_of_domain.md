# Signaler les cellules hors du domaine d'apprentissage

Une cellule est **extrapolée** si au moins un de ses gradients est hors
de l'étendue apprise
([`learned_range()`](https://pobsteta.github.io/sylvostation/reference/learned_range.md)).
Elle reçoit quand même son type par les seuils : elle est seulement
signalée, jamais comblée ni retirée.

## Usage

``` r
flag_out_of_domain(gradients, domaine)
```

## Arguments

- gradients:

  Tableau de gradients des cellules à qualifier.

- domaine:

  Étendue apprise (sortie de
  [`learned_range()`](https://pobsteta.github.io/sylvostation/reference/learned_range.md)).

## Value

Un `data.frame` : une colonne logique `hors_<gradient>` par gradient du
domaine et `extrapole` (au moins un gradient hors de l'étendue). Une
valeur manquante donne `NA` pour son gradient et ne compte pas dans
`extrapole`.

## Examples

``` r
d <- learned_range(data.frame(trophic = c(1, 3)))
flag_out_of_domain(data.frame(trophic = c(0, 2, 4)), d)
#>   hors_trophic extrapole
#> 1         TRUE      TRUE
#> 2        FALSE     FALSE
#> 3         TRUE      TRUE
```
