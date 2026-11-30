# Contexte d'une commune : contour, SER déduite, emprise

Enchaîne
[`get_commune()`](https://pobsteta.github.io/sylvostation/reference/get_commune.md)
et
[`deduce_ser()`](https://pobsteta.github.io/sylvostation/reference/deduce_ser.md)
pour la configuration `emprise: commune` de `config.yml` (clés
`commune$insee` et `commune$buffer_m`).

## Usage

``` r
commune_context(
  cfg,
  commune_source = c("wfs", "file"),
  commune_path = NULL,
  ser_source = c("download", "file"),
  ser_path = NULL,
  data_dir = if (is.null(cfg$cache_dir)) "data/cache" else cfg$cache_dir
)
```

## Arguments

- cfg:

  Configuration de
  [`read_config()`](https://pobsteta.github.io/sylvostation/reference/read_config.md)
  avec `commune`.

- commune_source, commune_path:

  Voir
  [`get_commune()`](https://pobsteta.github.io/sylvostation/reference/get_commune.md).

- ser_source, ser_path:

  Voir
  [`deduce_ser()`](https://pobsteta.github.io/sylvostation/reference/deduce_ser.md).

- data_dir:

  Dossier de cache (par défaut `cfg$cache_dir`).

## Value

Une liste : `insee`, `nom`, `buffer_m`, `ser_code`, `ser_nom`, `parts`,
`multiple`, `hors_ser`.

## Examples

``` r
cfg <- list(commune = list(insee = "21200", buffer_m = 1000), cache_dir = tempdir())
f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
s <- system.file("extdata", "ser_couchey_extrait.gpkg", package = "sylvostation")
if (nzchar(f) && nzchar(s)) {
  suppressWarnings(commune_context(cfg, "file", f, "file", s)$ser_code)
}
#> [1] "C20"
```
