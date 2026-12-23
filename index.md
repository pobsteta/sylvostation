# sylvostation

[![CI](https://github.com/pobsteta/sylvostation/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/pobsteta/sylvostation/actions/workflows/ci.yml)
[![Release](https://github.com/pobsteta/sylvostation/actions/workflows/release.yml/badge.svg)](https://github.com/pobsteta/sylvostation/actions/workflows/release.yml)
[![Version](https://img.shields.io/github/v/release/pobsteta/sylvostation?label=version)](https://github.com/pobsteta/sylvostation/releases/latest)
[![Couverture](https://raw.githubusercontent.com/pobsteta/sylvostation/main/.github/badges/couverture.svg)](https://github.com/pobsteta/sylvostation/actions/workflows/ci.yml)
[![Site](https://img.shields.io/badge/site-pkgdown-blue)](https://pobsteta.github.io/sylvostation/)
[![R](https://img.shields.io/badge/R-%E2%89%A5%204.1-276DC3)](https://www.r-project.org/)
[![Licence :
GPL-3](https://img.shields.io/badge/licence-GPL--3-blue)](https://pobsteta.github.io/sylvostation/LICENSE.md)
[![Méthode](https://img.shields.io/badge/m%C3%A9thode-Imp%C3%A9ratrice-8d6e63)](https://pobsteta.github.io/methode-imperatrice/)

Package R et pipeline `targets` qui produisent, pour une sylvoécorégion
(SER) donnée par son seul code, un catalogue de stations forestières.

**Site et premiers résultats** (carte du massif test vosgien D11,
limites comprises) : <https://pobsteta.github.io/sylvostation/> (article
« Résultats sur le massif test vosgien (D11) »).

Voir `docs/brief.md` (ce qu’on construit), `docs/spec.md`, `docs/adr/`.

## Règles à retenir

- Coordonnées en Lambert-93 (EPSG:2154) partout, x = est, y = nord.
- Aucune variable fine (pente, TWI, LiDAR…) extraite aux placettes IFN
  (précision 700 m) : voir
  [`assert_no_fine_extract_on_ifn()`](https://pobsteta.github.io/sylvostation/reference/assert_no_fine_extract_on_ifn.md).

## Usage : pipeline en mode démonstration

`config.yml` porte `demo: true` : le pipeline `targets` tourne **sans
réseau** sur les jeux d’essai de `inst/extdata` (fichiers `synth_*`,
`synthetic = TRUE`). Depuis la racine du dépôt, avec le paquet chargé
([`devtools::load_all()`](https://devtools.r-lib.org/reference/load_all.html))
:

``` R
Rscript -e 'devtools::load_all(); targets::tar_make(callr_function = NULL)'
```

Les sorties vont sous `data/sorties/<ser_code>/` (ignoré par git) :
GeoTIFF (COG), GeoPackage des types, CSV et `rapport.html` (Quarto,
tableau « état de preuve » et section « Limites »). Tout y est
**synthétique** et les critères d’acceptation du § 7 du brief restent «
non atteints ». Le mode réel (`demo: false`) existe (mission 016) : il
tourne sans réseau sur les extraits réels de `inst/extdata`
(`offline: true`), ou en ligne sur l’emprise test, la SER entière
(`emprise: ser`) ou une commune (`emprise: commune`, code INSEE, SER
déduite du contour ; mission 043, `config-couchey.yml` pour Couchey,
`SYLVOSTATION_CONFIG=config-couchey.yml`). Rien n’y est validé : l’état
de preuve du rapport dit ce qui reste synthétique ou non atteint.
Détails : `docs/pipeline.md`.

## Lancer depuis une autre application

Une application tierce (nemetonshiny, ADR 0007 de nemetonplateforme)
lance le calcul par un seul appel, **dans le dépôt cloné** (`_targets.R`
et les `config*.yml` ne sont pas dans le paquet installé) :

``` R
r <- sylvostation::run_station("~/dev/sylvostation", "config.yml", store = "data/_targets")
r$sortie    # dossier absolu out_dir/<SER>/
r$ser       # SER portée par la sortie (lue dans le contrat, sinon déduite du dossier)
r$contrat   # station-gradients.json, sinon NA (attr(, "raison") : ligne « 16 bis » de l'état de preuve)
r$duree_s
```

- **Prérequis**
  ([`check_station_prereqs()`](https://pobsteta.github.io/sylvostation/reference/check_station_prereqs.md),
  rien n’est téléchargé) : dépôt avec `_targets.R`, configuration
  lisible, `SYLVIGENESE_DIR` défini si la configuration s’en sert.
  Chaque manque est une erreur de classe
  `sylvostation_prerequis_<cause>` (`depot`, `script`, `config`,
  `sylvigenese`, `targets`). GRASS (facultatif) et le réseau
  (`offline: false`) sont dits dans `avertissements`, pas exigés.
- **Sans bloquer** :
  `p <- callr::r_bg(function(...) sylvostation::run_station(...), args = list(...))`.
- **Progression**, lue depuis un autre processus sans rien lancer :
  `station_progress(store)` (cibles terminées / total connu du magasin,
  en cours, erreurs, dernière cible).
- **Annulation** : l’appelant arrête **son** processus (`p$kill()`) ;
  sylvostation n’envoie aucun signal. Le magasin interrompu reste
  relisable et un nouveau
  [`run_station()`](https://pobsteta.github.io/sylvostation/reference/run_station.md)
  reprend (les cibles terminées ne sont pas refaites ; testé sur un
  pipeline jouet : chaque cible n’y tourne qu’une fois).

## Dépendance système facultative : GRASS (MRVBF)

Le MRVBF (`derive_terrain(mrvbf = TRUE)`) demande GRASS GIS (\>= 8) et
son extension `r.valley.bottom`
(`grass --tmp-project EPSG:2154 --exec g.extension extension=r.valley.bottom`).
Sans eux, la couche `mrvbf` reste à `NA` avec un avertissement.

## Tests

``` R
Rscript -e 'devtools::document(); devtools::test()'
```

## Versions et releases

Chaque fusion dans `main` est testée par la CI (`R CMD check`, tests des
scripts shell). Si la CI est verte et que le paquet a changé, une
release est publiée automatiquement, avec une **version calendaire**
`vAAAA.MM.N` : `AAAA.MM` = année et mois (UTC), `N` = compteur du mois,
sans zéro de remplissage, qui repart à 1 chaque mois (`v2026.11.1`,
`v2026.11.2`, puis `v2026.12.1`). Le tag annoté est posé sur le commit
testé ; la release joint le tarball `sylvostation_AAAA.MM.N.tar.gz`
(`R CMD build`) et le changelog des commits depuis le tag précédent.
Rien ne part si seuls `pilotage/`, `docs/`, les `*.md`, le badge ou
`tests/` ont changé. Dans le dépôt, `DESCRIPTION` porte
`Version: AAAA.MM.0` (valeur de développement) ; la version publiée est
réécrite à la construction du tarball. Installer une version :

``` R
remotes::install_github("pobsteta/sylvostation@v2026.11.1")
```

Décision : `docs/adr/0005-version-calendaire-release-automatique.md`.

Licence : GPL-3.
