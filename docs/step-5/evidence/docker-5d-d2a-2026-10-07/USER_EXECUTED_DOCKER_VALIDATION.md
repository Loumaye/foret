# USER_EXECUTED_DOCKER_VALIDATION — 5D-D2a

Date : 2026-10-07
Exécutant : l'utilisateur, manuellement, depuis le dépôt canonique `C:\Users\franc\Desktop\Foret2\foret-5DA_A1A2\foret`.

Nature de ce fichier : **résultat rapporté par l'utilisateur** (synthèse de la sortie console, transmise par message). La sortie console complète des quatre runners n'a pas été déposée en fichier : elle n'est **ni reproduite ni reconstituée** ici.

Les fichiers de résultats écrits par les runners eux-mêmes sont archivés séparément, sans modification, dans `docker-runner-artifacts/` (**sorties brutes archivées**). Voir `README.md` pour la correspondance.

## Commandes

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

## Résultats rapportés

### run-4d — PASS
- ordre des migrations : OK, 31 fichiers ;
- `0021_stand_observations.sql` APPLIED ;
- seconde passe idempotente ;
- contrôles base : 856/856 PASS ;
- tests spatiaux : 21/21 PASS ;
- search_path PostGIS : 18/18 PASS ;
- positions placettes : 7/7 PASS ;
- spatial D1b : 26/26 PASS ;
- auto-contrôle D1 : 10/10 mutations détectées ;
- auto-contrôle D2a : 12/12 mutations détectées ;
- Combes E2E : 26/26 PASS ;
- auto-contrôle harnais : 4/4 PASS.

### run-5b — PASS
- 290/290 PASS ; BLOCKED 2 ; INFO 20 ;
- auto-contrôle 5B : 13/13 PASS.
- Les 2 BLOCKED sont les blocages historiques connus (relations SER ↔ communes, appartenance SER) faute de couche géographique officielle ; ils ne sont pas causés par D2a.

### run-5c — PASS
- T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; BLOCKED 0 ; INFO 0 ;
- empreintes figées : 12/12 PASS.

### run-5da — PASS
- run-5c PASS ;
- contrôles 5D-A1 : 10/10 PASS ;
- inventaire 5D-A : 12/12 PASS ;
- auto-contrôle inventaire 5D-A : 23/23 altérations détectées ;
- empreintes figées : 12/12 PASS.

## Limites
- Aucune validation juridique.
- Ce fichier ne constitue pas une sortie brute : il consigne le rapport de l'utilisateur.
