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
