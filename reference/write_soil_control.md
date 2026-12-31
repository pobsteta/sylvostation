# Contrôle par la carte des sols d'INRAE

Écrit controle_sols.csv (et controle_sols_unites.csv). **Éteint par
défaut** : aucune licence n'a été trouvée pour la couche
(`docs/referentiels.md`). Ne lève jamais d'erreur sur le flux : la
station est rendue, et le statut dit « desactive », « indisponible » ou
« incomplet » avec la raison. Colonnes par sol : `surface_ha`,
`part_foret`, `ph` (indice de pH donné par les plantes, pas un pH
mesuré, sans unité), `azote` (indice des plantes, sans unité), `eau`
(`hydric`), `ru_mm`, `part_unite_sous_moitie`, `signale`.

## Usage

``` r
write_soil_control(
  couches,
  bbox,
  dossier,
  offline = FALSE,
  downloader = utils::download.file,
  actif = FALSE
)
```

## Arguments

- couches:

  `SpatRaster` (`ph` : indice de pH donné par les plantes, pas un pH
  mesuré ; `azote`, `eau`, `ru_mm`).

- bbox:

  Emprise Lambert-93.

- dossier:

  Dossier de sortie.

- offline:

  Calcul hors ligne.

- downloader:

  Fonction de téléchargement (tests).

- actif:

  Réglage `controle_sols` de la configuration ; `FALSE` : rien n'est
  téléchargé.

## Value

Chemins écrits.
