# Mission 049 — défauts du rapport du run réel 048 (légende des types, couleurs, texte RU)

## Mission

**En une phrase (quoi, et pourquoi) :** corriger trois défauts vus dans le rapport du run réel
048 : légende des types coupée, couleurs indiscernables, texte périmé sur la RU dans l'état de
preuve. Le rapport doit être lisible et dire ce que fait vraiment la carte (accord de Pascal,
2026-11-21).

**Redite par l'agent :** corriger dans le rapport du run 048 la légende des types (lisible en entier), la palette des 25 types (mieux séparée, partagée) et le texte de l'état de preuve (RU apprise ou de maille selon `ru_carte`), sans changer aucun calcul.

## Les trois défauts (constatés par l'orchestrateur, rapport `data/sorties/D11_run048/D11/rapport.pdf`)

1. **Légende des types coupée** (p. 7, figure 2) : les libellés courts sortent à droite de la
   page (« …frais et humid »). `inst/rapport/rapport.qmd` l. ~421-427 (`graphics::legend`,
   `cex = 0.5`). Chaque libellé doit être lu en entier, sans recouvrir la carte. Pistes : légende
   sous la carte sur une ou deux colonnes, marge droite plus large, ou retour à la ligne. Le
   choix revient au dev, image à l'appui.
2. **25 couleurs trop proches** (`hcl.colors(nrow(leg), "Dark 3")`) : deux types voisins sont
   difficiles à distinguer. Proposer une palette qui sépare mieux 25 types environ. Piste :
   teinte par classe trophique et clarté par classe hydrique, si cela reste lisible. La même
   couleur doit être reprise partout où le type est dessiné (rapport, `types.gpkg`/QML s'il y en
   a un, clé). Rester lisible pour un daltonien autant que possible, et le dire.
3. **Texte périmé sur la RU** : l'état de preuve dit « RU uniforme par maille SAFRAN, provisoire :
   médiane euptf2… jamais modulée par la topographie » et donne en limite (d) « RU uniforme par
   maille ». Or la carte utilise la **RU apprise** quand `ru_carte: apprise` (`_targets.R:424-428`,
   `R/config.R:141`, mission 039). Sources du texte : `R/pipeline_reel.R:1379` et `:1396` ;
   voir aussi `R/hydrique.R:792`, `_targets.R:419`. Le texte doit suivre la RU réellement
   utilisée : la RU apprise, complétée par la RU de maille là où elle manque
   (`ru_fill_by_cell`), ou la RU de maille si `ru_carte: maille`. Le calcul ne change pas.

## Sources

- Missions 039, 046 (point 2, même texte corrigé ailleurs), 047, 048 ; journal du 2026-11-21.
- Store réel en lecture seule : `.claude/worktrees/wt048run/_targets` (copie pour rendre le
  rapport).

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | oui | pas de plan |
| Les moyens ? | oui : copie du store 048, extraits démo | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale).

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** `inst/rapport/rapport.qmd`, `R/pipeline_reel.R` (texte de l'état de preuve),
  la fonction de couleur des types si elle doit être partagée (nouvelle fonction exportée
  permise, ex. `type_colours()`), tests, roxygen, NEWS.md.
- **Câblé :** aucun changement de calcul, de seuil, de type ou de fusion ; chaînes ASCII ou
  `\uXXXX` dans `R/` ; rapport rendu sans réseau ; mode démo inchangé ; `check_pkgdown()` sans
  erreur ; un test par fonction touchée, dont un test du texte de la RU dans les deux modes
  (`apprise`, `maille`).
- **Ne doit pas :** toucher `config.yml`, `data/sorties/`, le store `wt048run` (lecture seule,
  travailler sur une copie).

## Attendus

1. Image (scratchpad) de la page de la carte des types rendue sur une copie du store 048 :
   libellés entiers, couleurs distinctes.
2. Extrait du nouveau texte hydrique de l'état de preuve.
3. Code et tests.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; ensuite l'orchestrateur rend à nouveau le rapport du run 048.
