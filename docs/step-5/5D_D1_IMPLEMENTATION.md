# 5D-D1b — Implémentation : versions d'UG, successions, visite terrain, rattachements étendus

**Statut : 5D-D1b — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT.**
Schéma suivi : `5D_D1_SCHEMA_PROPOSE.md` (D1a R2). Validation technique du périmètre testé uniquement ; aucune
validation juridique. 5D-B, 5D-C, 5D-D2, moteur, mobile / hors ligne : non commencés.

## 0. Validation Docker (preuves finales, consignées le 2026-10-06)

| Chaîne Docker | Résultat |
| --- | --- |
| `run-4d` | ordre des migrations : 30 fichiers OK ; `0020_mu_versions_visits.sql` APPLIED ; `0020s_mu_versions_spatial.sql` APPLIED ; seconde passe idempotente ; contrôles base **751/751 PASS** ; tests spatiaux 5D-D1b **26/26 PASS** ; témoin D1 223 contrôles, FAIL 0 ; auto-contrôle D1 **10/10 mutations détectées** ; Combes de bout en bout **26/26 PASS** ; auto-contrôle du harnais **4/4 PASS** |
| `run-5b` | **290/290 PASS** ; BLOCKED 2 (B16, B34, déjà connus : couche géographique SER officielle absente) ; INFO 20 ; auto-contrôle **13/13 PASS** |
| `run-5c` | inventaire 863 PASS / 0 FAIL / 0 BLOCKED / 28 INFO ; auto-contrôle T2c **27/27** ; T1 **38/38**, T2a **44/44**, T2b **44/44**, T2c **52/52** PASS ; empreintes figées **12/12 PASS** ; **C51 PASS** avec les migrations postérieures à 0019 présentes (elles ne touchent pas le périmètre figé 5C) |
| `run-5da` | lots CNPF : lint 0 erreur ; inventaire 5D-A **12/12 PASS**, 632 entrées, BLOCKED 0 ; auto-contrôle inventaire **23/23** altérations détectées ; contrôles 5D-A1 **10/10 PASS** ; empreintes figées 5C après chargement **12/12 PASS** ; statut 5D-A **PASS** |

Correction avant ce passage final : UV-S01c (un Polygon Lambert-93 compatible est accepté et stocké en MultiPolygon par
le domaine `geo.multipolygon_l93`) et UV-S08 (contrôle sémantique des contraintes de position) ; aucune migration
modifiée. Les sections 7 et 8 ci-dessous décrivent les exécutions **locales** antérieures (sans PostGIS), conservées
pour l'historique.

- **D1-17 : résolue dans D1b** (organisation de l'objet cité vérifiée ; propriété non vérifiable, `core.attachment` sans `property_id`).
- **D1-16 : reste OUVERTE**, à traiter dans un lot de durcissement sécurité séparé (10 FK simples vers `core.attachment(id)`) ; non résolue par D1b.
- **Aucune version initiale automatique** créée pour les UG existantes (D1-1).
- **Aucune donnée métier Combes** créée ni transformée automatiquement par D1b (seul `purpose = 'observed_location'` par DEFAULT, backfill technique).
- **Aucune validation juridique** n'a été effectuée : validation technique du périmètre testé uniquement.

Feuille de route (rappel, rien n'est commencé) :

- le **corpus flore forestière reste MANQUANT / À CONSTITUER** ;
- **5D-B0 est obligatoire** avant toute construction sérieuse du module botanique / flore indicatrice ;
- les données de flore manquantes ne sont **jamais fabriquées** ;
- 5D-B, 5D-C, 5D-D2, moteur de recommandation, mobile / hors ligne : NON COMMENCÉS.

## 1. Fichiers

| Fichier | Nature |
| --- | --- |
| `packages/db/migrations/0020_mu_versions_visits.sql` | **créé** — migration non spatiale |
| `packages/db/migrations/0020s_mu_versions_spatial.sql` | **créé** — migration spatiale (PostGIS / `geo.*` seulement) |
| `packages/db/test/step5d_d1_mu_versions.test.sql` | **créé** — plan UV non spatial (222 contrôles), pris automatiquement par `test-db.sh` (`step[0-9]*_*.test.sql`) |
| `packages/db/test/step5d_d1_concurrency.sh` | **créé** — UV38 (deux sessions concurrentes : impossible dans un fichier SQL unique) |
| `packages/db/test/spatial_step5d_d1.test.sql` | **créé** — plan UV-S (26 contrôles), exécuté seulement avec PostGIS |
| `packages/db/scripts/selftest-d1-mutations.sh` | **créé** — auto-contrôle par mutations (UV63) sur bases jetables |
| `packages/db/scripts/test-db.sh` | **modifié** (+3 lignes) : appel de UV38 après les tests `step*` ; `spatial_step5d_d1.test.sql` dans la branche PostGIS |
| `tooling/verify-spatial.ts` | **modifié** : exige aussi UV-S 26/26 |
| `docker/runner/run-db-tests.sh` | **modifié** (+2 lignes) : lance l'auto-contrôle par mutations après `verify-spatial` |
| `tooling/corpus/rules_5c.py`, `tooling/corpus/check_5c.py` | **modifiés** (garde de dépôt 5C : périmètre figé au lieu de « aucune migration > 0019 » ; aucune règle) : voir § 9 |
| `docs/step-5/5D_D1_IMPLEMENTATION.md` | **créé** — ce document |
| `docs/step-5/STATUS.md` | **modifié** — statut D1b |

Justification des deux scripts nouveaux : UV38 exige deux connexions simultanées (un fichier psql n'en ouvre qu'une) ;
UV63 exige des bases mutées, donc jetables, distinctes de la base de test principale. Les deux s'intègrent au harnais
existant (NOTICE « CHECK {json} », `docs/phase-a/results/`) et sont rejoués par `run-4d` (via `run-db-tests.sh`).

## 2. Migrations

- **`0020`** (non spatiale) : fonctions d'immuabilité propres à `core` (D1-12), 6 tables, triggers, RLS, audit,
  extension additive de `inv.assignment_group` / `inv.assignment_target`, D1-17, lectures. Aucune ligne insérée ;
  seul effet sur l'existant : `purpose` = `'observed_location'` par DEFAULT sur les groupes existants (backfill
  technique déterministe, sans réécriture de ligne).
- **`0020s`** (spatiale) : `geom` / `geometry_status` / `geometry_note` / `geo_import_feature_id` / `area_sig_ha`
  (générée) sur les versions ; `geom geo.point_l93` sur les révisions de visite (la contrainte « aucune position sans
  PostGIS » est remplacée par `(position_status = 'unknown') = (geom IS NULL)`, patron 0011s) ; index GiST ; rapports.
  Ne dépend d'aucun objet postérieur à 0020 (`check-migration-order` : OK, 30 fichiers).
- Aucune 0009. Ordre des migrations, immuabilité et seconde passe idempotente : contrôlés par `migrate.sh`.

## 3. Tables

| Table | Rôle | Écritures après insertion |
| --- | --- | --- |
| `core.management_unit_version` | état d'une UG pendant une période ; `version_no` = état métier, `record_no` = correction | clôture unique (`core.close_mu_version`) ; `superseded_at` posé à l'insertion d'une correction |
| `core.management_unit_succession` | événement structurel (`subdivision`, `merge`, `rectification`, `recomposition`) | `superseded_at` posé à l'insertion d'une correction |
| `core.management_unit_succession_link` | source / cible (enregistrement de version) | aucune |
| `core.management_unit_succession_reason` | motifs (`reason_code` normalisé libre et / ou `reason_text`) | aucune |
| `core.field_visit` | identité minimale de la visite | aucune |
| `core.field_visit_revision` | état immuable d'une visite (chaîne `1 → 2 → 3`) | aucune |
| `inv.assignment_group` (étendue) | `field_visit_id`, `field_visit_revision_id`, `purpose` ; niveau `management_unit_version` | inchangé (`allow_only_supersede`) |
| `inv.assignment_target` (étendue) | `management_unit_version_id` | inchangé (immuable) |

Colonnes de `management_unit_version` exactement celles du schéma validé (§ 3.2) ; `validity` =
`CASE WHEN valid_from IS NULL THEN NULL ELSE daterange(valid_from, valid_to, '[)') END` (générée, stockée).

## 4. Contraintes, triggers, fonctions, vues

**Contraintes déclaratives (versions)** : FK composites propriété / organisation, UG, parcelle forestière (même
propriété) ; UNIQUE `(id, property_id)`, `(id, management_unit_id, property_id, version_no, record_no)`,
`(management_unit_id, version_no, record_no)`, `supersedes_version_id` ; index unique partiel
`management_unit_version_new_state (management_unit_id, version_no) WHERE record_no = 1` ; FK composite de correction
`management_unit_version_supersedes_fk (supersedes_version_id, management_unit_id, property_id, version_no,
supersedes_record_no)` ; CHECK `dates`, `valid_to_known` (NULL ⇔ NULL), `valid_to_after_record`, `decision`,
`justification`, `supersedes_pair`, `first_record` (record 1 ⇔ pas de correction), `record_chain` (n + 1), `not_self`,
`supersede_reason`, `superseded_after_record` ; EXCLUDE `management_unit_version_no_overlap` (même UG, `validity &&`)
`WHERE (superseded_at IS NULL AND validity IS NOT NULL) DEFERRABLE INITIALLY DEFERRED`.
**Visites** : FK composites, UNIQUE `(id, property_id)`, `(id, visit_id)`, `(id, visit_id, revision_no)`,
`(visit_id, revision_no)`, `supersedes_revision_id` ; FK composite `field_visit_revision_supersedes_fk` ; CHECK
`supersedes_pair`, `first`, `chain` (n + 1), `not_self`, `reason`, `position_described`, `position_needs_geometry`
(remplacée en 0020s). Aucun `form_ref`.
**Successions** : FK composites (dont la correction, même propriété), UNIQUE `(succession_id,
management_unit_version_id)`, CHECK `kind` (4 valeurs, pas de `other`), justification non vide, décision, motif de
correction, format du code de motif `^[a-z][a-z0-9_]*$`, motif présent (code ou texte, texte non blanc).

**Triggers** (ordre alphabétique des BEFORE : `a_stamp`, `b_before`, `c_geo_feature`) :

| Trigger | Fonction | Effet |
| --- | --- | --- |
| `*_a_stamp` (versions, successions, révisions) | `core.stamp_recorded` | `recorded_at = now()`, `recorded_by` et, pour `human_decision`, `decided_by` / `decided_at` imposés à l'application ; le propriétaire peut fournir `recorded_at` (reconstruction), jamais dans le futur |
| `management_unit_version_b_before` | `core.before_mu_version` (SECURITY DEFINER) | refuse `valid_to_recorded_at` et `superseded_at` fournis ; `valid_to_recorded_at = recorded_at` si la fin est connue ; correction : verrouille et clôt l'enregistrement corrigé **avant** l'insertion (voir § 5) |
| `management_unit_version_guard` | `core.guard_mu_version` | seules la clôture (drapeau posé par `close_mu_version`) et la pose de `superseded_at` (drapeau posé par `before_mu_version`) passent ; DELETE refusé (42501) |
| `management_unit_succession_after` / `_guard` | `core.after_mu_succession` (SECURITY DEFINER) / `core.guard_mu_succession` | correction de succession : l'ancienne est close ; rien d'autre |
| `management_unit_succession_link_before` | `core.before_mu_succession_link` | lien seulement vers une succession active et un enregistrement de version actif |
| `management_unit_succession_cardinality`, `_link_cardinality` (contrainte, différés) | `core.check_mu_succession_cardinality` | 1 → ≥ 2, ≥ 2 → 1, 1 → 1, ≥ 2 → ≥ 2 ; un état jamais source et cible |
| `management_unit_succession_link_state`, `management_unit_succession_state` (contrainte, différés) | `core.check_mu_succession_state` (SECURITY DEFINER) | **verrouille** les enregistrements de l'état (`FOR UPDATE`) puis compte les successions actives par état `(management_unit_id, version_no)` et par rôle : > 1 refusé |
| `*_immutable` (liens, motifs, visites, révisions) | `core.forbid_mutation` | UPDATE / DELETE refusés (42501) |
| `*_audit` (6 tables) | `audit.capture` | journal ; clôture et remplacement portent `app.change_reason` |
| `field_visit_stamp`, `field_visit_revision_b_before` | `core.stamp_field_visit`, `core.before_field_visit_revision` | auteur imposé ; observateur désigné membre de l'organisation |
| `management_unit_version_c_geo_feature` (0020s) | `core.check_mu_version_geo_feature` | entité SIG citée de la même organisation |

**Fonction d'écriture** : `core.close_mu_version(p_version_id, p_valid_to, p_reason)` (SECURITY DEFINER,
`search_path` figé) : organisation du contexte, écriture sur la propriété, motif non vide, date non nulle,
enregistrement actif, aucune fin déjà posée, fin > début ; pose `valid_to` et `valid_to_recorded_at = now()` ;
motif dans `app.change_reason` (restauré ensuite).

**Rattachements** : `assignment_group_check` = exactement un sujet parmi `plot_id`, `stratum_id`, `field_visit_id`
(même nom qu'en 0011) ; `assignment_group_level_check` + `management_unit_version` ; `purpose` ∈
(`observed_location`, `analytic_projection`) DEFAULT `observed_location` ; FK `(field_visit_id, property_id)` et
`(field_visit_revision_id, field_visit_id)` ; révision ⇒ visite ; `assignment_group_one_confirmed` (COALESCE)
**supprimé** et remplacé par `assignment_group_one_confirmed_plot` / `_stratum` / `_visit` sur `(sujet, level,
purpose) WHERE status = 'confirmed' AND superseded_at IS NULL AND sujet IS NOT NULL` ; `inv.after_assignment_confirmed`
compare aussi `field_visit_id` et `purpose` ; cible : FK `(management_unit_version_id, property_id)`,
`assignment_target_check` à 5 colonnes, `assignment_target_uq` recréé avec la colonne, `inv.check_assignment_target`
avec la branche `management_unit_version`. Le niveau `management_unit` reste valide ; aucune conversion.

**Lectures** (toutes SECURITY INVOKER, vues `security_invoker = true`) :

| Objet | Sortie |
| --- | --- |
| `core.mu_version_at(p_management_unit_id, p_on, p_known_at DEFAULT now())` | toujours une ligne : `status` (`MATCH` / `NO_VERSION` / `NOT_EVALUABLE` / `CONFLICT`), `management_unit_id`, `management_unit_version_id`, `version_no`, `record_no`, `forest_parcel_id`, `code`, `area_declared_ha`, `valid_from`, `valid_to` (fin connue à `p_known_at`) — renseignés pour `MATCH` seulement ; `has_temporal_uncertainty` (vrai si une version active à début non établi existe, même avec `MATCH`, ou `CONFLICT`) ; `temporal_warning_codes` text[] (`UNDATED_VERSION_COEXISTS`, `ONLY_UNDATED_VERSIONS`, `MULTIPLE_MATCHES`, `NO_VERSION_RECORDED`) ; `uncertain_version_ids` uuid[] ; `matching_version_ids` uuid[]. Ne retient jamais une version à `valid_from` NULL ; `valid_to` appliqué seulement si `valid_to_recorded_at <= p_known_at` ; enregistrements visibles : `recorded_at <= R AND (superseded_at IS NULL OR superseded_at > R)` |
| `core.property_mu_state_at(p_property_id, p_on, p_known_at DEFAULT now())` | une ligne par UG de la propriété, mêmes colonnes ; parcelle = celle de la version |
| `core.mu_version_history` | tous les enregistrements ; `start_status` `NOT_ESTABLISHED` / `ESTABLISHED`, fin, `valid_to_recorded_at`, `is_active_record` |
| `core.mu_version_active` | enregistrements non remplacés (+ géométrie en 0020s) |
| `core.mu_version_lineage(p_version_id, 'successors' \| 'predecessors')` | par état, successions actives, CTE récursive bornée |
| `core.field_visit_active_revision` | révision non remplacée (+ géométrie en 0020s) |
| `core.field_visit_by_mu_version` | visites rattachées à une version, tous statuts et objets, révision citée active ou non |
| `inv.assignment_unresolved` | groupes actifs non confirmés (placette, strate, visite) et groupes fondés sur une révision inactive (`issue_codes` : `NOT_CONFIRMED`, `REVISION_NOT_ACTIVE`) |
| `core.mu_temporal_issues` | `MULTIPLE_UNDATED_ACTIVE`, `UNDATED_WITH_DATED`, `GAP`, `PARCEL_CHANGE_WITHOUT_RECTIFICATION`, `SUCCESSION_DATE_MISMATCH`, `VISIT_OUTSIDE_VALIDITY`, `TARGET_NOT_EVALUABLE`, `DUPLICATE_ACTIVE_CODE`, `VERSION_NO_GAP` |
| `core.mu_legacy_vs_version` | état courant hérité vs version en vigueur aujourd'hui (`code_differs`, `forest_parcel_differs`, `area_declared_differs`) |
| 0020s : `core.check_mu_version_outside_parcel(p_property_id, p_min_area_m2)`, `core.check_mu_version_overlaps(p_property_id, p_on, p_min_area_m2)`, `core.check_mu_version_gaps(p_property_id, p_on, p_min_area_m2)` | rapports, jamais bloquants ; tolérance NULL ou négative refusée (22023, `core.require_tolerance`) ; `search_path = pg_catalog, public, pg_temp` (règle SR04) |

## 5. Précisions et écarts d'implémentation (à relire)

1. **Clôture de l'enregistrement corrigé dans le trigger BEFORE INSERT**, pas dans un trigger AFTER. Constat de test :
   avec `SET CONSTRAINTS ALL IMMEDIATE`, la revérification de l'EXCLUDE différé s'exécute avant un trigger AFTER ROW
   utilisateur ; l'ancien enregistrement encore actif provoquait un faux 23P01. En le clôturant avant l'insertion (même
   instruction ; si l'insertion échoue, tout est annulé), l'EXCLUDE ne voit jamais deux enregistrements actifs, en mode
   différé comme immédiat. Conséquence : « seule une ligne qui a un successeur peut être remplacée » (§ 3.7) est garanti
   par construction (seul ce trigger pose `superseded_at`, dans l'instruction qui insère le successeur), pas par un
   trigger différé supplémentaire. L'EXCLUDE reste DEFERRABLE INITIALLY DEFERRED et testé dans une transaction de
   correction (UV07e).
2. **Privilèges** : `foret_app` a SELECT et INSERT seulement sur les 6 tables (patron corpus) ; les 5 politiques
   (`owner_all`, `tenant_read`, `tenant_insert`, `tenant_update`, `tenant_delete`) existent néanmoins. Un UPDATE ou un
   DELETE applicatif échoue donc par privilège (42501) ; les triggers de garde refusent aussi le propriétaire (42501).
3. **`recorded_at`** imposé à `now()` pour l'application ; le propriétaire peut le fournir (reconstruction historique,
   tests de lecture « telle que connue à R »), jamais dans le futur. `valid_to_recorded_at` n'est jamais fourni.
4. **`valid_to < valid_from`** : la colonne générée (`daterange`) échoue avant le CHECK, SQLSTATE 22000 ; `valid_to =
   valid_from` : CHECK, 23514. Refus dans les deux cas (UV06a / UV06b).
5. **« Version ouverte suivie d'une version datée postérieure »** n'est pas un code de `mu_temporal_issues` : l'EXCLUDE
   interdit déjà deux versions actives datées qui se chevauchent pour une UG (signalement inatteignable).
6. Contrôles ajoutés, plus stricts que le schéma : observateur désigné membre de l'organisation ; entité SIG citée de la
   même organisation (0020s) ; lien de succession seulement vers une succession active et un enregistrement actif.
   Limite : un lien peut encore être ajouté plus tard à une succession active (cardinalités et unicité par état
   revérifiées à chaque validation).
7. SQLSTATE : immuabilité et privilèges 42501 ; règles 23514 ; FK 23503 ; unicité 23505 ; exclusion 23P01 ; paramètre
   invalide 22023 (conventions du dépôt).

## 6. D1-17 — choix retenu (résolue)

`core.check_attachment_link_org()` est **étendue** (CREATE OR REPLACE, même trigger `attachment_link_org`, aucun
mécanisme parallèle) : pour `entity_type` ∈ (`management_unit_version`, `management_unit_succession`,
`field_visit_revision`), l'objet `entity_id` doit exister **dans l'organisation du lien** ; sinon 23503, même erreur
pour « absent » et « autre organisation » (aucun oracle d'existence inter-organisations). Le contrôle existant pièce /
lien (42501) est inchangé ; les `entity_type` historiques ne sont pas vérifiés (inchangés, UV57j). **La propriété n'est
pas vérifiée** : `core.attachment` ne porte pas de `property_id`. **D1-16 reste ouverte** : les 10 FK simples vers
`core.attachment(id)` ne sont pas modifiées.

## 7. Tests (exécutés localement) et correspondance avec le plan UV

Base locale sans PostGIS : `pnpm test:db` équivalent (`bash packages/db/scripts/test-db.sh`) → **Contrôles base :
675 — PASS 675 — FAIL 0** (452 existants + 222 UV + UV38). Spatial : NOT_EXECUTED_MISSING_POSTGIS (à exécuter sous
Docker).

| Plan | Contrôles implémentés |
| --- | --- |
| UV01 | UV01a, UV01b, UV01c |
| UV02 | UV02a–UV02d |
| UV03 | UV03 |
| UV04, UV05 | UV04, UV05 |
| UV06 | UV06a (égalité, 23514), UV06b (inversion, 22000) |
| UV07 | UV07a (23P01), UV07b (contiguës), UV07c / UV07d (non évaluables acceptées et signalées), UV07e (EXCLUDE différé dans une correction) |
| UV08 | UV08a, UV08b |
| UV09 | UV09a, UV09b (valeurs client refusées), UV09c, UV09d, UV09e |
| UV10 | UV10a–UV10d |
| UV11 | UV11a, UV11a2, UV11b–UV11i (application), UV11j–UV11n (propriétaire, trigger de garde), UV-S06a (géométrie) |
| UV12 | UV12_noreason, UV12_ok, UV12_closed, UV12_active, UV12_audit, UV12_known |
| UV12a | UV12a_sem |
| UV12b | UV12b_vno, UV12b_skip, UV12b_chk, UV12b_new, UV12b_r1sup |
| UV12c | UV12c_chain, UV12c_branch |
| UV13, UV14 | UV13a, UV13b, UV14a, UV14b |
| UV15–UV18 | UV15a, UV15b, UV16a, UV16b, UV17a–UV17c, UV18, UV-S06b (géométrie héritée) |
| contrôles de qualité | UV-T1 (VERSION_NO_GAP), UV-T2 (GAP), UV-T3 (DUPLICATE_ACTIVE_CODE) |
| UV20–UV29 | UV20, UV21, UV22, UV23, UV24, UV25, UV26a–UV26d, UV27a, UV27b, UV28a–UV28d, UV29a–UV29e |
| UV30–UV37 | UV30, UV30b, UV31, UV32a–UV32c, UV33, UV34, UV35, UV35b, UV36, UV37a–UV37l |
| UV38 | UV38 (`step5d_d1_concurrency.sh`) |
| UV40–UV44 | UV40, UV40b, UV40c, UV41_noreason, UV41_ok, UV41_nosup, UV41_othervisit, UV41a_skip, UV41a_fk, UV41b_chain, UV41b_active, UV41b_branch, UV42a–UV42d, UV43a, UV43b, UV44a–UV44d |
| UV45–UV51 | UV45a–UV45i, UV46a–UV46c, UV47a–UV47d, UV48a–UV48c, UV49, UV49b, UV50a–UV50f, UV51a–UV51d |
| UV52, UV53 | UV52a–UV52d, UV53a–UV53o (organisation B, lecture seule, collaborateur, décisions humaines) |
| UV54, UV55 | UV54a–UV54d, UV55a–UV55d |
| UV56 | chaîne e2e Combes (169 groupes, empreinte `groups`, 0 confirmé) + UV60b (`purpose` partout) |
| UV57 | UV57a–UV57k (D1-17) |
| UV58, UV59 | UV58a–UV58d, UV59a–UV59d |
| UV60 | UV60a–UV60g |
| UV61, UV62 | chaînes e2e Combes, `run-5c`, `run-5da` (§ 8) |
| UV63 | `selftest-d1-mutations.sh` (§ 7.1) |
| UV-S01–UV-S05 | UV-S01a–c, UV-S02a–c, UV-S03, UV-S04a–i, UV-S05a–f, UV-S07, UV-S08 (+ UV-S06a/b) — **non exécutés localement** |

### 7.1 Auto-contrôle par mutations (UV63) — exécuté localement

`bash packages/db/scripts/selftest-d1-mutations.sh` : gabarit jetable `foret_d1_mut_tpl`, exécutions sur
`foret_d1_mut_run`, toutes deux supprimées à la fin ; la base principale `foret_test` n'est jamais ouverte. Témoin non
muté : 223 contrôles, 0 FAIL. Résultat : `docs/phase-a/results/d1-mutation-selftest.txt`.

| Mutation | Contrôles qui échouent |
| --- | --- |
| M01 EXCLUDE retiré | UV07a |
| M02 `validity` = `daterange(valid_from, valid_to)` brut (CASE retiré) | UV02a (+ arrêt du fichier) |
| M03 triggers d'immuabilité retirés (version, visite, révision, succession) | UV11j–UV11n (+ arrêt du fichier) |
| M04 FK composite de correction retirée | UV12b_vno, UV12b_skip, UV13a, UV13b |
| M05 CHECK n + 1 retirés (versions, révisions) | UV12b_chk, UV41a_skip |
| M06 tampon `valid_to_recorded_at` retiré | UV01c (+ arrêt du fichier) |
| M07 triggers de cardinalité retirés | UV21, UV26a–UV26d |
| M08 triggers d'unicité par état retirés | UV33, UV34, UV35 |
| M09 trois index partiels remplacés par un index COALESCE | UV55a |
| M10 verrou `FOR UPDATE` de l'état retiré | UV38 |

**10/10 mutations détectées.** La base principale n'est jamais laissée mutée (elle n'est pas utilisée).

## 8. Non-régression (exécutée localement, sans PostGIS)

Environnement : PostgreSQL 16 local **sans PostGIS** (paquet indisponible dans l'environnement d'exécution), pdftotext
24.02.0 ; chaînes exécutées dans une copie de travail du dépôt (les résultats versionnés ne sont pas remplacés). Ce
sont des résultats **locaux** ; ils ne remplacent pas les preuves Docker.

| Chaîne | Résultat local |
| --- | --- |
| `check-migration-order` | OK (30 fichiers) |
| tests unitaires (`run-unit-tests.ts`) | 245/245 PASS |
| base (`test-db.sh`) | 675/675 PASS (452 existants + 222 UV + UV38) ; spatial NOT_EXECUTED_MISSING_POSTGIS |
| auto-contrôle par mutations D1 | PASS, 10/10 mutations détectées, témoin 223/223 |
| Combes de bout en bout (`combes-e2e.sh`) | 26/26 PASS (dont empreintes brutes et de résultats, invariance 4B pendant 4C) ; harnais `selftest-e2e.sh` 4/4 |
| `run-5b` | 290/290 PASS, 2 BLOCKED (B16, B34), 20 INFO ; auto-contrôle 13/13 |
| `run-5c` (enchaîné par `run-5da`) | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, 0 BLOCKED, 0 INFO, empreintes figées 12/12 ; inventaire 863 PASS / 0 FAIL / 28 INFO ; auto-contrôles manifestes 25/25, 19/19, 16/16, 27/27 (T2c, TC14a–g) ; sémantique 360/360 ; C51 PASS — avec le garde de dépôt sur le périmètre figé (§ 9) ; la toute première exécution avec 0020 avait échoué sur l’ancien garde global |
| `run-5da` | contrôles 5D-A1 10/10, inventaire 12/12 (632 relevés), auto-contrôle 23/23, empreintes figées après chargement 12/12 : PASS |
| UV56 (base Combes reconstruite par `combes-chain.sh`) | 169 groupes, 169 `observed_location`, 0 confirmé, 0 sujet visite ; 205 cibles, 0 cible de version ; 27 UG, toutes `NO_VERSION` à date ; 0 ligne dans les 6 nouvelles tables ; `mu_temporal_issues` vide |

Les répertoires de résultats versionnés (`docs/phase-a/results`, `docs/step-4/results`, `docs/step-5/results`) sont
restaurés à leur état du dépôt : les preuves de référence restent celles produites sous Docker.

## 9. Garde de dépôt 5C : du « aucune migration > 0019 » au périmètre figé de 5C (correction d'un contrôle de dépôt)

Il ne s'agit **pas** d'un assouplissement des règles métier 5C : aucune règle, aucun manifeste, aucune empreinte figée,
aucune donnée, aucune référence 5D-A ne change. C'est la correction d'un **contrôle de dépôt devenu trop global**.

**Avant.** La politique du lot T2c (`rules_5c.policy_errors`, appelée par `prepare` et l'auto-contrôle) refusait toute
migration de numéro > 0019 présente dans le dépôt ; le contrôle **C51** (`check_5c.py`) exigeait « dernière migration
appliquée = dernier fichier = 0019 ». Exigence juste à la clôture de T2c (« T2c n'ajoute aucune migration »), mais
qui interdisait toute migration future du projet. (Une première correction par liste de noms 0020 / 0020s a été
**refusée et retirée** : les outils 5C ne connaissent aucun nom de migration D1.)

**Après.**

- **Baseline historique de 5C : migrations 0001 à 0019** (`BASELINE_5C_LAST = 19`). C51 vérifie toujours que la
  dernière migration de la baseline, appliquée et en fichier, est 0019.
- **Migrations ultérieures (> 0019) : autorisées**, sauf si elles touchent le **périmètre figé de 5C**, dérivé
  automatiquement de la baseline (`rules_5c.perimeter_5c`) :
  - **P1** schéma `corpus` : toute occurrence du mot `corpus` hors commentaire (`corpus.x`, `"Corpus".x`,
    `SCHEMA corpus`, `SET search_path TO corpus` suivi de noms non qualifiés, nom de schéma dans une chaîne dynamique) ;
  - **P2** objets hors `corpus` créés par une migration de la baseline qui crée des objets corpus
    (aujourd'hui `ref.species_group`, `ref.species_group_member`) : toute occurrence, qualifiée ou non ;
  - **P3** dépendances externes de ces migrations (tables citées par `REFERENCES` : `core.app_user`, `core.attachment`,
    `core.organization`, `core.property`, `ref.metric`, `ref.species`, `ref.territory`, `ref.unit` ; fonctions appelées :
    `app.can_manage`, `app.current_org_id`, `app.current_user_id`, `app.decision_author`, `audit.capture`,
    `ref.territory_touches`, `ref.territory_within`) : `DROP`, `TRUNCATE`, `ALTER TABLE … DROP | RENAME | ALTER COLUMN |
    ALTER CONSTRAINT | DISABLE | NO FORCE | SET SCHEMA | OWNER TO`, `DROP POLICY | TRIGGER … ON`, `UPDATE`, `DELETE`,
    redéfinition / modification / suppression de fonction ; l'usage et l'ajout (`ADD COLUMN`, `INSERT`, `REFERENCES`
    vers elles, appel de fonction) restent permis.
- **Modification ultérieure du périmètre 5C : refusée**, sans dérogation ; elle exige un lot dédié qui révise
  explicitement ce garde-fou. `rules_5c.perimeter_violations()` alimente à la fois la politique T2c et C51 (attendu
  `['0019', '0019', []]`).
- Analyse textuelle volontairement simple (commentaires retirés, guillemets d'identifiant ignorés, insensible à la
  casse), pas un analyseur SQL. Limite : une évasion délibérée (nom construit par concaténation) n'est pas vue
  statiquement ; les empreintes figées F1–F3 et les contrôles 5C en base restent la seconde ligne de défense.
- Les migrations D1 `0020` / `0020s` passent **parce qu'elles ne touchent pas le périmètre** (aucune occurrence de
  `corpus` hors commentaire, aucun objet P2, aucune opération P3), non par leur nom. Vérifié : ajouter
  `GRANT USAGE ON SCHEMA corpus …` ou `UPDATE core.organization …` à 0020 la ferait refuser (P1, P3).

**Auto-contrôle TC14** (fichier temporaire `9990_selftest_t2c.sql`, jamais versionné, retiré en fin d'auto-contrôle) :
TC14a `ALTER TABLE corpus.rule_version` ; TC14b `SET search_path TO corpus` + nom non qualifié ; TC14c
`"Corpus"."rule_version"` ; TC14d objet P2 `ref.species_group` ; TC14e `ALTER TABLE ref.territory DROP COLUMN` ; TC14f
`CREATE OR REPLACE FUNCTION app.current_org_id()` : **tous refusés** ; TC14g migration ultérieure hors périmètre (nouvelle
table `core`, `ADD COLUMN` sur `core.organization`, trigger `audit.capture`, « corpus » en commentaire seulement) :
**acceptée**. Auto-contrôle du manifeste T2c : 27 cas (21 auparavant : TC14 unique remplacé par TC14a–g).

## 10. checksum-4b

`tooling/inventory/checksum-4b.sql` empreinte les lignes complètes (`x::text`) avant et après le calcul 4C dans une
même exécution ; les colonnes ajoutées (`purpose`, `field_visit_id`, `field_visit_revision_id`,
`management_unit_version_id`) figurent dans les deux empreintes : la comparaison tient (e2e locale : 26/26 PASS, dont
l'invariance des données brutes). L'empreinte de référence `groups` (`combes-golden.json`) porte sur des colonnes
explicites : inchangée. **Aucune modification** de `checksum-4b.sql` ni de la référence.

## 11. Données Combes

Aucune version, visite, révision, succession, date, conversion, confirmation, géométrie ni interprétation créée.
Seul effet : `purpose = 'observed_location'` par DEFAULT sur les 169 groupes (0 confirmé, inchangé).

## 12. Décisions

D1-1 à D1-15 et D1-18 à D1-20 : retenues et appliquées. **D1-17 : résolue** (§ 6). **D1-16 : ouverte, lot de durcissement
sécurité séparé.** D-8, D-26 à D-32, TAXREF, flore, stations, pédologie : inchangées, non tranchées. Nouveau point à valider :
§ 9 (garde de dépôt 5C fondée sur le périmètre figé).

## 13. Commandes Docker (exécutées par l'utilisateur ; résultats au § 0)

```
docker compose run --rm runner run-4d     # base (dont UV + UV38 + UV-S), verify-spatial (UV-S 26/26), auto-contrôle D1, Combes e2e
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

Attendus : `run-4d` base 502 + 223 (UV, UV38) + 26 (UV-S) = 751 PASS, 0 FAIL, spatial 21/21, search_path 18/18, spatial étape 4 7/7, UV-S
26/26, auto-contrôle D1 « PASS (10/10) », Combes 26/26, harnais 4/4 ; `run-5b` 290/290, 2 BLOCKED (B16, B34), 20
INFO, 13/13 ; `run-5c` T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes figées 12/12 ; `run-5da` A01–A10 10/10,
12/12, 632, 23/23, PASS. Ces attendus ont été obtenus (§ 0).
