# Lignes de légende des types d'une clé

Texte à placer sous la clé : pour chaque type que la clé peut rendre,
son libellé long
([`type_labels()`](https://pobsteta.github.io/sylvostation/reference/type_labels.md)),
pour qu'un forestier lise le type sans table de correspondance.

## Usage

``` r
key_type_lines(key, labels)
```

## Arguments

- key:

  Clé de
  [`build_key()`](https://pobsteta.github.io/sylvostation/reference/build_key.md)
  (classe `sylvo_key`) ; ses types sont ceux des feuilles.

- labels:

  Libellés de
  [`type_labels()`](https://pobsteta.github.io/sylvostation/reference/type_labels.md)
  (`type`, `libelle_long`).

## Value

Un vecteur de lignes de texte (vide si `key` ou `labels` est `NULL`).

## Examples

``` r
k <- structure(list(tree = structure(list(), ylevels = c("T1-H1-B1", "T2-H1-B1"))),
               class = "sylvo_key")
key_type_lines(k, data.frame(type = c("T1-H1-B1", "T2-H1-B1"),
                             libelle_long = c("T1-H1-B1 : a", "T2-H1-B1 : b")))
#> [1] ""                                                              
#> [2] "Types de la clé (libellés provisoires, seuils par quantiles) :"
#> [3] "  T1-H1-B1 : a"                                                
#> [4] "  T2-H1-B1 : b"                                                
```
