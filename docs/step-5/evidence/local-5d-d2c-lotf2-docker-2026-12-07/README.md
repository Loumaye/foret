# Preuves LOCALES 5D-D2c lot F, partie F2 — 2026-12-07/08 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-orchestrateur` (au-dessus de `cef29c0`), 52 migrations (0001 → 0041).

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | **ÉCHEC, conservé tel quel** : garde d'ordre des migrations — la colonne `area_ha` de 0041 portait un nom déjà employé par des migrations antérieures (« 5 référence(s) en avant »). Correction : colonne renommée `validated_area_ha` (0041 non encore commitée) |
| `typecheck-unit.log` | `tsc` et unitaires (premier passage) | tsc : 1 erreur de typage dans le test LF2-04 (corrigée, test seulement) ; unitaires 444/444 |
| `run-5b.log`, `run-5c.log`, `run-5da.log` | `… run-5b`, `run-5c`, `run-5da` (premier passage, avant le renommage) | code 0 : 290/290 (BLOCKED 2 préexistants) ; empreintes figées **12/12** ; 5D-A PASS |
| `run-4d-2.log` | relance de `run-4d` après correction | code 0 : ordre des migrations OK (52) ; base **1988/1988** ; tous les auto-contrôles PASS dont **F2 base 8/8**, **correspondance 11/11** ; orchestrateur de bout en bout **10/10** ; PE21 (52) ; **Combes 26/26** |
| `typecheck-unit-2.log` | `tsc` et unitaires après correction | tsc **0 erreur** ; unitaires **444/444** |

Les passages run-5b, run-5c, run-5da précèdent le renommage de colonne : structure identique (même table, même contrainte), sans effet
sur ces chaînes ; non relancés. Fichiers de résultats suivis par Git réécrits : jamais ajoutés au commit.