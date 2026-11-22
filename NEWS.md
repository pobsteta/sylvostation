# sylvostation 2026.11.0 (développement)

Versionnage calendaire `AAAA.MM.N` : voir `README.md` (« Versions et releases ») et
`docs/adr/0005-version-calendaire-release-automatique.md`. Le `N` de `DESCRIPTION` reste à 0
en développement ; la release automatique y écrit le compteur du mois dans le tarball. Le
changelog de chaque release est généré à partir des commits depuis le tag précédent.

## Mission 054 : l'ETP de la carte hydrique est l'ETP SAFRAN modulée par le relief

- `hydric_stress_grid()` : nouvel argument `etp_carte` (`"penman"` par défaut, l'ancien calcul, la
  carte est strictement inchangée ; ou `"safran_rapport"`). ETP de la carte en `safran_rapport` = ETP SAFRAN interpolée × Penman(k, T corrigée, altitude du
  nœud) / Penman(k = 1, T SAFRAN, altitude des mailles), jour par jour : la carte est sur la même
  échelle que les bornes des classes (calculées aux placettes avec l'ETP SAFRAN), au lieu de
  16 à 20 % au-dessus (diagnostic 052). Pour k = 1 sans correction de température, l'ETP est
  l'ETP SAFRAN interpolée. Sans colonne `ETP`, repli signalé sur le Penman seul. Placettes, bornes,
  modèle régional et typologie inchangés.
- `config.yml` : clé `etp_carte` (`penman` par défaut | `safran_rapport`), validée par `read_config()`.
- `safran_rapport` est la bonne échelle par rapport aux bornes, mais reste désactivé par défaut tant
  que la RU apprise est trop uniforme (r = 0,05, mission 052) : mesuré, la carte passe à
  H1/H2/H3/H4 = 5/30/45/19 % contre 35/30/25/10 % pour les placettes. Il sera activé en même temps
  que la correction de la RU (décision de Pascal, 2026-11-22).
- Textes : état de preuve (ligne 6 bis), rapport (étape 5), avenants à l'ADR 0006 et au
  référentiel § 25.4. Les tests de l'ancien Penman passent `etp_carte = "penman"`.

## Mission 051 : le rapport suit son modèle, titres des cartes lisibles

- `_targets.R` : nouvelle cible `rapport_modele_fichiers` (`format = "file"` sur `rapport.qmd` et
  `rendre_rapport.R`), dont dépend `rapport`. Une modification du modèle rend `rapport` périmé
  (`tar_outdated`) et `tar_make` le recalcule ; jusqu'ici `targets` ne suivait pas le modèle
  (lu par `system.file()`), et un rapport périmé passait pour à jour. Marche avec le paquet
  chargé par `pkgload::load_all()` comme installé.
- Rapport : le titre des cartes en panneaux (hydrique, écart-type, applicabilité, gradients) est
  posé par `titre_carte()` au-dessus du bord haut de la carte, centré, plus petit ; il ne
  recouvre plus l'étiquette haute de l'axe y. Figure des gradients : hauteur 2,8 au lieu de 3,4
  (moins de blanc). Aucun calcul, seuil ni couleur ne change.
- Reprise de relecture : le titre part du bord haut réel du raster (`pos_titre()`) ; barre
  d'échelle tracée à la main (une seule étiquette « 1000 m » au-dessus de la barre, plus de
  « 01000 » ni de « m » au bord) ; étiquettes de l'axe y horizontales (6790000 ne touche plus
  1008000) ; légende de la carte d'applicabilité sortie de la carte, à droite ; titres des
  gradients et de l'applicabilité en français (« Richesse du sol (trophique) », « Alimentation en
  eau (hydrique) », « Climat (bioclimat) ») ; `fichiers_modele_rapport()` s'arrête si un fichier
  du modèle manque.

## Mission 050 : couleurs des types lisibles par les daltoniens

- `type_colours()` : nouvelles valeurs (teinte, clarté et chroma), cherchées pour maximiser
  l'écart de couleur (ΔE, CIELAB) entre types voisins en vision normale et simulée deutan,
  protan, tritan. Sur les 25 types du run 048 : ΔE >= 10 entre types voisins dans les quatre
  visions (avant : 1,5 en deutan), >= 7 entre deux types quelconques (avant : 1,5). La couleur
  seule ne sépare pas tous les types non voisins ; la carte du rapport écrit donc aussi le
  numéro du type (colonne `id` de la légende) sur ses plages, repère qui ne dépend pas de la
  couleur, et la légende donne ce numéro. Aucun calcul, seuil ni libellé ne change.
- Le bioclimat décale aussi la clarté (de +14 à -9) : en vision normale, la lecture « teinte =
  trophique, clarté = hydrique » est affaiblie, prix de la lisibilité pour les daltoniens. 32 des
  64 couleurs sont hors gamut sRGB et recalées (`fixup = TRUE`) : le chroma affiché n'est pas
  celui du code. T2 va du saumon au rose.
- Rapport : les numéros ne sont plus posés sur la flèche du nord ni sur la barre d'échelle, et
  tous les numéros calculés sont dessinés (zone de découpe rétablie après `echelle_nord()`). La
  légende, à part sous la carte, est sur une colonne en corps d'au moins 7 points à l'impression (mesuré dans le PDF).

## Mission 049 : défauts du rapport du run 048

- Carte des types du rapport : la légende passe sous la carte, sur deux colonnes, et chaque
  libellé est lu en entier (il sortait de la page à droite).
- Nouvelle fonction `type_colours()` : une couleur par type (teinte = trophique, clarté =
  hydrique, saturation = bioclimat), plus séparée que l'ancienne palette `Dark 3` pour 25
  types ; le rapport en porte une copie (test d'égalité).
- État de preuve (étape 6 bis et limite d) : le texte dit la RU réellement utilisée, RU apprise
  complétée par la RU de maille là où elle manque, ou RU de maille si `ru_carte: maille`,
  formule neutre si le fait `ru_carte` de `evidence_table_real()` est absent. Aucun calcul ne change.

## Mission 048 : 4 classes par gradient, bornes calculées sur la GRECO

- Les trois gradients (trophique, hydrique, bioclimat) sont découpés en **4 classes**
  (`default_thresholds()` : 4, 4, 4 par défaut ; avant : 4, 3, 2).
- Nouvelle fonction `greco_thresholds()` : en mode réel, les bornes sont les **quartiles des
  placettes IFN de toute la GRECO** (et non des cellules de l'emprise), pour qu'un même code
  de type veuille dire la même chose dans toutes les SER d'une GRECO. Valeur aux placettes
  (`greco_plot_values()`) : prédiction hors sac du modèle pour le trophique, `-Istress` calculé
  sans relief fin pour l'hydrique, score de `apply_bioclim()` pour le bioclimat (règle des 700 m
  respectée). Mode démonstration : quantiles des cellules, comme avant, en 4 classes.
- Nouvelle sortie `seuils_types.csv` (`thresholds_table()` : gradient, bornes, source, nombre de
  placettes) ; le rapport dit d'où viennent les bornes ; `libelle_statut` de `type_labels()`
  le dit aussi. Les libellés suivent (vocabulaire `n = 4`).
- Effectif minimal de placettes par gradient : 100 en mode réel en ligne, 30 seulement en mode
  hors ligne (`offline: true`, extrait d'une centaine de placettes). La prédiction hors sac du
  trophique n'est pas tout à fait étanche (encodage de la lithologie sans mise à l'écart, 035).
- Mots du bioclimat (axe avec température, B1 = plus frais) choisis par Pascal le 2026-11-21 :
  « frais et humide » à « chaud et sec » (`vocabulaire_types.csv`, n = 2 à 6).
- Limite connue : la carte hydrique (relief fin) est plus dispersée que les placettes ; ses
  classes extrêmes ne pèsent pas 25 % de l'emprise (mesures dans la PR).

## Mission 047 : un libellé à côté du code de chaque type

- Nouvelles fonctions exportées `type_labels()`, `gradient_info()`, `read_type_vocabulary()`
  et `key_type_lines()` : chaque type reçoit `libelle_court` (légendes de carte), `libelle_long`
  (tables, fiches, clé) et `libelle_statut` (« provisoire, seuils par quantiles »), de la forme
  `Richesse du sol : pauvre (2/4, indice moyen 4,6) · Alimentation en eau : faible (1/3,
  Istress moyen 39,8) · Climat : chaud (2/2, score moyen 0,851)`.
- Les mots (nom du gradient pour le forestier, un mot par rang selon le nombre de classes, 2 à
  6) sont dans `inst/extdata/vocabulaire_types.csv`, pas dans le code : version **neutre et
  provisoire**, à régler avec Pascal. Aucun nom écologique n'est inventé. Le sens d'un gradient
  et l'unité de sa moyenne ne sont écrits que s'ils sont établis par le code
  (`gradient_info()`) ; sinon le libellé dit « classe k sur n ». Le bioclimat est lu dans
  `bioclim_axis$sens`.
- Les libellés sont écrits dans `legende_types.csv`, `types.csv`, les polygones de
  `types.gpkg`, sous la clé terrain, dans la légende de la carte des types, le tableau des
  types et les fiches du rapport. Un type qui a absorbé des types rares le dit. Aucun seuil,
  classe, fusion ni modèle n'est changé.

## Mission 046 : suites du run réel 044 (rapport et validation)

- Légende « mailles SAFRAN (8 km) » déplacée dans la marge basse des cartes : plus de
  chevauchement avec la barre d'échelle ni de données cachées.
- Texte de la carte hydrique : dit ce que la carte utilise (RU apprise depuis la mission 039,
  médiane par maille SAFRAN en repli), au lieu de « RU uniforme par maille ».
- Nouvelle fonction exportée `r2_block_ci()` (IC du R² par bootstrap de blocs, 1 000 tirages,
  95 %) ; `validate_stats()` et `validation_table()` reçoivent `donnees` (points Lambert-93 de
  chaque validation) et écrivent `r2_ic_bas`, `r2_ic_haut`, `niveau_ic` dans
  `validation_stats.csv` ; le rapport affiche une colonne « IC 95 % du R² ». Les IC de 035
  n'avaient jamais été câblés au pipeline (scripts de session, non versés).
- Le rapport dit que le bioclimat est calculé, non modélisé, donc sans R² (le repère 0,52 n'a
  pas de ligne de comparaison) : choix du pipeline, pas une perte.
- Nouvelles fonctions `safran_cells_touching()` (filtre des mailles qui touchent l'emprise) et
  `write_safran_mailles()` (écriture du GeoPackage), extraites de `_targets.R` et testées.

## Mission 044 : contour rouge des mailles SAFRAN sur les cartes du rapport

- Nouvelle fonction exportée `safran_cell_polygons()` (sf, EPSG:2154, colonne `maille`) ; le
  code des carrés de 8 km est factorisé avec `safran_cell_altitude()` (aucun calcul changé).
- Cible `safran_mailles` (mailles qui touchent l'emprise) et export `safran_mailles.gpkg`
  dans le dossier de sortie.
- Le rapport (HTML et PDF) trace sur chaque carte raster le contour rouge, sans remplissage,
  des mailles, légende « mailles SAFRAN (8 km) » ; sans SAFRAN (mode démo), pas de contour.

## Mission 039 : bioclimat et RU plus fins

- **Changement d'interface :** `lateral_balance()` exige désormais `coef` (sans valeur par
  défaut) ; les coefficients du tableau 20 de Piedallu et al. (2006), à vérifier, sont lus dans
  `config.yml` (`bilan_lateral_coef`, valeur par défaut de `read_config()`). Mission 039b.

## Mission 025 : grille de 20 m (ADR 0007)

- `resolution_m: 20` (au lieu de 25), grille en Lambert-93 dont les bords sont des multiples de 20 m.
- Noms de sortie sans résolution : le fichier `hydrique_25m.tif` s'appelle désormais `hydrique.tif`
  (et `synth_hydrique.tif`) ; la couche `grad_hydrique_25m` s'appelle `grad_hydrique_carte`
  (`FINE_VARIABLES`). Les anciens noms ne sont plus produits.
- `evidence_table()` accepte `resolution_m` ; `evidence_table_real()` lit le fait `resolution_m`.
- La comparaison à la référence (50 m) se fait à 100 m (plus petit multiple commun).
