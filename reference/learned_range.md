# Étendue apprise des gradients (domaine d'apprentissage)

Minimum et maximum de chaque gradient sur les cellules du **masque
d'apprentissage** (mission 201, ADR 0009). Sert à reconnaître les
cellules du masque d'application dont un gradient sort de ce qui a servi
à fixer les seuils.

## Usage

``` r
learned_range(gradients, grad = NULL)
```

## Arguments

- gradients:

  Tableau de gradients des cellules du masque d'apprentissage.

- grad:

  Noms des gradients (défaut : tous les gradients numériques).

## Value

Une matrice `2 x n` (lignes `min`, `max`), colonnes nommées par
gradient.

## Examples

``` r
learned_range(data.frame(trophic = c(1, 3), hydric = c(-1, 2)))
#>     trophic hydric
#> min       1     -1
#> max       3      2
```
