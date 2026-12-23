# Mission 045 — la pluie de CHELSA contre celle de SAFRAN pour le modèle hydrique

## Mission

**En une phrase (quoi, et pourquoi) :** mesurer si la pluie de CHELSA (1 km) est plus juste
que celle de SAFRAN (8 km) face aux pluviomètres, et si elle améliore le R² du modèle
hydrique sur les placettes IFN, pour décider de l'utiliser à la place de SAFRAN pour la pluie
seulement (demande de Pascal, 2026-11-21).

**Redite par l'agent :** (acquereur, 2026-11-21) je vérifie à la source, avec deux sources par fait, ce que CHELSA V2.1 donne comme
pluie et ETP (période, pas de temps, unités, licence, URL, volume) et quels pluviomètres Météo-France sont ouverts
en GRECO D, pour éclairer la décision « la pluie de CHELSA (1 km) peut-elle remplacer celle de SAFRAN (8 km)
dans le modèle hydrique de l'emprise D11 et de la GRECO D ? » ; rendu : `docs/referentiels.md` § 42.

## Sources

- Constat de la mission 033 (journal, 2026-11-19) : l'empreinte hydrique tient à la pluie
  (Shapley 82 %) ; dans une même maille SAFRAN, la pluie va de 1 497 à 779 mm (versant exposé
  à l'ouest contre versant à l'abri).
- Mission 039 (`docs/referentiels.md` § 37) : CHELSA V2.1 sert déjà de contrôle indépendant de la
  température ; SAFRAN corrigé du relief y concorde à 0,97. La température n'est pas concernée ici.
- Plan de 033 : CHELSA (option C) différée (`docs/referentiels.md:1323`).
- Règle de décision reprise de 037d : CHELSA ne remplace SAFRAN que si la borne basse de
  l'intervalle de confiance du gain de R² dépasse 0,02, avec les mêmes blocs et les mêmes placettes.

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | non : couverture de CHELSA-daily, ETP et pluviomètres ouverts à vérifier | plan d'abord |
| Les moyens ? | à acquérir : CHELSA (CC0), pluviomètres Météo-France (données publiques à vérifier) | acquereur avant dev |

**Temps de la main :** prendre (plan), puis donner. **Degré :** l'orchestrateur tranche
(délégation totale).

## L'Homme

1. **Acquisition :** `acquereur` : CHELSA (versions, période de CHELSA-daily, variables pluie et
   ETP au jour ou au mois, licence, URL, taille sur l'emprise D11 et la GRECO D) ; pluviomètres
   ouverts en GRECO D (source, licence, période, nombre de postes). Rien d'inventé : ce qui n'est
   pas vérifié porte « à vérifier ». Rendu dans `docs/referentiels.md` (nouvelle section).
2. **Mesure :** `dev` (sonnet), après l'acquisition, plan rendu avant tout code dans le pipeline.

## Harnais

- **Peut :** écrire dans `docs/referentiels.md` (acquereur) ; en plan, des scripts de mesure
  hors du pipeline (scratchpad) ; comparer pluie CHELSA et SAFRAN aux pluviomètres (biais, RMSE,
  en relief et hors relief) ; mesurer le R² hydrique avec la pluie CHELSA à la place de celle de
  SAFRAN, mêmes placettes, mêmes blocs spatiaux, IC du gain.
- **Câblé :** règle des 700 m (CHELSA à 1 km est une variable large, à moyenner dans 700 m
  comme `coarse_`) ; EPSG:2154 dès l'import ; aucune donnée CHELSA ni pluviométrique dans
  `inst/extdata` sans licence vérifiée dans `SOURCES.md`.
- **Ne doit pas :** changer le pipeline, `config.yml`, la température (SAFRAN corrigé gardé) ;
  toucher `data/sorties/` ou le worktree du run en cours (`wt044run`).

## Attendus

1. Section de `docs/referentiels.md` : CHELSA (pluie, ETP, période, licence, URL) et pluviomètres.
2. Plan chiffré : justesse comparée aux pluviomètres, gain de R² hydrique avec IC, coût
   (téléchargement, temps BILJOU), recommandation.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur (délégation totale) ; Pascal peut reprendre la main.

## Clôture

**Abandonnée le 2026-11-21 sur décision de Pascal (« Abandonne CHELSA »).** Volet acquisition rendu et relu (`docs/referentiels.md` § 42, gardé pour mémoire). Plan de mesure du dev arrêté avant tout résultat (seuls des gdalinfo de contrôle) ; aucun code, aucune donnée CHELSA téléchargée. SAFRAN reste la seule source de pluie.
