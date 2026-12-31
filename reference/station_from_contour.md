# Station d'une forêt à partir de son contour

Fait le plan, prépare le dossier, lance
[`run_station()`](https://pobsteta.github.io/sylvostation/reference/run_station.md)
dans la session courante, puis compare à CarHab. Aucun dépôt cloné n'est
nécessaire. Pour pouvoir arrêter le calcul, l'appeler dans un processus
à part ([`callr::r_bg()`](https://callr.r-lib.org/reference/r_bg.html))
et arrêter ce processus ; un nouvel appel reprend sans refaire les
étapes finies. L'avancement détaillé se lit avec
`station_progress(file.path(dossier, "_targets"))`.

## Usage

``` r
station_from_contour(
  contour,
  dossier,
  cache,
  unites = NULL,
  fichiers = NULL,
  progression = function(etape, detail) message(etape, " : ", detail),
  sources = NULL,
  runner = run_station,
  controle_sols = FALSE
)
```

## Arguments

- contour:

  Objet `sf`/`sfc` ou fichier vectoriel, dans tout système de
  coordonnées.

- dossier:

  Dossier de travail de cette forêt.

- cache:

  Dossier de cache partagé entre les forêts.

- unites:

  Polygones facultatifs de la comparaison à CarHab (`sf` ou fichier) ;
  sinon le contour.

- fichiers:

  Dalles LiDAR ou MNT/MHC déjà présents chez l'appelant
  ([`reuse_station_files()`](https://pobsteta.github.io/sylvostation/reference/reuse_station_files.md)).

- progression:

  `function(etape, detail)` appelée à chaque étape (`"plan"`,
  `"preparation"`, `"calcul"`, `"carhab"`, `"fini"`).

- sources:

  Fonctions d'accès aux données (pour les tests) ; `NULL` = les services
  réels.

- runner:

  Fonction de calcul (pour les tests).

- controle_sols:

  Allume le contrôle par la carte des sols d'INRAE
  ([`write_soil_control()`](https://pobsteta.github.io/sylvostation/reference/write_soil_control.md))
  ; éteint par défaut : licence de la couche non trouvée.

## Value

Liste : `statut` et `message` (voir
[`plan_station()`](https://pobsteta.github.io/sylvostation/reference/plan_station.md))
; si `"ok"` : `livrable` (`station-gradients.json`), `type_station`,
`sortie`, `plan`, `fichiers`, `carhab`.

## Details

Le producteur du contrat doit être identifiable : paquet installé par
`remotes::install_github()` ou chargé depuis un dépôt git.

## Examples

``` r
if (FALSE) { # \dontrun{
station_from_contour("foret.gpkg", "travail", "cache")
} # }
```
