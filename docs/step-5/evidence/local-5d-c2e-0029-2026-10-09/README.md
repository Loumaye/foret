# Preuves locales 5D-C2e — correctif de sécurité 0029 : liens de pièces jointes (2026-10-09)

PostgreSQL 16.15 sans PostGIS, Node 22, TypeScript 6.0.3 (environnement de l'assistant, copie du dépôt).
**Pas une validation Docker.** Preuves antérieures conservées : `local-5d-c2e-2026-10-08/`, `local-5d-c2e-0027-2026-10-08/`,
`local-5d-c2e-0028-2026-10-09/`.

| Fichier | Contenu |
|---|---|
| 00 | reproduction AVANT 0029 (base jetable 0001 → 0028) : 13 contrôles C2EA en échec, dont 10 de fuite (P01, E01–E03, U01, U02, X01, L01, O01, N01) |
| 00b | verrous AVANT 0029 : le lien accepté vers une pièce confidentielle invisible verrouille cette pièce (K1 : 55P03) |
| 01, 01b | vérification de types (0 erreur), pureté (aucune violation) |
| 02, 03, 03b | ordre des migrations (40), base 1331/1331, 28 contrôles C2EA PASS |
| 04 | tests unitaires 277/277 |
| 05 | auto-contrôle C2e (0029) : 10/10 mutations détectées, concurrence 3/3 |
| 06, 06b | auto-contrôles C2e (0028) 12/12 + concurrence 6/6 ; (0027) 8/8 |
| 07, 08 | bout en bout 5D-C2e 24/24 ; mutations @foret/slope-entry 14/14 |
| 09, 10 | non-régression 5D-C2d : 21/21, 12/12 |
| 11, 12 | non-régression 5D-C2c : 20/20, 14/14 |
| 13-* | auto-contrôles D1 10/10, D2a 12/12 (M09 toujours détectée), C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b 16/16 |
| 14 | Combes 26/26 |
| 15 | méthodes exécutables inchangées (2), autres METADATA_ONLY ; fonctions SECURITY DEFINER : 58 (inchangé) |
| 17 | sonde de l'inventaire : constats hors périmètre, NON corrigés (décision à prendre) |

`SHA256SUMS.txt` : empreintes des fichiers de ce dossier (hors lui-même).
