# Écrire le contour des mailles SAFRAN (GeoPackage)

Écrit `<out_dir>/<ser_code>/safran_mailles.gpkg` (couche
`safran_mailles`, EPSG:2154), lu par le rapport pour tracer le contour.
Fonction d'écriture : seul effet de bord.

## Usage

``` r
write_safran_mailles(mailles, out_dir, ser_code)
```

## Arguments

- mailles:

  `sf` de
  [`safran_cell_polygons()`](https://pobsteta.github.io/sylvostation/reference/safran_cell_polygons.md)
  ou de
  [`safran_cells_touching()`](https://pobsteta.github.io/sylvostation/reference/safran_cells_touching.md).

- out_dir, ser_code:

  Dossier de sortie et code de la SER.

## Value

Le chemin du fichier (invisible).

## Examples

``` r
s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv",
                              package = "sylvostation"))
write_safran_mailles(safran_cell_polygons(s), tempdir(), "D11")
```
