# Loi de la réserve utile apprise : décalages des quantiles des résidus de validation croisée

Mission 056 (décision de Pascal du 2026-11-22). La RU apprise
([`fit_gradient()`](https://pobsteta.github.io/sylvostation/reference/fit_gradient.md))
n'a pas de compétence locale (r = 0,05 aux placettes de l'emprise) : la
carte hydrique ne doit pas la présenter comme un nombre. Sa **loi** en
chaque cellule est la prédiction plus les résidus de validation croisée
spatiale par blocs
([`spatial_cv()`](https://pobsteta.github.io/sylvostation/reference/spatial_cv.md),
résidu = observé - prédit hors bloc). Ces résidus sont ceux de placettes
localisées à 700 m près : ils contiennent l'incertitude de la RU à
l'échelle de la cellule, sans variable fine.

## Usage

``` r
ru_residual_law(cv, k = 19L, niveau = 0.8)
```

## Arguments

- cv:

  Résultat de
  [`spatial_cv()`](https://pobsteta.github.io/sylvostation/reference/spatial_cv.md)
  (éléments `predictions` avec `observe`, `predit`, et `plis`).

- k:

  Nombre de quantiles (19 par défaut) : niveaux au milieu de `k`
  tranches de même probabilité, `(j - 0,5) / k`. Avec `k` impair, le
  niveau 0,5 en fait partie.

- niveau:

  Niveau de l'intervalle dont on mesure le calage (0,8).

## Value

Une liste : `k`, `probs`, `decalages` (mm, croissants), `n`,
`ecart_type_mm`, `biais_mm`, `niveau`, `calage` (`data.frame` : `pli`,
`n`, `couverture`), `couverture` (part des placettes dans l'intervalle à
`niveau`, tous plis), `largeur_moyenne_mm`, `statut`.

## Details

La loi est la même partout (écart constant), choisie contre trois
variantes mesurées en validation croisée par blocs sur la GRECO D
(calage de l'intervalle à 80 %, sans fuite : les quantiles viennent des
résidus des autres plis) : résidus par lithologie, résidus normalisés
par l'écart-type de la forêt, forêt de quantiles (`ranger`, `quantreg`).
Toutes calent à 78-80 % ; la plus simple, qui ne coûte rien à la carte,
est retenue.

## Examples

``` r
set.seed(1)
cv <- list(predictions = data.frame(observe = rnorm(200, 100, 50), predit = 100,
                                    sd = 1, pli = rep(1:5, 40)),
           plis = rep(1:5, 40))
ru_residual_law(cv, k = 9)$couverture
#> [1] 0.785
```
