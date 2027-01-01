# pH, azote et carte des sols : règles et attendus

Partout ici, **« pH » est un indice de pH donné par les plantes, pas un pH mesuré** : la moyenne des
valeurs indicatrices des espèces (colonne `ph`, sans unité). « azote » est un indice de même nature.
Le contrôle par la carte des sols est **allumé par défaut** : la carte (INRAE, GIS Sol) est
utilisée par décision du responsable du projet (2027-01-01) ; la fiche du producteur n'indique pas de
licence (`referentiels.md`). `controle_sols: false` l'éteint.

Écrit le 2026-12-31 (mission 425), **avant le calcul du pH, de l'azote et du contrôle** sur toute
forêt. Ce qui était déjà connu : sur Couchey, 270 ha sur 677,5 dits « pauvre » ou « très pauvre »
(indice `trophic`), et les calcosols un peu plus secs que les rendosols (classe « très faible » 35 %
contre 18 %, réserve utile médiane 77 contre 85 mm). Couchey montre l'effet, il ne prouve rien.

## Seuil de livraison d'une carte (pH, azote)
Carte livrée dans `ph_azote.tif` seulement si, en validation croisée par blocs (mêmes blocs que le
trophique), **R² ≥ 0,20 et borne basse de l'IC à 95 % > 0**. Sinon l'axe n'est pas livré comme carte ;
sa validation est publiée quand même (`ph_azote_validation.csv`, colonne `livre`). Seuil provisoire,
sans source : moins d'un cinquième de la variance expliquée ne fait pas une carte.

Mêmes prédicteurs que `trophic` (climat, lithologie et formation encodées par la réponse, pH
SoilGrids), sans le peuplement (ADR 0008). Modèle régional seul (pas de composante locale GBIF).
**Le pH SoilGrids est un prédicteur : il ne peut pas servir de contrôle.**

## Contrôle par la carte des sols : attendus
La carte INRAE (1/250 000) donne le sol **dominant** d'une grande unité, pas le sol d'une cellule.
Rien n'est calé dessus ; un écart dit où aller voir, sans « juste » ni « faux ».

- **pH** : plus élevé (calcaire) sur rendosols, calcosols et calcisols ; plus bas sur brunisols,
  luvisols, néoluvisols, et le plus bas sur sols acides (alocrisols, podzosols).
  Source (ajoutée le 2026-12-31, après les résultats) : GIS Sol, *Les sols dominants en France
  métropolitaine, descriptions des grandes familles de sols*, 2019
  (`http://gissol.fr/gissol/fiches_geoportail/fiches_descriptives_ger.pdf`) : rendosols « au pH
  basique », calcosols « leur pH est donc basique », calcisols « un pH neutre à basique », brunisols
  « non calcaires », alocrisols « acides à très acides ». Le rang des luvisols, néoluvisols et
  podzosols est un usage **non sourcé** ici, comme les attendus sur l'eau.
- **Eau** (`hydric`, plus haut = plus humide) et **réserve utile** : plus sèches et plus faibles sur
  lithosols et rendosols (sols minces), puis calcosols ; plus humides et plus fortes sur calcisols,
  brunisols, luvisols, fluviosols. (À Couchey, l'ordre rendosols / calcosols est déjà connu contraire.)
- **Azote** : pas d'attendu (la carte des sols n'en dit rien).

Un sol dominant à moins de 50 % de son unité est signalé (`signale`).

## Résultats de Couchey (ajoutés le 2026-12-31, après les règles ci-dessus)
Couchey montre l'effet, il ne prouve rien. Données et caches de la mission 416, copiés.

- `gradients.tif`, `type_station.tif`, `seuils_types.csv` : identiques à ceux de la 416 (écart 0).
- **pH livré** : R² 0,42 (IC 0,25 à 0,55), blocs de 136 km (ceux du trophique ; 0,61 à 8 km).
- **Azote non livré** : R² 0,10 (IC -0,09 à 0,31) ; 0,31 à 8 km, mais le seuil porte sur les blocs du
  trophique. Les grands blocs sont peu nombreux : chiffre fragile, comme pour le trophique.
- Un premier essai validait pH et azote sur leurs propres blocs (172 et 156 km : R² 0,41 et 0,03),
  contrairement à la règle écrite ; corrigé, même verdict.
- CarHab, acidité : « d'accord » (haut / haut) ; avec `trophic` : « pas comparable » (moyen / haut).
- Sols (ha) : rendosols 470, calcosols 113, organosols 66, lithosols 23. Plus grande unité : 69 % de la
  forêt. Signalés : organosols (dominants à 47 %) et une petite unité de calcosols (40 %).
- pH médian de 6,50 à 6,68 selon le sol : **la carte pH ne sépare presque pas ces sols** (tous sur
  calcaire). Eau : lithosols et organosols les plus secs, conforme à l'attendu pour les lithosols.

### Calcosols un peu plus secs que les rendosols : la réserve utile
| médiane | calcosols | rendosols |
|---|---|---|
| eau (`hydric`, plus haut = plus humide) | -48,8 | -46,8 |
| pente (°) | 11,5 | 3,5 |
| facteur solaire k (avril à septembre) | 0,994 | 0,998 |
| réserve utile apprise (mm) | 77 | 85 |

Régression `eau ~ k + réserve utile` sur ces cellules (R² 0,95), appliquée aux moyennes : la réserve
utile rend les calcosols **plus secs de 1,5 point**, l'exposition les rend plus humides de 1,0 (un peu
moins de soleil). Solde prévu : **calcosols plus secs de 0,5**. Les moyennes observées sont pourtant
presque égales (-47,22 contre -47,24) : la régression laisse 0,5 point inexpliqué entre les deux sols.
L'écart des **médianes** (et de la classe « très faible ») va dans le sens de la réserve utile et contre
celui de l'exposition ; la pente n'agit ici que par `k`, et cette régression en moyennes n'explique pas
à elle seule la différence de répartition. Cette réserve est apprise (géologie et SoilGrids dans
700 m), pas tirée de la carte des sols. Rien n'est corrigé.
