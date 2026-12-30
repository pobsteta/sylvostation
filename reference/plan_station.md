# Ce que demandera la station d'une forêt, avant de calculer

Sylvoécorégion, dalles LiDAR HD et place, données nationales déjà en
cache, place libre. Un contour hors de France, sans forêt (BD Forêt V2)
ou sans LiDAR HD donne un `statut` et un `message`, pas une erreur. Rien
n'est écrit dans `dossier` ; les couches téléchargées vont dans `cache`.

## Usage

``` r
plan_station(contour, dossier, cache, sources = NULL)
```

## Arguments

- contour:

  Objet `sf`/`sfc` ou fichier vectoriel, dans tout système de
  coordonnées.

- dossier:

  Dossier de travail de cette forêt.

- cache:

  Dossier de cache partagé entre les forêts.

- sources:

  Fonctions d'accès aux données (pour les tests) ; `NULL` = les services
  réels.

## Value

Une liste : `statut` (`"ok"`, `"dossier_occupe"` (un autre projet
`targets` y est), `"contour_illisible"`, `"hors_france"`,
`"sans_foret"`, `"sans_lidar"`, `"service_indisponible"`), `message`,
puis si `"ok"` : `contour`, `foret` (EPSG:2154), `ser`, `ser_parts`,
`plusieurs_ser`, `ser_essayee`, `dalles`, `n_dalles`, `part_lidar` (part
du contour couverte par les dalles), `place_estimee_mo` (dalles) et
`place_donnees_mo` (données nationales absentes du cache), estimations,
`place_libre_mo`, `place_insuffisante` (avec avertissement),
`donnees_en_cache`, `departements`.

## Examples

``` r
if (FALSE) { # \dontrun{
plan_station("foret.gpkg", "travail", "cache")
} # }
```
