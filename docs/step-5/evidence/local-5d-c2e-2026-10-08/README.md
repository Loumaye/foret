# Preuves locales 5D-C2e (2026-10-08)

PostgreSQL 16.15 sans PostGIS, Node 22, TypeScript 6.0.3 (environnement de l'assistant, copie du dépôt).
**Pas une validation Docker.**

| Fichier | Contenu |
|---|---|
| 00, 00b | vérification de types (0 erreur), pureté du cœur (aucune violation) |
| 01, 02 | ordre des migrations (37, aucune nouvelle), base 1259/1259 |
| 03, 03b | tests unitaires 277/277 ; 12 contrôles C2EU journalisés |
| 04, 04b | bout en bout 5D-C2e 24/24 |
| 05 | auto-contrôle par mutations @foret/slope-entry 14/14 |
| 06, 07 | non-régression 5D-C2d : bout en bout 21/21, mutations 12/12 |
| 08, 09 | non-régression 5D-C2c : bout en bout 20/20, mutations 14/14 |
| 10 | Combes 26/26 |
| 11 | contre-épreuve sur copie jetable : `ROLLBACK` du contexte → `COMMIT` détecté (PE01 en échec) |

`SHA256SUMS.txt` : empreintes des fichiers de ce dossier.
