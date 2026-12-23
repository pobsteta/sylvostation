# Table de l'annotation azonale (une ligne par annotation)

Table de l'annotation azonale (une ligne par annotation)

## Usage

``` r
azonal_annotations_table(surfaces)
```

## Arguments

- surfaces:

  Table `surfaces`
  d'[`apply_azonal()`](https://pobsteta.github.io/sylvostation/reference/apply_azonal.md).

## Value

Un `data.frame` des annotations : `code`, `bit`, `libelle`, `motif`,
`surface_ha`, `part_foret_pct`, `source`.

## Examples

``` r
s <- data.frame(code = azonal_families()$code, surface_appliquee_ha = 1, part_foret_pct = 1)
azonal_annotations_table(s)
#>            code bit                            libelle
#> 1 terrasse_cone   1          terrasse ou cône alluvial
#> 2  foret_humide   2                       forêt humide
#> 3       eboulis   4 éboulis, non confirmé par le LiDAR
#>                            motif surface_ha part_foret_pct
#> 1    hachures obliques montantes          1              1
#> 2 hachures obliques descendantes          1              1
#> 3          hachures horizontales          1              1
#>                                                                                 source
#> 1 BD Charm-50 (BRGM) : autres alluvions F* (basses terrasses, cônes, fluvio-glaciaire)
#> 2                                     ZDH CIGAL (DDT 68) classe 1.1, hors alluvions F*
#> 3                                                       BD Charm-50 (BRGM) : éboulis E
```
