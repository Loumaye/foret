# Preuves LOCALES 5D-D2c lot E — 2026-12-07 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-fiches-schaeffer` (au-dessus de `59d0152`), 50 migrations (aucune nouvelle). Commandes lancées par
l'assistant comme contrôles locaux.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | **ÉCHEC, conservé tel quel** : « AUTO-CONTRÔLE @foret/caliper-inventory + @foret/cubage : FAIL » — témoin cubage 1 échec : le test LE lisait `packages/cubage/fiches` que les auto-contrôles antérieurs ne copient pas. Correction : le test retrouve la fiche dans le paquet d'origine (scripts antérieurs non modifiés) |
| `run-4d-2.log` | relance de `run-4d` | code 0 : base **1952/1952** ; auto-contrôles compas + cubage 29/29, lot C 32/32 et 28/28, lot D 22/22 et 18/18, lot G1 4/4 et 13/13, **lot E 8/8** ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | code 0 : **290/290**, BLOCKED 2 (B16, B34 préexistants), INFO 20 ; 13/13 |
| `run-5c.log` | `… run-5c` | code 0 : 38/38, 44/44, 44/44, 52/52 ; **empreintes figées 12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 10/10 ; 12/12 ; 23/23 ; empreintes 12/12 |
| `typecheck-unit.log`, `typecheck-unit-2.log` | `tsc` et tests unitaires, avant et après la correction du test | tsc 0 erreur ; unitaires **428/428** |

Les passages `run-5b`, `run-5c`, `run-5da` précèdent la correction (fichier de test seulement, sans effet sur la base).
Fichiers de résultats suivis par Git réécrits par ces passages : jamais ajoutés au commit.