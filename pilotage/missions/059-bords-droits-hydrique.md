# Mission 059 — origine des formes à bords droits de la carte hydrique

## Mission

**En une phrase (quoi, et pourquoi) :** trouver, mesures à l'appui, d'où viennent les formes à
bords droits qui restent sur la carte hydrique depuis 058 (blocs rectangulaires, escaliers de
quelques centaines de mètres, trait horizontal sur la fiabilité). Un forestier ne doit pas
lire une limite de station là où il n'y a qu'un artefact de données. **Diagnostic seulement :
aucun changement du pipeline avant décision.**

**Redite par l'agent :** identifier, par superposition des contours puis neutralisation couche par couche, quelle couche d'entrée (RU apprise et ses covariables, SAFRAN, MNT, masque) dessine les blocs et escaliers à bords droits de la carte hydrique, mesurer leur ampleur sur D11 et recommander (rien, dire, ou corriger), sans modifier le pipeline.

## Ce qu'on sait

- **Ce que montrent les images de 058** (`scratchpad/m058/images2/`, session du
  2026-11-24) :
  - `classe_h_zoom.png` (fenêtre de 6 km) : un grand bloc H1 rectangulaire à l'est ; des
    escaliers de 400 à 500 m environ sur les limites de la zone H1 du sud-est ;
  - `fiabilite_zoom.png` : un trait horizontal qui traverse la fenêtre.

  Ces formes sont présentes avant et après 058 : elles n'ont rien à voir avec le réseau de
  nœuds de 1 km (relecture de 058).
- **Pistes, sans preuve** (le dev en ajoutera s'il le faut) :
  - la RU apprise (`ru_map`) et ses covariables larges : pédopaysage, lithologie BD
    Charm-50 en polygones, variables moyennées dans 700 m, MNT de 250 m ;
  - la loi de la RU (056) ;
  - les limites des mailles SAFRAN (8 km) ;
  - la correction de température sur le MNT de 250 m (039) ;
  - la règle azonale (055) ;
  - un masque forêt rastérisé.
- **Store réel en lecture seule :** `.claude/worktrees/wt048run/_targets`, à jour depuis le
  run du 2026-11-24 après 058. Travailler sur une copie.

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | oui : superposer, puis neutraliser couche par couche | |
| Les moyens ? | oui : copie du store wt048run | |

**Temps de la main :** donner. **Degré :** diagnostic ; l'orchestrateur décide de la suite
(délégation totale), et Pascal voit les images.

## Harnais

- **Peut :**
  - écrire des scripts de mesure hors du pipeline (scratchpad) ;
  - lire le store (sur une copie) ;
  - écrire le diagnostic dans cette fiche.
- **Câblé :**
  - EPSG:2154 ;
  - aucune variable fine aux placettes IFN ;
  - durée d'un calcul au premier plan : moins de 9 minutes environ, sinon en arrière-plan
    avec un journal ;
  - un commit par résultat chiffré.
- **Ne doit pas :**
  - modifier `R/`, `_targets.R`, `config.yml` ou `data/sorties/` ;
  - toucher `wt048run` ;
  - lancer la suite complète des tests (inutile : aucun code du paquet ne change).

## Attendus

1. **Pour chaque forme repérée** : la couche d'entrée dont les limites coïncident (superposition
   des contours, part des bords communs), et l'effet sur l'Istress ou la classe H quand on
   neutralise cette couche (par exemple, RU lissée ou constante dans la fenêtre).
2. **Ampleur sur D11 entier** : la part des limites de classe H qui suivent une limite
   artificielle (polygone ou maille).
3. **Images** (scratchpad) : les contours superposés à la classe H, sur les deux zooms de 058,
   avec les chemins absolus.
4. **Une recommandation chiffrée** : ne rien faire, dire la limite dans le rapport, ou une
   correction (avec son coût estimé). Elle devient une mission de développement si
   l'orchestrateur la retient.

## Qui veille, qui tranche

L'orchestrateur (délégation totale) ; Pascal voit les images et peut reprendre la main.
