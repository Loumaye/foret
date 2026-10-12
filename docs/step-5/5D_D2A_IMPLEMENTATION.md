# 5D-D2a — Observations de peuplement : implémentation

Date : 2026-10-07. Migration : `packages/db/migrations/0021_stand_observations.sql` (aucune migration spatiale).
Document amont : `5D_D2_PEUPLEMENT_INVENTAIRE.md` (conception B, sous conditions), `5D_D1_IMPLEMENTATION.md`, `docs/step-4/ANALYSE_FICHE_INVENTAIRE.md`.

## A. Statut

**5D-D2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT.**

- Statut précédent (2026-10-07, avant validation Docker) : PARTIEL — validé localement (PostgreSQL 16.15 sans PostGIS), validation Docker en attente.
- Validation Docker exécutée par l'utilisateur le 2026-10-07 (`run-4d`, `run-5b`, `run-5c`, `run-5da`) depuis le dépôt canonique : quatre runners PASS (§ 0).
- Aucune validation juridique.

## 0. Validation Docker (exécutée par l'utilisateur, consignée le 2026-10-07)

Sources de preuve, distinguées :
- **Résultat rapporté par l'utilisateur** (sortie console des runners, non archivée en fichier) : `evidence/docker-5d-d2a-2026-10-07/USER_EXECUTED_DOCKER_VALIDATION.md`.
- **Sorties brutes archivées** : fichiers de résultats écrits par les runners Docker dans le dépôt (recopie automatique `copy_back`), copiés sans modification dans `evidence/docker-5d-d2a-2026-10-07/docker-runner-artifacts/` (serveur PostgreSQL 16.4 Debian, PostGIS 3.4.3).

| Runner | Résultat rapporté par l'utilisateur | Corroboration par sortie brute archivée |
|---|---|---|
| `run-4d` | PASS : ordre des migrations OK (31 fichiers) ; `0021_stand_observations.sql` APPLIED ; seconde passe idempotente ; base 856/856 ; spatial 21/21 ; search_path PostGIS 18/18 ; positions placettes 7/7 ; spatial D1b 26/26 ; auto-contrôle D1 10/10 ; auto-contrôle D2a 12/12 ; Combes 26/26 ; harnais 4/4 | `migrations.log` (0021 APPLIED puis « déjà appliquée ») ; `db-checks.jsonl` 856 contrôles, 856 PASS, dont D2A 102 + E2E 3 = 105, UV-S 26, SR 18, SP 7 ; `db-tests.status` COMPLETED ; `spatial-tests.status` EXECUTED ; `d1-mutation-selftest.txt` 10/10 ; `d2a-mutation-selftest.txt` 12/12 ; `e2e/status.json` 26/26 PASS (PostGIS 3.4.3) ; `e2e/selftest.jsonl`. Le décompte 21/21 et l'ordre « 31 fichiers » ne figurent que dans la console (non archivée) : rapportés. |
| `run-5b` | PASS : 290/290 ; BLOCKED 2 ; INFO 20 ; auto-contrôle 13/13 | `5b/status.json`, `5b/checks-5b.txt` (B16, B34 BLOCKED), `5b/selftest-5b.jsonl` |
| `run-5c` | PASS : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; BLOCKED 0 ; INFO 0 ; empreintes figées 12/12 | `5c/status.json`, `5c/summary.txt`, `5c/frozen-5c.txt` — écrits par l'exécution de run-5c **enchaînée par run-5da** (11:03 UTC), qui a recouvert les fichiers du run-5c autonome ; le résultat du run-5c autonome est donc rapporté |
| `run-5da` | PASS : run-5c PASS ; 5D-A1 10/10 ; inventaire 12/12 ; auto-contrôle 23/23 ; empreintes figées 12/12 | `5da/status.json`, `5da/summary.txt`, `5da/checks-5da.txt`, `5da/frozen-after-5da.txt`, `5da/run-5c-status.json` |

Les 2 BLOCKED de 5B (B16 relations SER ↔ communes, B34 appartenance des communes à la SER G23) sont préexistants et documentés depuis 5B : faute de couche géographique SER officielle. Ils ne sont pas causés par D2a.

Remarque : `docs/phase-a/results/migration-order.txt` (« 22 fichiers ») est écrit par `tooling/phase-a-run-all.sh`, non par `run-4d` ; c'est un fichier historique sans rapport avec cette validation, il n'est ni archivé ni utilisé.

## B. Périmètre

**Inclus.** Description observée et datée d'un peuplement :
- état de peuplement ;
- composition ;
- régénération ;
- sanitaire ;
- qualité ;
- stabilité observée et observations typées ;
- sous-étage ;
- bois mort ;
- arbres d'avenir (événements historisés) ;
- note brute et provenance.

Chaque état est rattaché obligatoirement à une **version** d'UG. Une révision de visite terrain est obligatoire pour une observation de terrain.

**Exclus (non créés).**
- Diagnostic de peuplement (D3).
- Recommandations, décisions sylvicoles, scénarios, travaux.
- Métriques dépendant de D-10.
- 5D-C / C1, B1, D2b, 5D-E.

Aucune table, colonne ou vue de diagnostic ou de recommandation n'existe. C'est vérifié par D2A-00d, D2A-00e, D2A-13g et E2E-03.

## C. Documents relus

- `5D_D2_PEUPLEMENT_INVENTAIRE.md` et `conception/5D_D2_stand_inventory_model.json`.
- `5D_D1_IMPLEMENTATION.md` (patrons D1b).
- `docs/step-5/STATUS.md`.
- `docs/step-4/ANALYSE_FICHE_INVENTAIRE.md`.
- Migrations 0005, 0010–0013 et 0020/0020s.
- Harnais `packages/db/test/harness.sql`, tests D1b et `rls_audit`.
- `scripts/test-db.sh`, `scripts/selftest-d1-mutations.sh` et `tooling/check-migration-order.ts`.

## D. Audit de `inv.*` et classement

| Concept | Existant | Classement |
|---|---|---|
| Campagne, placette, révision de placette | `inv.inventory_campaign`, `plot`, `plot_revision` | REUSE_EXISTING (FK optionnelle `stand_state.inventory_campaign_id`) |
| Comptage par classes, mesure d'arbre | `inv.tally`, `inv.tree_measurement` | REUSE_EXISTING (FK `crop_tree_event.tree_measurement_id`) ; **non étendu** |
| Valeurs historiques (1 989) | `inv.historical_value` | REUSE_EXISTING, inchangé (D2A-25) |
| Rattachement placette / strate / visite → version d'UG | `inv.assignment_group/target` (D1b) | REUSE_EXISTING, aucune redistribution (D2A-18) |
| Calculs, NOT_COMPUTABLE | `inv.computation_run/result` (4C) | REUSE_EXISTING ; NOT_COMPUTABLE n'est pas un statut d'observation (D2A-16d) |
| Protocole | `ref.inventory_protocol_version` | REUSE_EXISTING ; **non étendu** (empreinte `content_hash` versionnée) |
| Libellé d'essence tel qu'écrit | `inv.species_label`, `ref.species` | REUSE_EXISTING (FK optionnelles) |
| Pièces jointes, photos | `core.attachment`, `core.attachment_link` | REUSE_EXISTING ; `core.check_attachment_link_org()` **étendue** (additive) |
| Unités | `ref.unit` | REUSE_EXISTING |
| État de peuplement daté | — | NEW_TABLE_REQUIRED : `inv.stand_state` |
| Composition | — | NEW_TABLE_REQUIRED : `inv.stand_composition_entry` |
| Régénération | — | NEW_TABLE_REQUIRED : `inv.stand_regeneration_observation` |
| Sanitaire | — | NEW_TABLE_REQUIRED : `inv.stand_health_observation` |
| Qualité | — | NEW_TABLE_REQUIRED : `inv.stand_quality_observation` |
| Stabilité observée, sous-étage, trouées, autres | — | NEW_TABLE_REQUIRED : `inv.stand_observation` (typée) |
| Bois mort | — | NEW_TABLE_REQUIRED : `inv.stand_deadwood_observation` |
| Arbres d'avenir | — | NEW_TABLE_REQUIRED : `inv.crop_tree_event` |
| Circonférence, hauteur de mesure par protocole, identité d'arbre permanente | — | NOT_IN_D2A → D2b (PENDING_PROTOCOL_DECISION ; D-24) |
| Diagnostic, métriques D-10 | — | NOT_IN_D2A → D3 / D2b |

**Tables étendues : aucune.** `core.check_attachment_link_org()` est la seule fonction remplacée. Elle reproduit à l'identique les trois cas D1b et ajoute les huit types D2a. La non-régression est vérifiée par D2A-23e et D2A-23f.

## E. Migration `0021_stand_observations.sql`

- Identifiant enregistré dans `meta.schema_migration` : `0021_stand_observations.sql`.
- Structure : `SET ROLE foret_owner`, puis huit tables, deux fonctions de trigger communes, une fonction de validation, une boucle de triggers / RLS / droits, trois vues `security_invoker` et le remplacement de `core.check_attachment_link_org()`.
- Contrôles :
  - `tooling/check-migration-order.ts` : OK (31 fichiers) ;
  - seconde passe : `0021_stand_observations.sql (déjà appliquée)`.
- Aucun fichier `0021s_` : D2a n'introduit aucune géométrie. Aucune migration spatiale artificielle n'a été créée.
- Énumérations en `CHECK` texte, comme dans le reste du dépôt.
- Commentaires SQL sur les colonnes sensibles : provenance, normalisation, validation, identité d'arbre et notes brutes.

## F. `inv.stand_state`

**Rattachements**
- `management_unit_version_id NOT NULL` via la FK composite `(management_unit_version_id, property_id)` → `core.management_unit_version (id, property_id)`. Il n'existe pas de colonne `management_unit_id` (D2A-02c).
- `field_visit_id` et `field_visit_revision_id`, avec la FK `(field_visit_revision_id, field_visit_id)` → `core.field_visit_revision (id, visit_id)`.
- `inventory_campaign_id`, avec la FK `(inventory_campaign_id, property_id)`.

**Provenance**
- `source_kind` : FIELD_OBSERVATION, HISTORICAL_IMPORT, DOCUMENTARY, USER_DECLARED, DERIVED_FROM_EXISTING_RECORD, OTHER.
- `source_attachment_id`, `source_locator`, `source_record_ref` (jsonb).
- Contrôles :
  - terrain ⇒ révision de visite ;
  - révision ⇒ visite ;
  - import ⇒ localisation ;
  - document ⇒ pièce ou localisation ;
  - dérivé ⇒ référence d'enregistrement.

**Dates**
- `observed_on`, `period_start` / `period_end`, `date_as_written` (« 2015 » n'est pas converti en date).
- Au moins un ancrage temporel est obligatoire (`stand_state_dated`).

**Descripteurs**
- Origine, traitement, structure et stade : chacun en `*_as_written` et `*_normalized`.
- La normalisation est optionnelle et exige `normalization_vocabulary` au format `code@version` (D-9 ouverte ; D2A-31 et D2A-31b).

**Âge**
- `age_status` : KNOWN, ESTIMATED, RANGE, UNKNOWN, NOT_ASSESSED.
- ESTIMATED exige une méthode. RANGE exige min ≤ max. UNKNOWN et NOT_ASSESSED excluent toute valeur (D2A-30 à D2A-30c).

**Autres champs**
- `heterogeneity_as_written`, `notes_raw` (texte brut conservé à l'identique, D2A-24), `operator_as_written`, `confidence`.

**Validation**
- `validation_status` : UNREVIEWED ou HUMAN_VALIDATED. Pour l'application, le validateur et la date sont posés par la base (`inv.stamp_stand_validation`).
- Un validateur déclaré par le client est remplacé. HUMAN_VALIDATED est impossible sans validateur (D2A-20b à D2A-20d).
- Aucun compte vérificateur n'est créé, et aucune validation humaine n'est simulée.

## G. Composition — `inv.stand_composition_entry`

- `species_label_as_written NOT NULL` (non vide).
- `species_label_id` optionnel. Un trigger vérifie qu'il correspond bien au libellé tel qu'écrit.
- `forestry_species_code` → `ref.species(stable_code)`.
- Taxon canonique `TAXREF` + version + identifiant, tout ou rien (D2A-07d). Aucun rattachement TAXREF n'est imposé ni validé.
- `role` : MAIN, SECONDARY, SCATTERED, UNDERSTOREY, REGENERATION, OTHER, UNKNOWN.
- `value_status` : VALUE, NOT_MEASURED, UNKNOWN. Un statut VALUE exige une valeur, et réciproquement.
- Toute valeur exige les quatre éléments suivants :
  - `proportion_basis` (STEM_COUNT, BASAL_AREA, VOLUME, CANOPY_COVER, VISUAL_ESTIMATE, OTHER) ;
  - une unité (`pct` ou `ratio`, → `ref.unit`) ;
  - une méthode ;
  - une plage valide (≤ 100 % ou ≤ 1).
- Une proportion sans base est refusée (D2A-08).
- La vue `inv.stand_composition_by_basis` additionne **par état, base et unité** : deux bases ne sont jamais fusionnées (D2A-09 / 09b).

## H. Régénération — `inv.stand_regeneration_observation`

- Essence : mêmes colonnes que la composition.
- `origin` : SEED, SPROUT, PLANTED, MIXED, UNKNOWN.
- Hauteurs : `height_class_as_written`, `height_min_m` ≤ `height_max_m`.
- Densité :
  - `density_status` : VALUE, NOT_MEASURED, UNKNOWN ;
  - `density_value ≥ 0` ;
  - `density_unit` : `stems_ha`, `stems_m2` ou `count` ;
  - `density_nature` : MEASURED, COUNTED, ESTIMATED, DECLARED ;
  - `density_method`.
- Une densité chiffrée exige une unité, une nature et une méthode (D2A-10, 10b, 10c).
- Champs tels qu'écrits : répartition, qualité, dégâts.
- Recouvrement : `cover_pct` (0–100) exige `cover_method`.

## I. Sanitaire — `inv.stand_health_observation`

- `scope` : TREE, PLOT, PATCH, STAND.
- `symptom_as_written NOT NULL`.
- `agent_status` : AS_WRITTEN, SUSPECTED, UNKNOWN.
  - UNKNOWN ⇔ `agent_as_written` NULL.
  - Le code d'agent canonique est interdit si l'agent est inconnu : un agent n'est jamais inventé (D2A-11, 11b, 11c).
- `severity_as_written`.
- Proportion touchée : statut, valeur, unité et base (mêmes règles que la composition).
- `mortality_observed`, `vigor_as_written`, `method`.

## J. Qualité — `inv.stand_quality_observation`

- Table distincte du sanitaire, sans colonne croisée dans un sens ni dans l'autre (D2A-12).
- `scope` : TREE, PLOT, SPECIES, STAND.
- `quality_value_as_written NOT NULL`, `defects_as_written`, `pruned_height_m`, `method`.
- `normalized_value` exige `quality_scale_ref` (D2A-12b). **DA-13 reste ouverte** : aucune échelle n'est imposée.

## K. Stabilité observée, observations typées, sous-étage — `inv.stand_observation`

Ce n'est pas un EAV : le type est fermé et les colonnes sont typées.

- `observation_type` : SLENDERNESS, WINDTHROW, UPROOTING, LEAN, ROOTING_STABILITY, UNDERSTOREY, GAP, OTHER. Le texte `other_type_as_written` est requis si et seulement si le type est OTHER.
- `value_status` : VALUE, CLASS_AS_WRITTEN, NOT_MEASURED, UNKNOWN.
- Valeur : `value_numeric` + `value_unit` (→ `ref.unit`) + méthode, ou `value_class_as_written`.
- **Aucun jugement STABLE / INSTABLE.**
  - Les types STABLE et UNSTABLE n'existent pas (D2A-13c).
  - La contrainte `stand_observation_no_judgement` refuse « stable », « instable » et « unstable » comme classe (D2A-13b).
- Sous-étage :
  - `presence`, `height_class_as_written` et `dominant_labels_as_written text[]` sont réservés au type UNDERSTOREY (D2A-13e, 13f) ;
  - c'est une observation structurelle, **pas un relevé botanique B1** : aucun taxon ni coefficient d'abondance-dominance.

## L. Bois mort — `inv.stand_deadwood_observation`

- `position` : STANDING, DOWNED, UNKNOWN.
- Diamètre : `diameter_cm` ou `diameter_class_as_written`.
- `count_value ≥ 0`.
- Volume : `volume_value` + `volume_unit` (`m3` ou `m3_ha`) + `volume_nature` (MEASURED, ESTIMATED, DECLARED).
- Décomposition telle qu'écrite + `decomposition_scale_ref`.
- `method NOT NULL`.
- Une mesure absente reste NULL, jamais 0 (D2A-14). Un 0 compté est conservé (D2A-15b).

## M. Arbres d'avenir — `inv.crop_tree_event`

- `tree_ref_as_written NOT NULL`.
- `event_status` : CANDIDATE, SELECTED, REMOVED_FROM_SELECTION, OBSERVED_EXISTING, OTHER. OTHER exige un motif.
- `event_on`, `marking_as_written`.
- `basis` : written_on_sheet, document, import, human_decision.
  - Pour une décision humaine, l'auteur et la date sont posés par la base (`core.stamp_recorded`, patron D1b) et ne sont jamais déclarés par le client (D2A-20).
- Historique en ajout seul : chaque changement de statut est un nouvel événement, jamais une mise à jour (D2A-19, 19b).
- `tree_measurement_id` est optionnel ; la même propriété est vérifiée par trigger.

## N. Mesure individuelle, identité d'arbre, diamètre / circonférence

- `inv.tree_measurement` **n'est pas modifiée** (structure 4B figée ; empreintes Combes).
  - Pas de colonne de circonférence : D-24 est ouverte.
  - Pas de hauteur de mesure inventée : il n'y a aucun 1,30 m universel, et `dbh_measure_height_m` reste nullable.
- `crop_tree_event.tree_identity_ref` est préparée mais jamais imposée ni déduite (D2A-19c). L'identité permanente entre campagnes reste une décision ouverte.
- Les 2 702 tiges comptées par classes restent des comptages. Aucun faux arbre individuel n'est créé.
- Report à D2b avec le statut PENDING_PROTOCOL_DECISION.

## O. Rattachements et pièces jointes réutilisés

- `inv.assignment_group/target` (D1b) est réutilisé sans modification. Aucune affectation n'est créée ni redistribuée par D2a (D2A-18).
- `core.attachment_link` est réutilisé ; **aucune table photo**.
- Entités acceptées : `stand_state`, `stand_composition_entry`, `stand_regeneration_observation`, `stand_health_observation`, `stand_quality_observation`, `stand_observation`, `stand_deadwood_observation`, `crop_tree_event`.
- Pour ces entités, l'objet cité doit exister dans l'organisation du lien (23503), et la pièce doit appartenir à l'organisation (42501) (D2A-23 à 23d).
- `stand_state.source_attachment_id` doit appartenir à la même organisation (D2A-05c).

## P. Versions d'UG, visites et contrôle temporel

- La version d'UG est obligatoire (D2A-02). Une UG sans version est refusée (D2A-02b).
- Pour une observation de terrain, la révision de visite est obligatoire (D2A-03), et la visite doit correspondre à la révision (D2A-03b, 03c).
- Pour une observation documentaire, la visite n'est pas requise (D2A-04).
- Après une subdivision (1 → 2), les états restent sur l'ancienne version, close et conservée (D2A-17). Aucune redistribution automatique vers les nouvelles versions (D2A-18).
- La vue `inv.stand_state_temporal_check` calcule la date effective (date observée, sinon date de la révision, sinon début de période). Statuts : IN_VALIDITY, OUTSIDE_VALIDITY, VERSION_START_UNKNOWN, DATE_UNKNOWN.
  - C'est un **signalement**, pas un refus : un état daté après la clôture reste sur sa version (D2A-18b, 18c).
- Coexistence de plusieurs états successifs pour une même version : par exemple deux visites (D2A-29), ou 2026 et 2031.

## Q. Corrections, immuabilité, audit

**Immuabilité**
- Les huit tables sont en ajout seul : `GRANT SELECT, INSERT` à `foret_app`, sans UPDATE ni DELETE.
- La garde `inv.guard_stand_record()` refuse toute suppression et toute modification, y compris pour le propriétaire (D2A-27 à 27e) :
  - pas de modification silencieuse ;
  - pas de changement d'organisation ;
  - pas de réouverture.
- Seule exception : la clôture par correction (`superseded_at` NULL → valeur, signalée par la base).

**Correction de saisie**
- Une correction est un **nouvel enregistrement**, avec `supersedes_id` et un motif obligatoire. Ce n'est pas une nouvelle campagne.
- L'ancien enregistrement est clos par la base et reste consultable (D2A-26, 26f).
- Règles :
  - chaîne linéaire (D2A-26b) ;
  - motif obligatoire (26c) ;
  - `superseded_at` client refusé (26d) ;
  - une observation corrigée reste dans le même état (26e) ;
  - une observation ne peut pas être rattachée à un état remplacé (D2A-28).
- Une nouvelle observation de terrain est un nouvel état. L'ancien reste actif : c'est un historique, pas une correction.

**Audit**
- `audit.capture()` sur les huit tables, insertions et clôtures comprises (D2A-32).

## R. Provenance, unités, 0 / NULL / UNKNOWN / NOT_MEASURED / NOT_COMPUTABLE

- Toute valeur `*_as_written` est conservée. Les normalisations sont optionnelles et versionnées.
- Les unités sont explicites (`ref.unit`) : `pct`, `ratio`, `stems_ha`, `stems_m2`, `count`, `m3`, `m3_ha`, ainsi que l'unité de l'observation typée.
- **0** est une vraie valeur, conservée (D2A-15, 15b).
- **UNKNOWN** et **NOT_MEASURED** sont des statuts sans valeur. UNKNOWN avec 0 est refusé (D2A-16). VALUE sans valeur est refusé (D2A-16b). Les deux statuts restent distincts (16c).
- **NULL** signifie « non renseigné » ; une mesure absente n'est jamais remplacée par 0.
- **NOT_COMPUTABLE** reste réservé au moteur 4C (`inv.computation_result`) et n'apparaît dans aucune contrainte D2a (D2A-16d).

## S. RLS et même organisation

**RLS**
- RLS activée et forcée sur les huit tables.
- Cinq politiques identiques à D1b : tenant_read, tenant_insert, tenant_update, tenant_delete, owner_all (D2A-00b).

**Même organisation, garantie par**
- Les FK composites via `property_id`, puisque la propriété détermine l'organisation : `(property_id, organization_id)` → `core.property`, ainsi que les FK version d'UG, visite, campagne et état parent.
- Les contrôles par trigger : pièce source, mesure d'arbre, libellé, lien de pièce.

**Tests**
- D2A-05 à 05d, 06, 21, 21b, 22 à 22d, 23b, 23c.

## T. Tests SQL — `packages/db/test/step5d_d2a_stand_observations.test.sql`

**Principe d'exécution**
- Le fichier s'exécute dans une seule transaction annulée (ROLLBACK), ce qui ne laisse aucune ligne (D2A-33).
- Les tests D1b, dont UV60a (tables vides dans le gabarit de l'auto-contrôle D1), restent ainsi indépendants.
- Les données sont synthétiques (préfixe `d2a…`). Organisations témoins A et B du harnais RLS.

**Résultats**
- **105 contrôles, 105 PASS localement**, dont 56 négatifs (erreur SQLSTATE attendue).
- Suite base complète (`test-db.sh`) : **780/780 PASS**, soit 675 avant D2a + 105.

**Corrections apportées pendant l'implémentation, à relire**
1. **Défaut réel détecté par D2A-20b.** La pose du validateur avait d'abord été placée dans la fonction `SECURITY DEFINER`, où `current_user` vaut le propriétaire : le contrôle était donc inopérant et le validateur déclaré par le client était conservé. Elle a été déplacée dans `inv.stamp_stand_validation()` (sans SECURITY DEFINER, trigger `stand_state_a_validation`). La migration n'avait été appliquée que sur une base locale jetable ; elle est corrigée avant tout dépôt.
2. **Tests corrigés et non affaiblis.** Plusieurs assertions vérifiaient, dans la même instruction `WITH … INSERT`, des lignes que PostgreSQL ne rend pas visibles à l'instantané de cette instruction : l'insertion a été séparée de la vérification. Deux valeurs attendues étaient fausses :
   - 19 colonnes pour `inv.assignment_group` ;
   - 8 états sur la version close.
   Un statut attendu a été précisé : DATE_UNKNOWN pour un état documentaire daté « 2015 ».

| Id | Type | Contrôle | Résultat local |
|---|---|---|---|
| D2A-00a | valeur | Migration : aucune ligne dans les huit tables D2a | PASS |
| D2A-00b | valeur | RLS forcée, 5 politiques, audit, garde, ajout seul (SELECT, INSERT) pour foret_app sur les 8 tables | PASS |
| D2A-00c | valeur | Lectures en security_invoker (3 vues) | PASS |
| D2A-00d | valeur | Aucune table concurrente : pas de table photo, de métrique, de diagnostic ou de recommandation créée | PASS |
| D2A-00e | valeur | Aucune colonne de diagnostic, recommandation ou décision dans les tables D2a | PASS |
| D2A-00f | valeur | Tables inv.* et D1b existantes : structure inchangée (colonnes de tree_measurement, assignment_*, plot_revision) | PASS |
| D2A-01 | valeur | Création d'un état valide (terrain : version d'UG + visite + révision) | PASS |
| D2A-02 | négatif (erreur attendue) | Version d'UG obligatoire (NULL refusé) | PASS |
| D2A-02b | négatif (erreur attendue) | Une UG (sans version) n'est pas acceptée comme version | PASS |
| D2A-02c | valeur | Aucune colonne management_unit_id dans inv.stand_state (rattachement à la version seule) | PASS |
| D2A-03 | négatif (erreur attendue) | Terrain sans révision de visite refusé | PASS |
| D2A-03b | négatif (erreur attendue) | Révision de visite sans visite refusée | PASS |
| D2A-03c | négatif (erreur attendue) | Révision d'une autre visite refusée | PASS |
| D2A-04 | valeur | Documentaire sans visite accepté (pièce source de la même organisation) | PASS |
| D2A-04b | négatif (erreur attendue) | Import historique sans localisation (fichier, page ou cellule) refusé | PASS |
| D2A-04c | négatif (erreur attendue) | Document sans pièce ni localisation refusé | PASS |
| D2A-04d | négatif (erreur attendue) | État sans aucune date (ni date, ni période, ni date écrite, ni visite) refusé | PASS |
| D2A-05 | négatif (erreur attendue) | Même organisation : version d'UG d'une autre organisation refusée | PASS |
| D2A-05b | négatif (erreur attendue) | Même organisation : écriture dans la propriété de B refusée (RLS) | PASS |
| D2A-05c | négatif (erreur attendue) | Même organisation : pièce source d'une autre organisation refusée | PASS |
| D2A-05d | négatif (erreur attendue) | Même organisation : campagne d'une autre propriété refusée | PASS |
| D2A-06 | négatif (erreur attendue) | Même organisation : révision de visite d'une autre organisation refusée | PASS |
| D2A-07 | valeur | Composition : libellé source conservé tel qu'écrit, essence et taxon distincts | PASS |
| D2A-07b | valeur | Composition : libellé non rattaché (ni essence, ni taxon) accepté | PASS |
| D2A-07c | négatif (erreur attendue) | Composition : libellé source vide refusé | PASS |
| D2A-07d | négatif (erreur attendue) | Composition : taxon canonique incomplet (sans version) refusé | PASS |
| D2A-08 | négatif (erreur attendue) | Proportion sans base refusée | PASS |
| D2A-08b | négatif (erreur attendue) | Proportion sans unité refusée | PASS |
| D2A-08c | négatif (erreur attendue) | Proportion > 100 % refusée | PASS |
| D2A-09 | valeur | Bases différentes conservées séparément (60 % du volume ≠ 70 % des tiges ; aucune somme entre bases) | PASS |
| D2A-09b | valeur | Vue par base après insertion : deux bases distinctes (VOLUME 60, STEM_COUNT 100) | PASS |
| D2A-10 | négatif (erreur attendue) | Régénération chiffrée sans méthode refusée | PASS |
| D2A-10b | négatif (erreur attendue) | Régénération chiffrée sans nature (mesurée, comptée, estimée, déclarée) refusée | PASS |
| D2A-10c | valeur | Régénération chiffrée complète acceptée (valeur, unité, nature, méthode) | PASS |
| D2A-15 | valeur | Zéro conservé comme vraie valeur (densité 0 comptée) | PASS |
| D2A-15b | valeur | Zéro conservé (bois mort : 0 chandelle comptée) | PASS |
| D2A-16 | négatif (erreur attendue) | UNKNOWN avec une valeur 0 refusé (inconnu ≠ 0) | PASS |
| D2A-16b | négatif (erreur attendue) | VALUE sans valeur refusé (valeur ≠ inconnu) | PASS |
| D2A-16c | valeur | NOT_MEASURED et UNKNOWN acceptés sans valeur, distincts de 0 | PASS |
| D2A-16d | valeur | Statuts de non-calcul absents des observations (NOT_COMPUTABLE réservé au moteur 4C) | PASS |
| D2A-11 | valeur | Agent sanitaire inconnu accepté (NULL + UNKNOWN) | PASS |
| D2A-11b | négatif (erreur attendue) | Agent « inconnu » mais texte d'agent fourni refusé (pas d'agent inventé) | PASS |
| D2A-11c | négatif (erreur attendue) | Code d'agent canonique avec agent inconnu refusé | PASS |
| D2A-11d | valeur | Agent tel qu'écrit + proportion avec base acceptés | PASS |
| D2A-12 | valeur | Qualité indépendante du sanitaire : qualité enregistrée seule ; aucune colonne croisée | PASS |
| D2A-12b | négatif (erreur attendue) | Qualité normalisée sans échelle de référence refusée (DA-13 ouverte) | PASS |
| D2A-13 | valeur | Stabilité observée (chablis, élancement) enregistrée comme observation | PASS |
| D2A-13b | négatif (erreur attendue) | Jugement « INSTABLE » refusé comme observation (diagnostic D3) | PASS |
| D2A-13c | négatif (erreur attendue) | Type « STABLE » / « UNSTABLE » inexistant | PASS |
| D2A-13d | négatif (erreur attendue) | Valeur numérique sans unité refusée | PASS |
| D2A-13e | valeur | Sous-étage : présence, recouvrement, hauteur et libellés dominants (structure, pas un relevé B1) | PASS |
| D2A-13f | négatif (erreur attendue) | Libellés dominants réservés au sous-étage (pas de cortège sur une autre observation) | PASS |
| D2A-13g | valeur | Aucune table ni colonne de diagnostic de stabilité | PASS |
| D2A-14 | valeur | Bois mort sans volume accepté (volume NULL, jamais 0) | PASS |
| D2A-14b | négatif (erreur attendue) | Volume de bois mort sans unité ni nature refusé | PASS |
| D2A-14c | négatif (erreur attendue) | Bois mort sans méthode refusé | PASS |
| D2A-19 | valeur | Historique d'arbre d'avenir : trois événements conservés dans l'ordre | PASS |
| D2A-19b | négatif (erreur attendue) | Modifier un événement passé refusé (application) | PASS |
| D2A-19c | valeur | Identité d'arbre entre campagnes non imposée (aucune identité déduite) | PASS |
| D2A-20 | valeur | Décision humaine : auteur et date posés par la base (pas l'auteur déclaré par le client) | PASS |
| D2A-20b | valeur | HUMAN_VALIDATED : validateur et date posés par la base (pas le validateur déclaré) | PASS |
| D2A-20c | négatif (erreur attendue) | UNREVIEWED avec un validateur déclaré refusé | PASS |
| D2A-20d | négatif (erreur attendue) | Propriétaire (import) : HUMAN_VALIDATED sans validateur refusé | PASS |
| D2A-24 | valeur | Note brute conservée à l'identique (retours à la ligne, guillemets, symboles) | PASS |
| D2A-24b | négatif (erreur attendue) | Réécriture de la note brute refusée (application) | PASS |
| D2A-26 | valeur | Correction de saisie : nouvel enregistrement qui cite l'ancien ; l'ancien est clos par la base | PASS |
| D2A-26b | négatif (erreur attendue) | Seconde correction du même enregistrement refusée (chaîne linéaire) | PASS |
| D2A-26c | négatif (erreur attendue) | Correction sans motif refusée | PASS |
| D2A-26d | négatif (erreur attendue) | superseded_at fourni par le client refusé | PASS |
| D2A-26e | négatif (erreur attendue) | Correction d'une observation vers un autre état refusée | PASS |
| D2A-26f | valeur | Correction d'une observation dans le même état acceptée ; l'ancienne reste consultable, close | PASS |
| D2A-28 | négatif (erreur attendue) | Observation rattachée à un état remplacé refusée | PASS |
| D2A-29 | valeur | Nouvelle observation de terrain (autre visite) : nouvel état, l'ancien reste actif | PASS |
| D2A-30 | négatif (erreur attendue) | Âge estimé sans méthode refusé | PASS |
| D2A-30b | valeur | Âge en intervalle accepté ; âge inconnu sans valeur accepté | PASS |
| D2A-30c | négatif (erreur attendue) | Âge inconnu avec une valeur refusé | PASS |
| D2A-31 | négatif (erreur attendue) | Normalisation sans vocabulaire versionné refusée (D-9 ouverte) | PASS |
| D2A-31b | valeur | Normalisation avec vocabulaire versionné acceptée ; la valeur telle qu'écrite est conservée | PASS |
| D2A-17 | valeur | Après subdivision : les états restent sur l'ancienne version (close, conservée) | PASS |
| D2A-18 | valeur | Aucune redistribution automatique : aucun état ni observation sur les nouvelles versions | PASS |
| D2A-18b | valeur | Contrôle temporel : visite 2026 dans la validité ; année seule (« 2015 ») non convertie en date | PASS |
| D2A-18c | valeur | Contrôle temporel : un état daté après la clôture reste sur sa version et est signalé OUTSIDE_VALIDITY | PASS |
| D2A-21 | valeur | RLS : A ne lit pas les états ni les observations de B | PASS |
| D2A-22 | négatif (erreur attendue) | RLS / privilèges : A ne modifie pas un état de B | PASS |
| D2A-22b | négatif (erreur attendue) | A ne supprime pas un état de B | PASS |
| D2A-22c | négatif (erreur attendue) | A n'ajoute pas d'observation à un état de B | PASS |
| D2A-22d | négatif (erreur attendue) | A ne rattache pas une observation de son organisation à un état de B (même propriété exigée) | PASS |
| D2A-23 | valeur | Pièce jointe de la même organisation liée à un état et à une observation | PASS |
| D2A-23b | négatif (erreur attendue) | Pièce jointe liée à un état d'une autre organisation refusée | PASS |
| D2A-23c | négatif (erreur attendue) | Pièce jointe d'une autre organisation refusée | PASS |
| D2A-23d | négatif (erreur attendue) | Pièce jointe liée à une observation inexistante refusée | PASS |
| D2A-23e | valeur | Non-régression D1-17 : lien vers une version d'UG et une révision de visite toujours accepté | PASS |
| D2A-23f | négatif (erreur attendue) | Non-régression D1-17 : version d'UG d'une autre organisation toujours refusée | PASS |
| D2A-21b | valeur | RLS : B lit son état et aucun état, observation ou événement de A | PASS |
| D2A-27 | négatif (erreur attendue) | Propriétaire : modification silencieuse d'une valeur refusée | PASS |
| D2A-27b | négatif (erreur attendue) | Propriétaire : suppression d'un état refusée | PASS |
| D2A-27c | négatif (erreur attendue) | Propriétaire : changement d'organisation refusé | PASS |
| D2A-27d | négatif (erreur attendue) | Propriétaire : réouverture d'un enregistrement remplacé refusée | PASS |
| D2A-27e | négatif (erreur attendue) | Propriétaire : suppression d'un événement d'arbre d'avenir refusée | PASS |
| E2E-01 | valeur | Démonstration : état + composition (2) + régénération + sanitaire + qualité + observation sur la version TEST | PASS |
| E2E-02 | valeur | Démonstration : composition par base unique (VISUAL_ESTIMATE = 100) ; date effective de la visite dans la validité | PASS |
| E2E-03 | valeur | Démonstration : aucune donnée Combes réelle, aucun diagnostic, aucune recommandation produits (marqueur TEST partout) | PASS |
| D2A-25 | valeur | Inventaire existant inchangé (campagnes hors test, révisions, comptages, mesures, valeurs historiques, affectations, résultats) | PASS |
| D2A-32 | valeur | Audit : chaque insertion D2a et chaque clôture par correction sont journalisées | PASS |
| D2A-33 | valeur | Fichier sans effet résiduel : aucune ligne D2a ni propriété de test après ROLLBACK | PASS |

**Couverture de la liste demandée**
- D2A-01 à D2A-25 : tous présents.
- Ajouts : D2A-00a–f (structure), D2A-26–33 (corrections, immuabilité, nouvelle observation, âge, normalisation, audit, absence de résidu) et E2E-01–03.

## U. Auto-contrôle par mutations — `packages/db/scripts/selftest-d2a-mutations.sh`

- Construit sur le modèle de `selftest-d1-mutations.sh`, qui n'est pas modifié.
- Bases jetables `foret_d2a_mut_*` ; rapport dans `docs/phase-a/results/d2a-mutation-selftest.txt`.
- Il est ajouté à `docker/runner/run-db-tests.sh`, après l'auto-contrôle D1.

**Résultat local : témoin 105 contrôles, FAIL 0 ; 12/12 mutations détectées.**

| Mutation | Garde retirée | Contrôles qui la détectent |
|---|---|---|
| M01_immutability | triggers `*_guard` (8 tables) : suppression, modification silencieuse, changement d'`organization_id` | D2A-27, 27b, 27c, 27d, 27e |
| M02_field_revision | `stand_state_field_needs_revision` | D2A-03 |
| M03_cross_org_mu | FK composite version d'UG → FK simple (inter-organisation) | D2A-05 |
| M04_basis | `stand_composition_basis` | D2A-08, 08b |
| M05_rls_leak | politique SELECT permissive | D2A-21, 21b |
| M06_fake_validation_stamp | trigger `stand_state_a_validation` (faux HUMAN_VALIDATED) | D2A-20b |
| M07_validation_check | `stand_state_validation` | D2A-20c, 20d |
| M08_health_agent | `stand_health_agent`, `stand_health_canonical_agent` | D2A-11b, 11c |
| M09_attachment_org | contrôle des liens de pièces D2a court-circuité | D2A-23b, 23c, 23d |
| M10_judgement | `stand_observation_no_judgement` | D2A-13b |
| M11_unknown_zero | `stand_regeneration_density` | D2A-16, 16b |
| M12_correction_close | refus de correction d'un enregistrement déjà remplacé | D2A-26b |

Première exécution : M04 visait par erreur `stand_composition_value` et n'était pas détectée. La mutation a été corrigée pour viser la vraie garde de base (`stand_composition_basis`). Les tests n'ont pas été modifiés.

## V. E2E « Combes » — démonstration

**Données**
- Scénario `TEST — jeune futaie de Douglas` sur une version d'UG `TEST-JFD` créée dans le fichier de test et annulée en fin de fichier.
- État de terrain et composition : Douglas `pseudotsuga_menziesii` MAIN 85 %, et chêne SECONDARY 15 %, libellé non rattaché, base VISUAL_ESTIMATE.
- Observations : régénération NOT_MEASURED avec recouvrement, sanitaire à agent UNKNOWN, qualité, observation WINDTHROW.
- **Toutes les valeurs sont des valeurs de TEST.** Aucune donnée Combes réelle n'est lue ni écrite.

**Résultats**
- E2E-01 à E2E-03 PASS.
- Aucun diagnostic, aucune recommandation, aucune métrique produits.

**Non-régression Combes réelle (`tooling/e2e/combes-e2e.sh`)**
- **26/26 PASS** localement (sans PostGIS), avec deux reconstructions indépendantes.
- La référence `combes-golden.json` n'a pas été modifiée.
- Auto-contrôle du harnais : 4/4 PASS.

## W. Non-régression (locale, PostgreSQL 16 sans PostGIS)

| Suite | Résultat local |
|---|---|
| `check-migration-order.ts` | OK (31 fichiers) |
| `test-db.sh` (migrations en deux passes, base complète) | 780/780 PASS ; seconde passe : tout « déjà appliquée » |
| Auto-contrôle D1 (`selftest-d1-mutations.sh`) | PASS, 10/10 (le gabarit inclut désormais le fichier D2a, sans résidu) |
| Auto-contrôle D2a | PASS, 12/12 |
| Tests unitaires (`tooling/run-unit-tests.ts`) | 245/245 |
| Combes de bout en bout | 26/26 PASS ; harnais 4/4 |
| 5B (`tooling/corpus/run-5b.sh`, fichiers déjà présents, vérifiés contre le verrou ; aucun téléchargement) | 290/290 PASS ; 2 BLOCKED connus ; 20 INFO ; auto-contrôle 13/13 |
| 5C (via `run-5da`) | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 |
| 5D-A | 10/10 ; inventaire 12/12 (632 entrées) ; auto-contrôle 23/23 ; empreintes figées 12/12 |
| Spatial (D1b 26 tests, search_path) | NOT_EXECUTED_MISSING_POSTGIS localement ; **confirmé sous Docker** (§ 0) : spatial D1b 26/26, search_path 18/18 |

**Fichiers figés**
- Migrations 0001 à 0020s : empreinte agrégée identique sur l'appareil et dans la copie de travail (`08d6ba55…`), aucune modification.
- Données flore, TAXREF et PDF : non lus et non modifiés par ce lot. Les empreintes sont vérifiées sur l'appareil (§ X).

## X. Fichiers

**Créés**
- `packages/db/migrations/0021_stand_observations.sql`
- `packages/db/test/step5d_d2a_stand_observations.test.sql`
- `packages/db/scripts/selftest-d2a-mutations.sh`
- `docs/step-5/5D_D2A_IMPLEMENTATION.md`
- `docs/step-5/evidence/docker-5d-d2a-2026-10-07/` : README, sorties locales, sorties brutes Docker archivées (`docker-runner-artifacts/`), note `USER_EXECUTED_DOCKER_VALIDATION.md`, SHA256SUMS.

**Modifiés**
- `docker/runner/run-db-tests.sh` : deux lignes ajoutées en fin de fichier.
- `docs/step-5/STATUS.md` : section 5D-D2a seulement.

Les empreintes SHA-256 figurent dans `docs/step-5/evidence/docker-5d-d2a-2026-10-07/SHA256SUMS.txt`.

## Y. Limites et décisions ouvertes (non prises)

- **D-9** : vocabulaires de normalisation. Seule la forme `code@version` est imposée.
- **D-10a à D-10f** : décisions 4C (convention de classes, hauteur de mesure du diamètre, seuil minimal, correction de pente, campagne de hauteurs et Hdom, tarif). Aucune métrique de peuplement n'est créée ; le moteur Hdom, les classes et le tarif sont inchangés ; aucun volume n'est recalculé.
- **D-22** : niveau cépée / souche, non tranché. Aucune colonne de cépée n'est créée.
- **D-24** : grandeur mesurée (diamètre / circonférence) et règle de conversion. `inv.tree_measurement` est inchangée.
- **DA-13** : échelle de qualité.
- **Identité permanente d'arbre** : préparée, non imposée.
- **Liste finale des diagnostics** : D3.
- **D1-16** : FK simples vers `core.attachment`, lot de durcissement séparé. Non traitée ici ; la FK `source_attachment_id` est simple, mais la même organisation est vérifiée par trigger.

## Z. Commandes Docker (exécutées par l'utilisateur ; résultats au § 0) et suite

Depuis `C:\Users\franc\Desktop\Foret2\foret-5DA_A1A2\foret` :

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

Exécutées le 2026-10-07 : quatre runners PASS (§ 0).

**Suite**
- 5D-D2a est clôturé pour son périmètre technique testé sous Docker ; non validé juridiquement.
- **5D-C1 — OBSERVATION DU SOL peut maintenant être ouvert** (non commencé ici).
- 5D-D2b reste techniquement possible ensuite, mais exige des décisions métier / protocole : D-24, hauteur de mesure et circonférence, identité permanente d'arbre, D-10a à D-10f pour les métriques, D-22.
- C1, D2b, D3, B1 et 5D-E ne sont pas commencés.
