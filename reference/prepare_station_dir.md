# Préparer le dossier de travail d'une forêt

Écrit dans `plan$dossier` la copie du pipeline, `config.yml`, le
contour, le masque de forêt (BD Forêt V2) et `config-station.yml`. Le
contour et le masque ne sont réécrits que s'ils changent, pour que la
reprise ne refasse pas ce qui est fini.

## Usage

``` r
prepare_station_dir(plan, controle_sols = FALSE)
```

## Arguments

- plan:

  Résultat `"ok"` de
  [`plan_station()`](https://pobsteta.github.io/sylvostation/reference/plan_station.md).

- controle_sols:

  Allume le contrôle par la carte des sols d'INRAE
  ([`write_soil_control()`](https://pobsteta.github.io/sylvostation/reference/write_soil_control.md))
  ; éteint par défaut : licence de la couche non trouvée.

## Value

Le chemin de `config-station.yml`.

## Examples

``` r
if (FALSE) { # \dontrun{
prepare_station_dir(plan_station("foret.gpkg", "travail", "cache"))
} # }
```
