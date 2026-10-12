# USER_EXECUTED_DOCKER_VALIDATION — 5D-C1

Date : 2026-10-07
Exécutant : l'utilisateur, manuellement, depuis le dépôt canonique `C:\Users\franc\Desktop\Foret2\foret-5DA_A1A2\foret`.

Nature de ce fichier : **résultat rapporté par l'utilisateur** (synthèse de la sortie console, transmise par message). La sortie console complète des quatre runners n'a pas été déposée en fichier : elle n'est **ni reproduite ni reconstituée** ici.

Les fichiers de résultats écrits par les runners eux-mêmes sont archivés séparément, sans modification, dans `docker-runner-artifacts/` (**sorties brutes réellement produites**). La correspondance figure dans `README.md`.

## Commandes

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

## Résultats rapportés

### run-4d — PASS
- ordre des migrations : OK, 33 fichiers ;
- `0022_soil_observations.sql` APPLIED ; `0022s_soil_observations_spatial.sql` APPLIED ;
- seconde passe idempotente ;
- contrôles base : 1002/1002 PASS ;
- tests spatiaux généraux : 21/21 PASS ;
- search_path PostGIS : 18/18 PASS ;
- positions placettes : 7/7 PASS ;
- spatial D1b : 26/26 PASS ;
- spatial C1 : 15/15 PASS. Points vérifiés :
  - EPSG:2154 vérifié ; EPSG:4326 refusé pour le stockage métier ;
  - UNKNOWN + géométrie refusé ; MEASURED sans géométrie refusé ; MEASURED sans méthode / source refusé ; DESCRIBED avec géométrie refusé ;
  - coordonnées X / Y avec CRS inconnu non converties ;
  - positions propres et SAME_AS_VISIT testées ;
  - RLS spatial, même organisation, search_path, GiST et `geo.point_l93` testés ;
- auto-contrôles : D1 10/10, D2a 12/12, C1 15/15 mutations détectées. Le témoin C1 compte 146 contrôles, FAIL 0 ;
- Combes : E2E 26/26 PASS, deux reconstructions déterministes, harnais 4/4 PASS.

### run-5b — PASS
- 290/290 PASS ; BLOCKED 2 ; INFO 20 ; auto-contrôle 13/13 PASS.
- B16 (relations SER ↔ communes non établies) et B34 (appartenance des communes à la SER G23 non vérifiable) sont des blocages historiques, faute de couche géographique officielle. Ils ne constituent pas un échec C1.

### run-5c — PASS
- T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; BLOCKED 0 ; INFO 0 ; empreintes figées 12/12 PASS.

### run-5da — PASS
- run-5c PASS ; 5D-A1 10/10 ; inventaire 5D-A 12/12 ; auto-contrôle inventaire 23/23 altérations détectées ; empreintes figées 12/12 PASS.

## Limites
- Aucune validation pédologique ni juridique.
- Ce fichier ne constitue pas une sortie brute.
