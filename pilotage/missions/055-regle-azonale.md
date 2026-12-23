# Mission 055 — coder la règle azonale validée par Pascal

## Mission

**En une phrase (quoi, et pourquoi) :** ajouter au pipeline les stations azonales, selon la règle
validée par Pascal le 2026-11-22, pour que la carte, les tables et le rapport montrent les
stations alluviales, tourbeuses, de forêt humide et d'éboulis que les gradients ne voient pas
(brief technique, étape 6, et critère « 1 % ou justifié azonal »).

**Redite par l'agent :** coder dans le pipeline la règle azonale que Pascal a validée le 2026-11-22 :
sous forêt, les alluvions de fond de vallée (BD Charm-50) et les tourbes (BD Charm-50, ZDH 3.1)
deviennent des classes « alluviale » et « tourbeuse » qui prennent le pas sur le type ; les autres
alluvions, les forêts humides (ZDH 1.1) et les éboulis (BD Charm-50 `E`) gardent leur type et
reçoivent une annotation en hachures ; modèles, gradients, seuils et fusions des types zonaux
inchangés ; la carte, les tables, la clé et le rapport le montrent, et le critère « 1 % ou
justifié azonal » est recalculé. But : que la carte voie les stations que les gradients ne voient
pas (brief technique, étape 6).

## La règle (décisions de Pascal, journal du 2026-11-22)

| Famille | Couche | Sur la carte |
|---|---|---|
| **Alluviale** | BD Charm-50, notations du **fond actif** `Fy-zV`, `Fz3V` (D11) ; ailleurs, notations `Fz*` équivalentes, à relire dans les DBF | **classe « alluviale » qui prend le pas sur le type** |
| Autres alluvions (`FyV` basses terrasses, `FJy` cônes, `FGy`, `FGx`, `Fx`…) | BD Charm-50 | type gardé, **annoté** « terrasse ou cône alluvial », motif |
| **Tourbeuse** | BD Charm-50 `Tz`, `T`, `Tx-y` ; ZDH CIGAL classe 3.1 | **classe « tourbeuse » qui prend le pas**, active dès qu'une couche en contient ; D11 : aucune, le rapport le dit (limite : tourbières < 0,2 ha absentes des deux sources) |
| **Forêt humide** | ZDH CIGAL classe 1.1, hors alluvions | type gardé, **annoté** « forêt humide », motif |
| **Éboulis** | BD Charm-50 `E` (D11 : 067, 068 ; ailleurs relire la description : `E` mêle éboulis et colluvions en 054 et 057) | type gardé, **annoté** « éboulis, non confirmé par le LiDAR », motif |

`Cp`, `CFz` : rien. La lithologie (`lithologie_notations.csv`) **ne change pas** : la tourbe
passe par le masque azonal (recommandation de 053, réversible).

## Mesures et sources

- Mesures de 053 : `scratchpad/m053/` (`mesure.R`, `surfaces.csv`, `types_par_famille.csv`,
  `effet_retrait_types.csv`) ; `docs/referentiels.md` § 43 (couches, licences, accès, WFS
  `ms:L_CIGAL_ZDH_068`, BD Charm dans `data/cache/bdcharm/`).
- Code existant : colonne `azonal` (`R/pipeline_reel.R:1220-1236`), `type_raster()`,
  `type_labels()`, `type_colours()`, `reperes_types()` (numéros), rapport
  (`inst/rapport/rapport.qmd`), clé terrain, `types.gpkg`, état de preuve.

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | oui, à condition de choisir la forme des motifs | plan court si l'accès à la ZDH pose question, sinon code |
| Les moyens ? | oui : BD Charm en cache, ZDH par WFS (Licence Ouverte 2.0) | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche ; Pascal a fixé la règle.

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** nouvelles fonctions (ex. `azonal_layers()`, `apply_azonal()`) dans `R/`, cibles
  `_targets.R` (couches azonales, carte des types azonale), téléchargement et cache de la ZDH
  (comme les autres sources), extrait ZDH et BD Charm dans `inst/extdata` **seulement** si la
  licence est vérifiée et déclarée dans `SOURCES.md` (ZDH : Licence Ouverte 2.0 ; BD Charm :
  voir § 5 et § 43), clé `config.yml` documentée si nécessaire (ex. `azonal: true`) ; légende
  (deux classes azonales avec leur numéro et libellé ; annotations en motifs : hachures ou
  contours, lisibles par les daltoniens comme en 050), `legende_types.csv` (`azonal`, annotation),
  `types.csv`, `types.gpkg`, clé terrain, rapport (section azonale, limites, critère 1 %), tests,
  roxygen, NEWS.md.
- **Câblé :** aucune couche fine croisée avec les placettes IFN (règle des 700 m) ; EPSG:2154 dès
  l'import ; un test qui vérifie qu'un point connu en Lambert-93 dans un fond `Fy-zV` tombe en
  classe alluviale ; un test de la classe tourbeuse sur un jeu `synth_` ; un test des annotations ;
  le critère « 1 % ou justifié azonal » recalculé et écrit au rapport ; modèles, gradients,
  seuils et fusions des types zonaux inchangés (les cellules azonales sont retirées du type,
  pas les seuils) ; chaînes ASCII ou `\uXXXX` dans `R/` ; `check_pkgdown()` sans erreur ; mode
  hors ligne sans réseau.
- **Ne doit pas :** changer `lithologie_notations.csv`, `data/sorties/`, le store `wt048run`
  (copie pour rendre) ; lancer la suite complète. La mission 054 touche `R/hydrique.R` en
  parallèle : ne pas y toucher.

## Attendus

1. Image de la carte des types du run 048 (copie) avec la classe alluviale et les motifs
   d'annotation, vision normale et deutan ; surfaces par famille dans la forêt ; liste des types
   et leur part après retrait.
2. Code, tests, rapport.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; Pascal voit la carte avant la fusion.
