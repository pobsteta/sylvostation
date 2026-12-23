# Mission 058 — effacer les carrés de 1 km de la carte hydrique

## Mission

**En une phrase (quoi, et pourquoi) :** faire disparaître les marches de 1 km de la carte
hydrique (classe la plus probable et fiabilité). Pour cela, la météo, la correction d'altitude et
l'Istress ne doivent plus être constants par nœud de calcul de `hydric_stress_grid()` : ils
doivent varier de façon continue d'une cellule à l'autre, sans multiplier le temps de calcul.
C'est la suite de la 057 : mesoclim ne fait pas mieux, il faut donc traiter la cause (accord de
Pascal du 2026-11-24).

**Redite par l'agent :** supprimer les marches de 1 km de la carte hydrique en rendant par cellule (et non par nœud de 1 km) la météo, la correction d'altitude et l'Istress de `hydric_stress_grid()`, sans plus que doubler le temps de calcul.

## Ce qu'on sait

- **Mesure de la relecture de 056 :**
  - L'écart entre cellules voisines est 3,5 fois plus fort au bord d'un nœud qu'à
    l'intérieur.
  - Au bord d'un nœud, une cellule sur quatre change de classe H ; à l'intérieur, une sur huit.
- **Cause probable** (`R/hydrique.R`, l. ~1184-1270, lu par l'orchestrateur). Toutes les
  cellules d'un nœud de `node_res` = 1 000 m partagent :
  - la même série SAFRAN, interpolée au centre du nœud (`.safran_point(large, Wn[u, ])`) ;
  - la même correction de température `dT = t_lapse * (zn - zb)`, où `zn` est l'**altitude
    moyenne du nœud** et non celle de la cellule ;
  - les mêmes poids mensuels de k (rayonnement du nœud) ;
  - les mêmes tables BILJOU (`.interp_table`), interpolées en k et en RU, mais pas dans
    l'espace.

  Les deux premiers points sont à vérifier en premier : ce sont des pistes, pas des preuves.
- **057** (`docs/referentiels.md` § 44.5.2 et 44.6) : la méthode actuelle de température
  (4 voisines + gradient SAFRAN) est la plus juste, il faut la garder. Seule change la façon de
  la répartir sur les cellules.
- **Coût actuel :** `hydric_grid` prend 28 min 47 s sur D11 (run réel après 056).

## Pistes (à mesurer, pas à imposer)

1. **Interpolation spatiale des sorties.** Chaque nœud garde son calcul ; l'Istress (et les
   quantiles de 056) d'une cellule est interpolé bilinéairement entre les 4 nœuds les plus
   proches, en évaluant la table de chaque nœud au k et à la RU de la cellule.
2. **Correction d'altitude par cellule.** Ajouter une dimension « dT » aux tables du nœud
   (deux ou trois valeurs autour du dT moyen), puis interpoler à l'altitude de la cellule.
3. Toute autre méthode justifiée par la mesure.

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | en partie : la cause est à confirmer | diagnostic chiffré d'abord, puis code sans attendre si rien ne bloque |
| Les moyens ? | oui : store `.claude/worktrees/wt048run/_targets` (copie), mode démo | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale) ; la carte
est montrée à Pascal avant fusion.

## Harnais

- **Peut :**
  - modifier `R/hydrique.R` (`hydric_stress_grid()` et ses aides) et `_targets.R` si besoin ;
  - ajouter une clé de `config.yml`, documentée, avec la méthode actuelle gardée pour revenir
    en arrière ;
  - modifier les tests, le roxygen et `NEWS.md` ;
  - modifier le rapport (phrase de limite sur les carrés).
- **Câblé :**
  - règle des 700 m : aucune variable fine aux placettes IFN ;
  - EPSG:2154 ;
  - bornes GRECO, loi de la RU de 056, règle d'égalité `seche` : inchangées ;
  - un test qui montre qu'une marche artificielle au bord d'un nœud disparaît (ou baisse d'un
    facteur dit) ;
  - un test qui montre que, sur un terrain plat et une météo uniforme, le résultat ne change
    pas ;
  - mode démo fonctionnel ; chaînes ASCII ou `\uXXXX` dans `R/` ; `check_pkgdown()` sans
    erreur ; commande de tests `.claude/test-command`.
- **Ne doit pas :**
  - changer la source météo, la méthode de température de 039 ou les modèles trophique et
    bioclimat ;
  - toucher `data/sorties/` ;
  - toucher `wt048run`, qui est en lecture seule : travailler sur une copie du store.

## Attendus

1. **Diagnostic chiffré, avant code :** part de chacune des causes dans les marches, mesurée en
   les neutralisant une à une sur un extrait de D11.
2. **Méthode retenue et sa mesure :**
   - rapport bord contre intérieur, avant et après (cible : proche de 1) ;
   - changements de classe au bord et à l'intérieur ;
   - temps de `hydric_grid` sur D11 (au plus deux fois le temps actuel, sinon le dire) ;
   - parts H1 à H4 et fiabilité moyenne, avant et après.
3. Code et tests.
4. Images (scratchpad), rendues sur une copie du store, à montrer à Pascal avant fusion :
   classe la plus probable, fiabilité et carte des types, avant et après.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur (délégation totale). Pascal voit la carte avant fusion et peut
reprendre la main.

## Diagnostic chiffré (agent, 2026-11-24)

Extrait de D11 : fenêtre de 300 x 300 cellules de 20 m (6 km x 6 km, alignée sur les nœuds de
1 km), 10 années SAFRAN (2010-2019), config du run réel (`safran_rapport`, 19 quantiles de RU,
`t_lapse`), copie du store `wt048run`. Chaque cause est neutralisée seule, dans une copie de
`hydric_stress_grid()` (hors package) : série commune à toute la fenêtre, `dT` = 0 et altitude de
Penman = altitude des mailles interpolée (au lieu de la moyenne du nœud), poids mensuels de k
communs. Rapport = écart moyen entre voisines au bord d'un nœud / à l'intérieur (Istress,
couche `is_topo`) ; changement de classe H = classe la plus probable (égalité `seche`).

| Variante | rapport bord/intérieur | rapport (fiabilité) | classe change au bord | à l'intérieur |
|---|---|---|---|---|
| actuel | 2,13 | 1,74 | 27,3 % | 17,7 % |
| série météo commune | 2,02 | 1,70 | 25,5 % | 18,1 % |
| dT et altitude de Penman neutres | **1,38** | 1,23 | 21,2 % | 17,7 % |
| poids mensuels de k communs | 2,13 | 1,74 | 27,2 % | 17,7 % |
| les trois | 1,29 | 1,18 | 20,9 % | 18,7 % |

Sur le run complet (562 500 cellules), le même calcul donne 2,86 (Istress), k_sv 1,00, RU 1,32.
**Lecture : la cause est la correction d'altitude par nœud (dT et altitude de Penman, altitude
moyenne du nœud), pour l'essentiel ; la série météo du nœud compte pour une petite part
(0,1) ; les poids mensuels de k n'y sont pour rien.** Limite : neutraliser dT enlève aussi la
vraie variation d'altitude à l'intérieur du nœud, donc le plancher de 1,3 est un peu bas.

## Méthode retenue et mesures (agent, 2026-11-24)

**Deux étapes, deux clés de `config.yml` (vraies, retour arrière : `false`).**

1. `hydric_dt_cellule` (`dt_cellule`) : la température et l'altitude de Penman de chaque cellule,
   non de l'altitude moyenne du nœud. Le nœud garde sa table BILJOU ; deux tables d'écart (pour les
   décalages extrêmes `e = t_lapse x (z_cellule - z_nœud)` des cellules, 5 classes de k et le plat) donnent une
   correction quadratique en `e`, interpolée en k et en RU. Cause n° 1 du diagnostic.
2. `hydric_interp_noeuds` (`interp_noeuds`) : la valeur de chaque cellule est la moyenne, pondérée
   bilinéairement par sa position, des valeurs que lui donnent les tables des **4 nœuds les plus proches**
   (chacune au k, à la RU et à la température de la cellule). La table d'un nœud est bâtie sur les cellules
   des 4 carrés voisins (classes de k, RU, `e`). Cause n° 2 : la météo (pluie, rayonnement) du centre du nœud.

**Pourquoi les deux.** Avec `dt_cellule` seul, le rapport tombe de 2,13 à 1,29 sur l'extrait humide (centre), mais
reste à 2,34 sur l'extrait sec (sud-est de D11, 68 % de H1) : neutraliser la série du nœud le ramène à 1,30. La série
du nœud pèse donc la moitié des marches en terrain sec (piste 1 de la fiche). Les poids mensuels de k n'y sont pour rien.

| Extrait de D11 (300 x 300 cellules, 10 ans) | actuel | `dt_cellule` | + série commune | `dt_cellule` + `interp_noeuds` |
|---|---|---|---|---|
| centre (humide) | 2,13 | 1,29 | 1,30 | 1,26 |
| sud-ouest | 2,56 | 1,30 | 1,14 | non mesuré |
| sud-est (sec) | 3,56 | 2,34 | 1,30 | **1,10** |

**D11 entier (562 500 cellules, 30 ans, run réel du pipeline hors pipeline, config de `wt048run`) :**

| | avant (store `wt048run`) | après (`dt_cellule` + `interp_noeuds`) |
|---|---|---|
| rapport bord/intérieur, Istress, toutes cellules | 2,86 | **1,11** |
| idem, cellules forestières | 2,69 | **1,10** |
| rapport, fiabilité de la classe H | 2,14 | 1,09 |
| classe H change entre voisines, au bord d'un nœud | 24,6 % | **13,4 %** |
| idem à l'intérieur | 13,1 % | 12,9 % |
| parts H1 / H2 / H3 / H4 (classe la plus probable) | 25,5 / 25,2 / 25,8 / 23,6 % | 25,3 / 25,6 / 25,6 / 23,5 % |
| fiabilité moyenne | 0,4375 | 0,4372 |
| Istress moyen | 17,656 | 17,659 |
| cellules dont le type change | | 14,2 % |
| temps de `hydric_grid` | 1 727 s (28 min 47 s) | 2 543 s (42 min 23 s), **x 1,47** |

Plancher de la mesure (lignes de coupure décalées de 25 cellules, sans nœud) : 1,15 (extrait). Avec `dt_cellule`
seul, D11 entier : rapport 1,81, classe qui change au bord 17,6 %, temps 2 034 s (x 1,18).
Écart table / calcul direct sur les cellules de contrôle (T de la cellule) : 0,2 à 1,1 % de l'Istress, comme avant.
Les parts H, la fiabilité et l'Istress moyen ne bougent pas : les marches sont effacées, pas la carte déplacée.
**Reste** : des formes à bords droits (triangles, grands polygones) sans rapport avec le réseau de 1 km, visibles sur
la carte de classe, hors du périmètre de cette mission (RU et lithologie ?, à vérifier).

## Précisions après relecture (agent, 2026-11-24)

- Avec `interp_noeuds`, l'attribut `ecart` compare la table du nœud **propre** de la cellule de contrôle au
  calcul direct : il ne couvre pas l'erreur de l'interpolation spatiale entre nœuds ; `n_noeuds_k` compte
  les classes des tables élargies aux carrés voisins.
- `dt_cellule` est gardé par `corr` dans `_targets.R` (T corrigée disponible) ; `interp_noeuds` n'est pas
  gardé par `corr`, c'est correct : il ne dépend que de `safran_interpolation: bilineaire`. (L'historique
  des commits n'est pas réécrit.)
- `dt_cellule = TRUE` refuse `t_lapse = 0` (division par le gradient pour l'altitude de Penman).
- Le rapport lit la table `hydrique_parametres` (paramètres réellement appliqués) pour décrire la méthode.
- Images (`scratchpad/m058/images2/`, avant à gauche, après à droite ; `images/` = `dt_cellule` seul) :
  `classe_h_complet.png`, `classe_h_zoom.png`, `fiabilite_complet.png`, `fiabilite_zoom.png`,
  `types_complet.png`, `types_zoom.png`, `istress_complet.png`, `istress_zoom.png`.
