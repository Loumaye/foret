# Preuves locales 5D-C2d (2026-10-08)

PostgreSQL 16.15 sans PostGIS, Node 22, TypeScript 6.0.3 (environnement de l'assistant, copie du dépôt).
**Pas une validation Docker.**

| Fichier | Contenu |
|---|---|
| 00, 00b | vérification de types (0 erreur), pureté du cœur (aucune violation) |
| 01, 02 | ordre des migrations (37, aucune nouvelle), base 1259/1259 |
| 03, 03b | tests unitaires 267/267 ; 15 contrôles C2DU journalisés |
| 04, 04b | bout en bout 5D-C2d 21/21 |
| 04c, 04d | exemple de restitution (texte et JSON) produit par le parcours, données synthétiques |
| 05 | auto-contrôle par mutations @foret/pedo-restitution 12/12 |
| 06, 07 | non-régression 5D-C2c : bout en bout 20/20, mutations du moteur 14/14 |
| 08 | Combes 26/26 |
| 09 | contre-épreuve sur copie jetable : `ROLLBACK` → `COMMIT` détecté (PR01, PR10, PR16 en échec) |

`SHA256SUMS.txt` : empreintes des fichiers de ce dossier.
