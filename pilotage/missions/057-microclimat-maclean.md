# Mission 057 — microclima, mesoclim et microclimf pour corriger la météo de la carte hydrique

## Mission

**En une phrase (quoi, et pourquoi) :** vérifier à la source ce que les paquets R microclima,
mesoclim et microclimf (famille attribuée à I. Maclean, à vérifier) savent faire pour descendre
la météo SAFRAN (8 km, journalière) à l'échelle de la cellule (20 m) ou d'une maille
intermédiaire ; puis mesurer s'ils peuvent remplacer la météo calculée par nœud de 1 km dans
`hydric_stress_grid`. Les marches de 1 km de la carte hydrique disparaîtraient, et la
température, le rayonnement et l'ETP suivraient le relief de façon continue (demande de Pascal
du 2026-11-23).

**Redite par l'agent :** Je vérifie à la source ce que microclima, mesoclim et microclimf savent faire (entrées, sorties, coût, licences)
pour dire au `dev` lequel mesurer en premier afin de remplacer la météo par nœud de 1 km de `hydric_stress_grid` ;
résultat dans `docs/referentiels.md` § 44 (consulté le 2026-11-23, sans exécution de R, lecture de documentation seulement).

## Ce qu'on sait

- **Les carrés de 1 km** (relecture de 056) :
  - Ils viennent des unités de calcul de `hydric_stress_grid` (`R/hydrique.R`, l. ~1215-1261) :
    une météo interpolée par nœud de 1 km, et une correction de température par l'altitude
    moyenne du nœud.
  - Rapport de l'écart entre cellules voisines, au bord d'un nœud contre à l'intérieur : × 3,5.
  - Une cellule sur quatre change de classe au bord d'un nœud, contre une sur huit à
    l'intérieur.
- **Mission 039** (`docs/referentiels.md` § 37) : la température corrigée par un gradient lu
  dans SAFRAN donne 0,11 °C d'erreur ; meteoland donne 0,12 °C. microclimf avait été laissé
  hors périmètre.
- **Installation :** microclimf est installé sur la machine ; microclima et mesoclim ne le sont
  pas.
- **Hors périmètre :** CHELSA (abandonné le 2026-11-21) ; aucun changement de la source de
  pluie.

## L'Homme

1. **Acquisition :** `acquereur`.
   - Pour chaque paquet, vérifier avec deux sources par fait :
     - dépôt, version, licence, maintenance, publication de référence ;
     - entrées attendues, et si SAFRAN peut servir de forçage ;
     - sorties (variables, pas de temps, résolution) ;
     - données externes nécessaires (MNT, couvert, sol, ERA5…) et leur licence ;
     - coût annoncé ;
     - fonctions qui produisent la température, le rayonnement, l'humidité, le vent ou l'ETP.
   - Ce qui n'est pas vérifié porte « à vérifier ».
   - Rendu : `docs/referentiels.md` § 44.
2. **Mesure :** `dev` (sonnet), après l'acquisition. Plan chiffré avant tout code dans le
   pipeline :
   - justesse face à la méthode actuelle (validation croisée par maille SAFRAN, comme en 039) ;
   - effacement des marches de 1 km (même rapport bord contre intérieur) ;
   - temps de calcul sur l'emprise D11 ;
   - effet sur les parts H et la fiabilité ;
   - recommandation.

## Harnais

- **Peut :** écrire dans `docs/referentiels.md` ; écrire des scripts de mesure hors du
  pipeline (scratchpad) ; installer un paquet en bibliothèque utilisateur pour mesurer.
- **Câblé :**
  - règle des 700 m : une sortie microclimatique fine est une variable fine, interdite aux
    placettes IFN ;
  - EPSG:2154 ;
  - aucune donnée sous licence non ouverte dans `inst/extdata`.
- **Ne doit pas :** changer le pipeline, `config.yml`, `DESCRIPTION` (sans décision) ou
  `data/sorties/`, ni toucher à `wt048run`.

## Attendus

1. `docs/referentiels.md` § 44 : tableau des trois paquets.
2. Plan chiffré du dev, avec sa recommandation. La décision revient à l'orchestrateur, et
   Pascal voit la carte avant toute fusion.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur (délégation totale). Pascal peut reprendre la main.
