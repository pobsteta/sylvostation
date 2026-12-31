# Modèles du pH et de l'azote

`ph` désigne partout un **indice de pH donné par les plantes, pas un pH
mesuré** : la moyenne des valeurs indicatrices des espèces (`grad_ph`),
sans unité ; `azote` de même (`grad_azote`).

## Usage

``` r
fit_ph_azote(
  data,
  vars,
  block_size,
  block_sensibilite = NULL,
  k = 10,
  ifn_precision_m = 700,
  num_trees = 500,
  seed = 1
)
```

## Arguments

- data:

  Placettes d'apprentissage.

- vars:

  Prédicteurs.

- block_size, block_sensibilite:

  Blocs (m).

- k:

  Rétrécissement de l'encodage.

- ifn_precision_m, num_trees, seed:

  Réglages du modèle.

## Value

Liste : `fits` et `validation`.

## Details

Ajuste et valide un modèle par axe ; `data` = placettes d'apprentissage
du trophique (avec `coarse_litho_700m` et `coarse_formation_700m`),
maille large seulement.
