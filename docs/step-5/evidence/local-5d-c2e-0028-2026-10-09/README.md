# Preuves locales 5D-C2e — correctif de sécurité complémentaire 0028 (2026-10-09)

PostgreSQL 16.15 sans PostGIS, Node 22, TypeScript 6.0.3 (environnement de l'assistant, copie du dépôt).
**Pas une validation Docker.** Preuves antérieures conservées : `local-5d-c2e-2026-10-08/`, `local-5d-c2e-0027-2026-10-08/`.

| Fichier | Contenu |
|---|---|
| 00 | reproduction AVANT 0028 (base 0001 → 0027) : contrôles de portée P, O, W en échec ; O02 déjà indiscernable |
| 00b | concurrence et verrous AVANT 0028 : aucun verrou durable, réponse K1-val différente |
| 01, 01b | vérification de types (0 erreur), pureté (aucune violation) |
| 02, 03, 03b | ordre des migrations (39), base 1303/1303, 25 contrôles C2EP et 19 C2ES PASS |
| 04 | tests unitaires 277/277 |
| 05 | auto-contrôle C2e (0028) : 12/12 mutations détectées, concurrence 6/6 |
| 06 | auto-contrôle C2e (0027) : 8/8 |
| 07, 08 | bout en bout 5D-C2e 24/24 ; mutations @foret/slope-entry 14/14 |
| 09, 10 | non-régression 5D-C2d : 21/21, 12/12 |
| 11, 12 | non-régression 5D-C2c : 20/20, 14/14 |
| 13-* | auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b 16/16 |
| 14 | Combes 26/26 |
| 15 | méthodes exécutables inchangées (2), Bruand / D-19 / RP 2008 METADATA_ONLY, fonctions SECURITY DEFINER 59 → 58 |
| 16 | sonde du constat lié non corrigé (liens de pièces jointes) |

`SHA256SUMS.txt` : empreintes des fichiers de ce dossier.
