# Contrôle local Docker de la chaîne `run-5da` après 5D-N1 (2026-12-11)

**Contrôle local lancé par l'assistant dans le conteneur `runner` du poste, PAS une validation Docker de l'utilisateur.**
Lancé vers 1 h 30 (heure de Paris) sur le commit `ff39b75`, copie du dépôt dans `/work` et de `data/corpus` dans
`/work-data/corpus` (les journaux suivis de `docs/step-5/results/` n'ont pas été modifiés : résultats copiés hors git dans
`data/travail/n1-docker/`).

## Résultat : FAIL (code 1), cause antérieure à 5D-N1

| Étape | Résultat |
|---|---|
| 0. Lots du corpus | `lint : 0 erreur(s) sur 94 lot(s)` ; tous les fichiers des lots retrouvés avec leur empreinte (`VERIFIED`), dont les 106 fichiers de 5D-N1 |
| 1. Inventaires 5D-A2, stations, brochures | tous PASS, auto-contrôles complets (voir `run-5da.log`) |
| 2. run-5c (non-régression) | T1, T2a, T2b PASS ; **auto-contrôle du manifeste T2c : 27 PASS, 3 FAIL** (`rules-selftest-t2c.jsonl`) |
| 3. Chargement 5D-A et contrôles 5D-A1 | **non exécutés** (la chaîne s'arrête sur l'échec de run-5c) : NON_EVALUABLE |

Les trois échecs (TC00, TC14g, TC14j) ont le même motif : le garde-fou du périmètre figé 5C
(`tooling/corpus/rules_5c.py`, `perimeter_violations`) refuse la migration
`0045_species_combes_additions.sql` (lot 4C-D6, 2026-12-10) au motif « P2 ref.species_group ».

Analyse : 0045 n'insère que dans `ref.species` et `ref.species_name` ; elle ne touche ni le schéma corpus ni la table
`ref.species_group`. Le motif P2 cherche aussi le nom nu `species_group`, qui est ici le **nom d'une colonne** de
`ref.species` dans la liste de colonnes de l'`INSERT`. C'est donc très probablement un faux positif du garde-fou, révélé
par la première exécution de run-5c depuis 4C-D6 ; il n'est pas lié aux lots 5D-N1.

Aucune correction n'a été faite : le garde-fou n'admet aucune dérogation sans décision explicite de l'utilisateur
(exception nominative épinglée, sur le modèle de 0030, ou révision du motif P2) et la migration 0045 est protégée.
Question ouverte : N1-Q4 dans `docs/step-5/5D_N1_DOCUMENTS_NUIT_2026-12-11.md`.

## Fichiers

- `run-5da.log` : sortie complète de la commande (copie, non modifiée).
- `run-5c.log`, `status-5da.json`, `lint.txt` : copiés de `results/5da` du conteneur.
- `rules-selftest-t2c.jsonl`, `status-5c.json` : copiés de `results/5c` du conteneur.
- `SHA256SUMS.txt`.
