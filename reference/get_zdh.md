# Zones à dominante humide (ZDH CIGAL) sur une emprise

Lit la couche `ms:L_CIGAL_ZDH_068` (DDT 68 / CIGAL, Licence Ouverte 2.0,
1/10 000, images de 2001 à 2008 ; docs/referentiels.md, par. 43.3) par
le WFS 2.0.0 (sortie GML seule, pagination `STARTINDEX`, `BBOX` en
`urn:ogc:def:crs:EPSG::2154`, x = est, y = nord), ou dans un fichier.
Seules les classes utiles à la règle azonale sont gardées : `1.1`
(forêts et fourrés humides) et `3.1` (tourbières à sphaignes). La couche
ne couvre que l'Alsace et les parcs des Vosges du Nord et des Ballons
des Vosges (couverture du 067 et de D12 : à vérifier).

## Usage

``` r
get_zdh(
  emprise,
  source = c("wfs", "file"),
  path = NULL,
  classes = c("1.1", "3.1"),
  taille_page = 500L,
  cache_dir = NULL
)
```

## Arguments

- emprise:

  `sf`/`sfc`, `bbox` ou `c(xmin, ymin, xmax, ymax)` en EPSG:2154.

- source:

  `"wfs"` (réseau) ou `"file"` (lit `path`, par exemple l'extrait de
  `inst/extdata`).

- path:

  Fichier (GeoPackage, GML...) si `source = "file"`.

- classes:

  Classes `CODE_CLASS` gardées.

- taille_page:

  Nombre d'objets par page du WFS.

- cache_dir:

  Dossier de cache (`data/cache/zdh`) : la couche lue par le WFS y est
  écrite ; si le WFS échoue, elle est relue ici avec un avertissement.
  `NULL` : pas de cache.

## Value

Un `sf` (EPSG:2154) : `ID`, `CODE_CLASS`, `CLASS_N3`, `SURF` (m²),
géométrie ; vide si rien ne recoupe l'emprise, avec alors l'attribut
`hors_couverture = TRUE` (hors Alsace).

## Examples

``` r
z <- get_zdh(c(xmin = 1007000, ymin = 6790000, xmax = 1022000, ymax = 6805000), source = "file",
             path = system.file("extdata", "zdh_cigal_emprise_test.gpkg", package = "sylvostation"))
table(z$CODE_CLASS)
#> 
#> 1.1 
#> 267 
```
