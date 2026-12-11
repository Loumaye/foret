# Preuves locales 5D-N1 (2026-12-11) — LOCAL, PAS DOCKER

Exécutions de l'assistant sur le PC de l'utilisateur, nuit du 11/12/2026. Aucune n'est une validation Docker.

| Fichier | Contenu |
|---|---|
| `lint.txt` | `corpus_lot.py lint` sur les 19 lots de la nuit (4 copies remises, 15 téléchargements) : 0 erreur |
| `citations-et-verrou.txt` | contrôle local : empreinte et taille de chaque fichier sous `data/corpus/` contre le verrou ; chaque citation cherchée page par page (`pdftotext` d'UCRT64, normalisation de `corpus_lot.norm`, nombre de pages par PyMuPDF faute de `pdfinfo`) ; 106 fichiers, 277 citations, 0 échec |
| `telechargements.tsv` | les 169 téléchargements conservés (date UTC, code HTTP, octets, SHA-256, URL) ; non listé : la première adresse de l'IBP v3.2 remise dans le dossier (`…/2026-02/IBP%20FR%20v3.2%20260202.pdf`), qui a répondu 404 (page d'erreur supprimée) |
| `correspondance-verrou.txt` | chaque téléchargement comparé au verrou après verrouillage : identique à un fichier verrouillé (clé), ou « nouveau » (non verrouillé, motif dans le document du lot) |

Non exécuté : `run-5da` (préparation, chargement, contrôles A01–A10).
