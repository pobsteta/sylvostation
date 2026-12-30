# Préparer le dossier de travail d'une forêt

Écrit dans `plan$dossier` la copie du pipeline, `config.yml`, le
contour, le masque de forêt (BD Forêt V2) et `config-station.yml`. Le
contour et le masque ne sont réécrits que s'ils changent, pour que la
reprise ne refasse pas ce qui est fini.

## Usage

``` r
prepare_station_dir(plan)
```

## Arguments

- plan:

  Résultat `"ok"` de
  [`plan_station()`](https://pobsteta.github.io/sylvostation/reference/plan_station.md).

## Value

Le chemin de `config-station.yml`.

## Examples

``` r
if (FALSE) { # \dontrun{
prepare_station_dir(plan_station("foret.gpkg", "travail", "cache"))
} # }
```
