# Famille azonale de chaque formation de la BD Charm-50

Lit la notation et la description de chaque formation
([`read_geology()`](https://pobsteta.github.io/sylvostation/reference/read_geology.md))
:

- `tourbeuse` : `Tz`, `T`, `Tx-y` ;

- `alluviale` : notations du fond actif (`Fy-zV`, `Fz3V` en D11 ;
  ailleurs `Fz`, `Fz3R`, `FzI`, `Fy-zI`, `Fz2V/Fy`, relues dans les DBF)
  ;

- `terrasse_cone` : les autres alluvions `F*` (basses terrasses, cônes,
  fluvio-glaciaire) ;

- `eboulis` : `E` dont la description commence par « éboulis » et ne
  cite pas de colluvions (en 054 et 057, `E` mêle éboulis et colluvions
  : non retenu). Les autres formations (`Cp`, `CFz`, `E-GP`,
  moraines...) ne sont pas azonales.

## Usage

``` r
classify_azonal_geology(geol)
```

## Arguments

- geol:

  `sf` de
  [`read_geology()`](https://pobsteta.github.io/sylvostation/reference/read_geology.md)
  (colonnes `NOTATION`, `DESCR`).

## Value

Un vecteur caractère (une valeur par formation, `NA` si non azonale).

## Examples

``` r
g <- read_geology(system.file("extdata", "bdcharm50_emprise_test.gpkg", package = "sylvostation"))
table(classify_azonal_geology(g), useNA = "ifany")
#> 
#>     alluviale       eboulis terrasse_cone          <NA> 
#>             5             7            59           590 
```
