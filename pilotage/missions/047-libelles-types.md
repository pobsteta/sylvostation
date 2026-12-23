# Mission 047 — un libellé à côté du code de chaque type de station

## Mission

**En une phrase (quoi, et pourquoi) :** donner à chaque type (`T2-H1-B2`) un libellé lisible,
affiché à côté du code dans toutes les cartes et tous les documents générés (rapport HTML et
PDF, légendes, tables CSV, couche `types.gpkg`, clé terrain, fiches), pour qu'un forestier
comprenne le type sans table de correspondance (demande de Pascal, 2026-11-21).

**Redite par l'agent :** _à compléter par l'agent._

## Décision de l'orchestrateur (délégation totale, la plus prudente et réversible)

Les classes sont des **quantiles provisoires** (`default_thresholds()`, R/typologie.R) : elles
n'ont pas de nom écologique, et en inventer un (« acidiphile », « mésophile »…) serait faux. Le
libellé est donc **descriptif et factuel**, construit à partir :

1. du **rang** de la classe et du **sens** du gradient, lu dans le code et la doc (ex. : hydrique
   « plus haut = plus humide », `rapport.qmd`) ; un sens qui n'est pas établi dans le code ou
   `docs/` n'est pas écrit : le libellé dit alors seulement « classe k sur n » ;
2. des **bornes ou de la moyenne** de la classe dans l'unité du gradient, si cette unité est
   établie (Istress en mm, température en °C…), sinon sans unité.

Exemple de forme (à adapter à ce que le code établit) :
`T2-H1-B2 · trophie 2/4 (assez pauvre) · sec (Istress 38–52) · étage 2/2 (plus froid)`.
Un libellé court (pour les légendes de carte) et un libellé long (tables, fiches). Le tout
porte la mention **« libellé provisoire, seuils par quantiles »**. Un nom écologique (repris des
guides de stations 94, 95, 97, mission 024) reste à faire plus tard, avec Pascal.

## Sources

- `R/typologie.R` (`default_thresholds()`, `discretise()`, fusions), `R/cle.R`,
  `R/sorties.R`, `inst/rapport/rapport.qmd`, `_targets.R` ; sorties du run 044
  (`data/sorties/D11_run044/D11/legende_types.csv`, `types.csv`, `fusions_types.csv`) ;
  `docs/brief-technique.md`, `docs/spec.md` (sens et unités des gradients).

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | oui | pas de plan |
| Les moyens ? | oui : code, extraits démo, store 044 en lecture seule | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale).

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** une fonction exportée `type_labels()` (ou nom proche) dans `R/typologie.R`,
  qui rend `type`, `libelle_court`, `libelle_long` à partir des seuils et des gradients ; ajout
  des colonnes de libellé dans les tables écrites (`legende_types.csv`, `types.csv`,
  `types.gpkg`, clé terrain), dans les légendes de carte et les tableaux du rapport ; tests,
  roxygen, `_pkgdown.yml`, NEWS.md. Les types fusionnés gardent un libellé juste (celui du type
  d'accueil, ou la réunion des classes, à dire).
- **Câblé :** aucun nom écologique inventé ; un sens ou une unité non établis dans le code ou
  `docs/` ne sont pas écrits ; chaînes ASCII ou `\uXXXX` dans `R/` ; rapport rendu sans réseau ;
  légende de carte lisible (pas de chevauchement, voir 046) ; `check_pkgdown()` sans erreur ;
  un test par fonction.
- **Ne doit pas :** changer un seuil, une classe, une fusion ou un modèle ; renommer les codes ;
  toucher `config.yml`, `data/sorties/`, les stores `wt035run` et `wt044run` (lecture seule).

## Attendus

1. Libellés dans tous les produits listés ; image (scratchpad) de la carte des types du rapport
   rendue sur une copie du store 044, et extrait de `legende_types.csv` avec libellés.
2. Dans le compte rendu : la table des libellés obtenus sur le store 044, et pour chaque
   gradient la source (fichier:ligne) du sens et de l'unité retenus.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; Pascal peut reprendre la main sur la forme des libellés.
