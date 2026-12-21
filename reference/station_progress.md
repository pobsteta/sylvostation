# Lire la progression d'un calcul, sans lancer de calcul

Lecture seule du magasin `targets` : peut être appelée depuis un autre
processus pendant qu'un
[`run_station()`](https://pobsteta.github.io/sylvostation/reference/run_station.md)
calcule. Rien n'est écrit ni exécuté.

## Usage

``` r
station_progress(store = "_targets")
```

## Arguments

- store:

  Magasin `targets` (par défaut `"_targets"`, relatif au dossier
  courant).

## Value

Une liste : `etat` (`"absent"`, `"en_cours"`, `"erreur"` ou
`"termine"`), `total`, `terminees`, `en_cours` (noms), `erreurs` (noms),
`derniere` (nom de la dernière cible terminée ou en cours, `NA` si
aucune), `part` (terminées / total, `NA` si total nul).

## Details

Le total est le nombre de cibles que le magasin connaît (progression ou
métadonnées) : il peut croître au fil d'un premier calcul. Un magasin
absent donne `etat = "absent"`.

## Examples

``` r
station_progress(tempfile())$etat
#> [1] "absent"
```
