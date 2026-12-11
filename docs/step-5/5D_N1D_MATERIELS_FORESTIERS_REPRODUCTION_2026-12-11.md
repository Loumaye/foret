# 5D-N1d — Matériels forestiers de reproduction : arrêté régional BFC, instructions et fiches (nuit du 11/12/2026)

## Décision

Dans le cadre des recherches complémentaires demandées par l'utilisateur (nuit du 11/12, 1 h 23, heure de Paris),
l'assistant a cherché les textes qui encadrent le choix des plants pour les reboisements aidés, utiles au volet
« renouvellement » d'un PSG en Bourgogne-Franche-Comté, puis verrouillé trois lots selon les règles de 5D-N1b
(fichier tel que téléchargé, SHA-256 au verrou au premier téléchargement, URL et heure au manifeste, citations de
métadonnées retrouvées dans la couche texte).

| Lot | Fichiers | Citations | Contenu |
|---|---|---|---|
| `fr-web-other-draaf-bfc-arrete-mfr-2026` | 1 | 3 | Arrêté n° DRAAF/SREAF-2026-09 du 6 juillet 2026 (BFC) : essences éligibles aux aides, densités minimales de plants, provenances par renvoi aux fiches, normes dimensionnelles, dérogations, dispositifs expérimentaux |
| `fr-web-other-maa-instructions-mfr` | 2 | 4 | Instructions DGPE/SDFCB/2025-782 (visée par l'arrêté BFC) et 2026-462 (qui l'abroge, postérieure à l'arrêté) |
| `fr-web-other-maa-conseils-mfr-fiches` | 10 | 28 | Fiches ministérielles de conseils d'utilisation : chênes sessile (2022), pédonculé (2023), pubescent (2022), chevelu (2020), rouge (2024), hêtre (2023), douglas (2025), érable sycomore (2019) ; document d'accompagnement et programme de révision (septembre 2025) |

Ce sont des **conditions d'aide publique et des conseils de provenance**, pas des règles sylvicoles du PSG :
rien n'est activé, rien n'est rattaché aux Combes. Question ouverte, non tranchée : l'instruction 2026-462
(3 août 2026) est postérieure à l'arrêté régional (6 juillet 2026) ; son effet sur cet arrêté n'est pas interprété.

Non verrouillés : deux annexes nationales sans région ni arrêté identifiables dans le texte (liste d'essences
éligibles et tableau de provenances de septembre 2023), trois fichiers scannés sans couche texte, deux fiches
techniques EUFORGEN (hors périmètre), des versions antérieures remplacées (douglas 2019, chêne rouge 2018, document
général 2017) et deux rapports nationaux sur les ressources génétiques. Ils restent en quarantaine, hors dépôt.

`tooling/corpus/run-5da.sh` déclare les trois lots (ligne 5D-N1d).

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n1d-2026-12-11/controles-locaux.txt`](evidence/local-5d-n1d-2026-12-11/controles-locaux.txt) :
journal des téléchargements ; 35 citations retrouvées sur leur page ; `corpus_lot.py lint` 0 erreur sur 3 lots ;
empreintes des copies. Le verrou ne reçoit que des entrées nouvelles (195 lignes ajoutées, aucune modifiée).
