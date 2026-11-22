# Mission 051 — le rapport se refait quand son modèle change ; titres des cartes côte à côte lisibles

## Mission

**En une phrase (quoi, et pourquoi) :** faire que la cible `rapport` se recalcule quand le modèle
du rapport (`inst/rapport/rapport.qmd`, `rendre_rapport.R`) change, et que les titres des cartes
côte à côte ne chevauchent plus les étiquettes des axes. Le pipeline ne doit jamais laisser un
rapport périmé, et chaque page doit se lire (accord de Pascal, 2026-11-22).

**Redite par l'agent :** Faire que `targets` recalcule le rapport dès que son modèle (`rapport.qmd`, `rendre_rapport.R`) change, et que les titres des cartes en panneaux ne recouvrent plus les axes, pour qu'aucun rapport périmé ou illisible ne sorte du pipeline.

## Les deux défauts (constatés par l'orchestrateur le 2026-11-22)

1. **Le rapport ne suit pas son modèle.** Après la fusion de la mission 050, qui changeait
   `rapport.qmd`, `tar_make` a sauté les 124 cibles dans `wt048run`. Il a fallu
   `tar_invalidate(rapport)`. La cible `rapport` (`_targets.R` l. ~955) ne dépend que de
   `outputs` ; le modèle est lu par `rapport_modele()` (`_targets.R:68`, `system.file`), que
   `targets` ne suit pas comme fichier. Piste : une cible `format = "file"` sur le dossier ou les
   fichiers du modèle (`rapport.qmd`, `rendre_rapport.R`), dont dépend `rapport`. Elle doit marcher
   avec le paquet chargé par `pkgload::load_all()` comme installé. Un test doit montrer qu'un
   changement du modèle rend `rapport` périmé (`tar_outdated`), sur un projet `targets` minimal
   ou un équivalent sans réseau.
2. **Titres qui chevauchent les axes.** Rapport du run 048, p. 9 : les titres des deux cartes
   hydriques côte à côte (« Istress de la pente (is_topo) », « Facteur de rayonnement (k_sv) »)
   recouvrent l'étiquette haute de l'axe y (6805000). Toutes les cartes tracées par
   `carte_continue()` (`inst/rapport/rapport.qmd:121`) et les autres cartes en panneaux
   (incertitude, applicabilité, gradients) sont à vérifier. Le titre, les étiquettes d'axe, la
   flèche du nord et l'échelle ne doivent rien recouvrir.

## Sources

- `_targets.R` (cible `rapport`, `rapport_modele()`), `inst/rapport/rendre_rapport.R`,
  `inst/rapport/rapport.qmd` ; rapport `data/sorties/D11_run048/D11/rapport.pdf` (p. 9 et
  suivantes) ; journal du 2026-11-22.
- Store réel en lecture seule : `.claude/worktrees/wt048run/_targets` (à copier pour rendre).

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | oui | pas de plan |
| Les moyens ? | oui : copie du store 048, extraits démo | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale).

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** `_targets.R` (nouvelle cible pour le modèle du rapport, dépendance de `rapport`),
  `inst/rapport/rapport.qmd` (marges, titres, mise en page des cartes), tests, NEWS.md.
- **Câblé :** aucun changement de calcul, de seuil, de type, de couleur ou de texte du rapport
  (hors mise en page) ; mode démo inchangé ; rapport rendu sans réseau ; chaînes ASCII ou
  `\uXXXX` dans `R/` ; `check_pkgdown()` sans erreur ; un test par point.
- **Ne doit pas :** toucher `config.yml`, `data/sorties/`, le store `wt048run` (lecture seule) ;
  lancer la suite complète (l'orchestrateur la lance après intégration).

## Attendus

1. Images (scratchpad) de chaque page du rapport qui porte des cartes en panneaux, rendue sur une
   copie du run 048, sans chevauchement.
2. Preuve que `tar_outdated()` liste `rapport` après une modification du modèle, et ne le liste
   plus après `tar_make`.
3. Code et tests.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; ensuite nouveau rendu du rapport du run 048.
