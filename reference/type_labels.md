# Libellés lisibles des types de stations

Donne à chaque type (`T2-H1-B2`) un libellé qui parle au forestier,
affiché à côté du code : pour chaque gradient, un **mot** du vocabulaire
([`read_type_vocabulary()`](https://pobsteta.github.io/sylvostation/reference/read_type_vocabulary.md)),
le rang de la classe (`k/n`) et, si `gradients` est donné, la **valeur
moyenne** de la classe dans l'unité du gradient quand elle est établie
([`gradient_info()`](https://pobsteta.github.io/sylvostation/reference/gradient_info.md)).
Cette moyenne est celle de la **classe du gradient** sur toutes les
lignes de `gradients` (toutes les cellules), **avant fusion** des types
rares : ce n'est pas la moyenne du type. Exemple :
`Richesse du sol : pauvre (2/4, indice moyen 4,6)`. Les classes étant
des quantiles provisoires
([`default_thresholds()`](https://pobsteta.github.io/sylvostation/reference/default_thresholds.md))
ou de quartiles de placettes
([`greco_thresholds()`](https://pobsteta.github.io/sylvostation/reference/greco_thresholds.md),
le libellé de statut le dit), les mots sont **provisoires** (version
neutre) et ne sont pas des noms écologiques ; un gradient dont le sens
n'est pas établi est dit seulement « classe k sur n ». Un type qui a
absorbé des types rares
([`merge_rare()`](https://pobsteta.github.io/sylvostation/reference/merge_rare.md))
le dit dans le libellé long.

## Usage

``` r
type_labels(
  types,
  thresholds,
  info = NULL,
  merges = NULL,
  gradients = NULL,
  vocabulary = read_type_vocabulary()
)
```

## Arguments

- types:

  Codes de types (caractère), par exemple `legende$type`.

- thresholds:

  Seuils de
  [`default_thresholds()`](https://pobsteta.github.io/sylvostation/reference/default_thresholds.md)
  (ceux qui ont servi à
  [`discretise()`](https://pobsteta.github.io/sylvostation/reference/discretise.md)).

- info:

  Sens et unités
  ([`gradient_info()`](https://pobsteta.github.io/sylvostation/reference/gradient_info.md)).
  `NULL` : aucun mot ni unité (« classe k sur n »), pour des gradients
  dont le sens n'est pas établi (démonstration synthétique).

- merges:

  Table de traçabilité `attr(<merge_rare()>, "merges")` (`de`, `vers`),
  ou `NULL`.

- gradients:

  Valeurs des gradients (tableau, une ligne par cellule), pour la
  moyenne de chaque classe ; `NULL` : pas de moyenne.

- vocabulary:

  Vocabulaire
  ([`read_type_vocabulary()`](https://pobsteta.github.io/sylvostation/reference/read_type_vocabulary.md)).

## Value

Un `data.frame` : `type`, `libelle_court` (légendes de carte :
`T2-H1-B2 · pauvre (2/4) · faible (1/3) · chaud et sec (2/2)`, mots dans
l'ordre du code), `libelle_long` (tables, fiches), `libelle_statut` («
provisoire, seuils par quantiles » ; « provisoire, quartiles des
placettes IFN de la GRECO » pour les seuils de
[`greco_thresholds()`](https://pobsteta.github.io/sylvostation/reference/greco_thresholds.md)).
Un code qui ne se lit pas garde le code seul.

## Examples

``` r
set.seed(1)
g <- data.frame(trophic = rnorm(200, 4.5), hydric = rnorm(200, -25, 8), bioclim = rnorm(200))
th <- default_thresholds(g)
type_labels(c("T1-H1-B1", "T4-H3-B2"), th, gradient_info(), gradients = g)
#>       type                                          libelle_court
#> 1 T1-H1-B1 T1-H1-B1 · très pauvre (1/4) · très faible (1/4) · 1/4
#> 2 T4-H3-B2           T4-H3-B2 · riche (4/4) · moyenne (3/4) · 2/4
#>                                                                                                                                                                                             libelle_long
#> 1 T1-H1-B1 · Richesse du sol (pH et azote réunis, pas l'acidité) : très pauvre (1/4, indice moyen 3,4) · Alimentation en eau : très faible (1/4, Istress moyen 35,2) · gradient bioclim : classe 1 sur 4
#> 2          T4-H3-B2 · Richesse du sol (pH et azote réunis, pas l'acidité) : riche (4/4, indice moyen 5,75) · Alimentation en eau : moyenne (3/4, Istress moyen 21,8) · gradient bioclim : classe 2 sur 4
#>                     libelle_statut
#> 1 provisoire, seuils par quantiles
#> 2 provisoire, seuils par quantiles
```
