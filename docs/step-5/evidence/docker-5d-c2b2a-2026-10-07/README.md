# Preuves Docker — 5D-C2b2a (référentiels sûrs et extensions pédologiques minimales)

Date : 2026-10-07

Statut : **5D-C2b2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Statut précédent : PARTIEL — validé localement pour le périmètre technique testé, validation Docker en attente. Les preuves locales restent dans `../local-5d-c2b2a-2026-10-07/`.

Deux natures de preuve sont distinguées :

1. **Preuves brutes réellement produites** — `docker-runner-artifacts/` : 27 fichiers écrits par les runners Docker puis copiés sans modification dans ce dossier.
2. **Résultats rapportés par l'utilisateur** — `USER_EXECUTED_DOCKER_VALIDATION.md` : synthèse des sorties console, comprenant le premier `run-4d` à 1212/1213, la correction de portabilité `COLLATE "C"`, puis les quatre runners finaux PASS.

## Résultats finaux

- `run-4d` : base **1213/1213 PASS**, spatial 21/21, search_path 18/18, positions 7/7, D1b spatial 26/26, C1 spatial 15/15 ; mutations D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a **19/19** ; Combes 26/26 ; harnais 4/4.
- `run-5b` : **290/290 PASS**, BLOCKED 2 historiques (B16, B34), INFO 20 ; auto-contrôle 13/13.
- `run-5c` : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12.
- `run-5da` : 5D-A1 10/10 ; inventaire 12/12 (632 entrées) ; auto-contrôle 23/23 ; run-5c interne PASS ; empreintes 12/12.

## Incident de portabilité C2B2A-U04

Le premier `run-4d` a échoué uniquement sur C2B2A-U04 à cause d'un `ORDER BY version` dépendant de la collation. Les migrations historiques n'étaient pas modifiées : les empreintes individuelles critiques étaient conformes. Le test a été rendu déterministe avec `ORDER BY version COLLATE "C"` sur ses deux agrégations. Aucun changement métier, pédologique, scientifique, juridique ou de migration historique.

## Limites

Cette validation est uniquement technique. Elle ne valide pas scientifiquement D-19, Bruand/SOLHYDRO, RP 2008, WRB ou Humusica, et ne constitue pas une validation pédologique ou juridique de la transcription du critère réglementaire zones humides.

## Empreintes

Les fichiers `SHA256SUMS.txt` et `CLOSURE.sha256` figent les empreintes de la clôture après mise à jour du rapport d'implémentation et de `STATUS.md`.
