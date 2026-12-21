# Lancer le calcul de station depuis une autre application

Un seul appel : vérifie les prérequis
([`check_station_prereqs()`](https://pobsteta.github.io/sylvostation/reference/check_station_prereqs.md)),
puis lance
[`targets::tar_make()`](https://docs.ropensci.org/targets/reference/tar_make.html)
**dans le dossier du dépôt** avec la configuration et le magasin donnés,
puis dit où est la sortie. Le dossier courant et la variable
`SYLVOSTATION_CONFIG` de l'appelant sont rétablis à la sortie. Le calcul
s'exécute dans le processus appelant (`callr_function = NULL`, comme
`README.md`) : pour ne pas bloquer une application, la lancer dans un
processus à part, par exemple
[`callr::r_bg()`](https://callr.r-lib.org/reference/r_bg.html). Les
options de `targets` (`tar_option_set()`) sont remises à zéro avant et
après le calcul.

## Usage

``` r
run_station(
  depot,
  config = "config.yml",
  store = "_targets",
  script = "_targets.R",
  ...
)
```

## Arguments

- depot:

  Dossier du dépôt cloné de sylvostation.

- config:

  Fichier de configuration (relatif au dépôt, ou absolu).

- store:

  Magasin `targets` (relatif au dépôt, ou absolu). Par défaut
  `"_targets"`.

- script:

  Script du pipeline dans `depot`. Par défaut `"_targets.R"`.

- ...:

  Arguments passés à
  [`targets::tar_make()`](https://docs.ropensci.org/targets/reference/tar_make.html)
  (par exemple `names`, `reporter`).

## Value

Une liste (invisible) : `sortie` (chemin absolu du dossier
`out_dir/<SER>/`, `NA` si introuvable ; après une relance à l'identique,
où rien n'est réécrit, le dossier de la SER de la configuration), `ser`
(code de la SER portée par la sortie, lu dans le contrat sinon déduit du
dossier ; `NA` si inconnue), `contrat` (chemin du
`station-gradients.json` écrit, sinon `NA` avec, dans l'attribut
`raison`, la raison lue dans la ligne « 16 bis » de l'état de preuve),
`duree_s`, `prerequis` (résultat de
[`check_station_prereqs()`](https://pobsteta.github.io/sylvostation/reference/check_station_prereqs.md)
sans `cfg`).

## Details

**Progression** :
[`station_progress()`](https://pobsteta.github.io/sylvostation/reference/station_progress.md)
lit le magasin sans lancer de calcul, depuis un autre processus.
**Annulation** : c'est l'appelant qui arrête **son** processus par son
identifiant (`p <- callr::r_bg(...)` puis `p$kill()`) ; sylvostation
n'envoie aucun signal. Un magasin interrompu reste relisable, et un
nouveau `run_station()` reprend : les cibles déjà terminées ne sont pas
refaites.

## Examples

``` r
if (FALSE) { # \dontrun{
r <- run_station("~/dev/sylvostation", "config.yml", store = "data/_targets")
r$sortie; r$ser; r$contrat
# sans bloquer : p <- callr::r_bg(function(...) sylvostation::run_station(...), args = list(...))
# annuler : p$kill()
} # }
```
