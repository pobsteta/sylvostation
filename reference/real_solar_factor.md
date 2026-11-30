# Facteur de rayonnement `k` sur un MNT élargi, découpé sur la grille

[`solar_factor()`](https://pobsteta.github.io/sylvostation/reference/solar_factor.md)
sur `dem_large`
([`real_dem_margin()`](https://pobsteta.github.io/sylvostation/reference/real_dem_margin.md))
puis découpe sur `grid` : les cellules du bord de l'emprise ont un `k`
fini (la fenêtre de pente voit le terrain au-delà). Un trou interne du
MNT laisse des `NA` : ils sont gardés, jamais comblés. Les attributs de
[`solar_factor()`](https://pobsteta.github.io/sylvostation/reference/solar_factor.md)
(`methode`, `repli`, `parametres`) sont conservés.

## Usage

``` r
real_solar_factor(dem_large, grid, ...)
```

## Arguments

- dem_large:

  `SpatRaster` de
  [`real_dem_margin()`](https://pobsteta.github.io/sylvostation/reference/real_dem_margin.md).

- grid:

  `SpatRaster` de
  [`real_grid()`](https://pobsteta.github.io/sylvostation/reference/real_grid.md).

- ...:

  Arguments de
  [`solar_factor()`](https://pobsteta.github.io/sylvostation/reference/solar_factor.md).

## Value

`SpatRaster` à 12 couches `k_01` à `k_12` sur `grid`.

## Examples

``` r
if (FALSE) { # \dontrun{
k <- real_solar_factor(real_dem_margin(dtm, grid), grid)
} # }
```
