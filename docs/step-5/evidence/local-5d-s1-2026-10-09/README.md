# Preuves locales 5D-S1 — sécurité transversale des accès inter-organisations (2026-10-09)

PostgreSQL 16.15 sans PostGIS, Node 22, TypeScript 6.0.3 (environnement de l'assistant, copie du dépôt).
**Pas une validation Docker.** Documentation : `docs/step-5/5D_S1_SECURITE_TRANSVERSALE.md`.

| Fichier | Contenu |
|---|---|
| 00 | reproduction AVANT 5D-S1 (base de test après 0029) : 27 contrôles S1 en échec sur 42 |
| 00b | concurrence AVANT 5D-S1 : K1 à K3 attendent un verrou de B (55P03) |
| 01, 01b, 02 | vérification de types (0 erreur), pureté, ordre des migrations (43) |
| 03, 03b | base 1373/1373 ; 42 contrôles S1 PASS |
| 04 | tests unitaires 277/277 |
| 05 | auto-contrôle 5D-S1 : 21/21 mutations détectées, concurrence 5/5 |
| 06, 06b, 06c | auto-contrôles 5D-C2e 0029 (10/10, 3/3), 0028 (12/12, 6/6), 0027 (8/8) |
| 07-* | auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b 16/16 |
| 08, 08b | 5D-C2e bout en bout 24/24 ; mutations saisie 14/14 |
| 09, 09b | 5D-C2d 21/21 ; 12/12 |
| 10, 10b | 5D-C2c 20/20 ; 14/14 |
| 11, 11b | 5B : PASS 290/290 (BLOCKED 2, INFO 20, inchangé) ; auto-contrôle 13/13 |
| 12 | 5C : PASS, empreintes figées 12/12, auto-contrôle T2c 30/30 (exception 5D-S1 du garde-fou) |
| 13 | 5D-A : PASS |
| 14 | Combes 26/26 |
| 15 | méthodes exécutables inchangées ; SECURITY DEFINER 58 → 39 |
| 16, 16b, 16c, 16d | sondes corpus et inventaire / sol / UG / liens, avant et après |
| 17 | contre-épreuve du garde-fou 5C révisé (0030 modifiée → refus ; copie sous un autre nom → refus) |
| 18 | sonde des références à `core.attachment` hors périmètre corrigé (constat ouvert) |
| sondes/ | scripts et données synthétiques des sondes |

`SHA256SUMS.txt` : empreintes des fichiers de ce dossier (hors lui-même).
