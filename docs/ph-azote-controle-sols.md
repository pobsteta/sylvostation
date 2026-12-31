# pH, azote et carte des sols : règles et attendus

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
- **Eau** (`hydric`, plus haut = plus humide) et **réserve utile** : plus sèches et plus faibles sur
  lithosols et rendosols (sols minces), puis calcosols ; plus humides et plus fortes sur calcisols,
  brunisols, luvisols, fluviosols. (À Couchey, l'ordre rendosols / calcosols est déjà connu contraire.)
- **Azote** : pas d'attendu (la carte des sols n'en dit rien).

Un sol dominant à moins de 50 % de son unité est signalé (`signale`).
