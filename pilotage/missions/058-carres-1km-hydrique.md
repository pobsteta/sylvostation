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
