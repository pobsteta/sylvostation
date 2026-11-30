# Sylvoécorégion déduite du contour d'une commune

Recoupe le contour de la commune avec la couche des SER de l'IGN
(`docs/referentiels.md`, § 1) et retient la SER qui couvre la plus
grande part du contour. Un contour à cheval sur plusieurs SER est
**signalé** (avertissement et `multiple = TRUE`) ; la SER retenue est
alors la plus couverte, et la répartition est rendue dans `parts`. La
SER n'est jamais saisie à la main.

## Usage

``` r
deduce_ser(
  commune,
  source = c("download", "file"),
  path = NULL,
  data_dir = "data",
  min_part = 0.01
)
```

## Arguments

- commune:

  `sf` de
  [`get_commune()`](https://pobsteta.github.io/sylvostation/reference/get_commune.md)
  (contour sans tampon, EPSG:2154).

- source:

  `"download"` (télécharge ou réutilise le fichier de `data_dir`) ou
  `"file"` (lit `path`).

- path:

  Chemin d'un `.zip`, `.shp` ou `.gpkg` de SER (obligatoire si
  `source = "file"`).

- data_dir:

  Dossier de cache du téléchargement.

- min_part:

  Part minimale (0 à 1) du contour pour compter une SER dans le
  signalement : en dessous, un recouvrement est un artefact de
  géométrie. **Valeur provisoire (1 %), sans source, à vérifier.**

## Value

Une liste : `code` et `nom` de la SER retenue, `parts` (`data.frame` :
`codeser`, `NomSER`, `surface_ha`, `part`, triée par part décroissante),
`hors_ser` (part du contour hors de toute SER), `multiple` (`TRUE` si au
moins deux SER dépassent `min_part`).

## Examples

``` r
f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
s <- system.file("extdata", "ser_couchey_extrait.gpkg", package = "sylvostation")
if (nzchar(f) && nzchar(s)) {
  suppressWarnings(deduce_ser(get_commune("21200", source = "file", path = f),
                              source = "file", path = s)$code)
}
#> [1] "C20"
```
