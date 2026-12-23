# Classe de station de chaque placette IFN retenue

Une ligne par placette **retenue** (`retenu` de
[`filter_releves()`](https://pobsteta.github.io/sylvostation/reference/filter_releves.md)
: relevé en saison, sans incident récent) de la GRECO entière. La classe
d'une placette vient de ses propres relevés (flore, climat de maille,
réserve utile) : aucune variable fine n'est lue et aucune coordonnée
n'est écrite. Une placette retenue sans valeur de gradient reste dans la
table, avec des `NA`.

## Usage

``` r
plot_types_table(
  placettes,
  gradients,
  thresholds,
  plot_types,
  plot_types_final,
  oob = NULL,
  version = as.character(utils::packageVersion("sylvostation"))
)
```

## Arguments

- placettes:

  `ifn$placettes` après
  [`filter_releves()`](https://pobsteta.github.io/sylvostation/reference/filter_releves.md).

- gradients:

  Résultat de
  [`ifn_real_gradients()`](https://pobsteta.github.io/sylvostation/reference/ifn_real_gradients.md)
  (`id_placette`, un gradient par seuil).

- thresholds:

  Seuils de la typologie (voir
  [`discretise()`](https://pobsteta.github.io/sylvostation/reference/discretise.md)).

- plot_types, plot_types_final:

  Tables `id_placette`, `type` avant et après les fusions
  ([`apply_merges()`](https://pobsteta.github.io/sylvostation/reference/apply_merges.md)).

- oob:

  Résultat de
  [`greco_plot_values()`](https://pobsteta.github.io/sylvostation/reference/greco_plot_values.md)
  (une ligne par placette de `gradients`, colonne `trophic` : prédiction
  hors sac), ou `NULL`.

- version:

  Version de sylvostation écrite dans la table.

## Value

Un `data.frame` : `id_placette`, `campagne`, `idp`, `ser`, `greco`, les
gradients, `trophic_oob`, leurs classes (`<gradient>_cl`),
`trophic_cl_oob`, `type_avant_fusion`, `type`, `retenu`,
`source_trophic`, `apprentissage_trophique`, `sylvostation_version`.

## Details

La classe trophique d'une placette est tirée de sa valeur **observée**
(flore), `source_trophic = "flore_observee"` (`"aucune"` sans espèce à
valeur indicatrice), comme dans `plot_types` du pipeline. La prédiction
**hors sac** du modèle trophique ne sert qu'à fixer les bornes
([`greco_thresholds()`](https://pobsteta.github.io/sylvostation/reference/greco_thresholds.md))
; elle est donnée à part dans `trophic_oob` (`NA` si la placette n'a pas
servi au modèle, qui exige en plus la lithologie), sans entrer dans la
classe ni dans `type` (`trophic_cl_oob` en donne la classe, à titre
d'information). `apprentissage_trophique` dit si `trophic_oob` existe.

## Examples

``` r
p <- data.frame(id_placette = "2020_1", CAMPAGNE = 2020, IDP = 1, SER = "C20",
                GRECO = "C", retenu = TRUE)
g <- data.frame(id_placette = "2020_1", trophic = 5)
t <- data.frame(id_placette = "2020_1", type = "T2")
plot_types_table(p, g, list(trophic = 4), t, t, oob = data.frame(trophic = 5.2))
#>   id_placette campagne idp ser greco trophic trophic_oob trophic_cl
#> 1      2020_1     2020   1 C20     C       5         5.2          2
#>   trophic_cl_oob type_avant_fusion type retenu source_trophic
#> 1              2                T2   T2   TRUE flore_observee
#>   apprentissage_trophique sylvostation_version
#> 1                    TRUE            2026.11.0
```
