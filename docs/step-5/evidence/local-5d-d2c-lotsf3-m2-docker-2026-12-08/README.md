# Preuves LOCALES 5D-D2c lots F3 et M2 — 2026-12-08 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-martelage-en-base` : lot M2 au-dessus du lot F3 (`bf3bc8b`, branche `feat/d2c-suggestions-0011`), elle-même
au-dessus de `46eba10` (= `main`). 54 migrations (nouvelle : `0043_quality_scale_tree_grade.sql`, lot M2).
Lot F3 : groupes d'affectation 0011 confirmés présentés comme suggestions d'UG à côté du rattachement 0040 (seul utilisé pour les volumes).
Lot M2 : échelle de qualité par campagne et notes par arbre en base ; fiche de martelage avec les volumes de la méthode choisie.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | code 0 : base **2037/2037** (dont LM2S 31) ; M2 base auto-contrôle **14/14** mutations détectées (préalable sans 0043 PASS) ; M2 module **3/3** ; fiche de martelage en base de bout en bout **9/9** ; F3 auto-contrôle **12/12** ; orchestrateur **18/18** (dont CC-15 → CC-18) ; M1 12/12 et 8/8 ; G2b 8/8 ; pente PE21 (54 migrations) PASS ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants, INFO 20), 13/13 |
| `run-5c.log` | `… run-5c` | code 0 : empreintes figées **12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 5D-A PASS (10/10, 12/12, 23/23) |
| `typecheck-unit.log` | `tsc` et unitaires | tsc **0 erreur** ; unitaires **484/484** |

Fichiers de résultats suivis par Git réécrits : jamais ajoutés au commit.
