# Lot 4C-D3 — décisions D3 de l'utilisateur sur l'inventaire Combes (2026-12-10)

Statut : **VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)** : `run-combes-e2e` de l'utilisateur sur `ea2a291`, 34/34 PASS, harnais 4/4 (`evidence/docker-postgis-4cd3-2026-12-10/`). Les contrôles locaux
(conteneur lancé par l'assistant) ne sont pas une validation Docker.

## 1. Décisions de l'utilisateur (transcrites, rien d'inventé)

| Id | Message (UTC) | Décision | Transcription en base |
|---|---|---|---|
| D3-1 | 2026-12-10 11:58–11:59, « 1 oui » | Fiches v1 (mars–août 2024, sans total) : total de placette = somme des colonnes d'essence imprimées | `ref.protocol_version_decision` v1, `plot_total_semantics = sum_of_printed_columns`, `basis = human_decision` |
| D3-2 | 11:59 « 2 long du sol » ; 12:04 « je rallonge selon la pente » ; 12:26 « je sais plus … recherche sur internet et utilise ça » | Rayon mesuré le long du sol et rallongé en pente ; longueur exacte non retrouvée ; appliquer la formule de référence | v2, `slope_correction = along_ground_radius_slope_corrected_equal_area` (remplace la décision D2 du 2026-10-03, valeur `unknown`) |

D3-2 est une **hypothèse déclarée par l'utilisateur** : les fiches ne permettent pas de vérifier la longueur tendue. La note
de la décision le dit (« Hypothèse déclarée, non vérifiable sur les fiches »).

Formule de référence retenue (identité géométrique) : pour qu'un cercle tendu le long d'une pente plane de θ = atan(pente/100)
couvre à plat la surface π R², on tend R' = R / √cos θ (sa projection est une ellipse d'aire π R'² cos θ = π R²).
Sources consultées le 2026-12-10 : table de correction de pente des placettes à surface fixe de l'USDA Forest Service
(<https://www.fs.usda.gov/t-d/seedlings/inspect/documents/slopecor.doc> ; 11,8 → 13,1 pieds à 74 %, soit le facteur 1/√cos θ),
rappel distance horizontale = distance sur la pente × cos θ (<https://web.viu.ca/corrin/FRST121/Help/SlopeHelp.htm>).
La formule du classeur, π (R (1 + pente))² × fraction, **n'est pas reprise** (elle surestime la surface de 10 % à 5 % de pente,
de 44 % à 20 %).

## 2. Moteur `@foret/inventory-engine` 4c.3

- Nouvelles conventions de pente acceptées pour une placette circulaire en pente (toutes par décision de version de protocole) :
  - `along_ground_radius_slope_corrected_equal_area` : surface π R² × fraction (méthode `area_circle_radius_fraction`) — **utilisée pour Combes** ;
  - `projected_area_cosine` : rayon non corrigé le long du sol, surface π R² cos θ × fraction (`area_circle_radius_fraction_slope_projected`) ;
  - `along_ground_radius_lengthened_by_slope_pct` : ruban L = R (1 + pente/100) le long du sol, surface π L² cos θ × fraction
    (`area_circle_lengthened_radius_slope_projected`) — envisagée puis abandonnée pour Combes (l'utilisateur ne retrouve pas la longueur).
  - `excel_radius_plus_slope_pct`, `none`, `unknown` : toujours `PLOT_AREA_UNDETERMINED`.
- Version 4c.2 → 4c.3 : une même entrée peut désormais donner un résultat qui était `NOT_COMPUTABLE` ; la version (dans
  l'empreinte) change. IE45 vérifie que l'entrée de référence remise à 4c.2 redonne l'empreinte historique figée.
- Tests : IE04c à IE04h (valeurs recalculées à la main dans les titres) ; moteur 32/32.

## 3. Chaîne Combes et contrôles

- `tooling/inventory/combes-referentials.sql` : D3-1 (v1) et D3-2 (v2) ; la ligne D2 `slope_correction = unknown` est remplacée.
- `tooling/inventory/check_combes_4c.py` : surfaces recalculées en Python selon la décision lue en base ; K10–K13b, K15, K21,
  K24, K27, K41 réécrits (53 surfaces, 53 totaux de placette, 9 strates calculées en strict, couverture complète).
- `tooling/inventory/report_4c.py` : textes alignés sur D3.
- `tooling/e2e/combes-golden.json` : **régénérée volontairement** (`WRITE_GOLDEN=1`) après ces décisions ; titres CE07/CE10 et
  note mis à jour dans `check_e2e.py`.

## 4. Résultats (N/ha total, estimateur rapport, politique strict)

| Strate | Placettes | N/ha | Erreur-type |
|---|---|---|---|
| Aulnaie | 5/5 | 304,5 | 84,8 |
| Futaie adulte de chêne | 23/23 | 361,8 | 30,8 |
| Futaie douglas adulte | 5/5 | 334,6 | 23,4 |
| Haut-perchis de robinier | 4/4 | 1 413,5 | 148,6 |
| Jeune futaie de chêne | 1/1 | 550,0 | — (1 placette) |
| Jeune futaie de chêne chetif | 4/4 | 553,3 | 25,0 |
| Jeune futaie de frêne | 1/1 | 590,0 | — (1 placette) |
| Jeune futaie douglas | 7/7 | 968,7 | 125,5 |
| Taillis feuillus | 3/3 | 326,7 | 135,4 |

## 5. Limites

- D3-2 reste une hypothèse : si l'utilisateur retrouve la longueur réellement tendue, une nouvelle décision remplacera celle-ci
  (le moteur sait déjà traiter un rayon non corrigé ou rallongé de (1 + pente)).
- G/ha, Dg, Hdom, volumes : inchangés, toujours `NOT_COMPUTABLE` (aucune convention de classes validée, aucune hauteur, aucun tarif).
- Composition par essence canonique : toujours `NOT_COMPUTABLE` (aucune interprétation confirmée).
