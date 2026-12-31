# Écrire ph_azote.tif et sa validation

Bande `ph` : indice de pH donné par les plantes, pas un pH mesuré ;
bande `azote` : indice des plantes. Sans unité.

## Usage

``` r
write_ph_azote(maps, validation, dossier)
```

## Arguments

- maps:

  Liste nommée de `SpatRaster`.

- validation:

  Table de
  [`fit_ph_azote()`](https://pobsteta.github.io/sylvostation/reference/fit_ph_azote.md).

- dossier:

  Dossier de sortie.

## Value

Chemins écrits.

## Details

Écrit ph_azote.tif (axes livrés seulement ; l'ancien est retiré s'il n'y
en a plus) et la validation de chaque axe. `maps` : liste nommée de
SpatRaster.
