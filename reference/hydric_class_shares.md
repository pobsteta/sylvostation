# Parts de surface des classes hydriques, en probabilités et en classe la plus probable

Mission 056. Pour les cellules typées : part de chaque classe H en
espérance des probabilités, en classe la plus probable, fiabilité
moyenne des cellules de la classe, et parts des placettes (de la GRECO ;
de l'emprise) classées avec les mêmes bornes. Les placettes de la GRECO
valent 25 % par classe par construction (les bornes en sont les
quartiles).

## Usage

``` r
hydric_class_shares(proba, cells, bornes, plac_greco, plac_emprise)
```

## Arguments

- proba:

  `SpatRaster` de
  [`class_probabilities()`](https://pobsteta.github.io/sylvostation/reference/class_probabilities.md).

- cells:

  Numéros de cellule typée de `proba`.

- bornes:

  Bornes hydriques (`thresholds$hydric`).

- plac_greco, plac_emprise:

  Gradient hydrique (-Istress) des placettes de la GRECO, puis de celles
  de l'emprise (`NA` écartés).

## Value

`data.frame` : `classe`, `part_esperance`, `part_plus_probable`,
`part_placettes_greco`, `part_placettes_emprise`, `fiabilite_moyenne`,
`n_cellules`, `n_placettes_emprise`.

## Examples

``` r
p <- class_probabilities(matrix(c(-40, -40, -12, -5), 2, 2), c(-31.01, -18.29, -9.56))
r <- terra::rast(nrows = 1, ncols = 2, xmin = 0, xmax = 2, ymin = 0, ymax = 1,
                 crs = "EPSG:2154", nlyrs = ncol(p))
terra::values(r) <- as.matrix(p)
names(r) <- names(p)
hydric_class_shares(r, 1:2, c(-31.01, -18.29, -9.56), c(-40, -20, -10, -5), c(-40, -5))
#>   classe part_esperance part_plus_probable part_placettes_greco
#> 1     H1           0.50                  1                 0.25
#> 2     H2           0.00                  0                 0.25
#> 3     H3           0.25                  0                 0.25
#> 4     H4           0.25                  0                 0.25
#>   part_placettes_emprise fiabilite_moyenne n_cellules n_placettes_emprise
#> 1                    0.5               0.5          2                   2
#> 2                    0.0                NA          2                   2
#> 3                    0.0                NA          2                   2
#> 4                    0.5                NA          2                   2
```
