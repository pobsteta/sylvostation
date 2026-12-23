# Lignes de la clé de terrain pour les stations azonales

La clé de détermination
([`build_key()`](https://pobsteta.github.io/sylvostation/reference/build_key.md))
ne couvre que les types zonaux : les stations azonales viennent des
couches cartographiées, pas des observables de l'IFN. Ces lignes
l'écrivent dans la clé, avec les surfaces, et disent ce qu'il faut
confirmer sur le terrain.

## Usage

``` r
azonal_key_lines(surfaces)
```

## Arguments

- surfaces:

  Table `surfaces`
  d'[`apply_azonal()`](https://pobsteta.github.io/sylvostation/reference/apply_azonal.md).

## Value

Un vecteur de lignes de texte.

## Examples

``` r
azonal_key_lines(data.frame(code = azonal_families()$code, surface_appliquee_ha = c(10, 0, 5, 3, 2)))
#> [1] ""                                                                                                                                                                               
#> [2] "Stations azonales (hors clé : lues sur la carte, à confirmer sur le terrain) :"                                                                                                 
#> [3] "  Les classes alluviale et tourbeuse remplacent le type des gradients ; les autres familles le gardent et l'annotent."                                                          
#> [4] "  alluviale (fond de vallée actif) : BD Charm-50 (BRGM) : alluvions récentes à actuelles, fond de vallée ; 10 ha sous forêt (classe)"                                           
#> [5] "  tourbeuse : BD Charm-50 (BRGM) : tourbes ; ZDH CIGAL classe 3.1 ; 0 ha sous forêt (classe)"                                                                                   
#> [6] "  terrasse ou cône alluvial : BD Charm-50 (BRGM) : autres alluvions F* (basses terrasses, cônes, fluvio-glaciaire) ; 5 ha sous forêt (annotation : hachures obliques montantes)"
#> [7] "  forêt humide : ZDH CIGAL (DDT 68) classe 1.1, hors alluvions F* ; 3 ha sous forêt (annotation : hachures obliques descendantes)"                                              
#> [8] "  éboulis, non confirmé par le LiDAR : BD Charm-50 (BRGM) : éboulis E ; 2 ha sous forêt (annotation : hachures horizontales)"                                                   
#> [9] "  Tourbières de moins de 0,2 ha : absentes des deux sources (BD Charm-50 à 1/50 000, ZDH 0,2 ha)."                                                                              
```
