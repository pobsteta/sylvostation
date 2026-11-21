# Mission 044 — contour rouge des mailles SAFRAN sur les cartes du rapport

## Mission

**En une phrase (quoi, et pourquoi) :** tracer en rouge, sur chaque carte du rapport (HTML et
PDF), le contour des mailles SAFRAN de 8 km qui touchent l'emprise, et l'exporter en couche,
pour que Pascal voie d'un coup d'œil si une limite sur la carte suit une maille de climat
(demande de Pascal, 2026-11-21, avant la relance du run réel).

**Redite par l'agent :** tracer en rouge, sans remplissage et en trait fin, le contour des mailles SAFRAN de 8 km
(carrés centrés sur LAMBX/LAMBY en hectomètres, Lambert II étendu EPSG:27572, reprojetés en
Lambert-93) qui touchent l'emprise, sur toutes les cartes raster du rapport, avec la légende
« mailles SAFRAN (8 km) », et exporter ces mailles en `safran_mailles.gpkg`, pour que Pascal
voie si une limite de la carte suit une maille de climat.

## Sources

- Constat du 2026-11-21 : les sorties `data/sorties/D11/` (19/11) montrent des rectangles qui
  suivent les mailles SAFRAN (trophique par maille avant 033, `ru_maille` avant 039).
- Code : `R/climat.R` (`.mailles_safran()`, `.safran_norm()`, `safran_cell_altitude()` qui
  construit déjà les carrés des mailles), `inst/rapport/rapport.qmd` (cartes du rapport),
  `R/pipeline_reel.R` et `_targets.R` (cible `safran`, écriture des sorties).
- Géométrie d'une maille SAFRAN : carré de 8 km centré sur (LAMBX, LAMBY) ; unité de LAMBX/LAMBY
  et système (Lambert II étendu ou Lambert-93 ?) : reprendre exactement ce que fait déjà le code
  et `docs/referentiels.md` ; ne rien inventer.

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | oui | pas de plan |
| Les moyens ? | oui : extrait `safran_sim2_12mailles_extrait.csv`, fonctions existantes | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale).

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** une fonction exportée `safran_cell_polygons(safran)` (sf, EPSG:2154, une ligne par
  maille, colonne `maille`) dans `R/climat.R` en réutilisant le code de `safran_cell_altitude()`
  (pas de double), une cible `safran_mailles` et son écriture `safran_mailles.gpkg` dans le
  dossier de sortie, le tracé en rouge (contour seul, sans remplissage, trait fin) sur toutes
  les cartes raster de `inst/rapport/rapport.qmd`, la légende « mailles SAFRAN (8 km) », tests,
  roxygen, `_pkgdown.yml` (ranger la nouvelle fonction), NEWS.md.
- **Câblé :** test qu'une maille connue de l'extrait donne le bon carré en Lambert-93 ;
  le rapport se rend sans réseau ; mode démo inchangé si pas de SAFRAN (pas de contour, pas
  d'erreur) ; chaînes ASCII ou `\uXXXX` dans `R/` (CI) ; `pkgdown::check_pkgdown()` sans erreur.
- **Ne doit pas :** changer un calcul de gradient ou de type ; toucher `config.yml`,
  `wt035run`, `data/sorties/`.

## Attendus

1. Fonction, cible, couche exportée, contours sur les cartes du rapport.
2. Une image (scratchpad) d'une carte du rapport avec les contours, sur le store
   `.claude/worktrees/wt035run/_targets` en lecture seule.

## Tests

Fichiers de test touchés verts ; `check_pkgdown()` sans erreur.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur. Ensuite : relance du run réel sur la tête (mission suivante).
