# Mission 054 — mettre la carte hydrique sur la même ETP que ses bornes

## Mission

**En une phrase (quoi, et pourquoi) :** dans la carte hydrique, remplacer l'ETP Penman de
biljouR par l'ETP SAFRAN modulée par le relief (rapport Penman(k) / Penman(k = 1)). La carte
sera ainsi sur la même échelle que les bornes des classes, calculées aux placettes avec l'ETP
SAFRAN (diagnostic 052 : +11,6 d'Istress d'écart ; décision de l'orchestrateur en délégation,
2026-11-22).

**Redite par l'agent :** dans `hydric_stress_grid()`, donner à BILJOU l'ETP SAFRAN interpolée
multipliée, jour par jour, par Penman(k, T corrigée) / Penman(k = 1, T SAFRAN) au lieu du Penman
de `biljouR` seul, pour que la carte soit sur la même échelle que les bornes calculées aux
placettes ; le basculement de la carte vers l'humide (RU apprise trop uniforme) est mesuré et
déclaré, pas corrigé.

## Constat (mission 052, relue)

- Placettes : `hydric_stress` → `.biljou_points_bilineaire` (`R/hydrique.R` l. 628-650), ETP =
  `ETP_Q` SAFRAN (Penman-Monteith FAO-56) interpolée.
- Carte : `hydric_stress_grid` (l. ~1226-1245) → `.meteo_topo` → `biljouR::penman_pet` (Penman
  1948, sans résistance de surface), 16 à 20 % au-dessus de l'ETP SAFRAN sur les mailles de D11
  (`scratchpad/m052/07_etp.out`).
- Correction retenue : ETP du nœud = `ETP_SAFRAN interpolée × penman_pet(k, T corrigée) /
  penman_pet(k = 1, T)`, jour par jour. Essai aux 63 placettes (`scratchpad/m052/08_ratio.R`,
  `10_ratio_table.out`) : l'échelle des placettes est retrouvée. `is_topo − is_plat` reste
  purement topographique.
- **Effet attendu, à montrer :** la carte basculera vers l'humide (essai carte plate : moyenne
  17,7, H3 54 %), car la RU apprise est trop uniforme (r = 0,05 aux placettes). Ce n'est pas un
  défaut de cette mission : il doit être mesuré et déclaré dans le rapport.

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | oui | pas de plan |
| Les moyens ? | oui : scripts de 052, copie du store 048 | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche ; **Pascal voit la carte
avant la fusion**.

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** `R/hydrique.R` (ETP de la carte), une clé `config.yml` documentée si un retour à
  l'ancienne ETP doit rester possible (`etp_carte: safran_rapport | penman`, défaut
  `safran_rapport`), tests, roxygen, NEWS.md ; avenant à `docs/adr/0006-gradient-hydrique-biljour.md`
  et au § 25.4 de `docs/referentiels.md` ; texte du rapport et de l'état de preuve sur l'ETP de
  la carte, et la limite « RU apprise trop uniforme » (mesurée en 052).
- **Câblé :** placettes, bornes, modèle régional et typologie inchangés ; règle des 700 m ;
  EPSG:2154 ; chaînes ASCII ou `\uXXXX` dans `R/` ; un test qui montre que, pour k = 1, l'ETP
  de la carte égale l'ETP SAFRAN interpolée ; un test de la modulation par k ; mode démo
  inchangé ou déclaré.
- **Ne doit pas :** toucher `data/sorties/`, le store `wt048run` (copie pour mesurer) ; lancer
  la suite complète.

## Attendus

1. Mesure sur une copie du store 048 (cibles hydriques recalculées) : parts H1 à H4 de la carte
   avant et après, moyenne et écart-type d'Istress, comparés aux 63 placettes ; image de la carte
   hydrique et de la carte des types après correction.
2. Code, tests, avenant ADR, textes du rapport.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; Pascal voit la carte avant la fusion.
