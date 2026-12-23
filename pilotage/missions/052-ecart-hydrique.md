# Mission 052 — pourquoi la carte hydrique est plus sèche que les placettes de l'emprise

## Mission

**En une phrase (quoi, et pourquoi) :** mesurer, entrée par entrée, pourquoi la carte hydrique
(`-is_topo`) range moins de surface dans les classes humides que les placettes IFN de l'emprise
D11, pour savoir si la carte se trompe et sur quoi agir (accord de Pascal, 2026-11-22).
**Diagnostic seulement : aucun changement de calcul.**

**Redite par l'agent :** (dev, 2026-11-22) mesurer, une entrée à la fois, pourquoi la carte hydrique (`-is_topo`) range moins de surface en H3 et H4 que les 63 placettes IFN de l'emprise D11, pour savoir si la carte se trompe et sur quoi agir.

## Ce qu'on sait déjà (journal du 2026-11-21, mesures de l'orchestrateur sur le store 044)

Bornes GRECO D : −31,01 / −18,29 / −9,56. Part par classe H1/H2/H3/H4 :

| Source | H1 | H2 | H3 | H4 | Istress |
|---|---|---|---|---|---|
| Carte avec relief (`is_topo`) | 35 % | 46 % | 17 % | 1 % | moyenne 27,9 |
| Carte sans relief (`is_plat`) | 44 % | 50 % | 6 % | 0 % | moyenne 30,6 |
| Placettes IFN dans l'emprise (n = 63) | 35 % | 30 % | 25 % | 10 % | médiane 25,2 ; RU médiane 74 mm |
| Placettes emprise + 10 km (n = 291) | 21 % | 22 % | 27 % | 29 % | |
| GRECO D | 25 % | 25 % | 25 % | 25 % | médiane 18,3 ; RU 95 mm |

Lecture provisoire : le relief n'est pas la cause (il humidifie en moyenne, k_sv moyen 0,94).
L'emprise est vraiment plus sèche que la GRECO, mais la carte l'est encore plus que ses
placettes (classes 3+4 : 18 % contre 35 %). Suspects : la **RU** (RU apprise à la cellule contre
RU de la placette) et le **climat** (pluie, ETP et température de la maille SAFRAN à la cellule
contre ceux de la placette), voire l'**échantillon** (63 placettes, sous quel couvert ?).

## Questions à trancher, chiffres à l'appui

1. **Comparaison à armes égales** : aux cellules qui contiennent une placette, ou mieux, en
   recalculant l'Istress des placettes avec les entrées de la carte (sans relief fin : règle des
   700 m ; seulement des entrées larges : maille SAFRAN, RU apprise moyennée dans 700 m) : quel
   écart reste-t-il ? Décomposer l'écart en remplaçant **une entrée à la fois** (RU de la placette
   → RU apprise ; climat de la placette → climat de la maille ; etc.) et donner la part de chaque
   entrée.
2. **RU** : distribution de la RU apprise sur la surface forestière de l'emprise contre la RU des
   63 placettes et contre la validation de 039 (`ru_apprise_validation.csv`) ; biais local ?
3. **Échantillon** : les 63 placettes sont-elles représentatives de la surface forestière de
   l'emprise (altitude, exposition grossière, lithologie, masque forestier) ? Un échantillon
   biaisé expliquerait l'écart sans que la carte se trompe.
4. **Conclusion** : la carte se trompe-t-elle, et sur quoi agir (RU, climat, rien) ? Proposer
   la correction la plus simple et son coût, **sans la coder**.

## Sources

- Store réel en lecture seule `.claude/worktrees/wt048run/_targets` (cibles `hydric_grid`,
  `ru_map`, `ru_mailles`, `ifn_gradients`, placettes…) ; sorties
  `data/sorties/D11_run048/D11/` (`hydrique.tif` couches is_topo, is_plat, k_sv, ru_maille ;
  `ru_apprise.tif`, `ru_apprise_validation.csv`, `seuils_types.csv`, `hydrique_mailles.csv`).
- Code : `R/hydrique.R`, `_targets.R` (l. ~415-500), missions 021, 033, 037d, 039, 048 ;
  `docs/referentiels.md` § 25 et § 37.

## Les trois questions (règle de staffing)

| Question | Réponse | Conséquence |
|---|---|---|
| Redire en une phrase ? | oui | |
| Sait-il comment faire ? | en partie : la décomposition est à construire | diagnostic, scripts hors du paquet |
| Les moyens ? | oui : store 048 en lecture seule | |

**Temps de la main :** donner. **Degré :** l'orchestrateur tranche (délégation totale).

## L'Homme

- **Agent :** `dev` · **Modèle :** sonnet

## Harnais

- **Peut :** scripts de diagnostic dans le scratchpad (hors du paquet), lecture du store ;
  recalcul de BILJOU aux placettes avec d'autres entrées, hors pipeline.
- **Câblé :** règle des 700 m (aucune variable fine aux placettes IFN : pas de k, pas de MNT fin ;
  RU apprise et climat seulement à maille large ou moyennés dans 700 m) ; EPSG:2154 ; rien
  d'inventé : ce qui n'est pas mesuré est dit « à vérifier ».
- **Ne doit pas :** modifier le paquet, `_targets.R`, `config.yml`, `data/sorties/`, le store
  `wt048run` (copie si besoin d'écrire).

## Attendus

Une note chiffrée : tableau de décomposition de l'écart (part de chaque entrée), comparaison des
RU, représentativité des placettes, conclusion et correction proposée avec son coût. Scripts
dans le scratchpad, chemins donnés.

## Qui veille, qui tranche

Relecteur, puis l'orchestrateur ; la correction éventuelle fera l'objet d'une mission suivante.
