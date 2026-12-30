# Reprendre les fichiers déjà présents chez l'appelant

Copie dans le cache les MNT et MHC (`mnt_<dalle>.tif`,
`mhc_<dalle>.tif`, par paire, maille et emprise conformes) et les LAZ de
même nom que ceux diffusés. Le reste est ignoré, avec sa raison.

## Usage

``` r
reuse_station_files(fichiers, dalles, cache, resolution_m = 1)
```

## Arguments

- fichiers:

  Dossier ou chemins de l'appelant (lus, jamais modifiés).

- dalles:

  Table des dalles (`plan_station()$dalles`).

- cache:

  Dossier de cache partagé.

- resolution_m:

  Maille LiDAR attendue (m).

## Value

Liste : `repris` (chemins copiés), `deja_presents` (le cache a déjà un
fichier de ce nom, c'est lui qui sert) et `ignores` (`fichier`,
`raison`).

## Examples

``` r
if (FALSE) { # \dontrun{
reuse_station_files("mes_dalles", p$dalles, "cache")
} # }
```
