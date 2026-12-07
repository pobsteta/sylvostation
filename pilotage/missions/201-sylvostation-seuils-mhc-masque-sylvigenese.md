# Mission 201 — sylvostation-seuils-mhc-masque-sylvigenese

> Ouverte le 2026-12-07 par l'orchestrateur, sur la décision de Pascal (« C »). Elle fait suite à la mission 195 (sylvostation #9, fusionnée) et à sa relecture.

## Mission

**En une phrase :** apprendre les seuils des types sur le masque MHC > 5 m, puis les appliquer aux cellules du masque forêt fourni (celui de sylvigenese). Ainsi la typologie reste celle de Couchey et de D11, et presque toutes les cellules de forêt de Marsannay reçoivent un type.

**Redite par l'agent :** apprendre les seuils des types sur le recouvrement du MHC > 5 m et du masque fourni, puis les appliquer à toutes les cellules du masque fourni (carte, gradients, incertitude), en signalant les cellules hors du domaine appris sans jamais les combler ni les retirer.

## Décision de Pascal (2026-12-07)

Option **C**. Les autres options étaient :
- A : le masque de sylvigenese apprend aussi les seuils ;
- B : le MHC > 5 m seul, avec 30 % de cellules sans type.

Raison : garder une typologie calée sur des peuplements de plus de 5 m, sans laisser sylvigenese sans station.

## Attendu

1. **Deux masques distincts dans le pipeline.**
   - Le **masque d'apprentissage** est le MHC > 5 m, toujours. Il sert aux seuils (`default_thresholds`) et à tout ce qui en découle (placettes discrétisées, accord de la clé).
   - Le **masque d'application** est le fichier fourni s'il y en a un (`forest_mask_fichier`), sinon le MHC. Il sert à la carte des types, aux gradients masqués et à l'incertitude.
   - Sans `forest_mask_fichier`, le résultat est identique à avant : test de non-régression sur les cibles de Couchey ou de D11.
2. **Cellules hors du domaine d'apprentissage.** Une cellule du masque d'application dont un gradient sort de l'étendue apprise reçoit son type comme les autres, par les seuils. Elle est **signalée** dans `incertitude` ou dans une colonne dédiée, pour savoir qu'elle est extrapolée. Elle n'est jamais comblée ni retirée en silence.
3. **ADR.** Une nouvelle ADR de sylvostation décrit les deux masques, la décision de Pascal, les options écartées et la manière de défaire le choix.
4. **État de preuve et rapport.** Ils disent les deux masques, avec la part des cellules d'application hors du masque d'apprentissage.
5. **Marsannay.** Refaire les cibles en aval avec `nohup`, puis régénérer l'archive `~/Téléchargements/marsannay-sylvostation-C20-2026-12-07.zip` (sous le même nom, l'ancienne est remplacée). Le `LISEZMOI` explique la méthode C. Dans le rendu, donner :
   - la couverture sur la grille de 25 m de sylvigenese ;
   - l'accord de la clé ;
   - le nombre de types et la surface ;
   - la part extrapolée.
6. **Tests et PR.** Commande : `.claude/test-command`. PR vers `main`, avec NEWS, journal et kanban du projet.

## Harnais

- **Peut :**
  - `R/` et `_targets.R` de sylvostation ;
  - `tests/testthat/` ;
  - `docs/adr/` (une ADR nouvelle) ;
  - `NEWS.md`, `config-marsannay.yml`, `pilotage/` ;
  - l'archive de `~/Téléchargements/`.
- **Ne doit pas :**
  - écrire dans `~/dev/sylvigenese` ;
  - lancer un service ;
  - présenter le résultat comme validé ;
  - changer la règle des 700 m.

## L'Homme

`dev`, opus. Temps de la main : donner. Budget : 5 $. Limite de session : 2 h. Lancer les calculs longs avec `nohup` et le dire.

## Dépend de

195 (fusionnée).

## Après

Mission 197 (typopeuplement, h_pot), sur l'archive régénérée.

## Qui tranche

Pascal pour le sens (fait : « C »). L'orchestrateur fusionne sous la porte n° 3.
