# Station à partir d'un contour (mission 416)

```r
p <- plan_station("foret.gpkg", "travail", "cache")   # avant de calculer
r <- station_from_contour("foret.gpkg", "travail", "cache", unites = "ugf.gpkg")
```

`r$livrable` est `station-gradients.json`, `r$type_station` la carte des types. Avancement :
`station_progress("travail/_targets")`. Arrêt : arrêter le processus qui appelle. Voir ADR 0010 et
`regle-carhab-par-unite.md`. La carte reste **non validée sur le terrain**.

## Pour l'application appelante (mission 417)
- **Ancien livrable pendant un nouveau calcul** : `sorties/<SER>/station-gradients.json` d'un calcul
  précédent reste en place tant que le nouveau n'a pas écrit le sien (et après un échec ou un arrêt).
  La présence du fichier ne dit pas que le calcul est fini : seul le retour `statut = "ok"` le dit.
- Une comparaison CarHab précédente est effacée avant la nouvelle.
- Dossier : un dossier qui a `_targets.R`, `config.yml` ou `_targets` sans `sylvostation-version.txt`
  est refusé (`dossier_occupe`), rien n'y est touché.
- `sylvostation-version.txt` : si la **version** change, le magasin est renommé
  `_targets.sylvostation-ancien` (un seul gardé) et tout est recalculé. Commit illisible, ou seul commit
  changé : rien. En développement (`….9000`), effacer le dossier pour forcer un recalcul.
- `sans_contrat` aussi quand le contrat présent vient d'un calcul précédent : le fichier reste, ne pas le lire.
- `reuse_station_files()` : `repris`, `deja_presents`, `ignores`.
- Statuts : ceux de `plan_station()`, puis `dossier_occupe`, `masque_vide` (aucune cellule de 20 m boisée à moitié) et
  `sans_contrat`.
- `plan_station()` donne `part_lidar`, `place_insuffisante` (avec un avertissement) et
  `place_donnees_mo` (données nationales absentes du cache, tailles relevées en D11 et C20).
- Comparaison : les colonnes des unités de l'appelant sont gardées (`fid`, `geom` ou un nom déjà pris,
  casse ignorée, reçoivent `_appelant`) ; `rang_unite` est leur rang.

## Marsannay : configuration préparée contre `config-marsannay.yml` (2026-12-30)
Contour : `aoi.gpkg` de sylvigenese (2 376 ha). Clés différentes : chemins (`data_dir`, `cache_dir`,
`laz_dir`, `out_dir`, `tichy_path`), `commune` (faux code `00000`), masque, `ser_code` (la chaîne le
redéduit : C20 des deux côtés), ordre de la liste des départements (mêmes 16). La chaîne tourne
jusqu'à la liste des dalles (46). Masque : sylvigenese 1 083 ha, BD Forêt 1 148 ha, qui contient tout le
premier (+ 65 ha, 6 %). **Aucun calcul complet** : les dalles ne sont pas dans le cache local.

## Couchey : calcul complet à lancer par l'orchestrateur
Depuis un clone de la branche (durée relevée en mission 043 : 2 h 37, avec l'ancienne configuration) :

```sh
B=$HOME/.cache/nemetonplateforme/m416
systemd-run --user --unit=sylvo-couchey --working-directory="$PWD" \
  flock $HOME/.cache/nemetonplateforme/calcul.lock nice -n 15 \
  env LC_ALL=C.UTF-8 Rscript inst/scripts/station_couchey.R $B/couchey $B/cache
```

Différences avec `config-couchey.yml` : pas de tampon de 1 000 m, masque BD Forêt.

## Forêts publiques préparées pour la comparaison à CarHab (non lancées)
Carrés de 2 km autour d'un centre choisi à la main dans le massif (position et statut public à
vérifier sur la carte). Plan du 2026-12-30 ; place = estimation (téléchargement et produits).

| Forêt | Centre (L93, x y) | SER | Dalles | Place (Mo) | BD Forêt (ha) |
|---|---|---|---|---|---|
| Tronçais (Allier) | 677825 6617810 | B91 | 15 | 2 684 | 358 |
| Fontainebleau | 676324 6813350 | B41 | 9 | 1 815 | 394 |
| Chaux (Jura) | 898753 6667714 | C51 | 9 | 2 008 | 397 |
| Aigoual (Cévennes) | 746421 6335837 | G70 | 12 | 4 293 | 321 |
