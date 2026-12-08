# 5D-D2c — Lot F (D2c.4) : liaison base → moteurs — première partie F1 (rattachement placette → UG, volumes par UG, arbres tardifs)

Date : 2026-12-07. Branche : `feat/d2c-liaison-base-moteur` (au-dessus de `404482c` : lots C, D, G1, E validés sous Docker par
François le 2026-12-07). Décisions appliquées : **D2C-D11** (liaison contrôlée, plein ≠ échantillonnage, aucun double
comptage), **R-05 option A** et la règle « volumes par UG » (§ 4 quater de `5D_D2C_DECISIONS_METIER.md`), **D2C-D8 / R-04**
(total partiel), **décision 1** du 2026-12-07 (arbres ajoutés tardivement : détection dans le moteur). Mode autonome.

## 1. Découpage du lot F

Le lot F est le plus gros du plan. Il est découpé en deux parties livrées séparément :

- **F1 (ce document)** : le **rattachement placette → UG** en base (décision humaine), le calcul pur des **volumes par UG**
  (échantillonnage et plein) sans double comptage, et la **détection des arbres ajoutés tardivement** ;
- **F2 (à suivre)** : l'**orchestrateur** qui lit une campagne en base (arbres, détails de mesure, mesures supplémentaires,
  essences confirmées, placettes, surfaces, protocole de campagne, profil d'écorce, choix de méthodes, rattachements) et appelle
  les moteurs, avec le tableau des correspondances revérifié et un test de bout en bout ; enregistrement des exécutions.

## 2. F1 — contenu

| Élément | Code | Règle |
|---|---|---|
| Rattachement placette → UG | migration **0040** : `inv.plot_management_unit_assignment` + vue `_current` | décision humaine par placette (version d'UG en vigueur de la même propriété, motif, auteur et date posés par la base) ; application à une strate = une décision par placette, placette appartenant à la strate ; `map_suggestion_shown` trace une suggestion de carte, jamais un lien automatique ; une décision en vigueur par placette ; correction = nouvelle décision ; immuable, RLS forcée, audit, garde de portée |
| Volumes par UG | `@foret/cubage` `units.ts` : `unitVolumes` | **échantillonnage** : volume à l'hectare = estimateur du protocole (celui de 4C, réutilisé) sur les seules placettes de l'UG ; nombre de placettes restitué ; erreur-type non calculable sous deux placettes (signalé) ; volume **total** = à l'hectare × surface **validée** par François, sinon non évaluable. **Plein** : somme des arbres de l'UG, aucune valeur à l'hectare. **Partiel** : volume des arbres cubés seulement, ni à l'hectare ni total. Placette rattachée deux fois, décision absente, arbre sans placette, surface validée invalide, autre inventaire : refus. Placettes sans UG listées, jamais réparties |
| Arbres ajoutés tardivement | `@foret/caliper-inventory` `campaign.ts` : `lateAddedTrees` | arbre enregistré à partir de l'entrée en vigueur d'une version de protocole plus récente que celle de son relevé : signalé (jamais supprimé ni déplacé) ; protocole du relevé inconnu ou horodatage illisible : indéterminé, jamais supposé régulier ; horodatages ISO 8601 ou au format de PostgreSQL, avec fuseau |

Aucun seuil (nombre minimal de placettes) n'est inventé : seule la limite statistique de l'erreur-type (au moins deux
placettes) est signalée. Aucune surface n'est supposée.

## 3. Fichiers

| Fichier | Nature |
|---|---|
| `packages/db/migrations/0040_plot_management_unit_assignment.sql` | **nouvelle** migration (aucune ancienne modifiée ; `inv.plot`, `inv.tree_measurement` inchangées) |
| `packages/db/test/step5d_d2c_lotf_plot_unit_assignment.test.sql` | tests SQL LFS-00 à LFS-05 (20 contrôles) |
| `packages/db/scripts/selftest-lotf-mutations.sh` | auto-contrôle par mutations de la base (9 mutations) |
| `packages/cubage/src/units.ts`, `index.ts` | volumes par UG |
| `packages/caliper-inventory/src/campaign.ts` | `lateAddedTrees` (ajout en fin de fichier ; règles du lot C inchangées) |
| `packages/cubage/test/lotf.test.ts`, `packages/caliper-inventory/test/lotf.test.ts` | tests LF-01 à LF-05, LFP-01 à LFP-03 |
| `tooling/inventory/selftest-lotf-engine-mutations.sh` | auto-contrôle par mutations des moteurs (13 mutations) |
| `packages/db/scripts/selftest-{d2b1,d2c,lotc,lotd,lotg1}-mutations.sh` | préalable : exclusion de 0040 |
| `tooling/pedo/slope-entry-e2e.sh` | PE21 : 51 migrations |
| `docker/runner/run-db-tests.sh` | ajout des deux auto-contrôles du lot F |

## 4. Tests

| Groupe | Contenu |
|---|---|
| LF-01 → LF-05 | estimateur restreint aux placettes de l'UG, total seulement si surface validée ; total partiel ; double comptage et placettes sans UG ; refus ; inventaire en plein |
| LFP-01 → LFP-03 | arbre tardif signalé ; instant d'entrée en vigueur ; format PostgreSQL ; situations indéterminées |
| LFS-00 → LFS-05 (20) | structure, RLS, immuabilité, empreinte de `inv.plot` et `inv.tree_measurement` inchangée ; décisions par placette et par strate ; refus (double décision, strate, base, UG d'une autre propriété, motif, campagne) ; corrections ; cloisonnement ; non-régression |
| Mutations base (9), moteurs (13) | chaque garde ou règle retirée → au moins un test en échec |

## 5. Limites

- L'orchestrateur base → moteurs et la surface d'UG validée sont livrés en F2 (§ 7).
- R-08 reste ouverte. Le module flore reste très loin d'être terminé.

## 6. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lotf-docker-2026-12-07/` (conteneur lancé par l'assistant, PAS la validation Docker
de François) : run-4d base **1972/1972**, lot F **9/9** (base) et **13/13** (moteurs), tous les autres auto-contrôles PASS, PE21
(51 migrations), Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires
**436/436**. Validation Docker par François : à lancer.

## 7. F2 — orchestrateur base → moteurs (2026-12-07, branche `feat/d2c-orchestrateur`)

### 7.1 Contenu

| Élément | Code | Règle |
|---|---|---|
| Surface d'UG validée | migration **0041** : `inv.management_unit_area_validation` + vue `_current` | acte humain par version d'UG en vigueur : surface déclarée de la version (valeur identique exigée) ou autre surface avec sa source écrite ; motif, auteur, date posés par la base ; une validation en vigueur ; correction = nouvelle validation ; immuable, RLS forcée, audit |
| Export d'une campagne | `tooling/inventory/export-cubage-campaign.sql` | lecture par le chemin applicatif (foret_app, RLS), transaction annulée, un document JSON `cubage-campaign-export/1` ; aucune valeur supposée (donnée absente = nulle) |
| Correspondance contrôlée | `@foret/cubage` `campaign-input.ts` : `buildCampaignInputs` (pur) | voir § 7.2 ; chaque correspondance non établie est un constat, la donnée reste absente |
| Orchestrateur | `tooling/inventory/run-cubage-campaign.ts` | **lecture seule** : export → correspondance → compas → cubage → restitution (total partiel) → volumes par UG → arbres tardifs ; rapport JSON et texte (trois décimales) ; rien n'est écrit en base ; estimateur **choisi** par l'utilisateur (`--estimator`), jamais déduit |
| Bout en bout | `tooling/inventory/cubage-campaign-e2e.sh` + `fixture-cubage-campaign.sql` | base jetable, migrations réelles, orchestrateur réel : 10 contrôles |

### 7.2 Tableau des correspondances base → moteurs (revérifié pour F2)

| Moteur | Base | Règle |
|---|---|---|
| Protocole | `inv.campaign_protocol_version_current` (sinon protocole principal de la campagne, sinon protocole unique des relevés actifs) | relevés sous plusieurs protocoles : plan « autre » (`REVISIONS_UNDER_SEVERAL_PROTOCOLS`) |
| Plan d'échantillonnage | `ref.inventory_protocol_version.sampling_method` | `full_census` → plein ; `fixed_area_plot` → placettes ; autre → non implémenté |
| Base de surface | `slope_correction` du protocole | `horizontal_distances_measured` ou `projected_area_cosine` → horizontale ; `none`, `excel_radius_plus_slope_pct`, `unknown` → inconnue (« à préciser », décision du 2026-12-07) |
| Surface parcourue (plein) | somme des `area_entered_ha` des relevés actifs | une seule manquante → inconnue |
| Placettes | `inv.plot_active_revision` (`area_entered_ha`) | — |
| Estimateur | `ref.estimator_definition` choisi (`--estimator`) | jamais déduit (`ESTIMATOR_NOT_CHOSEN`) |
| Seuil | `ref.measurement_profile_threshold` du profil de campagne | diamètre seulement, converti par `ref.unit` en rationnel exact ; opérateur GTE ou GT ; circonférence : non convertie (constat) |
| Hauteur nominale | profil (`nominal_height_status` DECLARED) | convertie en m (130 cm → 1,3 m exactement) |
| Arbre, diamètre | `inv.tree_measurement.dbh_cm` | mesuré ; absent → aucun diamètre |
| Hauteur de mesure | `inv.tree_measurement_detail.height_status` ; sinon `dbh_measure_height_m` | non notée → **inconnue** (diamètre inutilisable, constat `MEASUREMENT_HEIGHT_NOT_RECORDED`) |
| Essence | interprétation **confirmée** du libellé | non confirmée → libellé brut (essence inconnue, constat) |
| Arbre limite | `inv.tree_borderline_decision` en vigueur | — |
| Mesures supplémentaires | `inv.tree_supplementary_measurement_current` | converties par `ref.unit` (découpe en m, diamètre de découpe en cm, DMM en cm/m) |
| Exceptions de hauteur | `ref.measurement_exception_rule_set` du protocole de campagne | — |
| Profil d'écorce | `inv.campaign_bark_choice_current` | absent → aucun |
| Méthodes, qualifications, arrondis | `ref.volume_method_version` (choisies), `ref.volume_method_qualification`, `ref.volume_method_rounding` | entrées snake_case → camelCase (`cut`, `reference_height_m`, `per_unit`, `accepted_provenance`) |
| Choix, volumes saisis | `inv.volume_method_assignment_current`, `inv.volume_manual_entry` en vigueur | — |
| Rattachements, surfaces d'UG | `inv.plot_management_unit_assignment_current` (0040), `inv.management_unit_area_validation_current` (0041) | — |
| Arbres tardifs | date d'insertion de l'arbre (journal d'audit, lisible par un gestionnaire) ; `decided_at` des versions de protocole de campagne | journal illisible → indéterminé |
| Classes, diamètre représentatif, territoire | — | non repris en F2 (restitution par classe et territoire : lots ultérieurs) |

### 7.3 Constat à arbitrer (soumis à François)

Le schéma contient depuis l'étape 3 (migration 0011) des **groupes d'affectation** `inv.assignment_group` /
`inv.assignment_target` : hypothèses (candidates, ambiguës, confirmées) d'appartenance d'une placette ou d'une strate à une
parcelle, une UG ou un peuplement déclaré, souvent déduites à l'import (fiches Combes). Le tableau des correspondances du lot A
les avait omis. Le lien de 0040 (R-05) n'en tient pas compte : il vise une **version** d'UG et une **décision par placette**.
Proposition (non appliquée) : 0040 reste la référence pour les volumes ; les groupes confirmés de 0011 sont **présentés comme
suggestions** (comme la carte), et toute divergence est signalée.

### 7.4 Tests et résultats

| Groupe | Contenu |
|---|---|
| LF2-01 → LF2-08 | pente, surface parcourue, seuil et hauteur nominale (conversions exactes), essence et hauteur jamais supposées, mesures supplémentaires converties, fiche de méthode, estimateur et protocoles mélangés, chaîne complète |
| LF2S-00 → LF2S-04 (16) | structure ; validation de la surface déclarée ou d'une autre surface sourcée ; refus ; corrections ; cloisonnement |
| CC-01 → CC-10 (bout en bout) | calcul complet sur une base jetable ; volumes par UG (17 m³/ha et 170 m³ ; 26 m³/ha, total non évaluable) ; arbre tardif détecté ; simulation expérimentale jamais de référence ; sans estimateur ; autre organisation ; lecture seule |
| Mutations | correspondance 11/11 ; base 8/8 |

Contrôles locaux : `evidence/local-5d-d2c-lotf2-docker-2026-12-07/` (PAS la validation Docker de François) : base **1988/1988**,
F2 **8/8** et **11/11**, bout en bout **10/10**, Combes **26/26**, 5B 290/290, empreintes figées **12/12**, 5D-A PASS, tsc 0 erreur, unitaires
**444/444** ; un premier run-4d (garde d'ordre des migrations, nom de colonne) est conservé et expliqué.

Validation Docker de François (F1 et F2) : **exécutée le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-lotsf-h-g2-2026-12-08/`).
