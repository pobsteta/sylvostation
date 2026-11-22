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

## Avenant du 2026-11-22 (mission 056) : la classe hydrique est une loi, pas un nombre

- **Constat.** La RU apprise n'a pas de compétence locale. Deux mesures, de définitions différentes :
  r = 0,05 entre la RU de la carte et la RU de la placette, 63 placettes de l'emprise (mission 052) ;
  r = -0,09 entre la prédiction hors pli et la RU observée, 64 placettes de l'emprise (0,35 sur
  toute la GRECO D ; mission 056). Aucune cellule ne passe sous 40 mm contre 25 % des placettes. La donner comme un
  nombre par cellule affiche une précision que la donnée n'a pas.
- **Décision (Pascal, « B », 2026-11-22).** La RU d'une cellule est une loi : la prédiction plus
  les quantiles des résidus de la validation croisée spatiale par blocs (19 quantiles
  équiprobables ; intervalle à 80 % contenant 79,6 % des placettes de la GRECO D hors bloc).
  BILJOU est calculé pour chaque quantile (l'Istress croît avec la RU : un seul passage sur une
  table de RU élargie), ce qui donne P(H1..H4) avec les bornes GRECO inchangées. La classe d'une
  cellule est la plus probable, la fiabilité est sa probabilité. `etp_carte: safran_rapport` est
  activé avec cette correction. Clé `hydrique_classe` (`probabiliste` | `ponctuelle`, retour arrière).
- **Mesures (D11, 394 055 cellules sous forêt).** Parts H1/H2/H3/H4 en espérance des
  probabilités : 21,8/26,2/26,7/25,3 % ; en classe la plus probable : 20,7/25,8/25,8/27,6 % ; aux
  63 placettes de l'emprise : 34,9/30,2/25,4/9,5 % ; quartiles des placettes de la GRECO : 25 % chacune.
  Fiabilité moyenne : 43 % (aucune cellule à 90 % ou plus ; 21 % entre 50 et 90 % ; 79 % sous 50 %).
- **Le crible FRANCE.** *Frugale* : la loi est le quantile des résidus déjà mesurés, sans nouveau
  modèle ; une forêt de quantiles ne calait pas mieux (78,9 %). *Responsable* : la carte dit où
  elle est sûre ; la fiabilité mesure l'incertitude de la RU seule, pas celle du climat ni du relief.
  *Anticiper* : sans RU apprise, retour à la classe ponctuelle, dit par l'état de preuve ; retour
  arrière par la config. *Coût* : `hydric_grid` passe de 682 s à 2 091 s sur D11 (suite de tests en
  parallèle), pour une suite de RU plus large ; les types sont moins tranchés (fiabilité de 34 à
  57 % par type). *Limite* : loi de même écart partout, mesurée sur la GRECO D seule (à vérifier
  ailleurs) ; plancher de RU de 10 mm provisoire ; à égalité de probabilité entre deux classes
  (15 % des cellules), la classe la plus sèche est prise.
- **Retour arrière.** Le couple `hydrique_classe: ponctuelle` et `etp_carte: penman`, et lui seul,
  redonne la carte d'avant la mission 056 (testé : valeurs par défaut de `read_config()`).
  `ponctuelle` seul garde la RU ponctuelle mais à l'échelle de l'ETP SAFRAN (trop humide, 054).
- **Cohérence gradient et classe.** Les moyennes de gradient par type et les libellés sont calculés
  sur le gradient moyen des quantiles qui tombent dans la classe H retenue
  (`grad_hydrique_classe`) : toujours dans les bornes de la classe, donc sans contradiction avec le
  type. Le gradient continu publié (`gradients.tif`) reste l'Istress de la RU médiane de la loi.
- **Égalités.** Clé `hydrique_egalite` : `seche` (défaut actuel), `humide`, `mediane` (classe ex
  aequo la plus proche de celle du quantile central). **Décision de Pascal du 2026-11-22 : `seche`**,
  par prudence pour le choix des essences. Parts H1..H4 en D11 : seche 20,7/25,8/25,8/27,6 % ;
  humide 15,8/23,7/27,7/32,7 % ; mediane 15,9/27,3/29,2/27,7 %.
- **Valeur sacrifiée :** la lecture simple « une cellule, une classe, un nombre », au profit de
  l'honnêteté sur l'incertitude de la réserve utile ; et du temps de calcul.

## Sources

`docs/brief-technique.md` étape 5 ; Granier et al. 1999 (BILJOU) ; Szabó et al. 2021
(euptf2) ; Moeys, soiltexture (CRAN) ; Bruand et al. 2004 ; journal du 2026-11-17.
