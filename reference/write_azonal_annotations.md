# Écrire les annotations azonales dans `types.gpkg`

Ajoute au GeoPackage de la carte des types la couche `annotations` :
polygones (EPSG:2154) des cellules annotées, avec le code `annotation`
(somme des bits de
[`azonal_families()`](https://pobsteta.github.io/sylvostation/reference/azonal_families.md))
et le texte de chaque annotation. Fonction d'écriture : modifie le
fichier en place.

## Usage

``` r
write_azonal_annotations(path, annotation)
```

## Arguments

- path:

  Chemin de `types.gpkg` (existant).

- annotation:

  `SpatRaster`
  d'[`apply_azonal()`](https://pobsteta.github.io/sylvostation/reference/apply_azonal.md).

## Value

`path`, de façon invisible.

## Examples

``` r
if (FALSE) { # \dontrun{
write_azonal_annotations("types.gpkg", azonal$annotation)
} # }
```
