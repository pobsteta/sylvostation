# Changelog

## sylvostation 2026.12.8.9000

### Mission 433 : le contrôle par la carte des sols allumé par défaut

- `controle_sols` vaut `TRUE` par défaut (remplace le défaut de la
  mission 425) : la carte (INRAE, GIS Sol) est utilisée par décision du
  responsable du projet (2027-01-01) ; la fiche du producteur n’indique
  pas de licence. `controle_sols: false` reste respecté.
- Attente du serveur des sols bornée à une minute au total ; la station
  est rendue dans tous les cas.
- Aucune autre sortie ne change.

### Mission 425 : l’acidité à part de l’azote, et un contrôle par la carte des sols

- `ph_azote.tif` (pH et azote prédits à part, axes livrés seulement) et
  `ph_azote_validation.csv`.
- Libellés : « Richesse du sol (pH et azote réunis, pas l’acidité) » ;
  codes des types inchangés.
- CarHab : l’acidité se compare au pH (`compare_station_carhab(ph = )`),
  règle datée.
- `controle_sols.csv` et `controle_sols_unites.csv` (carte des sols
  INRAE), aussi dans le rapport.
- Bandes `trophic`, `hydric`, `bioclim`, types, seuils, clé et contrat
  inchangés.
- `ph` est un **indice de pH donné par les plantes, pas un pH mesuré**
  (moyenne des valeurs indicatrices des espèces, sans unité) ; `azote`
  de même. Les noms de colonnes ne changent pas.
- Contrôle par la carte des sols **éteint par défaut** (aucune licence
  trouvée pour la couche) : `controle_sols: true` dans la configuration,
  ou `station_from_contour(controle_sols = TRUE)`. La réponse du flux
  est lue par pages ; « incomplet » si la suite ne vient pas.
- Un dossier **déjà calculé garde les anciens libellés** : avant de
  relancer,
  `targets::tar_invalidate(type_libelles, store = file.path(dossier, "_targets"))`.

### Mission 416 : la station à partir du seul contour d’une forêt

- [`station_from_contour()`](https://pobsteta.github.io/sylvostation/reference/station_from_contour.md)
  : contour, dossier de travail, cache partagé ; configuration préparée,
  masque de forêt de la BD Forêt V2, chaîne lancée sans dépôt cloné,
  livrable au contrat.
- [`plan_station()`](https://pobsteta.github.io/sylvostation/reference/plan_station.md)
  : sylvoécorégion, dalles LiDAR, place, cache, régions déjà essayées
  (D11, C20), et un refus clair hors de France, sans forêt ou sans LiDAR
  HD.
- [`prepare_station_dir()`](https://pobsteta.github.io/sylvostation/reference/prepare_station_dir.md),
  [`reuse_station_files()`](https://pobsteta.github.io/sylvostation/reference/reuse_station_files.md)
  (dalles, MNT et MHC de l’appelant).
- [`compare_station_carhab()`](https://pobsteta.github.io/sylvostation/reference/compare_station_carhab.md)
  : verdicts par unité selon `docs/regle-carhab-par-unite.md`, écrite
  avant tout résultat. CarHab est une prédiction ; rien n’est calé
  dessus.
- [`run_station()`](https://pobsteta.github.io/sylvostation/reference/run_station.md)
  et les configurations existantes sont inchangés (ADR 0010).
- Après relecture : le masque de forêt et le contour ne gardent que
  leurs polygones (un bord touché vidait le masque sans rien dire) ;
  masque vide : arrêt avant les dalles ; outre-mer et pays lointain :
  `hors_france` ; emprise sans BD Forêt : `sans_foret`
  ([`fetch_bdforet()`](https://pobsteta.github.io/sylvostation/reference/fetch_bdforet.md)
  rend une table vide) ; contour vide dit ; ancienne comparaison CarHab
  effacée ; terciles de richesse sur les prédictions hors sac ;
  identifiants des unités gardés ; recalcul si la version change ; place
  et couverture LiDAR dites ; « repris » seulement pour un fichier
  copié.
- Seconde relecture : un contrat d’un calcul précédent donne
  `sans_contrat` ; dossier d’un autre projet `targets` refusé ; au
  changement de version (et seulement lui) le magasin est renommé, pas
  effacé ; colonnes `fid` ou en majuscules des unités sans échec
  d’écriture ; fichiers « déjà présents » à la reprise.

### Mission 384 : `type_station.tif` et versions comme nemeton

- **Rupture** : la carte des types s’appelle `type_station.tif`
  (`synth_type_station.tif` en démonstration), sans repli sur l’ancien
  nom. `types.gpkg`, `types.csv` et `legende_types.csv` ne changent pas.
  Sur un magasin `targets` déjà calculé, voir `docs/pipeline.md`.
- Versions : `DESCRIPTION` porte la version de développement `….9000` ;
  une release ne part que pour une version stable `AAAA.M.N` écrite à la
  main (ADR 0005, note du 2026-12-29).

## sylvostation 2026.12.8

### Mission 337 : classe de station par placette IFN

- **Nouvelle sortie `placettes_types.csv`** (mode réel) : une ligne par
  placette IFN retenue de la GRECO entière, avec gradients, classes,
  type avant et après fusion, `source_trophic` (`flore_observee` : la
  classe vient de la flore), `trophic_oob` (prédiction hors sac, qui
  fixe les bornes) et version. Aucune coordonnée. `seuils_types.csv`
  existait déjà (mission 048).
- Fonction
  [`plot_types_table()`](https://pobsteta.github.io/sylvostation/reference/plot_types_table.md).

### Fusion des missions 045 à 060 avec `main` (mission 341)

- Les seuils des types viennent des quartiles des placettes de la GRECO
  ; le masque d’apprentissage (mission 201) définit toujours le domaine
  et les cellules extrapolées.
- `hydric_interp_noeuds` vaut désormais `bilineaire` (mission 043) par
  défaut ; `tables` (ou `true`) donne l’interpolation de la mission 058,
  `aucune` (ou `false`) la retire. Ceci remplace ce que la section de la
  mission 058 ci-dessous dit du défaut.
- Les classes azonales sont découpées sur le polygone de l’emprise comme
  les autres livrables.

### Mission 058 : plus de marches de 1 km dans la carte hydrique

Deux clés de `config.yml`, vraies, qui effacent les carrés de 1 km
(classe la plus probable, fiabilité, Istress) ; `false` redonne la carte
d’avant.

- `hydric_dt_cellule` (`hydric_stress_grid(dt_cellule = TRUE)`) : la
  température corrigée du relief et l’altitude de Penman sont celles de
  **chaque cellule**, non de l’altitude moyenne de son nœud de 1 km.
  Deux tables d’écart (décalages extrêmes de température du nœud, 5
  classes de k et le plat) donnent une correction quadratique interpolée
  en k et en RU.
- `hydric_interp_noeuds` (`interp_noeuds = TRUE`) : l’Istress de chaque
  cellule est interpolé bilinéairement entre les **4 nœuds les plus
  proches** (chaque table évaluée au k, à la RU et à la température de
  la cellule, météo du centre du nœud) : la pluie et le rayonnement
  varient sans marche.
- **Diagnostic** (extrait de D11, 300 x 300 cellules, 10 ans, chaque
  cause neutralisée seule) : rapport de l’écart entre voisines au bord
  d’un nœud sur l’écart à l’intérieur : actuel 2,13 ; série météo
  commune 2,02 ; `dT` et altitude de Penman neutres **1,38** ; poids
  mensuels de k communs 2,13 ; les trois 1,29 ; plancher (coupures sans
  nœud) 1,15. Sur un extrait sec, la série du nœud pèse la moitié (2,34
  -\> 1,30).
- **D11 entier** : rapport 2,86 -\> **1,11** (forêt 2,69 -\> 1,10) ;
  classe H qui change au bord d’un nœud 24,6 % -\> 13,4 % (intérieur
  12,9 %) ; parts H1-H4 et fiabilité moyenne inchangées à 0,4 point près
  ; `hydric_grid` 1 727 s -\> 2 543 s (x 1,47) ; `dt_cellule` seul :
  rapport 1,81, 2 034 s (x 1,18). Détail dans
  `pilotage/missions/058-carres-1km-hydrique.md`.

### Mission 056 : la classe hydrique et sa fiabilité, à partir de la loi de la RU

Décision de Pascal du 2026-11-22 (« B »). La RU apprise n’a pas de
compétence locale ; la carte donne désormais sa **loi** en chaque
cellule, la **probabilité de chaque classe H**, la classe la plus
probable et une carte de **fiabilité**.

- [`ru_residual_law()`](https://pobsteta.github.io/sylvostation/reference/ru_residual_law.md)
  : loi de la RU = prédiction + quantiles des résidus de la validation
  croisée spatiale par blocs (`ru_cv`), 19 quantiles équiprobables.
  Choisie contre trois variantes sur la GRECO D (calage de l’intervalle
  à 80 % en validation croisée par blocs, quantiles tirés des autres
  plis) : résidus globaux 79,6 % (blocs de 41 km) et 80,1 % (8 358 m) ;
  par lithologie 78,5 % ; normalisés par l’écart-type de la forêt 79,9 %
  ; forêt de quantiles 78,9 % (blocs de 41 km). Les résidus globaux sont
  retenus (les plus simples, aussi bien calés).
- `hydric_stress_grid(ru_decalages =, ru_plancher =)` : Istress aux RU
  décalées sur la **même table BILJOU** (seule la suite de RU s’élargit
  ; la table en `k` est interpolée une fois), rendu en attribut
  `grad_quantiles`. Sans décalage, rien ne change. Coût mesuré sur D11 :
  `hydric_grid` 2 091 s contre 682 s (suite de tests lancée en même
  temps) ; pas de RU de 10 mm gardé (20 mm : écart moyen de 2,1
  d’Istress contre 0,09).
- [`class_probabilities()`](https://pobsteta.github.io/sylvostation/reference/class_probabilities.md)
  : P(H1..H4) = part des 19 quantiles par classe (bornes GRECO
  inchangées, valeur égale à une borne vers la classe supérieure) ;
  somme 1 ; `classe_h`, `fiabilite_h`.
- `discretise(classes =)` : classe imposée pour un gradient. Le type
  d’une cellule prend la classe H la plus probable ; le gradient continu
  de la carte est l’Istress de la RU médiane de la loi.
- Sorties : `types_proba_hydrique.tif` (`prob_H1..4`, `classe_h`,
  `fiabilite_h`), tables `hydrique_parts`, `hydrique_loi_ru`,
  `hydrique_loi_calage`, colonne `fiabilite_h` de `types.csv`. Rapport :
  cartes de la classe la plus probable et de la fiabilité, phrase de
  lecture, parts de surface, fiabilité de la composante H dans la fiche
  de chaque type.
- `config.yml` : `etp_carte: safran_rapport`,
  `hydrique_classe: probabiliste` (`ponctuelle` = retour arrière, défaut
  de
  [`read_config()`](https://pobsteta.github.io/sylvostation/reference/read_config.md)),
  `hydrique_k: 19`. Sans RU apprise (hors ligne), la classe reste
  ponctuelle, dit par l’état de preuve.
- Cohérence : les moyennes de gradient par type et les libellés
  utilisent `grad_hydrique_classe` (moyenne des quantiles de la classe
  retenue, toujours dans ses bornes). Retour arrière :
  `hydrique_classe: ponctuelle` avec `etp_carte: penman`, et ce couple
  seul.
- `hydrique_egalite` (`seche` par défaut, `humide`, `mediane`) : règle
  d’égalité entre classes de même probabilité maximale ; `seche` retenue
  par Pascal (2026-11-22), par prudence pour le choix des essences.
  [`type_hydric_reliability()`](https://pobsteta.github.io/sylvostation/reference/type_hydric_reliability.md),
  [`hydric_class_shares()`](https://pobsteta.github.io/sylvostation/reference/hydric_class_shares.md).
- Corrélations de la RU apprise : 0,05 (RU de la carte contre RU de la
  placette, 63 placettes, mission 052) ; -0,09 (prédiction hors pli
  contre RU observée, 64 placettes ; 0,35 sur la GRECO D).
- Limites : la loi est la même partout (à vérifier hors GRECO D) et ne
  contient pas l’incertitude du climat ni du relief ; 15 % des cellules
  ont une égalité exacte entre deux classes (à égalité, la plus sèche) ;
  plancher de RU 10 mm provisoire.

### Mission 054 : l’ETP de la carte hydrique est l’ETP SAFRAN modulée par le relief

- [`hydric_stress_grid()`](https://pobsteta.github.io/sylvostation/reference/hydric_stress_grid.md)
  : nouvel argument `etp_carte` (`"penman"` par défaut, l’ancien calcul,
  la carte est strictement inchangée ; ou `"safran_rapport"`). ETP de la
  carte en `safran_rapport` = ETP SAFRAN interpolée × Penman(k, T
  corrigée, altitude du nœud) / Penman(k = 1, T SAFRAN, altitude des
  mailles), jour par jour : la carte est sur la même échelle que les
  bornes des classes (calculées aux placettes avec l’ETP SAFRAN), au
  lieu de 16 à 20 % au-dessus (diagnostic 052). Pour k = 1 sans
  correction de température, l’ETP est l’ETP SAFRAN interpolée. Sans
  colonne `ETP`, repli signalé sur le Penman seul. Placettes, bornes,
  modèle régional et typologie inchangés.
- `config.yml` : clé `etp_carte` (`penman` par défaut \|
  `safran_rapport`), validée par
  [`read_config()`](https://pobsteta.github.io/sylvostation/reference/read_config.md).
- `safran_rapport` est la bonne échelle par rapport aux bornes, mais
  reste désactivé par défaut tant que la RU apprise est trop uniforme (r
  = 0,05, mission 052) : mesuré, la carte passe à H1/H2/H3/H4 =
  5/30/45/19 % contre 35/30/25/10 % pour les placettes. Il sera activé
  en même temps que la correction de la RU (décision de Pascal,
  2026-11-22).
- Textes : état de preuve (ligne 6 bis), rapport (étape 5), avenants à
  l’ADR 0006 et au référentiel § 25.4. Les tests de l’ancien Penman
  passent `etp_carte = "penman"`. \## Mission 055 : la règle azonale
  (alluviale, tourbeuse, annotations)

Règle validée par Pascal le 2026-11-22 (`docs/referentiels.md`, § 43).

- `R/azonal.R` :
  [`azonal_families()`](https://pobsteta.github.io/sylvostation/reference/azonal_families.md),
  [`classify_azonal_geology()`](https://pobsteta.github.io/sylvostation/reference/classify_azonal_geology.md)
  (notations BD Charm-50 : `Fy-zV`, `Fz3V`, `Fz`, `Fz3R`, `FzI`,
  `Fy-zI`, `Fz2V/Fy` du fond actif ; `Tz`, `T`, `Tx-y` ; autres `F*` ;
  `E` dont la description dit « éboulis »),
  [`get_zdh()`](https://pobsteta.github.io/sylvostation/reference/get_zdh.md)
  (WFS ZDH CIGAL, classes 1.1 et 3.1, ou fichier),
  [`azonal_layers()`](https://pobsteta.github.io/sylvostation/reference/azonal_layers.md),
  [`apply_azonal()`](https://pobsteta.github.io/sylvostation/reference/apply_azonal.md),
  [`azonal_key_lines()`](https://pobsteta.github.io/sylvostation/reference/azonal_key_lines.md),
  [`azonal_annotations_table()`](https://pobsteta.github.io/sylvostation/reference/azonal_annotations_table.md),
  [`write_azonal_annotations()`](https://pobsteta.github.io/sylvostation/reference/write_azonal_annotations.md).
- **Classes** `alluviale` et `tourbeuse` (priorité : tourbe, alluviale)
  : elles prennent le pas sur le type, sous forêt seulement ; la classe
  n’entre dans la légende que si une couche en contient (D11 : tourbeuse
  vide, dit par le rapport). **Annotations** (le type est gardé, des
  hachures le signalent) : terrasse ou cône alluvial (autres `F*`),
  forêt humide (ZDH 1.1 hors `F*`), éboulis (`E`, non confirmé par le
  LiDAR). Modèles, gradients, seuils et fusions des types zonaux
  inchangés.
- Sorties : `types.tif` (deux codes de plus au plus),
  `legende_types.csv` (`azonal`, `annotation`), `types.csv`
  (`area_ha_avant_retrait`, `part_surface_avant_retrait`),
  `azonal_surfaces.csv`, `annotations_azonales.csv`,
  `types_annotations.tif` (somme des bits 1, 2, 4), couche `annotations`
  de `types.gpkg`, lignes « stations azonales » de `cle_terrain.csv`,
  ligne « 11 bis » de l’état de preuve.
- [`type_colours()`](https://pobsteta.github.io/sylvostation/reference/type_colours.md)
  : couleurs fixes pour `alluviale` (violet vif `#8B00FF`) et
  `tourbeuse` (brun), ΔE \>= 14 des 64 codes dans les quatre visions ;
  palette des types inchangée.
- Rapport : trames (hachures 45 degrés, -45 degrés, horizontales) sur la
  carte des types, section « Stations azonales » (surfaces, classe
  tourbeuse vide, critère « 1 % ou justifié azonal » recalculé), fiches
  des classes azonales, limites mises à jour.
- `config.yml` : `azonal: true` (`false` = état d’avant 055).
  [`real_sources()`](https://pobsteta.github.io/sylvostation/reference/real_sources.md)
  : entrée `zdh`. Extrait `inst/extdata/zdh_cigal_emprise_test.gpkg`
  (Licence Ouverte 2.0, `SOURCES.md`).
- Rapport (reprise de relecture) : hachures d’un trait fin gris, écart
  fixe de 1,8 mm, masque élargi au dessin seulement, tracées avant les
  numéros et effacées sous eux ; contour épais violet de la classe
  alluviale et numéro 26 en gros ; pourcentages à virgule décimale.
- [`get_zdh()`](https://pobsteta.github.io/sylvostation/reference/get_zdh.md)
  : l’emprise s’applique aussi à un fichier ; cache `data/cache/zdh`
  relu avec un avertissement si le WFS échoue ; couche vide =
  `hors_couverture`, dit à l’état de preuve (11 bis).
- Notations rhénanes `Fz2R/FyR`, `Fy-z1R`, `FzOE` : exclues de la classe
  alluviale (annotées terrasse ou cône), car en plaine rhénane, hors D11
  et GRECO D ; à trancher quand une SER rhénane sera traitée.
- Non fait : `lithologie_notations.csv` inchangé (`Tx-y` reste
  `non_classe`, la tourbe passe par le masque azonal) ; `E-GP`, `GEx-y`,
  `JA` non retenus ; zones inondables, MPH, OCS GE non branchés.

### Mission 051 : le rapport suit son modèle, titres des cartes lisibles

- `_targets.R` : nouvelle cible `rapport_modele_fichiers`
  (`format = "file"` sur `rapport.qmd` et `rendre_rapport.R`), dont
  dépend `rapport`. Une modification du modèle rend `rapport` périmé
  (`tar_outdated`) et `tar_make` le recalcule ; jusqu’ici `targets` ne
  suivait pas le modèle (lu par
  [`system.file()`](https://rdrr.io/r/base/system.file.html)), et un
  rapport périmé passait pour à jour. Marche avec le paquet chargé par
  [`pkgload::load_all()`](https://pkgload.r-lib.org/reference/load_all.html)
  comme installé.
- Rapport : le titre des cartes en panneaux (hydrique, écart-type,
  applicabilité, gradients) est posé par `titre_carte()` au-dessus du
  bord haut de la carte, centré, plus petit ; il ne recouvre plus
  l’étiquette haute de l’axe y. Figure des gradients : hauteur 2,8 au
  lieu de 3,4 (moins de blanc). Aucun calcul, seuil ni couleur ne
  change.
- Reprise de relecture : le titre part du bord haut réel du raster
  (`pos_titre()`) ; barre d’échelle tracée à la main (une seule
  étiquette « 1000 m » au-dessus de la barre, plus de « 01000 » ni de «
  m » au bord) ; étiquettes de l’axe y horizontales (6790000 ne touche
  plus
  1008000. ; légende de la carte d’applicabilité sortie de la carte, à
           droite ; titres des gradients et de l’applicabilité en
           français (« Richesse du sol (trophique) », « Alimentation en
           eau (hydrique) », « Climat (bioclimat) ») ;
           `fichiers_modele_rapport()` s’arrête si un fichier du modèle
           manque.

### Mission 050 : couleurs des types lisibles par les daltoniens

- [`type_colours()`](https://pobsteta.github.io/sylvostation/reference/type_colours.md)
  : nouvelles valeurs (teinte, clarté et chroma), cherchées pour
  maximiser l’écart de couleur (ΔE, CIELAB) entre types voisins en
  vision normale et simulée deutan, protan, tritan. Sur les 25 types du
  run 048 : ΔE \>= 10 entre types voisins dans les quatre visions (avant
  : 1,5 en deutan), \>= 7 entre deux types quelconques (avant : 1,5). La
  couleur seule ne sépare pas tous les types non voisins ; la carte du
  rapport écrit donc aussi le numéro du type (colonne `id` de la
  légende) sur ses plages, repère qui ne dépend pas de la couleur, et la
  légende donne ce numéro. Aucun calcul, seuil ni libellé ne change.
- Le bioclimat décale aussi la clarté (de +14 à -9) : en vision normale,
  la lecture « teinte = trophique, clarté = hydrique » est affaiblie,
  prix de la lisibilité pour les daltoniens. 32 des 64 couleurs sont
  hors gamut sRGB et recalées (`fixup = TRUE`) : le chroma affiché n’est
  pas celui du code. T2 va du saumon au rose.
- Rapport : les numéros ne sont plus posés sur la flèche du nord ni sur
  la barre d’échelle, et tous les numéros calculés sont dessinés (zone
  de découpe rétablie après `echelle_nord()`). La légende, à part sous
  la carte, est sur une colonne en corps d’au moins 7 points à
  l’impression (mesuré dans le PDF).

### Mission 049 : défauts du rapport du run 048

- Carte des types du rapport : la légende passe sous la carte, sur deux
  colonnes, et chaque libellé est lu en entier (il sortait de la page à
  droite).
- Nouvelle fonction
  [`type_colours()`](https://pobsteta.github.io/sylvostation/reference/type_colours.md)
  : une couleur par type (teinte = trophique, clarté = hydrique,
  saturation = bioclimat), plus séparée que l’ancienne palette `Dark 3`
  pour 25 types ; le rapport en porte une copie (test d’égalité).
- État de preuve (étape 6 bis et limite d) : le texte dit la RU
  réellement utilisée, RU apprise complétée par la RU de maille là où
  elle manque, ou RU de maille si `ru_carte: maille`, formule neutre si
  le fait `ru_carte` de
  [`evidence_table_real()`](https://pobsteta.github.io/sylvostation/reference/evidence_table_real.md)
  est absent. Aucun calcul ne change.

### Mission 048 : 4 classes par gradient, bornes calculées sur la GRECO

- Les trois gradients (trophique, hydrique, bioclimat) sont découpés en
  **4 classes**
  ([`default_thresholds()`](https://pobsteta.github.io/sylvostation/reference/default_thresholds.md)
  : 4, 4, 4 par défaut ; avant : 4, 3, 2).
- Nouvelle fonction
  [`greco_thresholds()`](https://pobsteta.github.io/sylvostation/reference/greco_thresholds.md)
  : en mode réel, les bornes sont les **quartiles des placettes IFN de
  toute la GRECO** (et non des cellules de l’emprise), pour qu’un même
  code de type veuille dire la même chose dans toutes les SER d’une
  GRECO. Valeur aux placettes
  ([`greco_plot_values()`](https://pobsteta.github.io/sylvostation/reference/greco_plot_values.md))
  : prédiction hors sac du modèle pour le trophique, `-Istress` calculé
  sans relief fin pour l’hydrique, score de
  [`apply_bioclim()`](https://pobsteta.github.io/sylvostation/reference/apply_bioclim.md)
  pour le bioclimat (règle des 700 m respectée). Mode démonstration :
  quantiles des cellules, comme avant, en 4 classes.
- Nouvelle sortie `seuils_types.csv`
  ([`thresholds_table()`](https://pobsteta.github.io/sylvostation/reference/thresholds_table.md)
  : gradient, bornes, source, nombre de placettes) ; le rapport dit d’où
  viennent les bornes ; `libelle_statut` de
  [`type_labels()`](https://pobsteta.github.io/sylvostation/reference/type_labels.md)
  le dit aussi. Les libellés suivent (vocabulaire `n = 4`).
- Effectif minimal de placettes par gradient : 100 en mode réel en
  ligne, 30 seulement en mode hors ligne (`offline: true`, extrait d’une
  centaine de placettes). La prédiction hors sac du trophique n’est pas
  tout à fait étanche (encodage de la lithologie sans mise à l’écart,
  035).
- Mots du bioclimat (axe avec température, B1 = plus frais) choisis par
  Pascal le 2026-11-21 : « frais et humide » à « chaud et sec »
  (`vocabulaire_types.csv`, n = 2 à 6).
- Limite connue : la carte hydrique (relief fin) est plus dispersée que
  les placettes ; ses classes extrêmes ne pèsent pas 25 % de l’emprise
  (mesures dans la PR).

### Mission 047 : un libellé à côté du code de chaque type

- Nouvelles fonctions exportées
  [`type_labels()`](https://pobsteta.github.io/sylvostation/reference/type_labels.md),
  [`gradient_info()`](https://pobsteta.github.io/sylvostation/reference/gradient_info.md),
  [`read_type_vocabulary()`](https://pobsteta.github.io/sylvostation/reference/read_type_vocabulary.md)
  et
  [`key_type_lines()`](https://pobsteta.github.io/sylvostation/reference/key_type_lines.md)
  : chaque type reçoit `libelle_court` (légendes de carte),
  `libelle_long` (tables, fiches, clé) et `libelle_statut` («
  provisoire, seuils par quantiles »), de la forme
  `Richesse du sol : pauvre (2/4, indice moyen 4,6) · Alimentation en eau : faible (1/3, Istress moyen 39,8) · Climat : chaud (2/2, score moyen 0,851)`.
- Les mots (nom du gradient pour le forestier, un mot par rang selon le
  nombre de classes, 2 à
  6.  sont dans `inst/extdata/vocabulaire_types.csv`, pas dans le code :
      version **neutre et provisoire**, à régler avec Pascal. Aucun nom
      écologique n’est inventé. Le sens d’un gradient et l’unité de sa
      moyenne ne sont écrits que s’ils sont établis par le code
      ([`gradient_info()`](https://pobsteta.github.io/sylvostation/reference/gradient_info.md))
      ; sinon le libellé dit « classe k sur n ». Le bioclimat est lu
      dans `bioclim_axis$sens`.
- Les libellés sont écrits dans `legende_types.csv`, `types.csv`, les
  polygones de `types.gpkg`, sous la clé terrain, dans la légende de la
  carte des types, le tableau des types et les fiches du rapport. Un
  type qui a absorbé des types rares le dit. Aucun seuil, classe, fusion
  ni modèle n’est changé.

### Mission 046 : suites du run réel 044 (rapport et validation)

- Légende « mailles SAFRAN (8 km) » déplacée dans la marge basse des
  cartes : plus de chevauchement avec la barre d’échelle ni de données
  cachées.
- Texte de la carte hydrique : dit ce que la carte utilise (RU apprise
  depuis la mission 039, médiane par maille SAFRAN en repli), au lieu de
  « RU uniforme par maille ».
- Nouvelle fonction exportée
  [`r2_block_ci()`](https://pobsteta.github.io/sylvostation/reference/r2_block_ci.md)
  (IC du R² par bootstrap de blocs, 1 000 tirages, 95 %) ;
  [`validate_stats()`](https://pobsteta.github.io/sylvostation/reference/validate_stats.md)
  et
  [`validation_table()`](https://pobsteta.github.io/sylvostation/reference/validation_table.md)
  reçoivent `donnees` (points Lambert-93 de chaque validation) et
  écrivent `r2_ic_bas`, `r2_ic_haut`, `niveau_ic` dans
  `validation_stats.csv` ; le rapport affiche une colonne « IC 95 % du
  R² ». Les IC de 035 n’avaient jamais été câblés au pipeline (scripts
  de session, non versés).
- Le rapport dit que le bioclimat est calculé, non modélisé, donc sans
  R² (le repère 0,52 n’a pas de ligne de comparaison) : choix du
  pipeline, pas une perte.
- Nouvelles fonctions
  [`safran_cells_touching()`](https://pobsteta.github.io/sylvostation/reference/safran_cells_touching.md)
  (filtre des mailles qui touchent l’emprise) et
  [`write_safran_mailles()`](https://pobsteta.github.io/sylvostation/reference/write_safran_mailles.md)
  (écriture du GeoPackage), extraites de `_targets.R` et testées.

### Mission 044 : contour rouge des mailles SAFRAN sur les cartes du rapport

- Nouvelle fonction exportée
  [`safran_cell_polygons()`](https://pobsteta.github.io/sylvostation/reference/safran_cell_polygons.md)
  (sf, EPSG:2154, colonne `maille`) ; le code des carrés de 8 km est
  factorisé avec
  [`safran_cell_altitude()`](https://pobsteta.github.io/sylvostation/reference/safran_cell_altitude.md)
  (aucun calcul changé).
- Cible `safran_mailles` (mailles qui touchent l’emprise) et export
  `safran_mailles.gpkg` dans le dossier de sortie.
- Le rapport (HTML et PDF) trace sur chaque carte raster le contour
  rouge, sans remplissage, des mailles, légende « mailles SAFRAN (8 km)
  » ; sans SAFRAN (mode démo), pas de contour.

### Mission 316 : point d’entrée de lancement (ADR 0007 de nemetonplateforme)

- **Nouveau :** `run_station(depot, config, store)` lance le pipeline
  dans le dossier du dépôt (dossier courant et `SYLVOSTATION_CONFIG` de
  l’appelant rétablis) et rend `sortie`, `ser`, `contrat` (sinon `NA` et
  la raison de la ligne « 16 bis »), `duree_s` ;
  [`check_station_prereqs()`](https://pobsteta.github.io/sylvostation/reference/check_station_prereqs.md)
  (erreurs de classe `sylvostation_prerequis_*`) ;
  `station_progress(store)` (lecture seule du magasin). Les options
  `targets` sont remises à zéro avant et après le calcul (des options
  héritées d’un appel précédent faisaient refaire les cibles).
  Annulation : à la charge de l’appelant, sur son propre processus. Voir
  le README, « Lancer depuis une autre application ».

### Mission 311 : contrat `station-gradients.json` (ADR 0007 de nemetonplateforme)

- **Nouveau :** `write_outputs(contrat = )` écrit
  `station-gradients.json` (`synth_` si synthétique) à côté de
  `gradients.tif` (schéma `station-gradients-v1` du cœur nemeton \>=
  2026.12.23 : SER, emprise, masque et empreinte SHA-256, grille avec
  origine, producteur, date UTC, validation, bandes, axe de `bioclim`)
  et pose dans les trois GeoTIFF les balises GDAL `VALIDATION_STATUT` («
  NON VALIDE »), `COMMIT`, `PRODUCTEUR`, `SCHEMA`, `SCHEMA_VERSION` ;
  les noms de bandes sont les descriptions de bandes. Fonctions :
  [`write_station_contract()`](https://pobsteta.github.io/sylvostation/reference/write_station_contract.md),
  [`mask_fingerprint()`](https://pobsteta.github.io/sylvostation/reference/mask_fingerprint.md),
  [`producer_commit()`](https://pobsteta.github.io/sylvostation/reference/producer_commit.md).
- Le pipeline réel passe `contrat_station` (accord de clé et critère de
  [`build_key()`](https://pobsteta.github.io/sylvostation/reference/build_key.md),
  part extrapolée, masque, axe de
  [`bioclim_axis()`](https://pobsteta.github.io/sylvostation/reference/bioclim_axis.md))
  ; une valeur absente donne un avertissement et pas de contrat.
- Reprise 1 : `hydric` prend son sens et son unité de la méthode de la
  carte (`-Istress` sans dimension, ou mm de réserve utile en repli
  `repli_ru`) ; `trophic` est `avant_traitement = "oui"` (ADR 0008 ; «
  non covariable » est décidé à l’import) ;
  [`producer_commit()`](https://pobsteta.github.io/sylvostation/reference/producer_commit.md)
  n’accepte le HEAD que si le dossier est la racine du dépôt (sinon
  `RemoteSha`, sinon erreur) et, si l’arbre est modifié (fichiers non
  suivis compris), le contrat porte `producteur.modifie = true` (champ
  facultatif) ; part extrapolée = lecture large (hors masque
  d’apprentissage **ou** hors étendue apprise) ; `date_calcul` = date
  d’écriture du livrable ; balises GDAL en ASCII ; contrat non écrit
  (masque, clé, axe ou méthode absents) : pas d’erreur, ligne « 16 bis »
  de l’état de preuve « contrat non écrit : … ; ce livrable sera refusé
  à l’import ».
- Dépendances : `Depends: R (>= 4.5.0)`
  ([`tools::sha256sum()`](https://rdrr.io/r/tools/sha256sum.html)),
  `jsonlite` en `Imports` ; `nemeton (>= 2026.12.23)` en `Suggests`
  (tests de validation).

### Mission 201 : deux masques, seuils appris sur le MHC \> 5 m (ADR 0009)

- **Nouveau :** masque d’**apprentissage** (MHC \> 5 m, cible
  `forest_apprentissage`) pour les seuils, masque d’**application**
  (`forest_mask_fichier` s’il existe, sinon le MHC) pour la carte, les
  gradients et l’incertitude.
  [`learning_cells()`](https://pobsteta.github.io/sylvostation/reference/learning_cells.md),
  [`learned_range()`](https://pobsteta.github.io/sylvostation/reference/learned_range.md),
  [`flag_out_of_domain()`](https://pobsteta.github.io/sylvostation/reference/flag_out_of_domain.md)
  ; couches `extrapole` et `hors_masque_apprentissage` dans
  `incertitude.tif` ; ligne 9 de l’état de preuve : les deux masques et
  la part des cellules hors apprentissage.
- **Inchangé :** sans `forest_mask_fichier`, résultat identique (test de
  non-régression).

### Mission 195 : carte de station de Marsannay-la-Côte

- **Nouveau :** emprise lue dans un fichier
  (`commune: {insee, buffer_m, fichier, couche}` ;
  `get_commune(layer =)`), masque forestier fourni en fichier
  (`forest_mask_fichier`, `forest_mask_couche`,
  [`forest_mask_file()`](https://pobsteta.github.io/sylvostation/reference/forest_mask_file.md))
  qui prime sur le MHC \> 5 m, `config-marsannay.yml`,
  `tests/testthat/setup.R` (`TAR_ASK = "false"`).
- **Résultat (non validé) :** SER C20 (99,6 % de l’emprise), 20 types ;
  175 cellules de forêt sur 17 335 (1,0 %) sans type, contre 5 141 (29,7
  %) avec le seul masque MHC \> 5 m.

### Mission 043 : emprise par commune, mode réel sur la GRECO C

- **Nouveau :** `emprise: commune` dans `config.yml`
  (`commune: {insee, buffer_m}`) : contour Admin Express par
  [`get_commune()`](https://pobsteta.github.io/sylvostation/reference/get_commune.md),
  SER **déduite** du contour par
  [`deduce_ser()`](https://pobsteta.github.io/sylvostation/reference/deduce_ser.md)
  (un contour sur plusieurs SER est signalé),
  [`commune_extent()`](https://pobsteta.github.io/sylvostation/reference/commune_extent.md),
  [`commune_context()`](https://pobsteta.github.io/sylvostation/reference/commune_context.md),
  [`write_commune_summary()`](https://pobsteta.github.io/sylvostation/reference/write_commune_summary.md)
  (`commune.csv` à côté des sorties). `config-couchey.yml` ; clé `base:`
  de
  [`read_config()`](https://pobsteta.github.io/sylvostation/reference/read_config.md)
  ; variable `SYLVOSTATION_CONFIG` pour `_targets.R`.

- **Corrections de mémoire et de réseau** (le mode réel n’avait jamais
  tourné sur une GRECO entière autre que la D) : délai de téléchargement
  relevé à 3 600 s, reprise des lectures SoilGrids,
  [`read_safran()`](https://pobsteta.github.io/sylvostation/reference/read_safran.md)
  en numérique, `.climat_mailles()`, `.t_mailles()`,
  `.mailles_safran()`, interpolation bilinéaire du climat par poids
  creux, BILJOU aux placettes par blocs,
  [`soilgrids_cu()`](https://pobsteta.github.io/sylvostation/reference/soilgrids_cu.md)
  par blocs (paramètre interne `.bloc`) ; mêmes valeurs, verrouillées
  par `tests/testthat/test-equivalence-043.R` (anciennes versions
  gardées dans `helper-ancien-043.R`) ; rapport : commune, SER déduite,
  GRECO non calibrée. Repli de
  [`terra::toMemory()`](https://rspatial.github.io/terra/reference/toMemory.html)
  (terra \< 1.8) ; tolérance de 1e-6 m sur la maille minimale du climat
  ; compatibilité GRASS 8.3 (`--tmp-location` au lieu de
  `--tmp-project`, `.grass_tmp_flag()`) ; `.predict_df()` charge
  `ranger` (un modèle relu par `readRDS` ne trouvait pas
  `predict.ranger`).

- **Amendement 2 (décisions de Pascal du 2026-11-30) :**
  `hydric_stress_grid(interp_noeuds = "bilineaire")` (défaut ;
  `"aucune"` garde l’ancien comportement) interpole entre les centres
  des nœuds de `node_res` l’Istress du plat (k = 1) du nœud ; l’effet de
  k propre à la cellule s’y ajoute.
  [`real_dem_margin()`](https://pobsteta.github.io/sylvostation/reference/real_dem_margin.md)
  et
  [`real_solar_factor()`](https://pobsteta.github.io/sylvostation/reference/real_solar_factor.md)
  : `r.sun` sur un MNT élargi (200 m, provisoire) puis découpé, pour que
  les cellules du bord aient un k. Poids renormalisés quand un nœud
  voisin manque. Ces deux changements (interpolation entre nœuds par
  défaut, MNT élargi) s’appliquent aussi en mode SER, pas seulement en
  mode commune. Tests : `test-interpolation-noeuds-043.R`.

- **Livrables découpés sur le polygone de l’emprise** (décision de
  Pascal, 2026-11-30) :
  [`polygon_mask()`](https://pobsteta.github.io/sylvostation/reference/polygon_mask.md),
  [`clip_raster()`](https://pobsteta.github.io/sylvostation/reference/clip_raster.md),
  [`clip_type_table()`](https://pobsteta.github.io/sylvostation/reference/clip_type_table.md)
  ; les cellules hors du polygone servent au calcul (voisinage,
  interpolation entre nœuds, relief) mais sortent des rasters, des
  surfaces et des tables. Mode SER : rien n’est découpé (masque `NULL`).
  Tests : `test-decoupe-polygone-043.R`.

### Mission 039 : bioclimat et RU plus fins

- **Changement d’interface :**
  [`lateral_balance()`](https://pobsteta.github.io/sylvostation/reference/lateral_balance.md)
  exige désormais `coef` (sans valeur par défaut) ; les coefficients du
  tableau 20 de Piedallu et al. (2006), à vérifier, sont lus dans
  `config.yml` (`bilan_lateral_coef`, valeur par défaut de
  [`read_config()`](https://pobsteta.github.io/sylvostation/reference/read_config.md)).
  Mission 039b.

### Mission 025 : grille de 20 m (ADR 0007)

- `resolution_m: 20` (au lieu de 25), grille en Lambert-93 dont les
  bords sont des multiples de 20 m.
- Noms de sortie sans résolution : le fichier `hydrique_25m.tif`
  s’appelle désormais `hydrique.tif` (et `synth_hydrique.tif`) ; la
  couche `grad_hydrique_25m` s’appelle `grad_hydrique_carte`
  (`FINE_VARIABLES`). Les anciens noms ne sont plus produits.
- [`evidence_table()`](https://pobsteta.github.io/sylvostation/reference/evidence_table.md)
  accepte `resolution_m` ;
  [`evidence_table_real()`](https://pobsteta.github.io/sylvostation/reference/evidence_table_real.md)
  lit le fait `resolution_m`.
- La comparaison à la référence (50 m) se fait à 100 m (plus petit
  multiple commun).
