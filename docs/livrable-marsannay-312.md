# Livrable Marsannay-la-Côte au format du contrat (mission 312)

Rapport de la mission 312 (ADR 0007 de nemetonplateforme, mission 4). Aucun GeoTIFF n'est versionné (`data/` est ignoré).

## Chemins (absolus, hors dépôt)

- Livrable : `/home/pascal/dev/sylvostation/data/sorties/C20/` (`gradients.tif`, `incertitude.tif`, `types.tif`, `hydrique.tif`, sans préfixe `synth_`).
- Contrat : `/home/pascal/dev/sylvostation/data/sorties/C20/station-gradients.json`.
- Magasin : `/home/pascal/dev/sylvostation/data/marsannay/_targets` (copie de celui de la 201).

## SER

`config-marsannay.yml` porte `base: config.yml` (`ser_code: D11`), mais en emprise « commune » `_targets.R` remplace `cfg$ser_code` par la SER déduite du contour : **C20** (« Plateaux calcaires du Nord-Est »). Les sorties et le contrat portent C20 ; aucun défaut de config.

## Magasin

Introuvable sous `data/marsannay/_targets`. Retrouvé sous `.claude/worktrees/mission-201/data/marsannay_essai/_targets` (dossier renommé), copié tel quel avec `data/lidar`. `tar_outdated` : 5 cibles (`evidence`, `contrat_station`, `rapport`, `commune_resume`, `outputs`) ; `tar_make` : 5 faites, 117 à jour, 53 s, pas de calcul lourd. Température du cœur 0 : 70 °C au départ, 80 °C à la fin.

## Contrat (`nemeton::valider_station_gradients()` : passe, objet `station_gradients` rendu sans erreur)

| Champ | Valeur |
|---|---|
| ser | C20 |
| grille | EPSG:2154, 20 m, 301 × 251, xmin 845 980, ymax 6 691 020 (concordante avec les trois GeoTIFF) |
| accord de clé / critère | 0,432 / 0,7 |
| part extrapolée | 0,296 |
| statut | non_valide |
| bandes | trophic, hydric, bioclim (axe : `coarse_p_etp_sv`, `coarse_t_corr_700m`, provisoire) |
| producteur | sylvostation 2026.11.0, commit 95d7c846 (HEAD de ce dépôt, `modifie` absent) |
| masque | forest_mask.gpkg, empreinte 71b9d341… |

## Comparaison avec l'archive de la 195/201 (2026-12-07)

19 types, 1 086,72 ha, accord de clé 0,432 : identiques. `types.tif`, `gradients.tif`, `incertitude.tif` : mêmes valeurs cellule à cellule (octets différents : métadonnées réécrites). Seule différence : `station-gradients.json`, `hydrique.tif`, `ru_apprise.tif` et `temperature_corrigee.tif` n'étaient pas dans l'archive.

_Orchestrateur, 2026-12-21 : livrable copié et magasin déplacé hors du worktree de la mission (qui sera retiré), vers `~/dev/sylvostation/data/` (chemin de `config-marsannay.yml`, ignoré par git). Contrat revalidé par l'orchestrateur avec `nemeton::valider_station_gradients()` (cœur 2026.12.23)._
