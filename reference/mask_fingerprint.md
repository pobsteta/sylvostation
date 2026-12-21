# Empreinte SHA-256 d'un masque

Somme de contrôle SHA-256
([`tools::sha256sum()`](https://rdrr.io/r/tools/sha256sum.html), R \>=
4.5) du fichier du masque, ou, pour un `SpatRaster`, du GeoTIFF non
compressé qui le porte, écrit dans un fichier temporaire.

## Usage

``` r
mask_fingerprint(masque)
```

## Arguments

- masque:

  Chemin d'un fichier, ou `SpatRaster`.

## Value

Une chaîne de 64 caractères hexadécimaux.

## Examples

``` r
f <- tempfile(); writeLines("masque", f)
mask_fingerprint(f)
#> [1] "d26e38a3441a5bb9aa258298564cbbc4d4446c52b68c90a0ea413729e8f77143"
```
