# ADR 0006 — Gradient hydrique par bilan hydrique (biljouR)

- **Date :** 2026-11-17
- **Statut :** acceptée
- **Proposée par :** Claude (orchestrateur)
- **Tranchée par :** Pascal (« Oui utilise biljouR », 2026-11-17)

## La décision en une phrase

Le gradient hydrique n'est plus la réserve utile seule mais un indice de contrainte
hydrique (indice Is et nombre de jours de stress) calculé par le modèle de bilan hydrique
journalier BILJOU (paquet `biljouR`, github pobsteta/biljouR) à partir de la réserve utile,
du climat SAFRAN et de la végétation ; la réserve utile devient une entrée.

## Contexte

Le brief technique (étape 5, « Hydrique ») établit le gradient hydrique sur la réserve
utile, l'engorgement et la topographie. La réserve utile ne mesure que la taille du
réservoir ; la flore répond à la contrainte subie, qui dépend aussi du climat. Le point
« réserve utile = gradient hydrique » était resté « à vérifier » (docs/pipeline.md).
La réserve utile elle-même reposait sur une correspondance codes IFN → classes de l'Aisne
non publiée (journal du 2026-11-17, mission 015).

## Chaîne retenue

Code de texture IFN (dictionnaire des données brutes) → classe de texture → pourcentages
argile/limon/sable représentatifs (centre du polygone, paquet `soiltexture`) → eau
disponible par `euptf2` (Szabó et al. 2021) → réserve utile par couche → `biljouR`
(SAFRAN) → indice Is. Bruand et al. 2004 (tableau 2) sert de contre-vérification.

## Le crible FRANCE

| Lettre | Question | Réponse | Ce que ça coûte | Prêts à payer ? |
|---|---|---|---|---|
| **F**rugale | Plus simple qui tienne ? | La RU seule était plus simple mais ne mesure pas la contrainte | Une dépendance et le climat SAFRAN | oui (Pascal) |
| **R**esponsable | Qui fait quoi ? | biljouR maintenu par Pascal ; sylvostation l'appelle | — | — |
| **A**nticiper | Si l'imprévu arrive ? | SAFRAN ou biljouR absent → repli sur la RU, signalé dans l'état de preuve | Gradient moins juste en repli | oui |
| **N**ovateur | Toutes les idées ? | RU seule ; RU + bilan P−ETP ; BILJOU (retenu) | — | — |
| **C**oût | Coût complet ? | Calcul journalier sur grille SAFRAN 8 km, puis descente d'échelle par la RU et le rayonnement LiDAR | Temps de calcul | oui |
| **É**cologique | Réutilisation ? | Paquets libres (GPL), formats ouverts | — | — |

## Valeurs sacrifiées

Frugale : une chaîne plus longue, et une dépendance de plus.

## Avenant du 2026-11-22 (mission 054) : l'ETP de la carte

- **Constat (mission 052).** Aux placettes, `hydric_stress()` donne à BILJOU l'ETP SAFRAN
  (Penman-Monteith FAO-56) ; dans la carte, `hydric_stress_grid()` utilisait le Penman de 1948
  de `biljouR`, 16 à 20 % au-dessus de l'ETP SAFRAN sur les mailles de la GRECO D. Les bornes
  des classes (quartiles des placettes) n'étaient donc pas à la même échelle que la carte
  (+11,6 d'Istress).
- **Décision (orchestrateur, en délégation, 2026-11-22).** ETP de la carte = ETP SAFRAN
  interpolée × Penman(k, T corrigée) / Penman(k = 1, T SAFRAN), jour par jour ; clé
  `etp_carte` de `config.yml`. **Défaut : `penman` (ancien calcul, carte inchangée)**, par
  décision de Pascal du 2026-11-22 : `safran_rapport` est la bonne échelle par rapport aux
  bornes, mais reste désactivé tant que la RU apprise est trop uniforme (r = 0,05 ; mesuré : carte
  H1/H2/H3/H4 = 5/30/45/19 % contre 35/30/25/10 % pour les placettes) ; il sera activé en même
  temps que la correction de la RU.
  Placettes, bornes, modèle régional et typologie inchangés.
- **Le crible FRANCE.** *Frugale* : une seule clé, un rapport au lieu d'un nouveau modèle d'ETP.
  *Responsable* : la carte et les bornes partagent l'échelle de l'ETP SAFRAN. *Anticiper* :
  sans colonne `ETP`, repli signalé sur le Penman seul ; retour à l'ancien calcul par la
  config. *Coût* : la carte bascule vers l'humide (la RU apprise, trop uniforme, r = 0,05 aux
  placettes, n'est pas corrigée par cet avenant) ; Pascal voit la carte avant la fusion.
  *Limite* : le rapport suppose que le Penman de `biljouR` rend la sensibilité relative de
  l'ETP à k (terme aérodynamique non modulé) : à vérifier.
- **Valeur sacrifiée :** la cohérence interne de la carte avec le Penman seul (l'ancienne
  ETP), au profit de la cohérence avec les bornes.

## Sources

`docs/brief-technique.md` étape 5 ; Granier et al. 1999 (BILJOU) ; Szabó et al. 2021
(euptf2) ; Moeys, soiltexture (CRAN) ; Bruand et al. 2004 ; journal du 2026-11-17.
