# Cartes du pH et de l'azote

Bande `ph` : indice de pH donné par les plantes, pas un pH mesuré (sans
unité).

## Usage

``` r
predict_ph_azote(modeles, predictors, geol_dom, geol_sf, grid, radius = 700)
```

## Arguments

- modeles:

  Résultat de
  [`fit_ph_azote()`](https://pobsteta.github.io/sylvostation/reference/fit_ph_azote.md).

- predictors, geol_dom, geol_sf, grid, radius:

  Couches de la chaîne.

## Value

Liste nommée de `SpatRaster` (axes livrés).

## Details

Cartes des seuls axes livrables, sur les prédicteurs du trophique
(lithologie et formation réencodées par la réponse de l'axe).
