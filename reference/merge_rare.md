# Fusionner les types rares avec le type voisin le plus proche

Un type est **rare** s'il couvre moins de `area_min` de la surface
forestière ou compte moins de `n_min` placettes (1 % et 15 d'après le
brief, valeurs **provisoires** à confirmer). Les types rares sont
fusionnés un à un, le moins étendu d'abord, avec le type le plus proche
(distance euclidienne entre combinaisons de classes, dans l'espace des
colonnes `gradients`) ; en cas d'égalité de distance, le plus étendu.
Les surfaces et effectifs sont recalculés après chaque fusion. Les
stations azonales (alluviales, tourbeuses, éboulis) sont retirées des
types ensuite, hors de cette fonction
([`apply_azonal()`](https://pobsteta.github.io/sylvostation/reference/apply_azonal.md),
mission 055).

## Usage

``` r
merge_rare(
  types,
  area_min = 0.01,
  n_min = 15,
  gradients = NULL,
  area = NULL,
  plots = NULL
)
```

## Arguments

- types:

  Tableau issu de
  [`discretise()`](https://pobsteta.github.io/sylvostation/reference/discretise.md)
  : lignes = unités de surface (par exemple cellules du raster), colonne
  `type` et colonnes de classes.

- area_min:

  Part minimale de surface forestière (0,01 par défaut).

- n_min:

  Nombre minimal de placettes (15 par défaut).

- gradients:

  Noms des colonnes de classes définissant l'espace des distances
  (défaut : toutes les colonnes se terminant par `_cl`).

- area:

  Surface de chaque ligne de `types` (défaut : 1 par ligne, cellules de
  même taille).

- plots:

  Vecteur des types des **placettes** (un élément par placette, par
  exemple le `type` issu de
  [`discretise()`](https://pobsteta.github.io/sylvostation/reference/discretise.md)
  appliqué aux gradients des placettes). Si `NULL`, les lignes de
  `types` sont comptées comme placettes.

## Value

`types` avec `type` mis à jour, la colonne `type_initial` et les
attributs `merges` (table de traçabilité : `etape`, `de`, `vers`,
`distance`, `motif`, `part_surface`, `n_placettes`), `plots` (types des
placettes après fusion, si fournis) et `provisoire = TRUE`.

## Examples

``` r
set.seed(1)
g <- data.frame(trophic = rnorm(500), hydric = rnorm(500), bioclim = rnorm(500))
t <- discretise(g)
attr(merge_rare(t, n_min = 30), "merges")
#>    etape       de     vers distance             motif part_surface n_placettes
#> 1      1 T1-H2-B1 T1-H1-B1 1.000000 surface+placettes        0.008           4
#> 2      2 T2-H1-B3 T2-H2-B3 1.000000 surface+placettes        0.008           4
#> 3      3 T1-H2-B2 T1-H2-B3 1.000000         placettes        0.010           5
#> 4      4 T1-H3-B1 T1-H3-B2 1.000000         placettes        0.010           5
#> 5      5 T2-H3-B3 T2-H2-B3 1.000000         placettes        0.010           5
#> 6      6 T2-H4-B1 T1-H4-B1 1.000000         placettes        0.010           5
#> 7      7 T3-H1-B1 T3-H1-B2 1.000000         placettes        0.010           5
#> 8      8 T4-H3-B2 T4-H3-B3 1.000000         placettes        0.010           5
#> 9      9 T4-H3-B4 T4-H3-B3 1.000000         placettes        0.010           5
#> 10    10 T4-H4-B4 T3-H4-B4 1.000000         placettes        0.010           5
#> 11    11 T1-H1-B4 T1-H2-B4 1.000000         placettes        0.012           6
#> 12    12 T2-H1-B2 T3-H1-B2 1.000000         placettes        0.012           6
#> 13    13 T2-H2-B2 T2-H2-B3 1.000000         placettes        0.012           6
#> 14    14 T3-H1-B3 T3-H1-B2 1.000000         placettes        0.012           6
#> 15    15 T3-H2-B3 T2-H2-B3 1.000000         placettes        0.012           6
#> 16    16 T3-H2-B4 T3-H1-B4 1.000000         placettes        0.012           6
#> 17    17 T4-H1-B1 T4-H1-B2 1.000000         placettes        0.012           6
#> 18    18 T4-H2-B2 T4-H1-B2 1.000000         placettes        0.012           6
#> 19    19 T4-H4-B3 T4-H3-B3 1.000000         placettes        0.012           6
#> 20    20 T1-H3-B3 T1-H2-B3 1.000000         placettes        0.014           7
#> 21    21 T1-H3-B4 T1-H2-B4 1.000000         placettes        0.014           7
#> 22    22 T1-H4-B2 T1-H3-B2 1.000000         placettes        0.014           7
#> 23    23 T1-H4-B3 T1-H4-B4 1.000000         placettes        0.014           7
#> 24    24 T2-H3-B4 T2-H2-B4 1.000000         placettes        0.014           7
#> 25    25 T2-H4-B3 T2-H4-B2 1.000000         placettes        0.014           7
#> 26    26 T3-H2-B2 T3-H1-B2 1.000000         placettes        0.014           7
#> 27    27 T3-H3-B1 T3-H4-B1 1.000000         placettes        0.014           7
#> 28    28 T3-H3-B2 T2-H3-B2 1.000000         placettes        0.014           7
#> 29    29 T3-H4-B2 T3-H4-B1 1.000000         placettes        0.014           7
#> 30    30 T4-H1-B4 T3-H1-B4 1.000000         placettes        0.014           7
#> 31    31 T4-H2-B4 T4-H2-B3 1.000000         placettes        0.014           7
#> 32    32 T4-H4-B2 T4-H4-B1 1.000000         placettes        0.014           7
#> 33    33 T1-H1-B2 T1-H1-B1 1.000000         placettes        0.016           8
#> 34    34 T1-H1-B3 T1-H2-B3 1.000000         placettes        0.016           8
#> 35    35 T2-H1-B1 T1-H1-B1 1.000000         placettes        0.016           8
#> 36    36 T2-H2-B1 T2-H3-B1 1.000000         placettes        0.016           8
#> 37    37 T2-H4-B4 T1-H4-B4 1.000000         placettes        0.016           8
#> 38    38 T3-H2-B1 T4-H2-B1 1.000000         placettes        0.016           8
#> 39    39 T3-H3-B3 T4-H3-B3 1.000000         placettes        0.016           8
#> 40    40 T2-H1-B4 T3-H1-B4 1.000000         placettes        0.018           9
#> 41    41 T3-H3-B4 T3-H4-B4 1.000000         placettes        0.018           9
#> 42    42 T3-H4-B3 T3-H4-B4 1.000000         placettes        0.018           9
#> 43    43 T4-H1-B3 T4-H1-B2 1.000000         placettes        0.018           9
#> 44    44 T4-H3-B1 T4-H2-B1 1.000000         placettes        0.018           9
#> 45    45 T1-H4-B1 T1-H3-B2 1.414214         placettes        0.032          16
#> 46    46 T2-H4-B2 T2-H3-B2 1.000000         placettes        0.032          16
#> 47    47 T2-H2-B4 T2-H2-B3 1.000000         placettes        0.034          17
#> 48    48 T4-H2-B3 T4-H3-B3 1.000000         placettes        0.034          17
#> 49    49 T4-H4-B1 T3-H4-B1 1.000000         placettes        0.034          17
#> 50    50 T2-H3-B1 T2-H3-B2 1.000000         placettes        0.036          18
#> 51    51 T1-H4-B4 T3-H4-B4 2.000000         placettes        0.046          23
#> 52    52 T1-H2-B4 T1-H2-B3 1.000000         placettes        0.048          24
#> 53    53 T4-H2-B1 T4-H1-B2 1.414214         placettes        0.052          26
#> 54    54 T1-H1-B1 T1-H2-B3 2.236068         placettes        0.058          29
```
