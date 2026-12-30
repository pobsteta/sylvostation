# ADR 0010 : station à partir d'un contour, sans dépôt cloné

2026-12-30, mission 416 (brief « Tout calculer » validé par Pascal le 2026-12-30).

## Décision
Le paquet emporte le pipeline et la configuration de base : `inst/pipeline/_targets.R` et `config.yml`
sont des **liens** vers ceux de la racine (une seule source ; `R CMD build` les copie).
`station_from_contour()` les copie dans le dossier de travail, écrit `config-station.yml`
(`base: config.yml`) et appelle `run_station()`, inchangé. Le contour entre par l'entrée « commune » de
la chaîne, sous le faux code INSEE `00000` : le `commune.csv` du livrable porte ce code.

## Choix provisoires (prudents, réversibles)
- Tampon autour du contour : 0 m (le MNT garde sa marge de 200 m).
- Masque : formations de la BD Forêt V2 dont le code TFV commence par F (landes écartées).
- SAFRAN : 30 ans en GRECO D, 20 ans ailleurs (mémoire).
- Départements BD Charm-50 : listes existantes en C et D ; ailleurs, ceux qui recoupent la
  sylvoécorégion et le contour. **Jamais essayé** hors D11 et C20.
- Adresse directe du classeur Tichy : à vérifier ; le fichier n'est accepté que si sa somme MD5 est juste.

## Limites
Le commit du producteur exige une installation par `remotes::install_github()` ou un dépôt git.
La symbolique des liens suppose un clone qui les respecte (Windows : `core.symlinks`).
L'arrêt se fait en arrêtant le processus de l'appelant.

## Prix
Un deuxième chemin de lancement à tenir. Revenir en arrière : supprimer `R/station_contour.R` et
`inst/pipeline/`.
