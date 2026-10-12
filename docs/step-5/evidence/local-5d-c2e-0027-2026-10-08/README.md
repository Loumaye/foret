# Preuves locales 5D-C2e — correctif de sécurité 0027 (2026-10-08)

PostgreSQL 16.15 sans PostGIS, Node 22, TypeScript 6.0.3 (environnement de l'assistant, copie du dépôt).
**Pas une validation Docker.** Les preuves de la première exécution (avant 0027) restent dans `local-5d-c2e-2026-10-08/`.

| Fichier | Contenu |
|---|---|
| 00 | reproduction AVANT correctif (base 0001 → 0026) : contrôles R01 à R07 et L05 en échec, réponses différentes |
| 01, 01b | vérification de types (0 erreur), pureté (aucune violation) |
| 02, 03, 03b | ordre des migrations (38), base 1278/1278, 19 contrôles C2ES PASS |
| 04 | tests unitaires 277/277 |
| 05 | auto-contrôle C2e (0027) : 8/8 mutations détectées |
| 06, 07 | bout en bout 5D-C2e 24/24 ; mutations @foret/slope-entry 14/14 |
| 08, 09 | non-régression 5D-C2d : 21/21, 12/12 |
| 10, 11 | non-régression 5D-C2c : 20/20, 14/14 |
| 12-* | auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b 16/16 |
| 13 | Combes 26/26 |
| 14 | corrections concurrentes (PE24) répétées 5 fois : 5/5 PASS |

`SHA256SUMS.txt` : empreintes des fichiers de ce dossier.
