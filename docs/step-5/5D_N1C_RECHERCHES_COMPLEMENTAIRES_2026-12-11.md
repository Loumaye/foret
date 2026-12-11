# 5D-N1c — Recherches complémentaires hors Bourgogne-Franche-Comté (nuit du 11/12/2026)

## Décision

À la demande de l'utilisateur (nuit du 11/12, 1 h 23, heure de Paris : chercher des données au-delà de la
Bourgogne-Franche-Comté et faire des recherches complémentaires sur internet), l'assistant a cherché des documents
techniques publics sur la futaie irrégulière, la reconstitution des peuplements et le douglas hors de la région, puis
verrouillé quatre nouveaux lots selon les règles de 5D-N1b : fichier enregistré tel que téléchargé, empreinte SHA-256
au verrou au premier téléchargement, URL et heure au manifeste, citations de métadonnées retrouvées dans la couche
texte. Aucune règle, aucun seuil, aucun rattachement aux Combes ; ouvrages protégés, usage personnel.

| Lot | Fichiers | Citations | Contenu |
|---|---|---|---|
| `fr-web-other-copy-afi-futaie-irreguliere-2020` | 2 | 6 | Synthèse « Valorisation de la base AFI » (janvier 2020, 142 p., réseau de dispositifs dont plusieurs en Bourgogne) ; article de l'AFI dans Forêt.Nature n° 156 (2020) |
| `fr-web-other-inrae-reconstitution-post-tempete-2021` | 2 | 5 | Guide pratique INRAE (UMR Silva) pour l'optimisation de la reconstitution forestière après tempête, versions complète et simplifiée (2021, Grand Est) |
| `fr-web-cnpf-copy-crpf-ifc-traitements-sylvicoles-2013` | 1 | 3 | Fiche du CRPF « Les traitements sylvicoles » (décembre 2013) |
| `fr-web-cnpf-copy-douglas-bretagne-2019` | 1 | 3 | « Le douglas en Bretagne : étude stationnelle et sylvicole » (CRPF Bretagne – Pays de la Loire, août 2019) |

Écartés : une copie HAL qui renvoyait une page HTML au lieu du PDF (supprimée), un fichier dont le certificat du
serveur ne correspondait pas à son nom (non téléchargé, aucun contournement), un mémento de deux pages sans chiffre
utile (téléchargé, non verrouillé). Le guide ONF « Chênaies continentales » (2008), référence pour la Bourgogne, est
un ouvrage commercial sans copie publique trouvée : non téléchargé.

`tooling/corpus/run-5da.sh` déclare les quatre lots (ligne 5D-N1c).

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n1c-2026-12-11/controles-locaux.txt`](evidence/local-5d-n1c-2026-12-11/controles-locaux.txt) :
journal des téléchargements ; 17 citations retrouvées sur leur page ; `corpus_lot.py lint` 0 erreur sur 4 lots ;
empreintes des copies. Le verrou ne reçoit que des entrées nouvelles (90 lignes ajoutées, aucune modifiée). Non
exécuté dans `run-5da` (bloqué par N1-Q4).
