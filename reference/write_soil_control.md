# Contrôle par la carte des sols d'INRAE

Écrit controle_sols.csv (et controle_sols_unites.csv). **Allumé par
défaut** : la carte (INRAE, GIS Sol) est utilisée par décision du
responsable du projet (2027-01-01) ; la fiche du producteur n'indique
pas de licence (`docs/referentiels.md`). Attente du serveur : une minute
au total. Ne lève jamais d'erreur sur le flux : la station est rendue,
et le statut dit « desactive », « indisponible » ou « incomplet » avec
la raison. Colonnes par sol : `surface_ha`, `part_foret`, `ph` (indice
de pH donné par les plantes, pas un pH mesuré, sans unité), `azote`
(indice des plantes, sans unité), `eau` (`hydric`), `ru_mm`,
`part_unite_sous_moitie`, `signale`.

## Usage

``` r
write_soil_control(
  couches,
  bbox,
  dossier,
  offline = FALSE,
  downloader = utils::download.file,
  actif = TRUE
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
