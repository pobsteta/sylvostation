# Écrire le résumé de la commune d'une emprise (SER déduite, parts)

Écrit `commune.csv` dans `dir` : une ligne par SER qui recoupe le
contour de la commune, avec la commune, le code INSEE, le tampon, la
part du contour, et la SER retenue. Sert à dire, à côté des sorties,
qu'un contour est sur plusieurs SER (le rapport n'en parle pas).

## Usage

``` r
write_commune_summary(ctx, dir)
```

## Arguments

- ctx:

  Résultat de
  [`commune_context()`](https://pobsteta.github.io/sylvostation/reference/commune_context.md).

- dir:

  Dossier de sortie (créé si besoin).

## Value

Le chemin du fichier écrit.

## Examples

``` r
cfg <- list(commune = list(insee = "21200", buffer_m = 1000), cache_dir = tempdir())
f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
s <- system.file("extdata", "ser_couchey_extrait.gpkg", package = "sylvostation")
if (nzchar(f) && nzchar(s)) {
  ctx <- suppressWarnings(commune_context(cfg, "file", f, "file", s))
  readLines(write_commune_summary(ctx, tempfile("sortie")))[1]
}
#> [1] "\"insee\";\"commune\";\"tampon_m\";\"ser\";\"nom_ser\";\"surface_ha\";\"part_du_contour\";\"ser_retenue\";\"contour_sur_plusieurs_ser\""
```
