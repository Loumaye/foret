# Calcul 4C — inventaire du Domaine des Combes

Rapport généré depuis la base (exports `db4c_*.csv`, chemin applicatif `foret_app`, RLS active), les exports 4B et les contrôles.
Entrées : uniquement les données terrain 4B (comptages, colonnes imprimées, surfaces/rayons/pentes/fractions saisis) et les décisions humaines D1 à D5.
**Aucune valeur Excel ou PSG n'est lue par le moteur** ; elles ne figurent qu'en section 9, pour comparaison, sans correction.

**Contrôles Combes : 39/39 PASS.** Tests unitaires du moteur (cas synthétiques calculés à la main) : 46/46 PASS.

## 1. Exécutions enregistrées (append-only)

| Politique de couverture | Empreinte des entrées (SHA-256) | Moteur | Résultats | Demandée par |
| --- | --- | --- | --- | --- |
| `strict` (défaut) | `3022ae3211d6072e3a6956046fba3910d0467f758018818305c6a13f540d1cdc` | @foret/inventory-engine@4c.5 | 16170 | Gestionnaire pilote (décisions) |
| `usable_plots_only` (demande explicite) | `06ec536d3792148ecc5ef73f4a44bf987067a916ae9dc841d0c0cc7a23cfbfc1` | @foret/inventory-engine@4c.5 | 16170 | Gestionnaire pilote (décisions) |

- `inputs_canonical` : JSON canonique (clés triées, décimaux en chaînes normalisées, aucun UUID, auteur ni date) de 36697 caractères ; `inputs_hash` = SHA-256 de sa forme UTF-8, recalculé et vérifié par la base (contrainte CHECK) et par Python (K02).
- `provenance_snapshot` : identifiants des révisions de placette, comptages, colonnes, protocoles, décisions (auteur, date, note), estimateurs — hors empreinte.
- Recalcul à blanc de la demande « strict » : même empreinte (K04). La base est reconstruite de zéro à chaque passage (UUID, auteurs, horodatages régénérés) ; historique des empreintes : 1 passage(s), 1 empreinte(s) « strict » distincte(s) (K08).
- Estimateurs (référentiels d'organisation ACTIVE, source Cochran 1977) : `RATIO_SUM_N_SUM_AREA` v1, de type **`area_weighted`** (moyenne des densités pondérée par la surface = Σn/Σs), même structure que l'estimateur historique inféré du classeur `COMBES_XLSX_RATIO` (porté par le protocole, corrigé lui aussi en `area_weighted`) — c'est l'estimateur de référence pour Combes ; `MEAN_OF_PLOT_DENSITIES` v1, de type `mean_per_plot`, publié comme alternative. Un `mean_per_plot` pondéré par la surface reste refusé (PE02, IE34).

## 2. Méthodes

- **Comptages agrégés = cohortes.** Chaque comptage (placette × libellé × classe → effectif) est une entrée unique ; jamais dépliée en arbres. Cellule imprimée vide = 0 uniquement sous la décision D1 et pour un libellé réellement imprimé sur la fiche ; aucune ligne « 0 » n'est créée. Un libellé non imprimé sur une fiche est **inconnu** pour cette placette (`COLUMN_NOT_PRINTED`), pas nul.
- **Surface de placette.** 1) surface saisie si elle existe (`area_entered`, 42 placettes) ; 2) sinon π × R² × fraction conservée (décision D2) si la pente est nulle (`area_circle_radius_fraction`, 3 placettes) ; 3) pente > 0 : rayon tendu le long du sol et corrigé de la pente selon la formule de référence (R / √cos θ), donc surface à plat visée π × R² × fraction (décision D3 du 2026-12-10 ; l'utilisateur ne se souvient plus de la longueur exacte tendue : hypothèse déclarée ; `area_circle_radius_fraction`, 8 placettes) ; toute autre convention de pente → `PLOT_AREA_UNDETERMINED`. Aucune surface Excel n'est reprise.
- **N/ha de placette** = Σ effectifs / surface ; par total, libellé tel qu'écrit, classe telle qu'imprimée, libellé × classe.
- **Strate, deux estimateurs séparés, validés par le même contrôle structurel que le reste du modèle (`validateEstimatorStructure`) :** `area_weighted` → rapport R = Σ y_i / Σ a_i, erreur-type √(Σ (y_i − R a_i)² / ((n−1) n ā²)) ; moyenne des densités d̄ = Σ (y_i/a_i) / n, erreur-type s/√n. Sans correction de population finie ; n < 2 → incertitude `not_computed`. Aucun intervalle de confiance (quantile de Student non implémenté).
- **Couverture** sur chaque résultat agrégé : placettes attendues, utilisées, inutilisables, exclues (décision humaine), motif par placette. Politique `strict` (défaut) : une seule placette inutilisable → `NOT_COMPUTABLE INSUFFICIENT_COVERAGE`. `usable_plots_only` : seulement sur demande explicite, statut `partial`, placettes écartées listées.
- **Part en effectif** d'un libellé = estimation(libellé) / estimation(total) sur le même jeu de placettes.
- **Total de fiche** (N/ha toutes colonnes, par classe, parts) : calculé seulement si la version de protocole porte la règle `plot_total_semantics = sum_of_printed_columns` ; sinon `PLOT_TOTAL_RULE_NOT_ESTABLISHED`. Les résultats par libellé n'en dépendent pas (§ 3 bis).

## 3. N/ha par strate (total, tous libellés)

| Strate (feuille) | Placettes | Strict — rapport (± e.-t.) | Strict — moyenne (± e.-t.) | Couverture strict | usable_plots_only — rapport | usable_plots_only — moyenne | Couverture |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Aulnaie | 5 | 304,5 ± 84,8 | 312,7 ± 89,0 | 5/5 (complete) | 304,5 ± 84,8 | 312,7 ± 89,0 | 5/5 (complete) |
| Futaie adulte de chêne | 23 | 361,8 ± 30,8 | 363,3 ± 30,8 | 23/23 (complete) | 361,8 ± 30,8 | 363,3 ± 30,8 | 23/23 (complete) |
| Futaie douglas adulte | 5 | 334,6 ± 23,4 | 331,7 ± 21,7 | 5/5 (complete) | 334,6 ± 23,4 | 331,7 ± 21,7 | 5/5 (complete) |
| Haut-perchis de robinier | 4 | 1 413,5 ± 148,6 | 1 420,1 ± 148,1 | 4/4 (complete) | 1 413,5 ± 148,6 | 1 420,1 ± 148,1 | 4/4 (complete) |
| Jeune futaie de chêne | 1 | 550,0 | 550,0 | 1/1 (complete) | 550,0 | 550,0 | 1/1 (complete) |
| Jeune futaie de chêne chetif | 4 | 553,3 ± 25,0 | 553,7 ± 24,1 | 4/4 (complete) | 553,3 ± 25,0 | 553,7 ± 24,1 | 4/4 (complete) |
| Jeune futaie de frêne | 1 | 590,0 | 590,0 | 1/1 (complete) | 590,0 | 590,0 | 1/1 (complete) |
| Jeune futaie douglas | 7 | 968,7 ± 125,5 | 1 020,0 ± 120,1 | 7/7 (complete) | 968,7 ± 125,5 | 1 020,0 ± 120,1 | 7/7 (complete) |
| Taillis feuillus | 3 | 326,7 ± 135,4 | 326,7 ± 135,4 | 3/3 (complete) | 326,7 ± 135,4 | 326,7 ± 135,4 | 3/3 (complete) |

Unités : tiges/ha. « ± » : erreur-type entre placettes. NC : non calculable (motif). Strates à une placette : pas d'erreur-type.

## 3 bis. Règle « total de fiche = Σ des colonnes imprimées » : vérification sur le classeur

Chaque total Excel porté par une fiche (total de ligne = classe, total de colonne = essence, total général) est recalculé à partir des cellules de comptage brutes de la même fiche (`infer_plot_total_rule.py` sur le classeur, puis recontrôle K42 depuis la base).

| Version | Fiches | Fiches avec totaux Excel | Totaux lignes / colonnes / généraux | Concordances | Écarts | Plages ne couvrant pas toutes les colonnes imprimées | Règle enregistrée |
| --- | --- | --- | --- | --- | --- | --- | --- |
| v1 | 42 | 0 | 0 / 0 / 0 | 0 | 0 | 0 | `sum_of_printed_columns` [human_decision] |
| v2 | 11 | 11 | 187 / 81 / 9 | 277 | 0 | 0 | `sum_of_printed_columns` [inferred_from_source] |

- v2 (11 fiches de septembre) : concordance totale ; la règle est enregistrée avec `basis = inferred_from_source` et sa preuve (empreinte du classeur, compteurs) — ce n'est pas une décision humaine. 153 totaux de ligne couvrent des colonnes supplémentaires sans en-tête ni comptage (Aulnaie, robinier : B:J pour 7 colonnes imprimées) ; 2 sommes de lignes vides du gabarit sont écartées de la preuve.
- v1 (42 fiches de mars à août) : **le classeur ne porte aucun total de fiche**, donc aucune preuve ni inférence. La règle est une **décision humaine** (D3, 2026-12-10) : total de fiche = somme des colonnes d'essence imprimées, comme sur les fiches v2. Les tableaux de synthèse de strate existent sur les feuilles v1 mais ce ne sont pas des totaux de fiche (et certains additionnent une ligne décalée, ex. `Futaie douglas adulte!R12` → `E13`) : ils ne sont pas retenus comme preuve.

## 4. Couverture : placettes non utilisées et motifs

| Strate | Placette | Fiche | Paramètres saisis | Motif |
| --- | --- | --- | --- | --- |


Total toutes colonnes, politique strict (placettes à surface indéterminée seulement ; depuis la décision D3, aucune). Pour les résultats par libellé, seules les placettes à surface indéterminée et les colonnes non imprimées comptent. Aucune placette exclue par décision humaine.

## 5. N/ha et part en effectif par libellé tel qu'écrit (politique strict)

**Aulnaie**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Aulne | 268,9 ± 78,7 | 276,4 ± 80,7 | 0,883 | 5/5 (complete) |
| Bouleau | 4,4 ± 4,6 | 5,0 ± 5,0 | 0,015 | 5/5 (complete) |
| Charme | 20,0 ± 12,3 | 20,0 ± 12,2 | 0,066 | 5/5 (complete) |
| Chataigner | 4,4 ± 4,3 | 4,0 ± 4,0 | 0,015 | 5/5 (complete) |
| Chêne | 2,2 ± 2,3 | 2,5 ± 2,5 | 0,007 | 5/5 (complete) |
| Hêtre | 2,2 ± 2,3 | 2,5 ± 2,5 | 0,007 | 5/5 (complete) |
| Merisier | 2,2 ± 2,2 | 2,2 ± 2,2 | 0,007 | 5/5 (complete) |

**Futaie adulte de chêne**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Aulne | 8,2 ± 7,2 | 7,0 ± 6,2 | 0,023 | 23/23 (complete) |
| BOULOT | NC `INSUFFICIENT_COVERAGE` | NC `INSUFFICIENT_COVERAGE` | NC `INSUFFICIENT_COVERAGE` | 1/23 (insufficient) |
| Charme | 92,7 ± 18,9 | 92,4 ± 18,8 | 0,256 | 23/23 (complete) |
| Chataigner | 95,7 ± 25,3 | 92,8 ± 25,2 | 0,265 | 23/23 (complete) |
| Chêne | 118,0 ± 11,2 | 120,9 ± 11,5 | 0,326 | 23/23 (complete) |
| Feuillus divers | NC `INSUFFICIENT_COVERAGE` | NC `INSUFFICIENT_COVERAGE` | NC `INSUFFICIENT_COVERAGE` | 22/23 (insufficient) |
| Frêne | 6,9 ± 3,9 | 7,0 ± 3,9 | 0,019 | 23/23 (complete) |
| Hêtre | 23,6 ± 6,9 | 26,9 ± 9,6 | 0,065 | 23/23 (complete) |
| Meurisier | 11,6 ± 4,4 | 11,7 ± 4,4 | 0,032 | 23/23 (complete) |
| Robinier | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 23/23 (complete) |

**Futaie douglas adulte**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Bouleau | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 5/5 (complete) |
| Charme | 1,9 ± 1,8 | 1,7 ± 1,7 | 0,006 | 5/5 (complete) |
| Chataigner | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 5/5 (complete) |
| Chêne | 13,5 ± 12,9 | 11,7 ± 11,7 | 0,040 | 5/5 (complete) |
| Douglas sec | 26,9 ± 15,8 | 28,0 ± 15,9 | 0,080 | 5/5 (complete) |
| Doulgas | 280,8 ± 11,6 | 280,3 ± 11,9 | 0,839 | 5/5 (complete) |
| Feuillus divers | 11,5 ± 11,1 | 10,0 ± 10,0 | 0,034 | 5/5 (complete) |
| Frêne | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 5/5 (complete) |
| Hêtre | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 5/5 (complete) |
| Meurisier | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 5/5 (complete) |

**Haut-perchis de robinier**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Charme | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 4/4 (complete) |
| Chataigner | 37,3 ± 36,5 | 35,0 ± 35,0 | 0,026 | 4/4 (complete) |
| Frêne | NC `INSUFFICIENT_COVERAGE` | NC `INSUFFICIENT_COVERAGE` | NC `INSUFFICIENT_COVERAGE` | 1/4 (insufficient) |
| Robinier | 1 373,5 ± 178,6 | 1 382,1 ± 176,0 | 0,972 | 4/4 (complete) |

**Jeune futaie de chêne**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Aulne | 0,0 | 0,0 | 0,000 | 1/1 (complete) |
| Charme | 10,0 | 10,0 | 0,018 | 1/1 (complete) |
| Chataigner | 50,0 | 50,0 | 0,091 | 1/1 (complete) |
| Chêne | 220,0 | 220,0 | 0,400 | 1/1 (complete) |
| Feuillus divers | 0,0 | 0,0 | 0,000 | 1/1 (complete) |
| Frêne | 30,0 | 30,0 | 0,055 | 1/1 (complete) |
| Hêtre | 0,0 | 0,0 | 0,000 | 1/1 (complete) |
| Meurisier | 240,0 | 240,0 | 0,436 | 1/1 (complete) |
| Robinier | 0,0 | 0,0 | 0,000 | 1/1 (complete) |

**Jeune futaie de chêne chetif**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Aulne | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 4/4 (complete) |
| Charme | 111,1 ± 24,6 | 110,1 ± 24,3 | 0,201 | 4/4 (complete) |
| Chataigner | 77,8 ± 36,9 | 73,5 ± 37,0 | 0,141 | 4/4 (complete) |
| Chêne | 175,6 ± 58,4 | 176,7 ± 57,9 | 0,317 | 4/4 (complete) |
| Feuillus divers | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 4/4 (complete) |
| Frêne | 22,2 ± 5,0 | 22,7 ± 4,9 | 0,040 | 4/4 (complete) |
| Hêtre | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 4/4 (complete) |
| Meurisier | 137,8 ± 24,1 | 140,9 ± 24,8 | 0,249 | 4/4 (complete) |
| Robinier | 28,9 ± 26,3 | 29,8 ± 26,5 | 0,052 | 4/4 (complete) |

**Jeune futaie de frêne**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Aulne | 0,0 | 0,0 | 0,000 | 1/1 (complete) |
| Charme | 0,0 | 0,0 | 0,000 | 1/1 (complete) |
| Chataigner | 0,0 | 0,0 | 0,000 | 1/1 (complete) |
| Chêne | 10,0 | 10,0 | 0,017 | 1/1 (complete) |
| Feuillus divers | 0,0 | 0,0 | 0,000 | 1/1 (complete) |
| Frêne | 560,0 | 560,0 | 0,949 | 1/1 (complete) |
| Hêtre | 0,0 | 0,0 | 0,000 | 1/1 (complete) |
| Meurisier | 20,0 | 20,0 | 0,034 | 1/1 (complete) |
| Robinier | 0,0 | 0,0 | 0,000 | 1/1 (complete) |

**Jeune futaie douglas**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Bouleau | 358,3 ± 96,4 | 365,7 ± 88,7 | 0,370 | 7/7 (complete) |
| Charme | 113,0 ± 36,8 | 137,1 ± 46,9 | 0,117 | 7/7 (complete) |
| Chataigner | 121,7 ± 34,5 | 102,9 ± 34,6 | 0,126 | 7/7 (complete) |
| Chêne | 48,7 ± 10,6 | 50,0 ± 9,8 | 0,050 | 7/7 (complete) |
| Douglas sec | 3,5 ± 2,1 | 2,9 ± 1,8 | 0,004 | 7/7 (complete) |
| Doulgas | 299,1 ± 35,3 | 331,4 ± 46,3 | 0,309 | 7/7 (complete) |
| Feuillus divers | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 7/7 (complete) |
| Frêne | 7,0 ± 4,8 | 8,6 ± 5,9 | 0,007 | 7/7 (complete) |
| Hêtre | 3,5 ± 3,4 | 2,9 ± 2,9 | 0,004 | 7/7 (complete) |
| Meurisier | 13,9 ± 9,4 | 18,6 ± 13,9 | 0,014 | 7/7 (complete) |

**Taillis feuillus**

| Libellé | Rapport | Moyenne | Part N (rapport) | Couverture |
| --- | --- | --- | --- | --- |
| Aulne | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 3/3 (complete) |
| Charme | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 3/3 (complete) |
| Chataigner | 40,0 ± 26,5 | 40,0 ± 26,5 | 0,122 | 3/3 (complete) |
| Chêne | 66,7 ± 35,3 | 66,7 ± 35,3 | 0,204 | 3/3 (complete) |
| Douglas | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 3/3 (complete) |
| Feuillus divers | 0,0 ± 0,0 | 0,0 ± 0,0 | 0,000 | 3/3 (complete) |
| Frêne | 10,0 ± 5,8 | 10,0 ± 5,8 | 0,031 | 3/3 (complete) |
| Merisier BE | 126,7 ± 112,0 | 126,7 ± 112,0 | 0,388 | 3/3 (complete) |
| Merisier BO | 83,3 ± 78,4 | 83,3 ± 78,4 | 0,255 | 3/3 (complete) |


## 6. Distribution par classe telle qu'imprimée (tous libellés, rapport, strict)

**Aulnaie** (grille `COMBES_GRID_5`) : 5 → 28,9 ; 10 → 57,8 ; 15 → 37,8 ; 20 → 51,1 ; 25 → 51,1 ; 30 → 28,9 ; 35 → 20,0 ; 40 → 24,4 ; 45 → 4,4 (classes non citées : 0).

**Futaie adulte de chêne** : 34 classes NOT_COMPUTABLE (INSUFFICIENT_COVERAGE).

**Futaie douglas adulte** (grille `COMBES_GRID_10`) : 10 → 1,9 ; 15 → 7,7 ; 20 → 15,4 ; 25 → 11,5 ; 30 → 36,5 ; 35 → 57,7 ; 40 → 67,3 ; 45 → 78,8 ; 50 → 30,8 ; 55 → 17,3 ; 60 → 9,6 (classes non citées : 0).

**Haut-perchis de robinier** (grille `COMBES_GRID_5`) : 5 → 544,1 ; 10 → 648,1 ; 15 → 186,7 ; 20 → 24,0 ; 25 → 8,0 ; 40 → 2,7 (classes non citées : 0).

**Jeune futaie de chêne** (grille `COMBES_GRID_10`) : 10 → 170,0 ; 15 → 200,0 ; 20 → 50,0 ; 25 → 60,0 ; 30 → 40,0 ; 35 → 20,0 ; 40 → 10,0 (classes non citées : 0).

**Jeune futaie de chêne chetif** (grille `COMBES_GRID_10`) : 10 → 68,9 ; 15 → 93,3 ; 20 → 113,3 ; 25 → 108,9 ; 30 → 62,2 ; 35 → 51,1 ; 40 → 26,7 ; 45 → 15,6 ; 50 → 2,2 ; 55 → 6,7 ; 60 → 2,2 ; 65 → 2,2 (classes non citées : 0).

**Jeune futaie de frêne** (grille `COMBES_GRID_10`) : 15 → 210,0 ; 20 → 230,0 ; 25 → 80,0 ; 30 → 30,0 ; 35 → 20,0 ; 40 → 10,0 ; 45 → 10,0 (classes non citées : 0).

**Jeune futaie douglas** (grille `COMBES_GRID_10`) : 10 → 330,4 ; 15 → 330,4 ; 20 → 139,1 ; 25 → 60,9 ; 30 → 33,0 ; 35 → 24,3 ; 40 → 20,9 ; 45 → 20,9 ; 50 → 8,7 (classes non citées : 0).

**Taillis feuillus** (grille `COMBES_GRID_10`) : 10 → 46,7 ; 15 → 136,7 ; 20 → 90,0 ; 25 → 46,7 ; 35 → 3,3 ; 40 → 3,3 (classes non citées : 0).

Les libellés de classe sont ceux imprimés ; décision D4 de l'utilisateur (2026-12-10) : chaque classe va du libellé − 2,5 cm au libellé + 2,5 cm, diamètre représentatif = centre de classe (conventions `COMBES_CLASSES_10` et `COMBES_CLASSES_5`).

## 5 bis. Composition par essence (décision D5, rapport, politique strict)

**Aulnaie** : Aulne glutineux 88,3 % ; Charme 6,6 % ; Bouleau verruqueux 1,5 % ; Châtaignier 1,5 % ; Hêtre 0,7 % ; Merisier 0,7 % ; Chêne (sans préciser) 0,7 %.

**Futaie adulte de chêne** : Chêne (sans préciser) 32,6 % ; Châtaignier 26,5 % ; Charme 25,6 % ; Hêtre 6,5 % ; Merisier 3,2 % ; Aulne glutineux 2,3 % ; Frêne commun 1,9 % ; Bouleau verruqueux 0,7 % ; Feuillus divers 0,7 %.

**Futaie douglas adulte** : Douglas 83,9 % ; Chêne (sans préciser) 4,0 % ; Feuillus divers 3,4 % ; Charme 0,6 % ; Douglas sec (morts, à part) 8,0 %.

**Haut-perchis de robinier** : Robinier 97,2 % ; Châtaignier 2,6 % ; Frêne commun 0,2 %.

**Jeune futaie de chêne** : Merisier 43,6 % ; Chêne (sans préciser) 40,0 % ; Châtaignier 9,1 % ; Frêne commun 5,5 % ; Charme 1,8 %.

**Jeune futaie de chêne chetif** : Chêne (sans préciser) 31,7 % ; Merisier 24,9 % ; Charme 20,1 % ; Châtaignier 14,1 % ; Robinier 5,2 % ; Frêne commun 4,0 %.

**Jeune futaie de frêne** : Frêne commun 94,9 % ; Merisier 3,4 % ; Chêne (sans préciser) 1,7 %.

**Jeune futaie douglas** : Bouleau verruqueux 37,0 % ; Douglas 30,9 % ; Châtaignier 12,6 % ; Charme 11,7 % ; Chêne (sans préciser) 5,0 % ; Merisier 1,4 % ; Frêne commun 0,7 % ; Hêtre 0,4 % ; Douglas sec (morts, à part) 0,4 %.

**Taillis feuillus** : Merisier 64,3 % ; Chêne (sans préciser) 20,4 % ; Châtaignier 12,2 % ; Frêne commun 3,1 %.

Part en nombre de tiges, sur toutes les tiges de la strate. Regroupements de libellés décidés par l'utilisateur (D5) : Doulgas = Douglas, BOULOT = Bouleau, Meurisier et Merisier BE/BO = Merisier, Chataigner = Châtaignier.

## 6 bis. Surface terrière et diamètres (décision D4, politique strict)

| Strate | G/ha m² (rapport ± e.-t.) | G/ha m² (moyenne ± e.-t.) | Dg cm (rapport) | Dm cm (rapport) | Couverture |
| --- | --- | --- | --- | --- | --- |
| Aulnaie | 13,04 ± 3,57 | 13,32 ± 3,78 | 23,4 | 20,8 | 5/5 (complete) |
| Futaie adulte de chêne | 24,98 ± 1,35 | 25,21 ± 1,42 | 29,7 | 26,5 | 23/23 (complete) |
| Futaie douglas adulte | 43,20 ± 2,19 | 43,50 ± 1,99 | 40,5 | 39,3 | 5/5 (complete) |
| Haut-perchis de robinier | 10,94 ± 2,09 | 11,18 ± 2,20 | 9,9 | 9,0 | 4/4 (complete) |
| Jeune futaie de chêne | 15,39 | 15,39 | 18,9 | 17,3 | 1/1 (complete) |
| Jeune futaie de chêne chetif | 29,62 ± 2,94 | 29,39 ± 2,85 | 26,1 | 24,0 | 4/4 (complete) |
| Jeune futaie de frêne | 21,76 | 21,76 | 21,7 | 20,7 | 1/1 (complete) |
| Jeune futaie douglas | 28,12 ± 3,05 | 29,78 ± 3,04 | 19,2 | 17,2 | 7/7 (complete) |
| Taillis feuillus | 8,64 ± 3,81 | 8,64 ± 3,81 | 18,4 | 17,6 | 3/3 (complete) |

G = Σ effectif × π (d/200)² avec d = centre de classe ; Dg = diamètre quadratique moyen ; Dm = diamètre moyen. Chaque placette utilise la convention de SA grille (la Futaie adulte de chêne mêle les deux). Le centre de classe est une approximation déclarée (aucun diamètre mesuré arbre par arbre).

## 7. Placettes

| Strate | Bloc | Fiche | Prot. | Méthode de surface | Surface (ha) | Tiges | N/ha |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Aulnaie | A1:K28 | N°37 | v2 | area_circle_radius_fraction | 0,079989 | 47 | 587,6 |
| Aulnaie | A30:K57 | N°45 | v2 | area_circle_radius_fraction | 0,089987 | 7 | 77,8 |
| Aulnaie | A59:K86 | N°51 | v2 | area_circle_radius_fraction | 0,099986 | 22 | 220,0 |
| Aulnaie | A88:K115 | N°58 | v2 | area_circle_radius_fraction | 0,089987 | 39 | 433,4 |
| Aulnaie | A117:K144 | N°41 | v2 | area_circle_radius_fraction | 0,089987 | 22 | 244,5 |
| Futaie adulte de chêne | A1:K27 | N°9 | v1 | area_entered | 0,100000 | 21 | 210,0 |
| Futaie adulte de chêne | A30:K56 | N°8 | v1 | area_entered | 0,100000 | 24 | 240,0 |
| Futaie adulte de chêne | A60:K86 | N°16 | v1 | area_entered | 0,100000 | 14 | 140,0 |
| Futaie adulte de chêne | A90:K116 | N°17 | v1 | area_entered | 0,100000 | 16 | 160,0 |
| Futaie adulte de chêne | A119:K145 | N°23 | v1 | area_entered | 0,100000 | 50 | 500,0 |
| Futaie adulte de chêne | A148:K174 | N°18 | v1 | area_entered | 0,100000 | 23 | 230,0 |
| Futaie adulte de chêne | A178:K204 | N°13 | v1 | area_entered | 0,100000 | 40 | 400,0 |
| Futaie adulte de chêne | A207:K233 | N°12 | v1 | area_entered | 0,120000 | 48 | 400,0 |
| Futaie adulte de chêne | A237:K263 | N°19 | v1 | area_entered | 0,120000 | 27 | 225,0 |
| Futaie adulte de chêne | A266:K292 | N°20 | v1 | area_entered | 0,050000 | 24 | 480,0 |
| Futaie adulte de chêne | A296:K322 | N°24 | v1 | area_entered | 0,100000 | 25 | 250,0 |
| Futaie adulte de chêne | A325:K351 | N°25 | v1 | area_entered | 0,100000 | 25 | 250,0 |
| Futaie adulte de chêne | A354:K380 | N°21 | v1 | area_entered | 0,100000 | 27 | 270,0 |
| Futaie adulte de chêne | A383:K409 | N°39 | v1 | area_entered | 0,100000 | 67 | 670,0 |
| Futaie adulte de chêne | A412:K438 | N°43 | v1 | area_entered | 0,100000 | 57 | 570,0 |
| Futaie adulte de chêne | A441:K467 | N°49 | v1 | area_entered | 0,110000 | 45 | 409,1 |
| Futaie adulte de chêne | A470:K496 | N°56 | v1 | area_entered | 0,100000 | 34 | 340,0 |
| Futaie adulte de chêne | A500:K526 | N°42 | v1 | area_entered | 0,110000 | 44 | 400,0 |
| Futaie adulte de chêne | A529:K555 | N°48 | v1 | area_entered | 0,110000 | 60 | 545,5 |
| Futaie adulte de chêne | A558:K584 | N°54 | v1 | area_entered | 0,105000 | 59 | 561,9 |
| Futaie adulte de chêne | A587:K613 | N°55 | v1 | area_entered | 0,105000 | 53 | 504,8 |
| Futaie adulte de chêne | A619:K646 | N°10 | v2 | area_circle_radius_fraction | 0,099986 | 27 | 270,0 |
| Futaie adulte de chêne | A648:K675 | N°11 | v2 | area_circle_radius_fraction | 0,099986 | 33 | 330,0 |
| Futaie douglas adulte | A2:K28 | N°22 | v1 | area_entered | 0,100000 | 31 | 310,0 |
| Futaie douglas adulte | A31:K57 | N°47 | v1 | area_entered | 0,120000 | 49 | 408,3 |
| Futaie douglas adulte | A59:K85 | N°46 | v1 | area_entered | 0,100000 | 30 | 300,0 |
| Futaie douglas adulte | A87:K113 | N°52 | v1 | area_entered | 0,100000 | 35 | 350,0 |
| Futaie douglas adulte | A115:K141 | N°53 | v1 | area_entered | 0,100000 | 29 | 290,0 |
| Haut-perchis de robinier | A1:K28 | N°65 | v2 | area_circle_radius_fraction | 0,089987 | 162 | 1 800,3 |
| Haut-perchis de robinier | A30:K57 | N°63 | v2 | area_circle_radius_fraction | 0,099986 | 146 | 1 460,2 |
| Haut-perchis de robinier | A59:K86 | N°64 | v2 | area_circle_radius_fraction | 0,099986 | 109 | 1 090,2 |
| Haut-perchis de robinier | A88:K115 | N°74 | v2 | area_circle_radius_fraction | 0,084988 | 113 | 1 329,6 |
| Jeune futaie de chêne | A3:K29 | N°44 | v1 | area_entered | 0,100000 | 55 | 550,0 |
| Jeune futaie de chêne chetif | A3:K29 | N°60 | v1 | area_entered | 0,110000 | 57 | 518,2 |
| Jeune futaie de chêne chetif | A32:K58 | N°50 | v1 | area_entered | 0,120000 | 73 | 608,3 |
| Jeune futaie de chêne chetif | A61:K87 | N°57 | v1 | area_entered | 0,120000 | 61 | 508,3 |
| Jeune futaie de chêne chetif | A90:K116 | N°61 | v1 | area_entered | 0,100000 | 58 | 580,0 |
| Jeune futaie de frêne | A3:K29 | N°78 | v1 | area_entered | 0,100000 | 59 | 590,0 |
| Jeune futaie douglas | A2:K28 | N°14 | v1 | area_entered | 0,100000 | 65 | 650,0 |
| Jeune futaie douglas | A30:K56 | N°4 | v1 | area_entered | 0,100000 | 58 | 580,0 |
| Jeune futaie douglas | A58:K84 | N°5 | v1 | area_entered | 0,100000 | 105 | 1 050,0 |
| Jeune futaie douglas | A86:K112 | N°34(2) | v1 | area_entered | 0,100000 | 138 | 1 380,0 |
| Jeune futaie douglas | A114:K140 | N°15 | v1 | area_entered | 0,100000 | 104 | 1 040,0 |
| Jeune futaie douglas | A142:K168 | N°6 | v1 | area_entered | 0,050000 | 52 | 1 040,0 |
| Jeune futaie douglas | A170:K196 | N°33 | v1 | area_entered | 0,025000 | 35 | 1 400,0 |
| Taillis feuillus | A3:K29 | — | v1 | area_entered | 0,100000 | 59 | 590,0 |
| Taillis feuillus | A33:K59 | N°7 | v1 | area_entered | 0,100000 | 25 | 250,0 |
| Taillis feuillus | A62:K88 | — | v1 | area_entered | 0,100000 | 14 | 140,0 |

## 8. Non calculables (par métrique et motif)

| Politique | Niveau | Métrique | Motif | Lignes |
| --- | --- | --- | --- | --- |
| strict | plot | dg | `NO_STEMS` | 257 |
| strict | plot | dm | `NO_STEMS` | 257 |
| strict | plot | hdom | `NO_HEIGHT_DATA` | 53 |
| strict | plot | v_ha | `NO_ACTIVE_TARIFF` | 53 |
| strict | stratum | dg | `INSUFFICIENT_COVERAGE` | 6 |
| strict | stratum | dg | `NO_STEMS` | 50 |
| strict | stratum | dm | `INSUFFICIENT_COVERAGE` | 6 |
| strict | stratum | dm | `NO_STEMS` | 50 |
| strict | stratum | g_ha | `INSUFFICIENT_COVERAGE` | 6 |
| strict | stratum | hdom | `NO_HEIGHT_DATA` | 9 |
| strict | stratum | n_ha | `INSUFFICIENT_COVERAGE` | 788 |
| strict | stratum | share_g | `INSUFFICIENT_COVERAGE` | 6 |
| strict | stratum | share_n | `INSUFFICIENT_COVERAGE` | 6 |
| strict | stratum | v_ha | `NO_ACTIVE_TARIFF` | 9 |
| usable_plots_only | plot | dg | `NO_STEMS` | 257 |
| usable_plots_only | plot | dm | `NO_STEMS` | 257 |
| usable_plots_only | plot | hdom | `NO_HEIGHT_DATA` | 53 |
| usable_plots_only | plot | v_ha | `NO_ACTIVE_TARIFF` | 53 |
| usable_plots_only | stratum | dg | `NO_STEMS` | 50 |
| usable_plots_only | stratum | dm | `NO_STEMS` | 50 |
| usable_plots_only | stratum | hdom | `NO_HEIGHT_DATA` | 9 |
| usable_plots_only | stratum | n_ha | `NO_USABLE_PLOT` | 34 |
| usable_plots_only | stratum | v_ha | `NO_ACTIVE_TARIFF` | 9 |

- G/ha, Dg, Dm, part en G : calculables depuis la décision D4 (conventions de classes ACTIVE, une par grille) ; plus aucun `DBH_CLASS_CONVENTION_NOT_VALIDATED`.
- `NO_HEIGHT_DATA` : Hdom — aucune hauteur mesurée. `NO_ACTIVE_TARIFF` : volume.
- Composition par essence : calculable depuis la décision D5 (libellés interprétés par l'utilisateur) ; « Douglas sec » (mort sur pied) laissé à part.
- `DBH_CLASS_SCHEME_DIFFERS` (détail) : la Futaie adulte de chêne mêle grilles 10→90 et 5→85 ; les classes ne sont jamais additionnées entre grilles.

## 9. Écarts avec le classeur Excel et le PSG (comparaison seulement, aucune correction)

### 9.1 Surfaces de placette calculées par Excel (11 placettes à rayon)

| Cellule | Excel (ha) | Formule Excel | Moteur | Écart |
| --- | --- | --- | --- | --- |
| Aulnaie!A124 | 0,099211 | `=(PI()*((J121+(J121*(K124/100)))^2))*C123/10000` | 0,089987 | -0,009223716534 |
| Aulnaie!A37 | 0,089987 | `=(PI()*((J34+(J34*(K37/100)))^2))*C36/10000` | 0,089987 | 0,000000000000 |
| Aulnaie!A66 | 0,099986 | `=(PI()*((J63+(J63*(K66/100)))^2))*C65/10000` | 0,099986 | 0,000000000000 |
| Aulnaie!A8 | 0,079989 | `=(PI()*((J5+(J5*(K8/100)))^2))*C7/10000` | 0,079989 | 0,000000000000 |
| Aulnaie!A95 | 0,099211 | `=(PI()*((J92+(J92*(K95/100)))^2))*C94/10000` | 0,089987 | -0,009223716534 |
| Futaie adulte de chêne!A626 | 0,132232 | `=(PI()*((J623+(J623*(K626/100)))^2))*C625/10000` | 0,099986 | -0,032245513085 |
| Futaie adulte de chêne!A655 | 0,132232 | `=(PI()*((J652+(J652*(K655/100)))^2))*C654/10000` | 0,099986 | -0,032245513085 |
| Haut-perchis de robinier!A37 | 0,110235 | `=(PI()*((J34+(J34*(K37/100)))^2))*C36/10000` | 0,099986 | -0,010248573926 |
| Haut-perchis de robinier!A66 | 0,120983 | `=(PI()*((J63+(J63*(K66/100)))^2))*C65/10000` | 0,099986 | -0,020997078288 |
| Haut-perchis de robinier!A8 | 0,108885 | `=(PI()*((J5+(J5*(K8/100)))^2))*C7/10000` | 0,089987 | -0,018897370459 |
| Haut-perchis de robinier!A95 | 0,122383 | `=(PI()*((J92+(J92*(K95/100)))^2))*C94/10000` | 0,084988 | -0,037394796570 |

Sur les 3 placettes plates, le moteur retrouve la valeur Excel (écart ≤ 1e-17). Sur les 8 placettes en pente, Excel calcule π (R (1 + pente))² × fraction ; le moteur retient la surface à plat visée π R² × fraction (décision D3 : rayon corrigé selon la formule de référence). Le classeur surestime donc la surface de (1 + pente)² − 1 (10 % à 5 % de pente, 44 % à 20 %).

### 9.2 Surface échantillonnée et N/ha implicite d'Excel

Excel extrapole chaque effectif par « effectif × surface de strate / surface échantillonnée » ; son N/ha implicite est donc Σ tiges / surface échantillonnée Excel (estimateur par le rapport).

| Strate | Tiges | Surface échantillonnée Excel (ha) | Σ surfaces moteur (ha) | N/ha implicite Excel | Moteur rapport (strict) | Moteur rapport (usable_plots_only) | Surface de strate Excel (non utilisée) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Aulnaie | 137 | X5 = 0,4684 | 0,4499 | 292,5 | 304,5 | 304,5 | X35 = 1,5181 |
| Futaie adulte de chêne | 843 | W5 = 2,3945 | 2,3300 | 352,1 | 361,8 | 361,8 | W35 = 6,2298 |
| Futaie douglas adulte | 174 | W6 = 0,5200 | 0,5200 | 334,6 | 334,6 | 334,6 | W36 = 1,6204 |
| Haut-perchis de robinier | 530 | X5 = 0,4625 | 0,3749 | 1 146,0 | 1 413,5 | 1 413,5 | X36 = 1,3453 |
| Jeune futaie de chêne | 55 | A10 (surface saisie) = 0,1000 | 0,1000 | 550,0 | 550,0 | 550,0 | J38 = 0,5467 |
| Jeune futaie de chêne chetif | 249 | W6 = 0,4500 | 0,4500 | 553,3 | 553,3 | 553,3 | W38 = 1,2293 |
| Jeune futaie de frêne | 59 | A39 = 0,1000 | 0,1000 | 590,0 | 590,0 | 590,0 | J36 = 0,9444 |
| Jeune futaie douglas | 557 | W6 = 0,5750 | 0,5750 | 968,7 | 968,7 | 968,7 | W35 = 1,9650 |
| Taillis feuillus | 98 | Y7 = 0,3000 | 0,3000 | 326,7 | 326,7 | 326,7 | Y36 = 2,4860 |

- Sujet identique des deux côtés (toutes les colonnes de toutes les fiches) : comparaison possible seulement là où le moteur établit le total ; depuis la décision D3, il est établi pour les 9 strates.
- Les surfaces échantillonnées Excel de l'Aulnaie, du robinier et de la Futaie adulte de chêne incluent les surfaces des placettes en pente agrandies par la formule du classeur.
- Surfaces de strate : utilisées par Excel pour extrapoler des totaux, **non utilisées** par le moteur (aucun total de strate calculé en 4C). Incohérence relevée : « Jeune futaie douglas » extrapole avec W35 = 1,965 mais M4 divise par 2,281.

### 9.3 Cellules Excel par hectare ↔ moteur (sujet tracé depuis les formules)

Le sujet de chaque cellule est reconstitué en suivant ses formules jusqu'aux cellules de comptage des fiches et à leurs colonnes imprimées. On compare seulement si ce sujet est exactement un ensemble publié par le moteur (un libellé tel qu'écrit) ; un groupe de libellés exigerait une interprétation confirmée.

| Cellule | Excel | Formule | Sujet tracé (libellés écrits) | Moteur, rapport strict (par libellé) | Statut | Écart |
| --- | --- | --- | --- | --- | --- | --- |
| Futaie adulte de chêne!AE54 | 114,85 | `=Q58/W35` | Charme (2 fiches); Chêne (23 fiches); Feuillus divers (2 fiches) | Charme : 92,7; Chêne : 118,0; Feuillus divers : NC `INSUFFICIENT_COVERAGE` | NOT_COMPARABLE / `SUBJECT_IS_LABEL_GROUP` | — |
| Futaie adulte de chêne!AB49 | 134,06 | `=(R58+S58+T58+V58)/W35` | Charme (2 fiches); Chataigner (23 fiches); Feuillus divers (2 fiches); Frêne (23 fiches); Hêtre (23 fiches); Meurisier (23 fiches) | Charme : 92,7; Chataigner : 95,7; Feuillus divers : NC `INSUFFICIENT_COVERAGE`; Frêne : 6,9; Hêtre : 23,6; Meurisier : 11,6 | NOT_COMPARABLE / `SUBJECT_IS_LABEL_GROUP` | — |
| Jeune futaie de chêne chetif!Z46 | 175,56 | `=Q61/W38` | Chêne (4 fiches) | Chêne : 175,6 | COMPARED | -0,000000000000 |
| Jeune futaie de chêne chetif!T64 | 377,78 | `=S64/W38` | Charme (4 fiches); Chataigner (4 fiches); Frêne (4 fiches); Meurisier (4 fiches); Robinier (4 fiches) | Charme : 111,1; Chataigner : 77,8; Frêne : 22,2; Meurisier : 137,8; Robinier : 28,9 | NOT_COMPARABLE / `SUBJECT_IS_LABEL_GROUP` | — |

La colonne de synthèse Excel « Chêne » de la Futaie adulte de chêne additionne aussi, pour les fiches N°10 et N°11 (grille 5), des cellules des colonnes « Charme » et « Feuillus divers » : son sujet n'est pas le seul libellé « Chêne ».

### 9.4 Chiffres du PSG ↔ moteur : NOT_COMPARABLE / SUBJECT_UNCONFIRMED

Ni le sujet d'un chiffre du PSG (une essence, un groupe, toutes essences, un seuil de diamètre ?) ni le rattachement strate → type ne sont confirmés : **aucun écart ni verdict n'est calculé**. Les hypothèses de sujet sont tirées du texte du PSG (essences nommées dans la phrase, à défaut dans le nom du type) et des interprétations **candidates** des libellés ; les valeurs moteur correspondantes sont affichées libellé par libellé, pour information, sans addition.

| Type PSG | Chiffre cité | Strate candidate | Rattachement | Hypothèses de sujet → valeurs moteur (rapport, strict) | Statut |
| --- | --- | --- | --- | --- | --- |
| type 1 — Jeune futaie de Chêne | 120 tiges | Jeune futaie de chêne | candidate (NAME_MATCH) | H1 (phrase du PSG : chene) → Chêne : 220,0<br>H2 (toutes essences) → 550,0 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 1 — Jeune futaie de Chêne | 159 tiges | Jeune futaie de chêne | candidate (NAME_MATCH) | H1 (phrase du PSG : merisier, chataignier) → Chataigner : 50,0; Meurisier : 240,0<br>H2 (toutes essences) → 550,0 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 2 — Jeune futaie de Chêne chétif | 175 tiges/ha | Jeune futaie de chêne chetif | candidate (NAME_MATCH) | H1 (phrase du PSG : chene) → Chêne : 175,6<br>H2 (toutes essences) → 553,3 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 2 — Jeune futaie de Chêne chétif | 266 tiges/ha | Jeune futaie de chêne chetif | candidate (NAME_MATCH) | H1 (phrase du PSG : merisier, chataignier, robinier) → Chataigner : 77,8; Meurisier : 137,8; Robinier : 28,9<br>H2 (toutes essences) → 553,3 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 3 — Futaie adulte de Chêne | ≈ 115 tiges/ha | Futaie adulte de chêne | candidate (NAME_MATCH) | H1 (phrase du PSG : chene) → Chêne : 118,0<br>H2 (toutes essences) → 361,8 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 3 — Futaie adulte de Chêne | ≈ 134 tiges/ha | Futaie adulte de chêne | candidate (NAME_MATCH) | H1 (phrase du PSG : merisier, chataignier, hetre, frene) → Chataigner : 95,7; Frêne : 6,9; Hêtre : 23,6; Meurisier : 11,6<br>H2 (toutes essences) → 361,8 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 4 — Gaulis de Douglas | 1600 tiges par hectare | — | aucun | — | NOT_COMPARABLE / `NO_STRATUM_CANDIDATE` |
| type 5 — Haut perchis de Douglas | 950 tiges/ha | — | aucun | — | NOT_COMPARABLE / `NO_STRATUM_CANDIDATE` |
| type 6 — Jeune futaie de Douglas | 113 tiges par hectare | Jeune futaie douglas | candidate (NAME_MATCH) | H1 (phrase du PSG : douglas) → Douglas sec [dead_standing candidat] : 3,5; Doulgas : 299,1<br>H2 (toutes essences) → 968,7 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 6 — Jeune futaie de Douglas | 244 tiges | Jeune futaie douglas | candidate (NAME_MATCH) | H1 (nom du type : douglas) → Douglas sec [dead_standing candidat] : 3,5; Doulgas : 299,1<br>H2 (toutes essences) → 968,7 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 6 — Jeune futaie de Douglas | 666 tiges/ha | Jeune futaie douglas | candidate (NAME_MATCH) | H1 (phrase du PSG : chene, merisier, chataignier) → Chataigner : 121,7; Chêne : 48,7; Meurisier : 13,9<br>H2 (toutes essences) → 968,7 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 7 — Futaie adulte de Douglas | 280 tiges par hectares | Futaie douglas adulte | candidate (NAME_MATCH) | H1 (nom du type : douglas) → Douglas sec [dead_standing candidat] : 26,9; Doulgas : 280,8<br>H2 (toutes essences) → 334,6 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 8 — Haut perchis de Robinier | 978 tiges/ha | Haut-perchis de robinier | candidate (NAME_MATCH) | H1 (nom du type : robinier) → Robinier : 1 373,5<br>H2 (toutes essences) → 1 413,5 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 9 — Jeune futaie de Robinier | 426 tiges/ha | Haut-perchis de robinier | candidate (AREA_MATCH) | H1 (nom du type : robinier) → Robinier : 1 373,5<br>H2 (toutes essences) → 1 413,5 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 10 — Jeune futaie de Frêne | 580 tiges/ha | Jeune futaie de frêne | candidate (NAME_MATCH) | H1 (nom du type : frene) → Frêne : 560,0<br>H2 (toutes essences) → 590,0 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |
| type 12 — Taillis d’Aulne | 444 tiges/ha | Aulnaie | candidate (NAME_AND_AREA) | H1 (nom du type : aulne) → Aulne : 268,9<br>H2 (toutes essences) → 304,5 | NOT_COMPARABLE / `SUBJECT_UNCONFIRMED` |

Observations sur la source, sans verdict :
- Type 6 : le PSG précise « comptabilisés à partir de 20 centimètres de diamètre » ; un seuil de diamètre fait partie du sujet et n'est pas appliqué par le moteur.
- Type 12 « 444 tiges/ha » : la somme des cellules extrapolées de la feuille Aulnaie vaut 444,04 tiges (extrapolation à la surface de strate, × 1,5181 ha).
- Types 1 (« 120 tiges », « 159 tiges ») et 6 (« 244 tiges ») : effectifs sans unité de surface.
- Haut-perchis de robinier : deux types candidats (8 par le nom, 9 par la surface) ; types 4 et 5 : aucune strate candidate.

## 10. Contrôles Combes

| Id | Contrôle | Verdict |
| --- | --- | --- |
| K01 | Deux exécutions : « strict » (défaut) et « usable_plots_only » (demande explicite) | PASS |
| K02 | Empreinte = SHA-256 (Python hashlib) de inputs_canonical pour chaque exécution | PASS |
| K03 | Forme canonique : spec inputs-v1, aucun UUID, ni auteur, ni date | PASS |
| K04 | Recalcul à blanc de la même demande : même empreinte que l’exécution « strict » enregistrée | PASS |
| K05 | Les deux politiques ont des empreintes différentes (la politique fait partie de l’entrée) | PASS |
| K06 | Tables 4B (terrain, référentiels, historique) identiques avant/après calcul (md5 du contenu, 20 tables) | PASS |
| K08 | Historique : chaque reconstruction complète de la base (nouveaux UUID, dates) redonne la même empreinte « strict » | PASS |
| K07 | Le moteur ne lit pas les valeurs Excel : l’export brut ne référence pas inv.historical_value | PASS |
| K10 | 53 surfaces déterminées, aucune PLOT_AREA_UNDETERMINED ; les 8 placettes à pente > 0 calculées avec le rayon corrigé de la pente (décision D3 : surface à plat visée) | PASS |
| K11 | Placettes à rayon recalculées en Python : π R² f (3 plates et 8 en pente à rayon corrigé, écart relatif < 1e-12) | PASS |
| K12 | Aucune surface tirée d’une valeur Excel : méthodes area_entered (42) et area_circle_radius_fraction (11) | PASS |
| K13 | N/ha total de placette : surface et règle de total établies partout (v2 inférée du classeur, v1 décision D3) → 53 placettes calculées ; valeurs = Σ tiges / surface | PASS |
| K13b | N/ha par libellé de placette = Σ tiges du libellé / surface, recalculé pour toutes les colonnes imprimées des 53 placettes | PASS |
| K14 | Résultats par libellé seulement pour les colonnes imprimées (aucun libellé inventé sur une fiche) | PASS |
| K15 | Cohortes : Σ (N/ha libellé × classe × surface) = Σ tiges de la placette (pas de dépliage, pas de perte) | PASS |
| K16 | Aucune mesure arbre par arbre utilisée ou créée ; aucune ligne Hdom/volume calculée ; G, Dg, Dm, part G calculés seulement par le diamètre représentatif de classe | PASS |
| K17 | Hdom : NO_HEIGHT_DATA ; volume : NO_ACTIVE_TARIFF (seuls motifs) ; plus aucun motif DBH_CLASS_CONVENTION_NOT_VALIDATED ni CONVENTION_SCHEME_MISMATCH (décision D4) | PASS |
| K17b | Entrée canonique : une convention par grille (D4 : classe = libellé ± 2,5 cm, centre de classe), 17 classes chacune, recontrôlées classe par classe | PASS |
| K18 | Placettes : G/ha total (53) et par libellé = Σ n·π(d/200)² / surface ; Dg = √(Σ n·d² / Σ n) ; Dm = Σ n·d / Σ n (d = centre de classe), recalculés en Python | PASS |
| K20 | N/ha de strate recalculé en Python (total et 77 couples strate × libellé ; 2 estimateurs × 2 politiques ; valeur, statut, erreur-type) | PASS |
| K21 | Strict, total toutes colonnes : calculé pour les 9 strates, couverture complète (toutes les surfaces et règles de total établies) | PASS |
| K22 | Valeurs calculées à la main (rapport, libellés tels qu’écrits) : Doulgas, Futaie douglas adulte = 146/0,52 ; Chêne, Jeune futaie de chêne chétif = 79/0,45 | PASS |
| K23 | Doulgas, Futaie douglas adulte, moyenne des densités par placette (recalcul manuel des 5 densités) | PASS |
| K24 | usable_plots_only, total : Aulnaie 5/5, chêne adulte 23/23 et robinier 4/4, couverture complète | PASS |
| K25 | Chaque résultat agrégé porte sa couverture (attendues = utilisées + inutilisables + exclues ; un motif par placette non utilisée) | PASS |
| K26 | Strict : aucun résultat calculé en omettant une placette inutilisable | PASS |
| K27 | Aulnaie strict : aucune placette non utilisée (les 2 placettes en pente sont calculées avec le rayon corrigé) | PASS |
| K28 | Libellés non fusionnés : Doulgas, Douglas, Douglas sec, Merisier BE/BO restent des résultats distincts | PASS |
| K29 | Entrée canonique : interprétations confirmées = décision D5 (17 libellés → essence ; « Douglas sec » mort sur pied) ; tous les libellés imprimés couverts | PASS |
| K29b | Composition par essence recalculée en Python (196 parts : 9 strates × 2 estimateurs × 2 politiques), dénominateur = toutes les tiges ; « Douglas sec » jamais attribué | PASS |
| K29c | Futaie douglas adulte (rapport, strict) : Σ parts par essence + part du libellé « Douglas sec » = 1 (le mort sur pied est laissé à part, sans renormalisation) | PASS |
| K30 | Futaie adulte de chêne : deux grilles de classes (10→ et 5→) jamais mélangées : aucune classe calculée en strict | PASS |
| K19 | G/ha de strate recalculé en Python (total, valeur et erreur-type ; Dg et Dm ; 77 couples strate × libellé) ; 2 estimateurs × 2 politiques | PASS |
| K31 | Futaie adulte de chêne (fiches des deux grilles) : G/ha strict calculé sur ses 23 placettes, chacune avec la convention de sa grille | PASS |
| K40 | Estimateurs : rapport Σn/Σs typé area_weighted (RATIO_SUM_N_SUM_AREA et historique COMBES_XLSX_RATIO du protocole) ; moyenne typée mean_per_plot ; aucun mean_per_plot pondéré par la surface | PASS |
| K41 | Règle « total de fiche = Σ colonnes imprimées » : v2 inferred_from_source (277 totaux Excel concordants, 0 écart) ; v1 décision humaine D3 du 2026-12-10 (aucun total de fiche dans le classeur, donc aucune preuve ni inférence) ; D1/D2/D3 restent des décisions humaines | PASS |
| K42 | Recontrôle depuis la base : chaque total Excel de fiche (lignes et colonnes) = somme des comptages en base dans sa plage | PASS |
| K43 | Comparaison PSG ↔ moteur : toujours NOT_COMPARABLE (sujet ou rattachement non confirmé), jamais d’écart ni de verdict | PASS |
| K44 | Comparaison Excel ↔ moteur seulement à sujet identique (un seul libellé tracé depuis les formules) : Jeune futaie de chêne chétif!Z46 = Chêne 175,556, écart < 1e-9 | PASS |

## 11. Tests unitaires du moteur (cas synthétiques)

| Id | Contrôle | Verdict |
| --- | --- | --- |
| IE01 | SHA-256 pur = node:crypto (vides, accents, emoji, multi-blocs) | PASS |
| IE02a | Clés triées, sans espace, décimaux normalisés | PASS |
| IE02b | Nombre flottant refusé dans l’entrée canonique (décimal en chaîne obligatoire) | PASS |
| IE03 | P1 6 tiges/0,1 ha = 60 ; A 50 ; B 10 ; A×10 30 ; classe 10 40 ; P2 40 ; B imprimé vide sur P2 = 0 (D1) ; P3 2/0,05 = 40 | PASS |
| IE04a | Placette plate : π × 17,84² × 0,8 / 10 000 = 0,0799889 ha (π × 318,2656 × 0,8 = 799,8887 m²) | PASS |
| IE04b | Placette en pente (5 %), correction inconnue : PLOT_AREA_UNDETERMINED, N/ha non calculable | PASS |
| IE04c | Pente 5 %, rayon le long du sol : π × 17,84² × 0,9 × cos(atan 0,05) / 10 000 = 899,87478 m² × 0,99875234 (= 1/√1,0025) = 0,0898752 ha ; 8 tiges → 89,0123 /ha | PASS |
| IE04d | Même convention, placette plate : surface et méthode inchangées (π × 17,84² × 0,8 / 10 000, area_circle_radius_fraction) | PASS |
| IE04e | Formule du classeur (rayon × (1 + pente)) jamais appliquée : PLOT_AREA_UNDETERMINED, SLOPE_CORRECTION_NOT_IMPLEMENTED | PASS |
| IE04f | Pente 20 %, ruban L = 17,84 × 1,20 = 21,408 m : π × 21,408² × 0,85 = 1 223,8297 m² le long du sol, × cos(atan 0,2) = 1/√1,04 → 0,1200064 ha à plat ; 8 tiges → 66,6631 /ha | PASS |
| IE04g | Même décision, placette plate : aucun rallongement, surface et méthode inchangées (π × 17,84² × 0,8 / 10 000) | PASS |
| IE04h | Pente 20 %, rayon corrigé (R / √cos θ) : surface à plat = π × 17,84² × 0,85 / 10 000 = 0,0849882 ha, comme une placette plate | PASS |
| IE05 | Effectif 2·10⁹ traité comme cohorte : même nombre de lignes et d’entrées qu’un effectif 1, N/ha = 2·10¹⁰ | PASS |
| IE06 | Entrée canonique : seuls les 6 comptages bruts (aucune cellule vide matérialisée en 0) | PASS |
| IE08 | Sans règle « total = Σ colonnes imprimées » : totaux, classes et parts NOT_COMPUTABLE ; libellés calculés | PASS |
| IE07 | Sans décision D1 : N/ha EMPTY_CELL_SEMANTICS_UNKNOWN (placette et strate) | PASS |
| IE10 | Rapport Σn/Σs = 12/0,25 = 48 ; erreur-type 7,33212 ; A 40 ; B 8 ; A×10 28 ; classe 10 36 | PASS |
| IE11 | Moyenne (60 + 40 + 40)/3 = 46,667 ; erreur-type 6,667 ; A 36,667 ; B 10 | PASS |
| IE12 | Part de A : 40/48 = 0,8333 (rapport), 36,667/46,667 = 0,7857 (moyenne) | PASS |
| IE13 | Couverture : 3 attendues, 3 utilisées, 0 inutilisable, statut complete | PASS |
| IE14 | n = 1 : valeur 60, incertitude not_computed (FEWER_THAN_TWO_PLOTS) | PASS |
| IE20 | Strict : 4 attendues, 3 utilisables, P4 PLOT_AREA_UNDETERMINED → INSUFFICIENT_COVERAGE (aucune disparition silencieuse) | PASS |
| IE21 | Demande explicite « usable_plots_only » : 48 sur 3 placettes, couverture partial, P4 listée | PASS |
| IE22 | Libellé B non imprimé sur Q1 : inconnu (pas 0) → strict NOT_COMPUTABLE ; usable_plots_only 10/ha sur Q2 | PASS |
| IE23 | P4 exclue par décision humaine : strict calculé (48), couverture complete, exclue comptée et motivée | PASS |
| IE24 | Strate mêlant grilles 10→ et 5→ : total calculé, classes NOT_COMPUTABLE (DBH_CLASS_SCHEME_DIFFERS) | PASS |
| IE25 | Toutes les lignes de strate : attendues = utilisées + inutilisables + exclues ; un détail par placette non utilisée ; strict ⇒ calculé seulement si complet | PASS |
| IE30 | Sans convention : G/ha, Dg, Dm, part G non calculables ; Hdom NO_HEIGHT_DATA ; volume NO_ACTIVE_TARIFF | PASS |
| IE30b | Aucune ligne G/Dg/Hdom/volume calculée | PASS |
| IE31 | Convention synthétique (10/15/20 cm) : P1 G = π(4·0,05² + 2·0,075²)/0,1 = 0,66759 m²/ha ; Dg = √(850/6) = 11,9024 cm | PASS |
| IE31b | Deux conventions (une par grille) : G placette par sa propre convention, G strate = Σ G / Σ surfaces = π·1150/40000/0,2 ; Dg = √(1150/9) ; Dm = 90/9 ; clés triées dans l’entrée | PASS |
| IE31c | Convention de la seule grille S10 : placette S5 CONVENTION_SCHEME_MISMATCH, strate stricte non calculée (couverture incomplète) | PASS |
| IE31d | Refus : deux conventions pour la même grille, convention demandée deux fois, convention absente | PASS |
| IE31e | Une seule convention, en liste ou non : même entrée canonique (forme historique, clé seule) | PASS |
| IE32 | Sans interprétation confirmée : composition NOT_COMPUTABLE ; avec A, B confirmés : part quercus 0,8333 (rapport) | PASS |
| IE32b | B confirmé mort sur pied : jamais attribué à une essence (même confirmée), part de quercus = 40/48 sur toutes les tiges (aucune renormalisation), B listé à part | PASS |
| IE33 | Estimateur avec correction de population finie : ESTIMATOR_OPTION_NOT_IMPLEMENTED (validation partagée) | PASS |
| IE34 | Non-régression : rapport déguisé en mean_per_plot (pondération par surface) refusé, ESTIMATOR_OPTION_INCONSISTENT | PASS |
| IE35 | Type incompatible avec la méthode de placettes : ESTIMATOR_METHOD_MISMATCH | PASS |
| IE33b | Aucun estimateur demandé : refus (aucun estimateur implicite) | PASS |
| IE40 | Mêmes données métier, UUID, auteurs, dates, notes et ordres différents : même empreinte | PASS |
| IE41 | Toute modification mathématiquement pertinente change l’empreinte (16 variantes, toutes distinctes) | PASS |
| IE42 | Changer la version du moteur change l’empreinte ; empreinte = SHA-256 de la forme canonique | PASS |
| IE43 | La forme canonique ne contient ni UUID ni auteur ni date ; la provenance les conserve | PASS |
| IE45 | Rétrocompatibilité : empreinte d’entrée du cas synthétique de référence figée (moteur 4c.2, avant et après extraction de @foret/canonical ; même entrée sous 4c.5 : seule la version diffère) | PASS |
| IE44 | Même contenu, ordres et identifiants différents : résultats identiques au bit près | PASS |

## 12. État des décisions Combes

| Sujet | État |
| --- | --- |
| Correction de pente | décision D3 (2026-12-10) : rayon corrigé selon la formule de référence (R / √cos θ), surface à plat visée π R² × fraction ; hypothèse déclarée (longueur tendue non retrouvée) ; 8 placettes calculées |
| Convention de classes | décision D4 (2026-12-10) : classe = libellé ± 2,5 cm, centre de classe ; une convention par grille (10→90 et 5→85) ; G/ha, Dg, Dm calculés |
| Interprétations d'essence | aucune nouvelle `confirmed` (décision utilisateur) |
| Estimateur de référence | rapport Σn/Σs (`area_weighted`), conforme à l'estimateur historique inféré `COMBES_XLSX_RATIO` ; moyenne des densités en alternative |
| Politique par défaut | `strict` ; `usable_plots_only` seulement sur demande explicite, résultats `partial` |
| Total de fiche = Σ colonnes imprimées | v2 : `inferred_from_source` (277/277) ; v1 : décision humaine D3 (2026-12-10), aucun total de fiche dans le classeur |

## 13. Reproduire

`bash tooling/inventory/run-combes-4c.sh` : reconstruit la base de développement (étapes 3, 4B, 0013, estimateurs), mesure les tables 4B, exécute « strict » puis « usable_plots_only », recalcule à blanc, remesure, exporte, contrôle et régénère ce rapport.
