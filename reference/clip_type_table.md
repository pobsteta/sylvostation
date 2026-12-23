# Table des types recalculée sur le polygone de l'emprise

Surfaces (`area_ha`, `part_surface`) comptées sur les seules cellules du
masque ; un type qui n'a aucune cellule dans le polygone est retiré ;
les moyennes des gradients sont celles des cellules du polygone ;
`n_placettes` (placettes IFN, calibration) est inchangé.

## Usage

``` r
clip_type_table(
  type_table,
  type_raster,
  cells,
  cell_types,
  grad,
  masque,
  raster_avant = NULL
)
```

## Arguments

- type_table:

  Table des types du pipeline (`type`, `id`, `area_ha`, `part_surface`,
  gradients, `n_placettes`).

- type_raster:

  `SpatRaster` des identifiants de type (grille complète).

- cells:

  `data.frame` des cellules (`cell` et colonnes de `grad`).

- cell_types:

  Type de chaque ligne de `cells`.

- grad:

  Noms des colonnes de gradient.

- masque:

  `SpatRaster` de
  [`polygon_mask()`](https://pobsteta.github.io/sylvostation/reference/polygon_mask.md)
  ou `NULL`.

- raster_avant:

  `SpatRaster` des identifiants avant le retrait azonal (mission 055) ou
  `NULL` : les surfaces `*_avant_retrait` sont alors recomptées dans le
  polygone.

## Value

La table des types (inchangée si `masque` est `NULL`).

## Examples

``` r
tt <- data.frame(type = c("A", "B"), id = 1:2, area_ha = c(1, 1), part_surface = c(.5, .5))
clip_type_table(tt, terra::rast(nrows = 1, ncols = 2, vals = 1:2), NULL, NULL, character(), NULL)
#>   type id area_ha part_surface
#> 1    A  1       1          0.5
#> 2    B  2       1          0.5
```
