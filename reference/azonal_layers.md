# Masques azonaux sur la grille

Rasterise sur la grille (cellule retenue si son centre est dans le
polygone) les cinq familles de
[`azonal_families()`](https://pobsteta.github.io/sylvostation/reference/azonal_families.md)
: `alluviale` (BD Charm, fond actif), `tourbeuse` (BD Charm `Tz`, `T`,
`Tx-y` **ou** ZDH 3.1), `terrasse_cone` (autres alluvions `F*`),
`foret_humide` (ZDH 1.1 hors toute alluvion `F*`) et `eboulis`. Les
masques sont indépendants : la priorité entre eux est celle
d'[`apply_azonal()`](https://pobsteta.github.io/sylvostation/reference/apply_azonal.md).

## Usage

``` r
azonal_layers(geol, zdh = NULL, template)
```

## Arguments

- geol:

  `sf` de
  [`read_geology()`](https://pobsteta.github.io/sylvostation/reference/read_geology.md)
  (EPSG:2154).

- zdh:

  `sf` de
  [`get_zdh()`](https://pobsteta.github.io/sylvostation/reference/get_zdh.md)
  (EPSG:2154) ou `NULL` (ZDH absente : ni forêt humide ni tourbe ZDH).

- template:

  `SpatRaster` modèle (EPSG:2154), la grille de la carte.

## Value

Un `SpatRaster` à 5 couches 0/1 (`alluviale`, `tourbeuse`,
`terrasse_cone`, `foret_humide`, `eboulis`), sur `template`.

## Examples

``` r
g <- read_geology(system.file("extdata", "bdcharm50_emprise_test.gpkg", package = "sylvostation"))
tpl <- terra::rast(xmin = 1007000, xmax = 1022000, ymin = 6790000, ymax = 6805000,
                   resolution = 100, crs = "EPSG:2154")
terra::global(azonal_layers(g, NULL, tpl), "sum")
#>               sum
#> alluviale     478
#> tourbeuse       0
#> terrasse_cone 615
#> foret_humide    0
#> eboulis       119
```
