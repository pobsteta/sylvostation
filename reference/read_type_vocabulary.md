# Vocabulaire des libellés de types

Lit la table des mots qui servent à libeller les types
([`type_labels()`](https://pobsteta.github.io/sylvostation/reference/type_labels.md))
: un nom de gradient pour le forestier et un mot par rang de classe
selon le nombre de classes. Les mots sont **provisoires** (version
neutre, à régler avec Pascal) ; ils vivent dans un fichier, pas dans le
code : on les change sans toucher aux fonctions.

## Usage

``` r
read_type_vocabulary(
  path = system.file("extdata", "vocabulaire_types.csv", package = "sylvostation")
)
```

## Arguments

- path:

  Fichier CSV (séparateur `;`, UTF-8) de colonnes `gradient`, `nom`, `n`
  (nombre de classes), `rang` (1 = classe la plus basse du gradient) et
  `mot`. Défaut : `inst/extdata/vocabulaire_types.csv`. Les clés de
  `gradient` sont `trophic`, `hydric`, `bioclim` (sens « plus haut =
  plus chaud ») et `bioclim_sec` (sens « plus haut = plus sec »).

## Value

Un `data.frame` (`gradient`, `nom`, `n`, `rang`, `mot`).

## Examples

``` r
head(read_type_vocabulary())
#>   gradient             nom n rang         mot
#> 1  trophic Richesse du sol 2    1      pauvre
#> 2  trophic Richesse du sol 2    2       riche
#> 3  trophic Richesse du sol 3    1      pauvre
#> 4  trophic Richesse du sol 3    2     moyenne
#> 5  trophic Richesse du sol 3    3       riche
#> 6  trophic Richesse du sol 4    1 très pauvre
```
