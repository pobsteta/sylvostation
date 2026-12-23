# Mission 050 — des couleurs de types lisibles par les daltoniens

## Mission

**En une phrase (quoi, et pourquoi) :** rendre la carte des types de stations (et toute
représentation colorée des types et des classes de gradient) lisible par une personne daltonienne
(deutéranopie, protanopie, tritanopie), pour qu'aucun forestier ne soit exclu de la lecture du
catalogue (demande de Pascal, 2026-11-22 : « Change les couleurs pour qu'elle soit lisible par
les daltoniens »).

**Redite par l'agent :** rendre la carte des types lisible par un daltonien en séparant au mieux les 25 couleurs (mesures ΔE en vision normale, deutan, protan, tritan) et, là où la couleur seule ne suffit pas, en ajoutant un repère hors couleur (le numéro du type écrit sur les plages), sans changer aucun calcul.

## Constat de départ (mission 049)

`type_colours()` (`R/typologie.R:646`), copiée dans `inst/rapport/rapport.qmd` (`couleurs_types`,
test d'égalité) : teinte = trophique (bleu, orange, vert, magenta), clarté = hydrique, saturation
= bioclimat. Écart minimal (ΔE CIELAB) entre deux des 25 types du run 048 : normale 11,6 ;
deutan 2,0 ; protan 2,9 ; tritan 5,9. La clarté (hydrique) reste séparée pour un daltonien ; la
teinte et la saturation, non. Le rendu actuel : `data/sorties/D11_run048/D11/rapport.pdf`, p. 8.

## Ce que l'orchestrateur sait du problème (à vérifier, mesures à l'appui)

Avec la couleur seule, il est **difficile d'obtenir 25 couleurs** qui restent toutes distinctes
pour un daltonien : les palettes sûres connues (Okabe-Ito, viridis, cividis, « Dark 2 »…) en
séparent bien moins. Le dev mesure d'abord ce que la couleur seule peut atteindre, puis, si cela
ne suffit pas, ajoute **un repère qui ne dépend pas de la couleur**. Pistes, à mesurer et choisir :

1. **Palette sûre pour la teinte** : 4 teintes trophiques choisies dans une palette sûre pour les
   daltoniens (ex. Okabe-Ito : bleu, orange, bleu-vert, vermillon ou jaune), la clarté pour
   l'hydrique ; le bioclimat par un autre moyen que la saturation.
2. **Repère hors couleur** pour le bioclimat ou pour le type : code ou numéro du type écrit sur
   les plages assez grandes, hachures ou motifs (si `terra`/base R le permettent proprement), ou
   contours.
3. **Trois petites cartes de classes**, une par gradient (4 classes chacune, palette séquentielle
   sûre comme viridis/cividis), à côté de la carte des types : 4 classes se rendent sans peine
   lisibles par un daltonien, et la carte des types reste la synthèse.

Le dev peut combiner ces pistes. Ce qui compte : **qu'un daltonien puisse retrouver le type d'une
plage de la carte**, sans perdre la lecture en vision normale.

## Critère d'acceptation (chiffré)

- Simulation de la vision daltonienne (`colorspace::deutan`, `protan`, `tritan`, sévérité 1) sur
  les couleurs utilisées.
- Pour les couleurs seules : donner l'écart minimal ΔE entre types voisins (un seul gradient
  change) et entre deux types quelconques, en vision normale, deutan, protan, tritan, **avant et
  après**. Viser au moins 10 entre types voisins dans les quatre visions ; si ce n'est pas
  atteignable avec 25 couleurs, le dire avec les chiffres, et montrer que le repère hors
  couleur prend le relais.
- Images (scratchpad) des pages rendues en vision normale **et** en vision deutan simulée
  (même rendu passé dans la simulation), pour que l'orchestrateur et Pascal jugent à l'œil.

## Sources

- `R/typologie.R` (`type_colours()`, `type_labels()`), `inst/rapport/rapport.qmd` (carte des
  types l. ~398-450, `couleurs_types`), tests `test-typologie.R`, `test-rapport.R` ; missions 047,
  048, 049 ; `colorspace` (déjà en `Suggests`).
- Store réel en lecture seule : `.claude/worktrees/wt048run/_targets` (copie pour rendre).

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | en partie : la part de la couleur seule est à mesurer | mesure d'abord, puis code sans attendre si rien ne bloque |
| Les moyens ? | oui : copie du store 048, `colorspace` | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale).

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** `type_colours()` (et sa copie du rapport, test d'égalité gardé), nouvelles fonctions
  exportées si besoin (ex. couleurs de classes par gradient), carte(s) du rapport, fichier de
  style QGIS (`types.qml`) à côté de `types.gpkg` s'il aide la lecture hors rapport (le dire),
  tests, roxygen, `_pkgdown.yml`, NEWS.md. `colorspace` peut passer en `Imports` si la fonction
  du paquet en a besoin (le dire ; sinon rester en `Suggests`).
- **Câblé :** aucun changement de calcul, de seuil, de type, de fusion ou de libellé ; un test qui
  vérifie le critère de daltonisme retenu (écarts minimaux chiffrés) ; chaînes ASCII ou `\uXXXX`
  dans `R/` ; rapport rendu sans réseau ; mode démo inchangé ; `check_pkgdown()` sans erreur.
- **Ne doit pas :** toucher `config.yml`, `data/sorties/`, le store `wt048run` (lecture seule) ;
  lancer la suite complète (l'orchestrateur la lance après intégration).

## Attendus

1. Tableau des écarts ΔE avant / après (4 visions, voisins et quelconques).
2. Images des pages de carte en vision normale et deutan simulée.
3. Code et tests.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; ensuite nouveau rendu du rapport du run 048 et envoi à Pascal.
