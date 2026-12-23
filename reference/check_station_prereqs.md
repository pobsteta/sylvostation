# Vérifier les prérequis d'un lancement du pipeline

Contrôle, **sans rien télécharger ni calculer**, ce qu'il faut pour
lancer
[`run_station()`](https://pobsteta.github.io/sylvostation/reference/run_station.md)
: le dossier du dépôt cloné avec son `_targets.R` (le script est exclu
du paquet par `.Rbuildignore`), une configuration lisible par
[`read_config()`](https://pobsteta.github.io/sylvostation/reference/read_config.md),
`SYLVIGENESE_DIR` défini et existant si la configuration (ou son `base`)
s'en sert, et le paquet `targets`. GRASS est **facultatif** (MRVBF) et
le réseau n'est pas sondé : ils sont dits dans le résultat, pas exigés.

## Usage

``` r
check_station_prereqs(depot, config = "config.yml", script = "_targets.R")
```

## Arguments

- depot:

  Dossier du dépôt cloné de sylvostation (contient `_targets.R`).

- config:

  Fichier de configuration (relatif au dépôt, ou absolu). Par défaut
  `"config.yml"`.

- script:

  Nom du script du pipeline dans `depot`. Par défaut `"_targets.R"`.

## Value

Une liste (invisible) : `depot` et `config` (chemins absolus), `cfg`
(configuration lue), `grass` (logique : GRASS trouvé ; facultatif),
`reseau_requis` (logique : `offline` est faux ; connexion **non**
vérifiée), `avertissements` (texte).

## Details

Chaque prérequis manquant donne une erreur de classe
`sylvostation_prerequis_<cause>` (aussi `sylvostation_prerequis`) :
`depot`, `script`, `config`, `sylvigenese`, `targets`.

## Examples

``` r
d <- tempfile(); dir.create(d)
try(check_station_prereqs(d))  # erreur de classe sylvostation_prerequis_script
#> Error : Le dépôt /tmp/RtmpTU3CqQ/file253f1ef06dbb ne contient pas `_targets.R` : il faut le dépôt cloné, le paquet installé ne l'a pas.
```
