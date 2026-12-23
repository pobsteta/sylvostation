# IC d'un R² par bootstrap de blocs

Intervalle de confiance du R² de validation croisée spatiale : les
**blocs** carrés de la validation (même côté que
[`spatial_cv()`](https://pobsteta.github.io/sylvostation/reference/spatial_cv.md),
mêmes indices `floor(x / côté)`, `floor(y / côté)`) sont
rééchantillonnés avec remise, et le R² (1 - SCR / SCT, sur les
prédictions hors pli figées) est recalculé à chaque tirage. L'IC est
**conditionnel aux prédictions hors pli** : il rend compte du choix des
blocs, pas de la variabilité de l'ajustement ni de la répartition en
plis. Avec peu de blocs (moins de 20), il est peu fiable.

## Usage

``` r
r2_block_ci(obs, pred, xy, block_m, level = 0.95, n_boot = 1000L, seed = 1L)
```

## Arguments

- obs, pred:

  Valeurs observées et prédites hors pli (mêmes longueurs ; les paires
  non finies sont écartées).

- xy:

  Matrice ou `data.frame` à deux colonnes : x (est) puis y (nord),
  **Lambert-93 (EPSG:2154), en mètres**, une ligne par valeur.

- block_m:

  Côté des blocs (m).

- level:

  Niveau de l'IC bilatéral (0,95).

- n_boot:

  Nombre de tirages (1 000).

- seed:

  Graine (l'état du générateur de l'appelant est restitué).

## Value

Un vecteur nommé `c(bas, haut)`, ou `c(NA, NA)` si moins de deux blocs.

## Examples

``` r
set.seed(1)
xy <- cbind(runif(200, 1007000, 1030000), runif(200, 6790000, 6810000))
o <- rnorm(200)
r2_block_ci(o, o + rnorm(200, sd = 0.7), xy, block_m = 4000, n_boot = 200)
#>       bas      haut 
#> 0.3044680 0.5525369 
```
