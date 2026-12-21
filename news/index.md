# Changelog

## sylvostation 2026.11.0 (développement)

Versionnage calendaire `AAAA.MM.N` : voir `README.md` (« Versions et
releases ») et
`docs/adr/0005-version-calendaire-release-automatique.md`. Le `N` de
`DESCRIPTION` reste à 0 en développement ; la release automatique y
écrit le compteur du mois dans le tarball. Le changelog de chaque
release est généré à partir des commits depuis le tag précédent.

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
