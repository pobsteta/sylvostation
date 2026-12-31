# Comparer la station à CarHab par unité

Applique la règle de `docs/regle-carhab-par-unite.md`. CarHab est une
prédiction : rien n'est calé ni corrigé sur lui.

## Usage

``` r
compare_station_carhab(
  gradients,
  carhab,
  unites,
  reference,
  methode_hydrique = "stress",
  ph = NULL
)
```

## Arguments

- gradients:

  `SpatRaster` en EPSG:2154 à bandes `trophic` et `hydric`.

- carhab:

  Polygones CarHab (`acidite_edaphique`, `humidite_edaphique`).

- unites:

  Polygones des unités (`sf`).

- reference:

  Placettes de la région classées par la chaîne
  ([`greco_plot_values()`](https://pobsteta.github.io/sylvostation/reference/greco_plot_values.md))
  : colonnes `hydric` et `ph` (pH prédit hors sac), ou `NULL`.

- methode_hydrique:

  `"repli_ru"` rend l'eau non comparable.

- ph:

  `SpatRaster` à bande `ph` (`ph_azote.tif` : indice de pH donné par les
  plantes, pas un pH mesuré) ; `NULL` (carte pH non livrée) : acidité «
  pas comparable ».

## Value

Liste : `unites` (`sf` : les colonnes de l'appelant, `rang_unite`, un
verdict par axe ; une colonne `fid`, `geom` ou de même nom (casse
ignorée) qu'une autre reçoit le suffixe `_appelant`) et `desaccords`.

## Examples

``` r
if (FALSE) { # \dontrun{
compare_station_carhab(gradients, polys, unites, reference, ph = terra::rast("ph_azote.tif"))
} # }
```
