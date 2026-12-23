# ADR 0009 — Deux masques : apprentissage (MHC > 5 m) et application (fichier fourni)

- **Date :** 2026-12-07
- **Statut :** acceptée (décision de Pascal, option « C », 2026-12-07)
- **Proposée par :** mission 195 et sa relecture
- **Tranchée par :** Pascal

## La décision en une phrase

Les seuils des types sont **appris** sur les cellules dont le MHC dépasse 5 m (masque
d'apprentissage, toujours) puis **appliqués** aux cellules du masque fourni
(`forest_mask_fichier`) s'il y en a un, sinon à celles du MHC.

## Contexte

Mission 195 (Marsannay-la-Côte) : le masque MHC > 5 m laissait 5 141 des 17 335 cellules de
25 m de la forêt de sylvigenese sans type (29,7 %), la couche forestière de sylvigenese étant
plus large que le couvert > 5 m. Le masque fourni, utilisé seul (195), donnait un type à presque
toutes les cellules mais faisait apprendre les seuils sur des lisières et des jeunes peuplements
de moins de 5 m, que le LiDAR décrit mal.

## Les deux masques

| | Masque d'apprentissage | Masque d'application |
|---|---|---|
| Source | MHC > 5 m (`forest_mask()`), toujours | `forest_mask_fichier` s'il existe, sinon le MHC |
| Cible `targets` | `forest_apprentissage` | `forest` |
| Sert à | `default_thresholds` (cible `thresholds`), placettes discrétisées, accord de la clé, étendue apprise | carte des types, gradients masqués, incertitude |

Sans `forest_mask_fichier`, les deux masques sont le même objet : le résultat est identique à
celui d'avant (test de non-régression : mêmes cellules, mêmes seuils).

## Cellules hors du domaine d'apprentissage

Une cellule du masque d'application dont un gradient sort de l'étendue apprise (`learned_range()`)
reçoit son type par les seuils, comme les autres. Elle est **signalée**, jamais comblée ni retirée :
couche `extrapole` (1 / 0) et couche `hors_masque_apprentissage` dans `incertitude.tif` (écrites
seulement quand un masque est fourni), compte dans l'état de preuve (ligne 9) et le rapport.

## Options écartées

- **A** : le masque de sylvigenese apprend aussi les seuils. Rejetée : seuils appris sur des
  cellules de couvert < 5 m (c'était la voie de la mission 195).
- **B** : MHC > 5 m seul, 30 % des cellules sans type. Rejetée : laisse sylvigenese sans station.

## Le crible FRANCE (résumé)

Réversible : oui. Ce que ça coûte : des cellules typées par des seuils extrapolés (lisières,
jeunes peuplements), dont la fiabilité est moindre ; leur part est publiée. Rien n'est validé.

## Pour défaire le choix

Retirer `forest_mask_fichier` de la configuration : les deux masques redeviennent le MHC. Pour
revenir à l'option A, faire lire `forest` (au lieu de `forest_apprentissage`) par la cible
`cells_apprentissage` dans `_targets.R`.

## Ajout du 2026-12-07 — décision de Pascal (réponse « a ») : apprendre sur le recouvrement

Les seuils sont appris sur le **recouvrement** du MHC > 5 m et du masque d'application (celui de
sylvigenese), comme le code le fait : `learning_cells()` ne garde, parmi les cellules du masque
d'application, que celles que le MHC > 5 m couvre. Les arbres hors forêt (haies, parcs,
jardins), au MHC > 5 m mais hors du masque, sont **écartés volontairement** de l'apprentissage.
Le calcul ne change pas.

Chiffres de Marsannay-la-Côte (grille de 20 m, boîte de calcul) : 19 128 cellules d'apprentissage ;
9 232 cellules au MHC > 5 m hors du masque, écartées. Sur la carte (polygone), 8 040 des 27 168
cellules (29,6 %) sont hors du masque d'apprentissage.

### Fusion des types rares

`merge_rare()` (cible `merged`) compte les cellules du masque d'**application** (`cells`), non
celles du masque d'apprentissage : un type n'est donc « rare » ou non que selon sa surface
cartographiée. Le calcul n'est pas changé ; à revoir si Pascal veut un seuil de rareté fondé sur
la seule surface d'apprentissage.
