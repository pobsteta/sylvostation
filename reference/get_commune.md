# Contour d'une commune (Admin Express)

Lit le contour de la commune de code INSEE `insee` dans la couche
`ADMINEXPRESS-COG.LATEST:commune` de la Géoplateforme (WFS, `CQL_FILTER`
sur `code_insee`, sortie en EPSG:2154 ; voir `docs/referentiels.md`, §
42). Le code INSEE n'est jamais déduit du nom : il est vérifié dans la
source (le champ `code_insee` de l'entité renvoyée doit être le code
demandé, sinon la fonction s'arrête). Le téléchargement est gardé dans
`data_dir` et réutilisé.

## Usage

``` r
get_commune(
  insee,
  source = c("wfs", "file"),
  path = NULL,
  data_dir = "data",
  layer = NULL
)
```

## Arguments

- insee:

  Code INSEE à cinq caractères (par exemple `"21200"` ; `"2A004"` en
  Corse).

- source:

  `"wfs"` (réseau, avec cache dans `data_dir`) ou `"file"` (lit `path`,
  pour les tests et le mode hors ligne).

- path:

  Fichier (GeoPackage, GeoJSON) de la couche des communes si
  `source = "file"`.

- data_dir:

  Dossier de cache du téléchargement.

- layer:

  Couche à lire dans `path` (mission 195 : couche `aoi` d'une emprise
  fournie en fichier, colonnes `commune_code` et `commune_nom` acceptées
  à la place de `code_insee` et `nom_officiel`). `NULL` : couche par
  défaut.

## Value

Un `sf` d'une ligne (`insee`, `nom`, `population`,
`surface_cadastrale_ha`, contour **sans tampon**) en EPSG:2154.

## Examples

``` r
f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
if (nzchar(f)) get_commune("21200", source = "file", path = f)$nom
#> [1] "Couchey"
```
