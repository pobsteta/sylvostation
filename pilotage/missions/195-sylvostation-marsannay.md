# Mission 195 — sylvostation-marsannay

> Ouverte le 2026-12-07 par l'orchestrateur de nemetonplateforme, à la demande de Pascal (« tu peux lancer typopeuplement et sylvostation sur Marsannay ? »). Source : le brief de sylvigenese `~/dev/briefs/vers-sylvostation/2026-12-06-marsannay-station-pour-sylvigenese.md` (mission 111 de sylvigenese). Elle reprend la voie de la mission 043 de sylvostation (Couchey).

## Mission

**En une phrase :** produire la carte de station de Marsannay-la-Côte sur **toute** l'emprise `aoi` de sylvigenese, pour que chaque cellule de forêt ait une station et que sylvigenese puisse simuler.

**Redite par l'agent :** produire une carte de station non validée de Marsannay-la-Côte sur toute l'emprise `aoi` de sylvigenese, en lisant l'emprise en fichier, et compter les cellules de forêt sans type.

## Attendu

1. **Emprise lue dans un fichier.** Prendre l'emprise dans la couche `aoi` de `~/dev/sylvigenese/data/marsannay/inputs/aoi.gpkg` (EPSG:2154), **en lecture seule**. Si sylvostation n'accepte pas encore une emprise fournie en fichier, l'ajouter dans `config.yml`, à côté de l'emprise `commune` de la 043, avec des tests.
2. **Deux SER, C20 et C51.** L'emprise est à cheval sur les deux : les traiter toutes les deux et assembler sans couture visible. S'il n'est possible d'en traiter qu'une seule, le dire, avec la part de l'emprise couverte.
3. **Calcul en mode réel.** D'abord sur quelques dalles (`max_tiles` petit), puis sur toute l'emprise. Noter la durée, les volumes téléchargés et les hôtes contactés.
   - **Disque :** environ 120 Go libres seulement. Vérifier la place avant de télécharger, et s'arrêter en le disant si elle manque.
   - Si un hôte est refusé, s'arrêter et le dire, sans contourner.
4. **Couverture.** Compter les cellules de forêt sans type, sur la grille de 25 m de sylvigenese (17 346 cellules de forêt). Couchey v2 en avait 24 % : c'est le défaut à éviter. Tout trou restant est signalé avec sa cause, et jamais comblé par une valeur inventée.
5. **Livraison**, comme la v2 de Couchey :
   - fichiers : `gradients.tif`, `types.tif`, `types.csv`, `fertilite.csv`, plus `placettes_types.csv` et `seuils_types.csv` si le pipeline les produit ;
   - dans l'archive `marsannay-sylvostation-<SER>-AAAA-MM-JJ.zip`, déposée dans `~/Téléchargements/` ;
   - avec la mention « non validé » et l'accord de la clé.
6. **Garde des placettes IFN floutées (700 m).** Aucun croisement avec un raster fin.
7. **Rien n'est écrit dans `~/dev/sylvigenese`.**
8. **Tests :** `.claude/test-command`. Puis une PR vers `main`, et le journal et le kanban du projet. Les sorties restent sous `data/sorties/` (ignoré par git).

## L'Homme

`dev`, modèle opus. Le temps de la main : donner. Le chef tranche. Budget : 6 $.

## Harnais

- **Peut :** le code et les tests de sylvostation, `config.yml`, `README.md`, `NEWS.md`, `pilotage/` de sylvostation, et `~/Téléchargements/marsannay-sylvostation-*.zip`.
- **Ne doit pas :**
  - écrire dans `~/dev/sylvigenese` ;
  - lancer un service ou un conteneur ;
  - pousser sur `main` ;
  - présenter le résultat comme validé.

## Terrain

sylvigenese pose les fichiers (`assembler_zone_nemeton.R --only station`) et dira si `simulate` et `assets` passent.

## Dépend de / rouge attendu jusqu'à

- **Dépend de :** aucune mission.
- **Rouge attendu :** aucun.
- typopeuplement (mission 197) attend cette carte pour le milieu de h_pot.

## Qui tranche

Pascal pour le sens. L'orchestrateur fusionne, sous la porte n° 3, quand tout est vert.
