# Étape 4C — moteur de calcul et persistance

Statut : **réalisée (révision 2 : type d'estimateur du rapport, règle de total de fiche, couche de comparaison), en attente de validation**. 4D non commencée.

## 1. Composants

| Composant | Rôle | Pureté |
| --- | --- | --- |
| `packages/inventory-engine` (`@foret/inventory-engine`) | SHA-256 pur, forme canonique, constructeur d'entrée, moteur | pur (contrôlé par `check-purity`) |
| `packages/db/migrations/0013_computation_coverage.sql` | Couverture obligatoire des résultats agrégés, politique de l'exécution | SQL |
| `tooling/inventory/estimators-4c.sql` | Deux estimateurs ACTIVE (compte humain pilote) | SQL |
| `tooling/inventory/export-calc-raw.sql` | Export brut d'une campagne (foret_app, RLS) ; ne lit jamais `inv.historical_value` | SQL |
| `tooling/inventory/run-inventory-calculation.ts` | Orchestrateur : export → entrée → moteur → insertion en une transaction | impur |
| `tooling/inventory/infer_plot_total_rule.py` | Vérifie sur le classeur la règle « total de fiche = Σ colonnes imprimées » et génère son enregistrement `inferred_from_source` | outil |
| `tooling/inventory/comparison_4c.py` | Couche de comparaison Excel/PSG ↔ moteur, à sujet compatible | outil |
| `tooling/inventory/check_combes_4c.py`, `report_4c.py`, `run-combes-4c.sh` | Contrôles indépendants (Python), rapport, chaîne complète | outils |

## 2. Entrée canonique, empreinte, provenance

`CalcInput` est le **seul** objet lu par le moteur et le seul objet haché (`hash_spec_version = inputs-v1`) :

- `spec`, `engine {name, version}` ;
- `request` : politique de couverture, estimateurs (`code@version`), convention de classes (ou `null` ; depuis le moteur 4c.4, liste triée de conventions, une par grille, quand il y en a plusieurs — lot 4C-D5), Hdom `null`, tarifs `[]` ;
- `protocols` (`code@version` → mode de mesure, méthode, correction de pente, sémantique de fraction, hauteurs, schéma de classes, décisions par aspect : **valeur seulement**) ;
- `schemes` (`code@version` → libellés de classe dans l'ordre), `estimators` (définition JSON), `conventions` ;
- `plots` triées par référence source : strate (libellé), protocole, surface/rayon/pente/fraction saisis (décimaux normalisés en chaînes), libellés imprimés triés, comptages `[libellé, classe, effectif]` ;
- `excludedPlots` (décisions humaines actives), `speciesInterpretations` confirmées `[libellé, aspect, valeur]`.

Forme canonique : clés triées, aucun espace, entiers sûrs seulement, décimaux en chaînes normalisées (`0.1000` → `0.1`), tableaux triés par le constructeur. `inputs_hash` = SHA-256 de la forme UTF-8, calculé en TypeScript pur et **recalculé par la base** (CHECK de 0012) : une divergence fait échouer l'insertion.

Hors empreinte, dans `provenance_snapshot` : UUID de campagne, révisions, comptages, colonnes, protocoles (et leur `content_hash`), décisions (auteur, date, note), estimateurs, interprétations.

Propriétés testées : même contenu métier → même empreinte malgré UUID, auteurs, dates, notes, ordre (IE40 ; et sur Combes, deux reconstructions complètes de la base : K08) ; 13 modifications mathématiquement pertinentes → 13 empreintes distinctes (IE41) ; version du moteur dans l'empreinte (IE42).

## 3. Règles du moteur

- **Cohortes.** Un comptage = une entrée (effectif entier, jusqu'à 2⁵³) ; jamais déplié (IE05). Aucune ligne « 0 » n'est créée (IE06).
- **Cellule vide.** 0 seulement si la décision `empty_cell_semantics = zero` existe pour la version de protocole **et** que le libellé est imprimé sur la fiche ; sinon `EMPTY_CELL_SEMANTICS_UNKNOWN` (IE07). Libellé non imprimé : `COLUMN_NOT_PRINTED` (inconnu, pas 0).
- **Surface.** Saisie → `area_entered` ; sinon rayon + pente 0 → π R² × f (fraction conservée, décision D2) → `area_circle_radius_fraction` ; pente > 0 : `horizontal_distances_measured` seul accepté, `unknown` → `PLOT_AREA_UNDETERMINED / SLOPE_CORRECTION_UNKNOWN`, autre mode → `SLOPE_CORRECTION_NOT_IMPLEMENTED`. **Depuis le moteur 4c.3 (lot 4C-D3, 2026-12-10)** : aussi `along_ground_radius_slope_corrected_equal_area` (π R² f), `projected_area_cosine` (π R² cos θ f) et `along_ground_radius_lengthened_by_slope_pct` (π (R(1+p))² cos θ f) ; voir `docs/step-5/4C_D3_DECISIONS_COMBES.md`. **Moteur 4c.6 (lot 4C-D7)** : aussi `along_ground_radius_lengthened_by_slope_pct_along_slope_only` (placette ovale, π R × R(1+p) × cos θ f, méthode `area_oval_lengthened_along_slope_projected`) ; voir `docs/step-5/4C_D7_PLACETTE_OVALE_PENTE.md`. Valeur de décision prioritaire sur la colonne du protocole.
- **Placette.** N/ha total, par libellé, par classe, libellé × classe ; part en effectif par libellé ; surface.
- **Strate, deux estimateurs séparés, chacun sous son type propre** (validation structurelle partagée avec `@foret/inventory-protocol` : `validateEstimatorStructure`, liste `TALLY_ENGINE_ESTIMATORS`) :
  - `RATIO_SUM_N_SUM_AREA`, type `area_weighted` (`weighting = plot_area`, `nEstimator = ratio_estimator`) : moyenne des densités pondérée par la surface Σ a_i (y_i/a_i) / Σ a_i = Σy/Σa ; e.-t. = √(Σ(y − R a)² / ((n − 1) n ā²)). Même structure que l'estimateur historique inféré `COMBES_XLSX_RATIO` (référence pour Combes) ;
  - `MEAN_OF_PLOT_DENSITIES`, type `mean_per_plot` (`weighting = equal_plots`) : d̄ = Σ(y/a)/n ; e.-t. = s/√n.
  - `mean_per_plot` pondéré par la surface reste `ESTIMATOR_OPTION_INCONSISTENT` (non-régression X08, PE02, IE34). Le moteur arbre par arbre (`@foret/dendro`) n'implémente toujours pas `area_weighted` (X02, PE03).
  Source : Cochran W.G. (1977), *Sampling Techniques*, 3e éd., §2.4 et §6.2–6.4. Pas de correction de population finie, pas d'intervalle de confiance ; n < 2 → `not_computed`. Toute autre définition (correction de population finie, stratification, `emptyPlots ≠ include_as_zero`) → `ESTIMATOR_NOT_IMPLEMENTED`. Aucun estimateur implicite (IE33b).
- **Couverture.** Pour chaque quantité : attendues, utilisées, inutilisables (motifs : `PLOT_AREA_UNDETERMINED`, `EMPTY_CELL_SEMANTICS_UNKNOWN`, `COLUMN_NOT_PRINTED`, `DBH_CLASS_SCHEME_DIFFERS`, `CONVENTION_SCHEME_MISMATCH`…), exclues (`PLOT_EXCLUDED_BY_DECISION`). `strict` : une inutilisable → `INSUFFICIENT_COVERAGE` ; `usable_plots_only` (demande explicite, hachée) → `partial` ; aucune utilisable → `NO_USABLE_PLOT`.
- **Classes** : jamais additionnées entre schémas différents.
- **Parts** : estimation(numérateur)/estimation(total) sur le même jeu de placettes.
- **G/ha, Dg, Dm, part en G** : `DBH_CLASS_CONVENTION_NOT_VALIDATED` sans convention ACTIVE ; chemin de calcul implémenté et testé sur une convention **synthétique** (IE31), jamais utilisé sur Combes. Depuis le 2026-12-10 (lot 4C-D5, décision D4 de l'utilisateur) : utilisé sur Combes avec une convention par grille ; chaque placette prend la convention de sa grille (IE31b à IE31e), sinon `CONVENTION_SCHEME_MISMATCH`.
- **Hdom** : `NO_HEIGHT_DATA` (ou `NO_HDOM_DEFINITION`) ; **volume** : `NO_ACTIVE_TARIFF`.
- **Composition par essence canonique** : seulement si chaque libellé porteur de tiges a une interprétation `species` confirmée ; sinon `NO_CONFIRMED_SPECIES_INTERPRETATION`. Depuis le moteur 4c.5 (lot 4C-D6) : un libellé confirmé « mort sur pied » (`stem_state = dead_standing`) n'est jamais attribué à une essence ni ne bloque le calcul ; le dénominateur reste toutes les tiges (IE32b).
- **Total de fiche** (N/ha total, par classe, parts, composition) : exige la règle `plot_total_semantics = sum_of_printed_columns` sur la version de protocole ; sinon `PLOT_TOTAL_RULE_NOT_ESTABLISHED`. Sur Combes : v2 `inferred_from_source` (277/277 totaux Excel de fiche concordants), v1 non établie (aucun total de fiche dans le classeur). Les résultats par libellé n'en dépendent pas.

## 4. Base (0013)

- `computation_run.coverage_policy` (`strict` par défaut).
- `computation_result` : `coverage_policy`, `coverage_status`, `plots_expected/used/unusable/excluded`, `coverage_details` ; obligatoires pour tout résultat agrégé, interdits pour un résultat de placette ; somme cohérente ; un détail par placette non utilisée ; `partial` seulement en `usable_plots_only` ; en `strict`, calculé ⇒ `complete` ; politique du résultat = politique de l'exécution (déclencheur).
- `ref.protocol_version_decision` : `basis` (`human_decision` par défaut, ou `inferred_from_source`) et `evidence` ; une inférence exige une preuve (`source_sha256`, `matches` > 0, `mismatches` = 0) et ne vaut que pour `plot_total_semantics` (D1/D2 restent humaines) ; nouvel aspect `plot_total_semantics` (`sum_of_printed_columns` | `unknown`).
- Tests CV01–CV14 ; CR11 complété. Exécutés sur PostgreSQL 16 local (259/259). Sous Docker PostGIS, total attendu : **309** (295 + CV01–CV14).

## 4 bis. Couche de comparaison

- Excel ↔ moteur : sujet de la cellule tracé depuis ses formules jusqu'aux cellules de comptage ; comparaison (écart) seulement si le sujet est exactement un libellé publié par le moteur ; sinon `NOT_COMPARABLE / SUBJECT_IS_LABEL_GROUP`.
- PSG ↔ moteur : toujours `NOT_COMPARABLE / SUBJECT_UNCONFIRMED` (ou `NO_STRATUM_CANDIDATE`) tant que le sujet et le rattachement strate → type ne sont pas confirmés ; hypothèses de sujet affichées libellé par libellé, sans addition, sans écart ni verdict.
- Aucun résultat du moteur n'est modifié par la comparaison.

## 5. Cas synthétique de référence (calculé à la main)

Trois placettes, strate X, libellés A et B imprimés partout, décision D1 :

| Placette | Surface | A10 | A15 | B10 | Tiges | N/ha |
| --- | --- | --- | --- | --- | --- | --- |
| P1 | 0,1 | 3 | 2 | 1 | 6 | 60 |
| P2 | 0,1 | 4 | — | — | 4 | 40 |
| P3 | 0,05 | — | 1 | 1 | 2 | 40 |

Rapport : 12/0,25 = 48 ; e.-t. √(2,24 / (2 · 3 · 0,08333²)) = 7,33212. Moyenne : 46,667 ; e.-t. 6,667. A : 40 (rapport), 36,667 (moyenne) ; B : 8 et 10 ; A × 10 : 28 ; part A : 0,8333 / 0,7857. Convention synthétique 10/15/20 cm : G(P1) = π(4 · 0,05² + 2 · 0,075²)/0,1 = 0,66759 m²/ha ; Dg(P1) = √(850/6) = 11,9024 cm.

## 6. Reproduire

```
bash tooling/phase-a-run-all.sh          # typecheck, pureté, tests unitaires (dont IE..), ordre des migrations, tests base (dont CV..)
bash tooling/inventory/run-combes-4c.sh  # reconstruction foret_dev, 2 exécutions, contrôles K.., rapport CALCUL_COMBES_4C.md
```
