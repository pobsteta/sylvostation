# Valeur de chaque gradient aux placettes IFN, sur l'échelle de la carte

Prépare le tableau que
[`greco_thresholds()`](https://pobsteta.github.io/sylvostation/reference/greco_thresholds.md)
découpe en quartiles. Choix (mission 048, mesures sur le store de la
mission 044) :

## Usage

``` r
greco_plot_values(placettes, modele_trophique, donnees_trophiques)
```

## Arguments

- placettes:

  Tableau des placettes (colonnes `id_placette`, `hydric`, `bioclim`) ;
  un `sf` est accepté.

- modele_trophique:

  Modèle `sylvo_gradient` de méthode `ranger`
  ([`fit_gradient()`](https://pobsteta.github.io/sylvostation/reference/fit_gradient.md)).

- donnees_trophiques:

  Données passées à
  [`fit_gradient()`](https://pobsteta.github.io/sylvostation/reference/fit_gradient.md)
  pour ce modèle (les lignes ajustées sont `modele_trophique$rows` ;
  colonne `id_placette`).

## Value

Un `data.frame` `trophic`, `hydric`, `bioclim`, une ligne par placette
de `placettes` (NA là où la valeur manque ou où la placette n'a pas
servi au modèle).

## Details

- **trophique** : prédiction **hors sac** (OOB) du modèle aux placettes,
  c'est-à-dire la grandeur cartographiée (sortie d'un modèle, plus
  resserrée que la valeur observée) ; chaque placette est prédite sans
  l'avoir servi à l'ajuster. L'étanchéité n'est pas totale : l'encodage
  de la lithologie du modèle trophique est fait avec toute la partie
  d'apprentissage (`oof = FALSE`, choix de la mission 035), si bien que
  la valeur de la placette y entre un peu ; la prédiction OOB est donc
  légèrement optimiste ;

- **hydrique** : l'indice calculé aux placettes (`-Istress`, BILJOU,
  sans relief fin : règle des 700 m). La carte hydrique n'est pas un
  modèle mais le même calcul avec le rayonnement de la pente ; la
  prédiction du modèle hydrique n'est pas la grandeur cartographiée et
  n'est pas utilisée. Les deux échelles ne sont **pas identiques**
  (relief fin et réserve utile de la maille absents des placettes) ;

- **bioclimat** : le score de
  [`apply_bioclim()`](https://pobsteta.github.io/sylvostation/reference/apply_bioclim.md)
  aux placettes (même axe que la carte).

## Examples

``` r
if (FALSE) { # \dontrun{
greco_plot_values(ifn_gradients, models$trophic, train$trophic)
} # }
```
