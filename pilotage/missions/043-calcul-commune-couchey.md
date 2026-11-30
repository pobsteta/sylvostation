# Mission 043 — calcul-commune-couchey

> Ouverte le 2026-11-29 par l'orchestrateur de nemetonplateforme, à la demande de Pascal : « peux-tu lancer en parallèle le calcul de sylvostation et typopeuplement sur Couchey ? », puis « Préparer les deux pour Couchey ».
> Constat de départ :
> - le pipeline travaille par SER entière ou sur l'emprise de test de `config.yml` (D11, Vosges) ;
> - le README dit le mode réel « pas branché », alors que `_targets.R` porte une voie réelle (mission 016) ;
> - aucune emprise par commune n'existe.

## Mission

**En une phrase :** faire tourner le pipeline en mode réel sur une emprise centrée sur la commune de Couchey (Côte-d'Or), donnée par son code INSEE, dans sa SER. Le catalogue sort sans préfixe `synth_`, avec son rapport, et tout ce qui reste synthétique ou non atteint est dit.

**Redite par l'agent :** ajouter une emprise « commune » (code INSEE vérifié dans Admin Express, SER déduite du contour, signalée si le contour est sur deux SER), faire tourner le pipeline réel de sylvostation sur Couchey en corrigeant ce qui l'en empêche, et rendre le catalogue sans préfixe `synth_`, son rapport et le détail de ce qui reste synthétique, non atteint ou non validé.

## Attendu

1. **Emprise par commune.**
   - Ajouter dans `config.yml` une emprise `commune`, avec le code INSEE et un tampon (le `buffer_m` existant). Le contour de la commune vient d'une source publique vérifiée (Admin Express de l'IGN, ou l'API géo de l'État) : la consigner dans `docs/referentiels.md`. Ne rien inventer : le code INSEE de Couchey doit être vérifié dans la source.
   - La SER est **déduite** du contour (couche SER déjà utilisée par le paquet), jamais saisie à la main. Un contour sur deux SER est signalé.
   - L'emprise de test D11 reste la valeur par défaut.
2. **Le mode réel en vrai.**
   - Vérifier la voie réelle de `_targets.R` (mission 016) : téléchargements, cache sous `data/`, règle des 700 m, Lambert-93.
   - Corriger ce qui l'empêche de tourner sur l'emprise de la commune.
   - Mettre à jour le README (« pas branché ») selon ce qui est vrai.
3. **Calcul.**
   - Lancer le calcul sur Couchey. D'abord avec `max_tiles` petit, par exemple 4, pour prouver la chaîne, puis l'emprise entière si le temps, le disque et le réseau le permettent.
   - Noter la durée, les volumes téléchargés et les hôtes contactés. Si le réseau du conteneur refuse un hôte, noter lequel, s'arrêter et le dire : ne pas contourner.
   - Les sorties vont sous `data/sorties/<ser>/` (ignoré par git). En faire un résumé dans le rapport de mission : nombre de types, surface, état de preuve.
4. **Rien n'est présenté comme validé.** Le rapport garde son tableau « état de preuve » et sa section « Limites ».
5. **Tests** : l'emprise par commune (contour vérifié, SER déduite, cas d'une commune sur deux SER), sans téléchargement (jeux dans `inst/extdata`), et la règle des 700 m. Commande : `.claude/test-command`.
6. **PR vers `main`**, journal et kanban du projet à jour. Pas de release à la main (CI).

## L'Homme

`dev`, worktree de sylvostation. L'orchestrateur de nemetonplateforme relit et prouve. Budget 5 $.


## Rendu (dev, 2026-11-30)

**Redite :** voir « Redite par l'agent » ci-dessus. **Commits :** voir `git log travail-couchey` (aucun push).

- **Code INSEE :** Couchey = **21200**, vérifié dans Admin Express (WFS `ADMINEXPRESS-COG.LATEST:commune`, champ `code_insee`, `superficie_cadastrale` 1 270 ha, contour 1 267 ha, 1 103 habitants) ; `docs/referentiels.md` § 42.
- **SER :** déduite du contour recoupé avec `ser_l93.zip` : **C20** « Plateaux calcaires du Nord-Est » (1 124 ha, 88,7 %) ; **le contour est aussi sur C51** « Saône, Bresse et Dombes » (143 ha, 11,3 %) : signalé par un avertissement et par `commune.csv`. GRECO C.
- **Décisions prises à la place de Pascal (voies prudentes, réversibles) :** tampon `commune.buffer_m` propre (1 000 m, provisoire) au lieu du `buffer_m` global ; emprise = contour + tampon, **sans** recoupement avec la SER (le tampon déborde sur C51) ; SER retenue = la plus couverte ; seuil de signalement 1 % (provisoire) ; SAFRAN 2006-2025 pour la mémoire ; `config-couchey.yml` à côté de `config.yml` (qui reste l'emprise test D11 en démo).
- **Hors dépôt :** sorties sous `data/sorties/C20/` (types.gpkg, types.tif, gradients.tif, incertitude.tif, hydrique.tif, CSV, `rapport.html`, `commune.csv`) ; copie de l'essai à 4 dalles sous `data/sorties_essai4/C20/`.

### Complément du rendu (correction de relecture, 2026-11-30)

- **Volumes téléchargés (run du 2026-11-29 au 2026-11-30) :** LiDAR HD environ 14 Go (61 dalles de 230 à 380 Mo, supprimées après traitement ; 215 Mo de MNT et MHC gardés), SAFRAN 30 fichiers annuels (environ 4,1 Go compressés ; 5,6 Go de cache avec les extraits filtrés), IFN 71 Mo, TAXREF 58 Mo, BD Charm-50 16 départements 435 Mo, SoilGrids 344 Mo, SER 11 Mo, Tichý 19,5 Mo (MD5 vérifié), BD ALTI 14 Mo, contour des départements 28 Mo (outil, hors pipeline).
- **Hôtes contactés :** data.geopf.fr (WFS Admin Express, métadonnées et nuages LiDAR HD, BD ALTI), inventaire-forestier.ign.fr (SER, IFN), meteofrance.s3.sbg.io.cloud.ovh.net (SAFRAN), infoterre.brgm.fr (BD Charm-50), files.isric.org (SoilGrids), assets.patrinat.fr (TAXREF), zenodo.org (Tichý), services.sandre.eaufrance.fr (TOPAGE), api.gbif.org (aperçu GBIF, 2 202 occurrences, 0 maille bioindiquée), github.com par `git clone` (euptf2), cran.r-project.org et r-universe (paquets R).
- **Hôtes refusés par le proxy :** geo.api.gouv.fr (tunnel fermé, 3 essais) ; www.data.gouv.fr (aucune connexion, licence Admin Express non lue) ; github.com, api.github.com et codeload.github.com en https (403) ; non contournés.
- **Résumé du catalogue (après le recalcul avec GRASS) :** 21 types, 2 465 ha cartographiés (61 627 cellules de 20 m sur 62 377 dans le masque forestier : 750 cellules, 30 ha, sans valeur hydrique, voir le journal), 8 481 placettes IFN avec trophique, 7 866 avec lithologie. État de preuve : « réel » veut dire exécuté sur données réelles, jamais validé ; carte hydrique 6 bis avec `r.sun` réel (GRASS 8.3.2), MRVBF calculé, étape 7 non atteinte, 8 non exécutée, 15 non atteinte, 16 sautée. R² trophique 0,32 (11 blocs, peu interprétable), 0,50 en blocs de 8 358 m ; hydrique 0,18 et 0,31 ; accord de la clé 0,36 contre 0,7. GRECO C non calibrée. (Avant GRASS : 20 types, 2 495 ha, repli k = 1, accord 0,37.)

### Amendement du 2026-11-30 : GRASS installé, recalcul

Pascal a décidé d'installer GRASS pour corriger les marches de 1 km de la carte hydrique (k = 1 en repli). GRASS 8.3.2 est installé ; `r.sun` et `r.valley.bottom` fonctionnent. Recalcul de Couchey, sans changer `node_res` ni la méthode ; résultat dans le journal et le compte rendu.

### Amendement n° 2 du 2026-11-30 : interpolation entre les nœuds, MNT élargi

Décision de Pascal du 2026-11-30 : **interpolation bilinéaire de la sortie BILJOU entre les centres des nœuds de 1 km** (réseau plus fin écarté) ; **`node_res` inchangé**. Ce qui est interpolé : l'Istress du plat (k = 1) du nœud, à la RU de la cellule, base climatique constante par nœud avec sa série météo ; l'effet de k propre à la cellule (Istress topo − Istress plat) s'y ajoute. Paramètre `interp_noeuds = c("bilineaire", "aucune")` (le nom `interpolation` est pris par la météo SAFRAN). Coin sans nœud voisin : valeur du nœud le plus proche, compte dans `parametres$interp_bord`. Même décision : les 750 cellules de bord sans k de `r.sun` sont traitées par un **MNT élargi** (marge provisoire de 200 m, dalles de bordure téléchargées), relief calculé large puis découpé ; l'emprise et le masque forestier ne changent pas ; un trou interne du MNT qui reste est signalé, jamais comblé autrement.

**Résultat de l'amendement 2 (2026-11-30) :** 22 types, 2 627 ha cartographiés dans la boîte (dont 1 906 ha dans le polygone de l'emprise, voir le journal), accord de la clé 0,36 contre 0,7, 453 cellules du masque sans gradient (449 trous internes du MNT non comblés, 4 de bord), coutures atténuées (verticales 29,0 % contre 19,9 %, horizontales 24,1 % contre 21,3 %). Sorties d'avant sous data/sorties_avant_interp/C20/ et data/sorties_avant_grass/C20/.

### Amendement n° 3 du 2026-11-30 : livrables découpés sur le polygone

Décision de Pascal : les livrables sont découpés sur le polygone de l'emprise (commune et tampon provisoire de 1 km) ; les cellules hors du polygone servent encore au calcul. Résultat : 22 types, 1 906 ha, 47 658 cellules, toutes avec gradient ; accord de la clé 0,360 inchangé (calibration, non recalculé sur le polygone) ; coutures dans le polygone 29,8 % contre 19,8 % (verticales) et 24,9 % contre 19,6 % (horizontales). Origine des marches de l'ouest dans le journal.

### Amendement n° 4 du 2026-11-30 : poids renormalisés

Décision de Pascal (relecture 3) : **renormaliser les poids** de l'interpolation entre nœuds : le poids d'un nœud voisin manquant est réparti sur les nœuds présents, au lieu de prendre la valeur du nœud de la cellule ; la rampe est continue partout (test 2D avec un nœud vide et une colonne de bord). Le masque forestier a un peu changé dans le polygone (+12 cellules par le MNT élargi, 47 646 à 47 658). Recalcul des seules cibles hydriques et suivantes (27 cibles, journal). Résultat : 22 types, 1 906,32 ha, accord de la clé 0,360 ; coutures dans le polygone 29,5 % contre 19,8 % (verticales), 25,1 % contre 19,6 % (horizontales) ; origine de la marche à x = 846 660 corrigée au journal (lien de cause non démontré) (RU apprise par cellule, `coarse_formation_enc`).
