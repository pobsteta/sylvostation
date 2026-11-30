# Marge de MNT (m) : valeur donnée ou valeur par défaut

Marge de MNT (m) : valeur donnée ou valeur par défaut

## Usage

``` r
dem_margin_value(marge = NULL)
```

## Arguments

- marge:

  Marge en mètres ou `NULL`.

## Value

`marge` si elle est donnée, sinon la valeur par défaut (provisoire, sans
source, à vérifier ; seule définition, `.DEM_MARGE_DEFAUT_M`).

## Examples

``` r
dem_margin_value(NULL)
#> [1] 200
dem_margin_value(300)
#> [1] 300
```
