# Mission 053 — stations azonales (alluviales, tourbeuses, éboulis) : couches dédiées, puis superposition à la carte des types

## Mission

**En une phrase (quoi, et pourquoi) :** acquérir et vérifier les couches ouvertes qui désignent
directement les stations alluviales, tourbeuses et d'éboulis sur l'emprise D11, puis mesurer
comment elles recouvrent la carte des types. Les modèles à gradients ne voient pas ces stations
(nappe, crues, engorgement, sol instable), et le brief technique demande de les traiter à part
(étape 6, `docs/brief-technique.md:105`, et critère `:241`) (accord de Pascal, 2026-11-22).

**Redite par l'agent (acquereur, 2026-11-22) :** trouver et vérifier, pour l'emprise D11 et la GRECO D, les
couches ouvertes qui désignent directement les stations alluviales, tourbeuses et d'éboulis, afin que le `dev`
sache lesquelles croiser avec la carte des types et laquelle retenir par famille ; la décision éclairée est la
règle azonale (classe qui prend le pas sur le type, ou type annoté). Rendu : `docs/referentiels.md` § 43.

## Contexte

- Depuis la décision du 2026-11-17 (missions 016/017), `azonal = FALSE` partout
  (`R/pipeline_reel.R:1220-1236`), et le rapport le déclare dans ses limites. La colonne `azonal`
  de `legende_types.csv` existe déjà : c'est l'interface prévue.
- Pistes de couches, **toutes à vérifier** (rien n'est acquis) :
  - **alluvions et tourbes** : notations des formations de BD Charm-50 (BRGM), déjà utilisée
    par le projet pour la lithologie, missions 035 et 040 ;
  - **zones humides** : inventaires ou cartes ouvertes, nationales ou régionales (milieux
    potentiellement humides, inventaires départementaux…) ;
  - **éboulis** : formations de BD Charm-50, occupation du sol BD TOPO ou OCS GE, ou indices
    tirés du LiDAR (pente, rugosité, absence de sol), déjà calculés par le pipeline ;
  - **SER alluviales** : codes de l'IGN.
- Précision de localisation : ces couches sont des polygones cartographiés, pas des placettes
  IFN. La règle des 700 m ne s'applique qu'aux placettes : croiser une couche fine avec la
  **carte** est permis ; avec les placettes IFN, non.

## Étapes

1. **Acquisition (acquereur)** : pour chaque famille (alluviale, tourbeuse, éboulis), les couches
   ouvertes candidates, avec deux sources par fait : producteur, URL, licence, échelle ou
   précision, date, couverture de D11 et de la GRECO D, noms des champs et des valeurs utiles,
   volume, mode d'accès (WFS, téléchargement). Une recommandation par famille. Rendu :
   `docs/referentiels.md` § 43.
2. **Mesure (dev, après l'acquisition)** : plan court, puis surface de chaque famille dans
   l'emprise D11 et dans la forêt ; types de la carte qu'elle recouvre ; proposition de règle
   (classe azonale qui prend le pas sur le type, ou type annoté) ; mesures à l'appui. Le dev ne
   code dans le pipeline qu'après accord de l'orchestrateur.

## Sources

- `docs/brief-technique.md` (étape 6), `docs/referentiels.md` (BD Charm-50 et lithologie, § 35
  et § 40 ; SER/GRECO), `R/pipeline_reel.R` (`azonal`), `R/typologie.R:279`, sorties du run 048
  (`types.tif`, `legende_types.csv`).

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | non : les couches sont à trouver et vérifier | acquisition d'abord, plan ensuite |
| Les moyens ? | à acquérir (couches ouvertes) | acquereur avant dev |

**Temps de la main :** prendre (acquisition et plan), puis donner. **Degré :** l'orchestrateur
tranche (délégation totale).

## L'Homme

1. **Acquisition :** `acquereur`.
2. **Mesure, puis code :** `dev` (sonnet).

## Harnais

- **Peut :** écrire `docs/referentiels.md` § 43 (acquereur) ; scripts de mesure dans le
  scratchpad (dev, plan).
- **Câblé :** rien d'inventé, chaque fait porte sa source ou « à vérifier » ; licences ouvertes
  seulement dans `inst/extdata`, déclarées dans `SOURCES.md` ; EPSG:2154 dès l'import ; aucune
  couche fine croisée avec les placettes IFN.
- **Ne doit pas :** changer le pipeline avant accord, ni `config.yml`, `data/sorties/`, le store
  `wt048run`.

## Attendus

1. Section 43 de `docs/referentiels.md` : couches par famille, licence, accès, recommandation.
2. Plan chiffré : surfaces dans D11, recouvrement avec les types, règle proposée.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; Pascal peut reprendre la main sur la règle azonale (question
de sens).
