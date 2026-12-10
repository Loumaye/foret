# Preuves LOCALES — inventaire contrôlé des énoncés chiffrés des 4 brochures chêne (2026-12-10) (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/5dc3a-lot-ign`, au-dessus de `25f1d04`, arbre de travail avant commit. Aucune migration.
Journaux bruts de `docker compose run --rm -T runner run-5da`, copiés sans modification ; l'échec est conservé.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-5da-1-echec.log` | `run-5da` (première version des inventaires) | code 1 : **B05 FAIL** sur `chene-diagnostic-2012` (DIAG-01 : extrait de la figure regroupant trois classes, retrouvé avec le poppler du PC mais pas avec celui du conteneur, dont la disposition diffère). Corrigé en relevant chaque classe séparément ; TI-07 et TI-13 (cellules de tableau) découpés de même après une vérification en lecture seule dans le conteneur |
| `run-5da-2.log` | `run-5da` | code 0 : inventaires brochures **7/7 PASS** × 4 (66 énoncés) et auto-contrôles **18/18** × 4 ; run-5c PASS, empreintes figées **12/12** ; 5D-A1 **10/10** (80 documents, 178 citations) ; autres inventaires inchangés ; empreintes figées après chargement **12/12** |
| `run-5da-3.log` | `run-5da` (après ajout de 3 inventaires : chêne sessile et pédonculé, entretien des jeunes peuplements, renouveler un peuplement ; au-dessus du commit `36c06ee`) | code 0 : inventaires brochures **7/7 PASS** × 7 (90 énoncés), auto-contrôles **18/18** × 5 et **15/15** × 2 (sans ambiguïté, 3 altérations sans objet) ; run-5c PASS, empreintes figées **12/12** ; 5D-A1 **10/10** ; empreintes figées après chargement **12/12** |
| `run-5da-4.log` | `run-5da` (après ajout de l'inventaire de la fiche travaux 2017, 17 énoncés, ambiguïté AMB-8 ; au-dessus du commit `07b2059`) | code 0 : inventaires brochures **7/7 PASS** × 8 (107 énoncés), auto-contrôles 8 × toutes altérations détectées ; run-5c PASS, empreintes figées **12/12** ; 5D-A1 **10/10** |
| `run-5da-5.log` | `run-5da` (après ajout de 3 inventaires douglas, 36 énoncés, et des thèmes `station` et `climat` dans le contrôleur ; au-dessus du commit `5b758f7`) | code 0 : inventaires brochures **7/7 PASS** × 11 (143 énoncés), auto-contrôles 11 × toutes altérations détectées ; run-5c PASS, empreintes figées **12/12** ; 5D-A1 **10/10** |
| `run-5da-6-interrompu.log` | `run-5da` après ajout des transcriptions VISUAL des fiches chêne sessile et chêne rouge du Morvan et de la prise en charge des scans dans le contrôleur | **interrompu** (code 4) au début de l'étape run-5c ; avant l'arrêt : inventaires brochures **7/7 PASS** × 13 et auto-contrôles toutes altérations détectées × 13. **Aucune conclusion de non-régression** : la campagne complète reste à refaire |

run-5b et run-4d non relancés : aucun fichier qu'ils couvrent n'est modifié.
Fichiers de résultats suivis par Git réécrits par ces passages : restaurés, jamais ajoutés au commit.
