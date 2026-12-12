# Vérification complète du dépôt, 12/12/2026 (après-midi) — contrôles LOCAUX, PAS une validation Docker de l'utilisateur

Demande de François (14 h 10, heure de Paris) : « batteries de tests pour voir que tout fonctionne bien dans toute
l'application ». Code vérifié : commit 33ccb91 (lot G44, téléphone v9).

Campagnes Docker lancées par Claude sur une **copie isolée** du dépôt (`git archive` de 33ccb91 + `data/corpus`,
`data/reference` et les sources Combes listées dans `tooling/e2e/combes-sources.sha256`), avec l'image `foret-runner` et
la base `foret-db-1`, pour ne rien réécrire dans le dépôt pendant les exécutions. Ce sont des contrôles locaux
(accord du 07/12) ; ils ne remplacent pas un passage lancé par François.

| Journal | Résultat |
|---|---|
| `docker-run-4d.log` | contrôles base 2049/2049, spatiaux 21/21, search_path 18/18, Combes de bout en bout 34/34, harnais 4/4, PASS |
| `docker-run-5b.log` | chaîne 5B, auto-contrôle 13/13, PASS |
| `docker-run-5c.log` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes figées 12/12, PASS |
| `docker-run-5da.log` | 5D-A1 10/10, inventaires 5D-A et stations, PASS (1 NON_EVALUABLE déjà connu : stations autunois-uchon 8/9) |
| `docker-run-psg.log` | appli PSG 166/166, PASS |

Sur le PC (Node 22.16, Python 3.13) : unitaires des moteurs `packages/*/test` 506/506 (`node-unit.tap`) ; garde dendro
26/26 (`node-tooling2.tap`) ; `node-tooling.tap` garde la première exécution, 2 échecs DG-01 et DG-25 dus au seul
environnement (les sous-processus lancés sans `--experimental-strip-types`, Node 22.16 < 22.18 demandé par le dépôt),
relancée avec `NODE_OPTIONS` : 26/26 ; `check-purity`, `check-dendro-guard`, `check-migration-order` OK ; appli PSG
166/166 (`tests-psg-local.txt`).

Revue des écrans (navigateur) : tous les écrans du PC ouverts sur le Bois d'entraînement V2 et sur les Combes (en
lecture), aucune erreur de script ; un défaut corrigé après coup : l'écran Unités restait vide pour une forêt non créée
dans l'appli (adresse `#unites`), il ramène maintenant à l'accueil (de même pour le plan d'inventaire). Téléphone en
ligne : version 9, travail hors connexion vérifié dans Chrome (service worker actif, cache `psg-terrain-v9`).
