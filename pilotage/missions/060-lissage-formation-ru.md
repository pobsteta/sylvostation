# Mission 060 — effacer les escaliers de la carte hydrique en lissant la formation géologique

## Mission

**En une phrase (quoi, et pourquoi) :** deux choses, dans l'ordre (accord de Pascal du
2026-11-24 : « Oui je valide ») :

1. Écrire dans le rapport que les limites rectilignes ou en escalier de la carte hydrique
   viennent de la carte géologique et de sa maille de 100 m, et ne sont pas des limites de
   station.
2. Lisser la couche de formation géologique (`coarse_formation_enc`) **avant la prédiction
   de la RU apprise** (`ru_map`). Les escaliers de 100 m disparaissent ainsi, et le niveau de
   RU propre à chaque roche est gardé.

**Redite par l'agent :** _à compléter par l'agent._

## Ce qu'on sait (mission 059, `pilotage/missions/059-bords-droits-hydrique.md` R3 à R7)

- **D'où viennent les escaliers.** `formation_encoded_layer()` (`R/geologie.R`, l. ~572)
  prend le mode dans 700 m, calculé à 100 m, puis rééchantillonne au plus proche voisin.
  Résultat sur la fenêtre de 6 km : à la limite de formation, la RU saute de 15,3 mm (contre
  1,7 mm ailleurs) et la classe H change dans 43 % des cas (contre 17 %).
- **Lissage essayé par le dev de 059** (moyenne mobile de 21 cellules, 420 m, sur la
  fenêtre) :
  - saut ramené à 2,8 mm, changement de classe à la limite à 23 % (fond : 16 %) ;
  - 14,5 % des cellules changent de classe ; H1 passe de 11,3 % à 16,4 % ;
  - fiabilité de 0,3995 à 0,409 ; aucun surcoût de calcul.
- **Retirer la géologie n'est pas la solution** : 39 % des cellules changent de classe. Le
  niveau de RU par roche est une information réelle.
- **La lithologie (polygones BD Charm-50)** est une limite géologique réelle, cartographiée
  au 1/50 000. Elle est **gardée**, et dite dans le rapport.
- **Attention :** `coarse_formation_enc` sert aussi au modèle trophique (`_targets.R`
  l. ~613-617, `R/ancrage.R`). **La mission ne touche que la RU** ; la couche du modèle
  trophique reste inchangée.

## Points à trancher par le dev, mesures à l'appui

1. **Où lisser.**
   - Lisser la covariable au moment de prédire `ru_map` (option à privilégier), ou lisser
     `ru_map` elle-même.
   - Le modèle de RU a appris sur la covariable non lissée. Mesurer en **validation croisée
     spatiale par blocs** (les mêmes que `ru_cv`) si la prédiction sur une covariable lissée
     perd en justesse : R², RMSE, et calage de la loi de RU de 056 (intervalle à 80 %).
   - Si la perte est notable, essayer d'apprendre aussi sur la covariable lissée aux
     placettes. Celle-ci reste une variable large, moyennée dans 700 m et au-delà : la règle
     des 700 m tient.
2. **Rayon du lissage.** Essayer 200, 420 et 600 m environ. Choisir sur le compromis entre
   le saut aux limites et la justesse en validation croisée.

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | oui : le lissage a été mesuré en 059 ; reste la validation croisée | plan court, puis code |
| Les moyens ? | oui : copie du store wt048run, scripts de `scratchpad/m059/` | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale) ; la carte
est montrée à Pascal avant fusion.

## Harnais

- **Peut :**
  - modifier `R/geologie.R` et `R/sols.R`, ou là où la RU est prédite, ainsi que
    `_targets.R` ;
  - ajouter une clé de `config.yml`, par exemple `ru_formation_lissage_m` (0 = sans lissage,
    retour arrière exact), documentée ;
  - modifier le rapport (phrase de limite : étape 1, à commiter en premier), les tests, le
    roxygen et `NEWS.md`.
- **Câblé :**
  - règle des 700 m (aucune variable fine aux placettes IFN ; `assert_no_fine_extract_on_ifn`
    inchangé) ;
  - EPSG:2154 ;
  - modèle trophique, bornes GRECO, loi de la RU (méthode) et règles `seche` et azonale :
    inchangés ;
  - un test qui montre qu'une marche de formation devient une rampe ;
  - un test qui montre qu'avec la clé à 0, le résultat est identique bit à bit ;
  - chaînes ASCII ou `\uXXXX` dans `R/` ; `check_pkgdown()` sans erreur ;
  - un commit par étape ;
  - calculs de plus de 9 minutes environ en arrière-plan, avec un journal ;
  - la machine chauffe : pas de calcul parallèle lourd.
- **Ne doit pas :**
  - toucher `wt048run` (lecture seule ; travailler sur une copie du store) ;
  - toucher `data/sorties/`.

## Attendus

1. Phrase de limite dans le rapport (commit 1).
2. Plan chiffré : validation croisée avec et sans lissage pour 2 ou 3 rayons ; rayon retenu.
3. Code et tests ; suite complète lancée **en arrière-plan**, verdict FAIL/PASS.
4. Mesures sur la fenêtre de 6 km et sur D11 entier :
   - saut de RU et changement de classe aux limites de formation, avant et après ;
   - part des cellules qui changent de classe H et de type ;
   - parts H1 à H4 et fiabilité moyenne ;
   - temps.
5. Images (scratchpad), à montrer à Pascal avant fusion : classe H et types, avant et après,
   en zoom et sur D11 entier.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur (délégation totale). Pascal voit la carte avant fusion.
