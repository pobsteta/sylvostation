# Polygones des mailles SAFRAN

Carré de 8 km de chaque maille SAFRAN, centré sur `LAMBX`, `LAMBY`
(hectomètres, Lambert II étendu EPSG:27572, comme dans
[`safran_cell_altitude()`](https://pobsteta.github.io/sylvostation/reference/safran_cell_altitude.md))
puis reprojeté en Lambert-93. Sert à tracer le contour des mailles sur
les cartes du rapport.

## Usage

``` r
safran_cell_polygons(safran)
```

## Arguments

- safran:

  `data.frame` SIM2 (colonnes `LAMBX`, `LAMBY`).

## Value

`sf` en EPSG:2154 : une ligne par maille, colonne `maille`
(`"LAMBX_LAMBY"`) et géométrie `geometry`.

## Examples

``` r
s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv",
                              package = "sylvostation"))
safran_cell_polygons(s)
#> Simple feature collection with 12 features and 1 field
#> Geometry type: POLYGON
#> Dimension:     XY
#> Bounding box:  xmin: 1002386 ymin: 6779194 xmax: 1026646 ymax: 6811379
#> Projected CRS: RGF93 v1 / Lambert-93
#> First 10 features:
#>        maille                       geometry
#> 1  9560_23530 POLYGON ((1002386 6779402, ...
#> 2  9560_23610 POLYGON ((1002455 6787396, ...
#> 3  9560_23690 POLYGON ((1002525 6795390, ...
#> 4  9560_23770 POLYGON ((1002594 6803384, ...
#> 5  9640_23530 POLYGON ((1010380 6779333, ...
#> 6  9640_23610 POLYGON ((1010449 6787327, ...
#> 7  9640_23690 POLYGON ((1010519 6795321, ...
#> 8  9640_23770 POLYGON ((1010588 6803315, ...
#> 9  9720_23530 POLYGON ((1018374 6779264, ...
#> 10 9720_23610 POLYGON ((1018443 6787258, ...
```
