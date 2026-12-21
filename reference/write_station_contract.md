# Écrire le contrat `station-gradients.json`

Écrit, à côté de `gradients.tif`, le contrat `station-gradients-v1` (ADR
0007 de nemetonplateforme) : SER, emprise, masque et son empreinte
SHA-256, grille (CRS, résolution, dimensions, origine `xmin`/`ymax`),
producteur (nom, version, commit), date de calcul UTC, validation et
bandes (avec l'axe de `bioclim`). Le schéma fait foi : celui du paquet
`nemeton` (\>= 2026.12.23), non copié ici. Toute valeur absente est
refusée, jamais inventée. Les balises GDAL sont en ASCII (« NON VALIDE
», sans accent). Le statut est `non_valide` sauf si l'accord de clé
atteint le critère **et** que la sortie n'est pas synthétique.

## Usage

``` r
write_station_contract(
  path,
  gradients,
  ser_code,
  masque,
  accord_cle,
  critere,
  part_extrapolee,
  axe_bioclim = NULL,
  methode_hydrique = NULL,
  fichier = "gradients.tif",
  synthetic = TRUE,
  commit = producer_commit(),
  date_calcul = Sys.time()
)
```

## Arguments

- path:

  Chemin du JSON à écrire.

- gradients:

  `SpatRaster` des gradients (EPSG:2154), bandes `trophic`, `hydric`,
  `bioclim`.

- ser_code:

  Code SER (une lettre, deux chiffres).

- masque:

  Chemin du fichier du masque forestier, ou `SpatRaster` du masque.

- accord_cle, critere:

  Accord de clé (validation croisée) et critère, entre 0 et 1.

- part_extrapolee:

  Part des cellules extrapolées, entre 0 et 1. Lecture **large** (choix
  prudent) : cellules du polygone hors du masque d'apprentissage **ou**
  avec un gradient hors de l'étendue apprise, rapportées aux cellules du
  polygone.

- axe_bioclim:

  Axe de
  [`bioclim_axis()`](https://pobsteta.github.io/sylvostation/reference/bioclim_axis.md)
  ; obligatoire si `bioclim` est une bande.

- methode_hydrique:

  Méthode de la carte hydrique (`hydric_grid$methode`, p. ex.
  `"biljou_topo"`, `"repli_ru"`) ; obligatoire si `hydric` est une bande
  : elle donne l'unité (-Istress sans dimension, ou mm de réserve utile
  en repli `repli_ru`) et le sens.

- fichier:

  Nom du GeoTIFF décrit, écrit dans le champ `fichier` (défaut :
  `gradients.tif` ;
  [`write_outputs()`](https://pobsteta.github.io/sylvostation/reference/write_outputs.md)
  passe le nom réel, avec le préfixe `synth_`).

- synthetic:

  `TRUE` : sortie synthétique, jamais `valide`.

- commit:

  Commit du producteur
  ([`producer_commit()`](https://pobsteta.github.io/sylvostation/reference/producer_commit.md)
  par défaut).

- date_calcul:

  `POSIXct`, maintenant par défaut ; écrite en UTC. C'est la **date
  d'écriture du livrable**, pas celle du premier calcul des cibles
  `targets`.

## Value

Le chemin du JSON, de façon invisible.

## Examples

``` r
if (FALSE) { # \dontrun{
write_station_contract("station-gradients.json", gradients, "C20", "foret.gpkg",
                       accord_cle = 0.432, critere = 0.7, part_extrapolee = 0.296,
                       axe_bioclim = bioclim_axis(d))
} # }
```
