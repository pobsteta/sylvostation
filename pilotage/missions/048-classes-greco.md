# Mission 048 — 4 classes par gradient, bornes calculées sur la GRECO à partir des placettes IFN

## Mission

**En une phrase (quoi, et pourquoi) :** découper chaque gradient (trophique, hydrique,
bioclimat) en **4 classes** dont les bornes sont les quartiles calculés **sur les placettes IFN
de toute la GRECO**, et non plus sur les cellules de l'emprise, pour qu'un même code de type
veuille dire la même chose dans toutes les SER d'une GRECO, y compris pour une forêt à cheval
sur deux SER (décisions de Pascal du 2026-11-21 : « 4 c'est parfait », solution B « oui »).

**Redite par l'agent :** _à compléter par l'agent._

## Pourquoi les placettes IFN

La grille IFN est un échantillon systématique de la forêt : les quartiles calculés sur les
placettes de la GRECO approchent les quartiles de la surface forestière de la GRECO, sans avoir à
cartographier toute la GRECO. Les modèles sont déjà calibrés à la GRECO depuis la mission 035
(2 893 placettes trophiques, 2 827 hydriques en GRECO D).

## Points à trancher par le dev, mesures à l'appui (plan court avant code)

1. **Quelle valeur aux placettes** sert aux quartiles, pour qu'elle soit sur la même échelle que
   la carte : la prédiction du modèle aux placettes (recommandé par l'orchestrateur, c'est la
   grandeur cartographiée) ou la valeur observée ? Pour l'hydrique, la carte est `-is_topo`
   (relief fin) alors que les placettes portent une valeur sans relief fin (règle des 700 m) ;
   pour le bioclimat, le score de `apply_bioclim` aux placettes. Dire pour chaque gradient ce qui
   est comparable et ce qui ne l'est pas.
2. **Écart attendu** : la carte, plus dispersée que les placettes, aura des classes extrêmes plus
   grandes. Le mesurer sur le store 044 : part de surface de chaque classe dans l'emprise D11
   avec les nouvelles bornes, contre 25 % visé à l'échelle de la GRECO.
3. **Fusion des types rares** : 4 × 4 × 4 = 64 combinaisons possibles ; vérifier que
   `merge_rare()` garde un nombre de types lisible et le dire.

## Sources

- `R/typologie.R` (`default_thresholds()`, `discretise()`, `merge_rare()`, `type_labels()` de 047),
  `_targets.R` (cibles `thresholds`, `cell_types`, mode réel l. ~750), `R/pipeline_reel.R`
  (`bioclim_axis()`, `apply_bioclim()`), `R/hydrique.R` ; journal des missions 033, 035, 039, 047 ;
  `docs/brief-technique.md` (nombre de classes du bioclimat).

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | en partie : choix de la valeur aux placettes à mesurer | plan court d'abord, puis code sans attendre si rien ne bloque |
| Les moyens ? | oui : store 044 en lecture seule, extraits démo | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale).

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** `default_thresholds()` (ou une nouvelle fonction `greco_thresholds()`) qui calcule les
  quartiles sur un tableau de placettes ; `n_classes = 4` pour les trois gradients ; cibles de
  `_targets.R` en mode réel (bornes depuis les placettes de la GRECO, écrites dans une sortie
  `seuils_types.csv` avec la source et le nombre de placettes) ; mode démo : 4 classes par
  quantiles sur les cellules, comme avant ; vocabulaire `n = 4` de `vocabulaire_types.csv` ;
  rapport (dire d'où viennent les bornes) ; tests, roxygen, NEWS.md.
- **Câblé :** règle des 700 m (aucune variable fine aux placettes) ; bornes strictement
  croissantes ; un test qui vérifie qu'une placette de valeur connue tombe dans la bonne classe ;
  chaînes ASCII ou `\uXXXX` dans `R/` ; `check_pkgdown()` sans erreur.
- **Ne doit pas :** changer un modèle ou une variable ; toucher `config.yml` sans le dire (une clé
  `n_classes` ou `seuils_source` est permise si elle est documentée), `data/sorties/`, les stores
  `wt035run` et `wt044run` (lecture seule).

## Attendus

1. Bornes GRECO D sur le store 044 (tableau : gradient, bornes, nombre de placettes) ; part de
   surface par classe dans D11 ; nombre de types avant et après fusion ; image de la carte des
   types avec les nouvelles classes et leurs libellés.
2. Code et tests.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; ensuite relance du run réel D11 pour voir le résultat.
