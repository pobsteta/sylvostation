# Sens et unité des gradients, pour libeller les types

Dit, pour chaque gradient de la typologie, ce que le code **établit** :
quelle liste de mots du vocabulaire
([`read_type_vocabulary()`](https://pobsteta.github.io/sylvostation/reference/read_type_vocabulary.md))
convient au sens du gradient, et comment dire sa valeur moyenne. Ce qui
n'est pas établi n'est pas écrit :
[`type_labels()`](https://pobsteta.github.io/sylvostation/reference/type_labels.md)
dit alors seulement « classe k sur n ».

## Usage

``` r
gradient_info(methode_hydrique = NULL, bioclim_axis = NULL)
```

## Arguments

- methode_hydrique:

  Méthode de la carte hydrique (`hydric_grid$methode`). `NULL` ou toute
  valeur autre que `"repli_ru"` : `-Istress`.

- bioclim_axis:

  Résultat de
  [`bioclim_axis()`](https://pobsteta.github.io/sylvostation/reference/bioclim_axis.md)
  (ou `NULL` : sens non établi).

## Value

Une liste nommée (`trophic`, `hydric`, `bioclim`) de listes : `cle` (clé
du vocabulaire, `NA` si le sens n'est pas établi), `mesure` (texte de la
valeur moyenne), `signe` (+1 ou -1 : valeur dite = `signe` x valeur du
gradient).

## Details

- `trophic` : moyenne des valeurs indicatrices `ph` et `azote` (type
  Ellenberg, Tichý et al.) des espèces de la placette
  ([`compute_gradients()`](https://pobsteta.github.io/sylvostation/reference/compute_gradients.md))
  ; plus haut = plus riche ; indice sans unité.

- `hydric` : `-Istress` (BILJOU, ADR 0006), « plus haut = plus humide »
  ([`hydric_stress()`](https://pobsteta.github.io/sylvostation/reference/hydric_stress.md))
  ; la moyenne est dite en `Istress` (signe renversé, unités d'Istress,
  plus grand = plus de contrainte). Si la carte hydrique est en repli
  (`methode_hydrique = "repli_ru"`), le gradient est la réserve utile en
  mm, plus haut = plus humide.

- `bioclim` : axe 1 de P - ETP et de la température
  ([`bioclim_axis()`](https://pobsteta.github.io/sylvostation/reference/bioclim_axis.md))
  ; le sens est lu dans `bioclim_axis$sens` (« plus haut = plus chaud »,
  ou « plus haut = plus sec » sans température) ; score centré-réduit,
  sans unité. Sans `bioclim_axis`, le sens n'est pas établi.

## Examples

``` r
gradient_info()$hydric$mesure
#> [1] "Istress moyen"
```
