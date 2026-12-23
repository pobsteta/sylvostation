# Seuils des gradients calculés sur les placettes IFN d'une GRECO

Calcule, pour chaque gradient, des bornes de classes par **quantiles des
placettes IFN de toute la GRECO** (quartiles pour 4 classes), et non
plus des cellules de l'emprise : un même code de type veut ainsi dire la
même chose dans toutes les SER d'une GRECO, y compris pour une forêt à
cheval sur deux SER (mission 048). La grille IFN est un échantillon
systématique de la forêt : ses quartiles approchent ceux de la surface
forestière de la GRECO.

## Usage

``` r
greco_thresholds(
  placettes,
  n_classes = c(trophic = 4L, hydric = 4L, bioclim = 4L),
  source = "placettes IFN de la GRECO",
  min_placettes = 100L
)
```

## Arguments

- placettes:

  Tableau (une ligne par placette) de colonnes numériques, une par
  gradient ; un `sf` est accepté (la géométrie est ignorée).

- n_classes:

  Vecteur nommé : nombre de classes par gradient (défaut : 4 partout).

- source:

  Texte : d'où viennent les valeurs (par exemple « placettes IFN de la
  GRECO D, prédiction hors sac du modèle »). Un vecteur nommé par
  gradient est accepté.

- min_placettes:

  Effectif minimal par gradient (défaut 100, **provisoire** ; le
  pipeline réel passe 30 seulement en mode hors ligne, `offline: true`,
  dont l'extrait n'a que quelques dizaines de placettes) : en dessous,
  la fonction s'arrête (des bornes sur trop peu de placettes ne tiennent
  pas).

## Value

Comme
[`default_thresholds()`](https://pobsteta.github.io/sylvostation/reference/default_thresholds.md)
: liste nommée de bornes strictement croissantes, attributs
`provisoire = TRUE` (libellés provisoires), `source` et `n` par
gradient.

## Details

Ce que la fonction reçoit est une **valeur par placette** déjà choisie
par l'appelant, sur l'échelle de la carte (voir
[`greco_plot_values()`](https://pobsteta.github.io/sylvostation/reference/greco_plot_values.md))
; aucune variable fine n'est lue ici (règle des 700 m). Les NA sont
écartés gradient par gradient (le nombre de placettes peut différer d'un
gradient à l'autre). Si les quantiles ne sont pas strictement croissants
(trop d'ex aequo), la fonction s'arrête plutôt que de réduire en silence
le nombre de classes.

## Examples

``` r
set.seed(1)
p <- data.frame(trophic = rnorm(300, 4.5), hydric = rnorm(300, -25, 8),
                bioclim = rnorm(300))
th <- greco_thresholds(p, source = "placettes d'essai")
thresholds_table(th)
#>   gradient n_classes                              bornes            source
#> 1  trophic         4         3.91095 | 4.46156 | 5.17273 placettes d'essai
#> 2   hydric         4      -30.5858 | -25.3346 | -19.5618 placettes d'essai
#> 3  bioclim         4 -0.8509240 | -0.0690834 | 0.6898990 placettes d'essai
#>   n_placettes
#> 1         300
#> 2         300
#> 3         300
```
