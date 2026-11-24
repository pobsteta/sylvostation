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

## Diagnostic (agent, 2026-11-24)

Scripts et sorties : `scratchpad/m059/` (copie du store `wt048run`, 750 x 750 cellules de
20 m, emprise d'essai de D11 ; fenêtre de 6 km = celle de 058).

### R1. Lecture des couches d'entrée dans la fenêtre

`a2_couches.png` : la RU apprise (`ru_map`) reproduit les formes. Elle prend les limites de
`coarse_formation_enc` (escaliers de 100 m : mode dans 700 m calculé à 100 m puis rééchantillonné
au plus proche voisin, `R/geologie.R` `formation_encoded_layer()`) et de `coarse_litho_enc`
(polygones BD Charm-50, limites courbes). Le trait horizontal de la fiabilité est une limite
de formation rectiligne. Le bloc H1 de l'est coïncide avec le polygone de lithologie 4,11 et la
formation 3,67.

### R2. Coïncidence naïve des limites (D11 entier, 750 x 750)

Part des 144 137 arêtes de limite de classe H (12,8 % des arêtes) à 1 cellule (20 m) d'une
limite de couche, et sur-représentation par rapport à toutes les arêtes :

| couche | part des limites H | part de toutes les arêtes | rapport |
|---|---|---|---|
| lithologie (polygones) | 2,1 % | 1,7 % | 1,23 |
| formation (escaliers 100 m) | 4,9 % | 3,4 % | 1,45 |
| azonal (n'agit pas sur classe H) | 9,4 % | 6,1 % | 1,55 |
| maille de 250 m (cu700) | 23,7 % | 23,6 % | 1,00 |

La coïncidence seule est faible : le bruit des classes (une arête sur huit) la noie. La preuve
est donc la neutralisation (R3).

### R3. Neutralisation de la RU, fenêtre de 6 km (script `b1.R`, `c2.R`)

`hydric_stress_grid()` recalculé (réglages du run réel : `dt_cellule`, `interp_noeuds`, 10 années
SAFRAN 2010-2019, `n_controle` = 0) avec la RU apprise reprédite par `ru_model`, une covariable
remplacée par sa moyenne de fenêtre. Mesure sur les arêtes où la couche change de valeur
(« limite ») contre les autres arêtes :

| variante | couche | écart de RU (mm) limite / ailleurs | part de changement de classe H limite / ailleurs | écart d'Istress limite / ailleurs |
|---|---|---|---|---|
| base | formation (2 215 arêtes, 1,2 %) | 15,3 / 1,7 (x 9) | 43 % / 17 % | 3,07 / 0,65 |
| base | lithologie (974 arêtes, 0,5 %) | 6,2 / 1,8 (x 3,4) | 25 % / 17 % | 1,26 / 0,67 |
| sans formation | formation | 1,8 / 1,8 | 23 % / 19 % | 0,72 / 0,68 |
| sans lithologie | lithologie | 1,9 / 1,8 | 17 % / 17 % | 0,71 / 0,64 |
| sans cu700 | formation | 10,1 / 0,03 | 29 % / 16 % | 1,82 / 0,50 |

Lecture : la limite de formation est la cause principale : un saut de RU de 15 mm (neuf fois
l'écart ordinaire entre voisines) y fait changer la classe H dans 43 % des cas ; sans cette
covariable, le saut tombe à 1,8 mm et la classe revient au niveau de fond. La lithologie fait de
même en plus faible (3,4 fois). La maille de 250 m de cu700 ne fait pas de bord : elle est
rééchantillonnée en bilinéaire (écart 0,03 mm hors limites, jamais de saut).

### R4. Ampleur sur D11 entier (emprise d'essai, 750 x 750 ; `c3.R`, store tel quel, sans recalcul)

144 137 arêtes séparent deux classes H différentes (12,8 % des arêtes). Arêtes où la couche
d'entrée change de valeur, contre les autres :

| limite | arêtes (part) | écart de RU (mm) limite / ailleurs | changement de classe limite / ailleurs | limites de classe H posées dessus | excès sur le fond |
|---|---|---|---|---|---|
| formation | 12 709 (1,13 %) | 11,6 / 1,5 | 28,4 % / 12,7 % | 3 609 (2,5 %) | 1 992 (1,4 %) |
| lithologie | 6 380 (0,57 %) | 10,0 / 1,6 | 24,0 % / 12,8 % | 1 528 (1,1 %) | 709 (0,5 %) |
| les deux | 18 724 (1,67 %) | 11,0 / 1,5 | 26,7 % / 12,7 % | 5 007 (3,5 %) | 2 636 (1,8 %) |

Lecture : environ 2 % des limites de classe H (excès sur le fond, 1,8 %) sont créées par un saut
de RU de formation ou de lithologie ; 3,5 % se trouvent sur une telle limite. Aucune limite de
classe H ne suit les mailles SAFRAN, les nœuds de 1 km (rapport bord/intérieur 1,29 et
17,9 %/17,5 % de changements, mesures de 058) ni la maille de 250 m de cu700. Les formes sont
rares en nombre d'arêtes mais grandes à l'œil : un bloc rectangulaire compte quelques arêtes
mais des dizaines d'hectares.
