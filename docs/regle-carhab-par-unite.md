# Station et CarHab par unité : règle de comparaison

Écrite le 2026-12-30 (mission 416), **avant tout résultat de cette comparaison**. La modifier après
avoir vu des résultats se dit ici, avec la date et la raison.

**CarHab est une prédiction** (modèle national au 1/25 000), pas une observation. Un accord ne prouve
pas que la carte est juste ; un désaccord dit seulement où aller voir. Rien n'est calé ni corrigé sur
CarHab. L'arbitre reste le relevé de terrain.

## Unités
Les polygones fournis par l'appelant ; à défaut le contour entier. Seules comptent les cellules (20 m)
de l'unité qui ont une valeur de station.

## Niveaux (trois : bas, moyen, haut)

| | bas | moyen | haut |
|---|---|---|---|
| Acidité / richesse, CarHab `acidite_edaphique` | très acide, légèrement acide | neutre | basique, hyperbasique |
| Eau, CarHab `humidite_edaphique` | assez sec | mésique | légèrement humide |
| Station (`ph` pour l'acidité, `hydric`, médiane de l'unité) | sous le 1er tercile | entre les deux | au-dessus du 2e tercile |

Les terciles de la station sont ceux des **placettes IFN de la région** (GRECO) telles que la chaîne les
classe (`greco_plot_values()`, cible `placettes_greco`) : richesse = **prédiction hors sac** du modèle
aux placettes ; eau = contrainte hydrique calculée aux placettes. Ils ne dépendent ni de CarHab ni de la
forêt comparée. Plus haut = plus riche, plus humide.

### Note du 2026-12-30 (relecture de la PR 18), changement fait avant tout résultat réel
La première écriture prenait la richesse **observée** (`grad_trophique`, flore). La carte est une
prédiction, plus resserrée : ses unités seraient tombées trop souvent dans le niveau moyen. On prend la
prédiction hors sac, comme les bornes des types (mission 048). Aucune comparaison sur un vrai livrable
n'avait tourné, et aucun résultat CarHab n'a été regardé pour ce choix.

Pour l'eau, la question existe en partie (la carte ajoute l'ensoleillement et une réserve utile
apprise), mais il n'y a pas de prédiction hors sac de la contrainte hydrique. On garde les valeurs des
placettes, comme les bornes hydriques des types (décision de Pascal, mission 048). L'écart de répartition
entre carte et placettes, mesuré alors en D11, reste une limite de la comparaison de l'eau.

### Note du 2026-12-30 (seconde relecture), avant tout résultat CarHab réel : l'eau distingue très peu
L'eau de la carte est un **calcul**, pas une prédiction : elle garde les seuils des placettes. Sur le
livrable C20 (relevé du relecteur, sans regarder CarHab), **96,6 % des cellules tombent en « bas » et
aucune en « haut »**. L'axe de l'eau distingue donc très peu, et **un accord sur l'eau ne prouve pas
grand-chose**. Les seuils ne sont pas changés.

### Changement du 2026-12-31 (mission 425) : l'acidité se compare au pH, plus à `trophic`
**Raison** : `trophic` est la moyenne des indices de pH et d'azote des plantes ; un sol calcaire pauvre
en azote y tombe au milieu ou en bas, et CarHab `acidite_edaphique` ne parle que d'acidité.
**Aveu** : le résultat de Couchey était connu au moment du changement (270 ha sur 677,5 dits pauvres
ou très pauvres sur des sols presque tous calcaires). Couchey ne prouve donc rien sur ce point.
Mêmes niveaux, même verdict. Station = carte `ph` (`ph_azote.tif`, indice de pH des plantes, pas un pH mesuré) ; terciles = pH **prédit hors
sac** aux placettes IFN de la GRECO. Carte pH non livrée (seuil de `ph-azote-controle-sols.md`) :
acidité « pas comparable ». La ligne « richesse » ci-dessus ne vaut plus pour l'acidité.

## Engorgement, à part de la réserve en eau
Les classes « humide à nappe circulante » et « détrempé à nappe stagnante » parlent de nappe, pas de
réserve utile : elles sont **retirées** de la comparaison de l'eau, et leur part est donnée à part
(`part_engorgee_carhab`). La station n'a pas de couche d'engorgement dans son livrable : l'engorgement
est toujours « pas comparable ».

## Verdict par unité, pour l'eau et pour l'acidité
- **d'accord** : même niveau ;
- **pas d'accord** : niveaux opposés (bas contre haut) ;
- **pas comparable** : écart d'un seul niveau (ni accord ni désaccord) ; CarHab couvre moins de la moitié
  des cellules de l'unité ; aucun niveau CarHab n'atteint la moitié des cellules couvertes ; pour l'eau,
  engorgement sur la moitié ou plus ; station sans valeur ; références régionales absentes ; carte
  hydrique en repli (`repli_ru`, autre unité) pour l'eau.

## Limites
L'eau des placettes n'a pas la
correction d'ensoleillement de la carte. Les seuils (moitié, terciles) sont des choix provisoires.

## CarHab absent ou hors ligne
La station est rendue quand même ; la comparaison porte le statut `indisponible` et la raison.
