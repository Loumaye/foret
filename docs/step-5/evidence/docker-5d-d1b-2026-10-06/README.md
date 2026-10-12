# Preuves Docker — 5D-D1b

Date : 2026-10-06

Statut : **5D-D1b — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT.**

Ce dossier conserve les sorties brutes des validations Docker finales de 5D-D1b.

## Fichiers
- run-4d.txt — migrations 0020/0020s, tests base, spatial D1b, mutations, non-régression Combes.
- run-5b.txt — non-régression 5B.
- run-5c.txt — non-régression 5C et empreintes figées.
- run-5da.txt — non-régression 5D-A.
- SHA256SUMS.txt — empreintes SHA-256 des quatre sorties brutes.

## Résultats principaux
- run-4d : 751/751 PASS ; spatial 5D-D1b 26/26 PASS ; témoin D1 223 contrôles sans échec ; 10/10 mutations détectées ; Combes 26/26 PASS ; harnais 4/4 PASS.
- run-5b : 290/290 PASS ; 2 BLOCKED déjà connus (B16, B34) ; 20 INFO ; auto-contrôle 13/13 PASS.
- run-5c : T1 38/38 ; T2a 44/44 ; T2b 44/44 ; T2c 52/52 ; empreintes figées 12/12 PASS.
- run-5da : 10/10 PASS ; inventaire 12/12 PASS sur 632 entrées ; auto-contrôle 23/23 ; empreintes figées 12/12 PASS.

## Limites et décisions conservées
- Aucune validation juridique n'a été effectuée.
- D1-17 est résolu.
- D1-16 reste ouvert comme lot de durcissement sécurité séparé.
- Aucune version initiale automatique n'a été créée pour les UG existantes.
- Aucune donnée métier Combes n'a été créée ou transformée automatiquement par D1b.
- Le corpus flore reste manquant ; 5D-B0 reste obligatoire avant le module botanique / flore indicatrice.

Les sorties brutes et leurs empreintes constituent la preuve technique archivée de cette validation Docker.
