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

### R5. Neutralisation de tout le bord, et essai de lissage (fenêtre de 6 km)

| variante | écart de RU à la limite de formation / ailleurs | changement de classe à la limite | cellules dont la classe change | H1 (base 11,3 %) | fiabilité moyenne (base 0,3995) |
|---|---|---|---|---|---|
| sans lithologie ni formation | 1,77 / 1,74 mm | 22,9 % / 19,7 % | 38,6 % | 11,0 % | 0,375 |
| formation lissée (moyenne mobile de 21 cellules, 420 m) | 2,8 / 2,0 mm | 23,4 % / 16,4 % | 14,5 % | 16,4 % | 0,409 |

Sans les deux covariables, le saut à la limite disparaît (1,77 contre 1,74 mm), mais 39 % des
cellules changent de classe : ce niveau de RU par type de roche est une information réelle du
modèle, pas un artefact. Seule la **forme** est artificielle : le lissage de la couche formation
suffit à ramener le saut de 15,3 à 2,8 mm et le changement de classe à la limite de 43 % à
23 % (fond : 16 %), pour 14,5 % de cellules qui changent de classe et sans coût de calcul
(`hydric_stress_grid` : 318 s sur la fenêtre, identique ; un filtre de plus sur la couche).

### R6. Origine, forme par forme (fenêtre de 6 km ; images en bas)

| forme | couche responsable | preuve chiffrée |
|---|---|---|
| escaliers de 400 à 500 m (nord-ouest, est, sud-est) | `coarse_formation_enc` : mode dans 700 m calculé à 100 m puis plus proche voisin (`formation_encoded_layer`) | saut de RU 15,3 mm contre 1,7 (x 9) ; 43 % contre 17 % de changement de classe ; sans la couche : 1,8 mm et 23 % |
| trait horizontal de la fiabilité | limite rectiligne de formation (les contours noirs de `classe_h_contours_zoom.png` le suivent) | idem ; fiabilité moyenne de la fenêtre sans formation : 0,379 contre 0,3995 |
| grand bloc H1 de l'est | niveau de RU bas de la lithologie 4,11 (polygone BD Charm-50) ; bords nord et ouest sur la limite de lithologie, bords est et sud-est sur celle de formation | sans lithologie : H1 de 11,3 % à 4,0 % ; limite de lithologie : saut 6,2 mm contre 1,8 (x 3,4) ; 25 % contre 17 % |
| mailles SAFRAN, nœuds de 1 km, maille de 250 m de cu700, masque forêt, règle azonale | aucune | cu700 : 0,03 mm d'écart hors limite (bilinéaire) ; nœuds : rapport 1,29 et 17,9 % / 17,5 % (058) ; forêt et azonal n'agissent pas sur la classe H |

Le bloc est donc en partie **réel** (une lithologie plus sèche, limite géologique cartographiée
au 1/50 000) et en partie **artificiel** (ses escaliers). Restent non expliqués par un contour,
à moins de 20 m près : quelques bords du bas de la fenêtre (sud-est), probablement le mode de
formation dont les valeurs encodées voisines sont égales (pas de contour dessiné quand
l'encodage ne change pas).

### R7. Recommandation chiffrée

1. **Rien faire n'est pas défendable à la lecture** : 2 % des limites de classe H (1,8 % en
   excès) et les plus visibles, mais ce sont des limites qui ressemblent à des limites de
   station sans l'être.
2. **Dire la limite dans le rapport** (coût : une phrase, quelques minutes) : « Les limites
   rectilignes ou en escalier de la carte hydrique viennent de la carte géologique au 1/50 000 et de
   la maille de 100 m de la formation dominante ; elles ne sont pas des limites de station. »
3. **Corriger la forme sans toucher au niveau** (mission de développement, 1 à 2 h, aucun
   surcoût de calcul) : lisser `coarse_formation_enc` (et `coarse_litho_enc` par un filtre de
   ~200 m) avant la prédiction de `ru_map`, ou lisser `ru_map` elle-même. Gain mesuré pour la
   formation : saut 15,3 -> 2,8 mm, changement de classe à la limite 43 % -> 23 % ; prix : 14,5 %
   des cellules de la fenêtre changent de classe, et le modèle de RU est appliqué à une
   covariable plus lisse que celle de l'apprentissage (à contrôler en validation croisée
   avant fusion). La limite de lithologie, plus petite (0,5 % des arêtes), est une limite
   géologique réelle : à garder, et à dire.
   Je recommande 2 tout de suite et 3 si l'orchestrateur veut effacer les escaliers.

### Images (scratchpad)

- `/tmp/claude-1000/-home-pascal-dev-sylvostation/1dd4ebee-c9bb-4f7c-9eec-224c0dc53916/scratchpad/m059/images/classe_h_contours_zoom.png`
- `/tmp/claude-1000/-home-pascal-dev-sylvostation/1dd4ebee-c9bb-4f7c-9eec-224c0dc53916/scratchpad/m059/images/fiabilite_h_contours_zoom.png`
- `/tmp/claude-1000/-home-pascal-dev-sylvostation/1dd4ebee-c9bb-4f7c-9eec-224c0dc53916/scratchpad/m059/images/classe_h_contours_complet.png`
- `/tmp/claude-1000/-home-pascal-dev-sylvostation/1dd4ebee-c9bb-4f7c-9eec-224c0dc53916/scratchpad/m059/a2_couches.png`

Limites : neutralisation sur la fenêtre seulement (10 années, `n_controle` = 0), pas
recalculée sur les 750 x 750 cellules (33 min par variante environ) ; l'ampleur de R4 vient de
la RU et de la classe du store, sans recalcul.
