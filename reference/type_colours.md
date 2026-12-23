# Couleurs des types de stations

Une couleur par type, partagée par toutes les cartes qui dessinent les
types (rapport). Pour un code `Tn-Hn-Bn` : la classe trophique (T) donne
la **teinte de base** et un chroma (T1 bleu-violet, T2 du saumon au
rose, T3 vert, T4 magenta) ; la classe hydrique (H) donne la **clarté**
de base (la plus sèche la plus sombre) ; le bioclimat (B) décale la
teinte, le chroma et la clarté (de +14 à -9 points de clarté selon la
classe B). En vision normale, la lecture « teinte = trophique, clarté =
hydrique » s'en trouve affaiblie : c'est le prix de la lisibilité pour
les daltoniens. Parmi les 64 couleurs, 32 sont hors du gamut sRGB et
recalées par `fixup = TRUE` : le chroma réellement affiché n'est pas
celui du code. Les 24 paramètres ont été cherchés par une recherche
locale qui maximise l'écart de couleur (ΔE, CIELAB) entre types voisins
(un seul gradient change d'un cran), en vision normale **et** simulée
deutéranope, protanope et tritanope (`colorspace`, sévérité 1) (mission
050). Sur les 25 types du run 048 : ΔE \>= 10 entre types voisins dans
les quatre visions, et \>= 7 entre deux types quelconques. Sur les 64
codes possibles, ΔE \>= 9,5 entre types voisins. Avec 25 couleurs, deux
types **non voisins** restent proches pour un daltonien (le minimum
était inférieur à 2 avant la mission 050) : la couleur seule ne suffit
donc pas toujours, et le rapport écrit aussi le numéro du type sur les
plages (repère qui ne dépend pas de la couleur). Si un code n'a pas la
forme `Tn-Hn-Bn` (`n` de 1 à 4), tous les types reçoivent la palette
qualitative `"Dark 3"` de
[`grDevices::hcl.colors()`](https://rdrr.io/r/grDevices/palettes.html)
(repli).

## Usage

``` r
type_colours(types)
```

## Arguments

- types:

  Vecteur de codes de types (`"T1-H2-B3"`) et, au besoin, `"alluviale"`
  ou `"tourbeuse"`, par exemple `legende$type`.

## Value

Un vecteur de couleurs hexadécimales, de même longueur et dans le même
ordre que `types` ; deux codes identiques reçoivent la même couleur.

## Details

Les classes azonales `alluviale` et `tourbeuse` (mission 055) ont une
couleur fixe, sombre (violet vif et brun), à ΔE \>= 14 de tout code
`Tn-Hn-Bn` et entre elles dans les quatre visions.

## Examples

``` r
type_colours(c("T1-H1-B1", "T4-H3-B2"))
#> [1] "#3596E1" "#F260B1"
```
