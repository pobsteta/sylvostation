# Mission 056 — classe hydrique et sa fiabilité, à partir de la loi de la RU

## Mission

**En une phrase (quoi, et pourquoi) :** remplacer, sur la carte hydrique, la RU apprise
ponctuelle (trop uniforme, sans compétence locale) par **sa loi** dans chaque cellule, en
déduire **la probabilité de chaque classe H**, afficher la classe la plus probable et une carte
de fiabilité, puis passer `etp_carte` à `safran_rapport`. Ainsi la carte hydrique aura la même
échelle que ses bornes et dira où elle est sûre (décision de Pascal du 2026-11-22 : « B »).

**Redite par l'agent :** _à compléter par l'agent._

## Ce qu'on sait (missions 039, 052, 054 ; journal du 2026-11-22)

- La RU apprise (cible `ru_map`, `_targets.R` l. ~508) n'a pas de compétence locale : r = 0,05 aux
  63 placettes de l'emprise, et aucune cellule sous 40 mm contre 25 % des placettes. Le niveau
  est juste (médiane 94 mm), mais la dispersion est trop faible.
- Écart-type de l'Istress : 14,5 aux placettes contre environ 8 sur la carte.
- ETP : depuis 054, `hydric_stress_grid(etp_carte = "safran_rapport")` met la carte sur l'ETP
  SAFRAN des placettes. Seule, cette correction rend la carte trop humide (classes
  5/30/45/19 % contre 35/30/25/10 % aux placettes). C'est pourquoi le défaut est resté `penman`.
- L'Istress croît de façon monotone quand la RU baisse, à climat donné. Il suffit donc de
  calculer BILJOU pour quelques quantiles de RU par cellule, et non par tirage.

## Points à trancher par le dev, mesures à l'appui (plan court avant code)

1. **Loi de la RU par cellule.** Choisir entre :
   - les résidus de validation croisée spatiale de `ru_cv`, éventuellement par classe de
     lithologie ;
   - des forêts de quantiles (`ranger`, `quantreg = TRUE`) ;
   - une autre méthode justifiée.

   Le critère est le **calage** : en validation croisée spatiale par blocs (les mêmes que
   `ru_cv`), la part des placettes dans l'intervalle à 80 % doit être proche de 80 %.
2. **Probabilités de classe H.** Calculer, par cellule, l'Istress à K quantiles de RU, puis
   P(H1)…P(H4) avec les bornes GRECO (−31,01 / −18,29 / −9,56).
   - Donner K et le coût en temps sur l'emprise D11.
   - Vérifier que la somme des probabilités vaut 1.
3. **Échelle.** Donner les parts de surface D11 en espérance des probabilités, avec
   `etp_carte = safran_rapport`, et les comparer aux 63 placettes (35/30/25/10 %) et aux 25 %
   visés pour la GRECO. Donner aussi les parts de la classe la plus probable, en disant
   l'écart entre les deux.
4. **Fiabilité affichée.** Choisir la probabilité de la classe retenue, ou un indice à dire.
   Le rapport doit montrer la carte de la classe la plus probable et, à côté, la carte de
   fiabilité, avec une phrase de lecture pour un forestier.
5. **Types de station.** Le type d'une cellule prend la classe H la plus probable. Écrire
   aussi `prob_H1..4` dans les sorties raster (`types_proba_hydrique.tif` ou nom proche) et
   donner, par type, la fiabilité moyenne de sa composante H.

## Sources

- `R/hydrique.R` (`hydric_stress_grid()` l. ~956, `.biljou_ru()`, `ru_fill_by_cell()`) et
  `_targets.R` (`ru_learn`, `ru_model`, `ru_cv`, `ru_map`, `hydric_grid` l. ~438, `cell_types`,
  `evidence`) ;
- `R/typologie.R` (`discretise()`, `merge_rare()`) et `inst/rapport/rapport.qmd` ;
- missions 039, 052 et 054, ADR 0006 et son avenant, journal du 2026-11-22.
- Store réel en lecture seule : `.claude/worktrees/wt048run/_targets`. Travailler sur une copie.

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | en partie : la loi de la RU est à choisir sur mesure de calage | plan court d'abord, puis code sans attendre si rien ne bloque |
| Les moyens ? | oui : store wt048run (copie), extraits démo | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale) ; la carte
est montrée à Pascal avant fusion.

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :**
  - modifier `R/hydrique.R` et `R/typologie.R` ;
  - ajouter une fonction de loi de la RU (par exemple `ru_quantiles()`) et une fonction de
    probabilité de classe (par exemple `class_probabilities()`) ;
  - ajouter les cibles nécessaires dans `_targets.R` ;
  - modifier les sorties et le rapport : cartes, phrase de lecture, ligne de preuves, limites ;
  - mettre la clé `etp_carte: safran_rapport` dans `config.yml`, ou ajouter une clé
    `hydrique_classe: probabiliste | ponctuelle`, documentée, avec `ponctuelle` gardée pour
    revenir en arrière ;
  - modifier les tests, le roxygen, `NEWS.md` et l'avenant à l'ADR 0006.
- **Câblé :**
  - règle des 700 m : la RU aux placettes vient de la texture de la placette, et les
    covariables de RU sont larges ou moyennées dans 700 m ;
  - aucune variable fine aux placettes ;
  - bornes GRECO inchangées ;
  - probabilités dans [0 ; 1] et de somme 1, avec un test ;
  - un test sur une cellule à RU connue et étroite, qui doit retomber sur la classe
    ponctuelle ;
  - mode démo fonctionnel ;
  - chaînes ASCII ou `\uXXXX` dans `R/` ;
  - `check_pkgdown()` sans erreur ;
  - rapport rendu sans réseau.
- **Ne doit pas :**
  - changer les modèles trophique ou bioclimat, les bornes, la règle azonale ou la palette ;
  - toucher `data/sorties/` ;
  - toucher `wt048run`, qui est en lecture seule : travailler sur une copie du store.

## Attendus

1. Plan court :
   - méthode de la loi de RU et son calage chiffré ;
   - K et coût en temps ;
   - parts de classes attendues.
2. Code et tests.
3. Images (scratchpad) rendues sur une copie du store, à montrer à Pascal avant fusion :
   - la carte de la classe H la plus probable ;
   - la carte de fiabilité ;
   - la carte des types.
4. Dans le compte rendu :
   - parts de surface H, en probabilités et en classe la plus probable ;
   - calage de l'intervalle à 80 % ;
   - fiabilité moyenne par type.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur. Pascal voit la carte avant fusion. Ensuite, relance du run
réel D11.
