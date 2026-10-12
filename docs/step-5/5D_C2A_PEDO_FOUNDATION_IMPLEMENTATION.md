# 5D-C2a — Socle des normalisations, méthodes et interprétations pédologiques

Date : 2026-10-07

**Statut : 5D-C2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Statut précédent (rapport local) : PARTIEL — validé localement, validation Docker en attente ; non validé
pédologiquement ni juridiquement.

Ce statut porte uniquement sur le comportement du logiciel : architecture, migration, contraintes, RLS, provenance,
versionnement des méthodes, séparation brut / normalisé / calculé / interprété, NON_EVALUABLE, non-régression. Il ne
signifie **pas** que le RP 2008, le triangle D-19, la typologie humus D-33 ou Bruand 2004 sont validés
scientifiquement ; Bruand 2004 n'est pas activé ; aucune RU n'est calculable scientifiquement ; aucun diagnostic
pédologique ni stationnel n'est validé ; aucune conformité juridique n'est établie.

Documents liés : conception `5D_C2_PEDOLOGICAL_NORMALIZATION_CONCEPTION.md` (inchangée) ; C1
`5D_C1_SOIL_OBSERVATION_IMPLEMENTATION.md` (inchangé) ; registre maître `5D_ARCHITECTURE_METIER_FORESTIERE.md`
(ligne D-33 ajoutée, § C) ; statut `STATUS.md`.

---

## 0. Validation Docker (2026-10-07) et clôture

Preuves : `evidence/docker-5d-c2a-2026-10-07/` — fichiers bruts des runners (`docker-runner-artifacts/`) et résultats
console rapportés par l'utilisateur (`USER_EXECUTED_DOCKER_VALIDATION.md`), distingués.

### 0.1 Correction du test C2A-S03 pendant la validation Docker

- Premier `run-4d` : **1121/1122 PASS**, seul échec **C2A-S03**. La requête agrégeait les codes D-33 avec
  `ORDER BY code` ; la collation de la base Docker classe `humusica` avant `humus_simplified` (le caractère `_` est
  ignoré en premier niveau), la collation locale l'inverse. Obtenu sous Docker :
  `humusica,humus_simplified,rp2008_humus_forms` ; attendu : `humus_simplified,humusica,rp2008_humus_forms`.
- Correction (faite par l'utilisateur) : `ORDER BY code COLLATE "C"` dans le `string_agg` de C2A-S03, ligne 73 du
  fichier de test. Aucune règle métier, aucune donnée, aucune décision (D-33) ni la migration 0023 ne changent ; seul le
  tri du contrôle devient déterministe entre environnements.
- `run-4d` relancé : **1122/1122 PASS**.
- Empreinte finale de `packages/db/test/step5d_c2a_pedo_foundation.test.sql` :
  `fe5ec6f4992e842b7d042236a0235009e70000ab7a9d2e5091cf281286ab1aaa`. L'empreinte du rapport local
  (`d295214e…`, conservée dans `evidence/local-5d-c2a-2026-10-07/DELIVERABLES.sha256` comme trace historique de la
  version testée localement) **n'est plus l'empreinte finale**.

### 0.2 Résultats

| Runner | Résultat | Nature de la preuve |
|---|---|---|
| `run-4d` | base **1122/1122** (dont C2A / E2E-C2A 120, C1-S 15, UV-S 26, SR 18, SG 7) ; `db-tests.status` COMPLETED ; `0023` puis « déjà appliquée » à la seconde passe ; `spatial-tests.status` EXECUTED ; auto-contrôles D1 10/10 (témoin 223), D2a 12/12 (témoin 105), C1 15/15 (témoin 146), **C2a 24/24 (témoin 120, FAIL 0)** ; Combes 26/26 (PostGIS 3.4.3) ; harnais 4/4 | fichiers bruts |
| `run-4d` | base Docker saine ; ordre des migrations 34 fichiers ; spatial général 21/21 ; search_path 18/18 ; positions placettes 7/7 | rapporté (console) |
| `run-5b` | 290/290, BLOCKED 2 (B16, B34 : historiques, couche SER officielle absente — pas un échec C2a), INFO 20 ; auto-contrôle 13/13 | fichiers bruts |
| `run-5c` | deux premières tentatives : **ENVIRONMENT_NETWORK_FAILURE** (Corepack, `pnpm@10.28.0` depuis `registry.npmjs.org`, `UND_ERR_CONNECT_TIMEOUT`, puis `@foret/inventory-engine` absent faute d'installation) — ni échec 5C ni échec C2a ; `curl` ultérieur depuis le runner : HTTP/2 200 sur `pnpm-10.28.0.tgz` ; relance : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 (BLOCKED 0, INFO 0), empreintes 12/12, PASS | rapporté (console) ; les fichiers `results/5c/` présents sont ceux du `run-5c` enchaîné par `run-5da`, qui a recouvert ceux du `run-5c` autonome |
| `run-5da` | lots CNPF : lint 0 erreur / 2 lots ; `cnpf-douglas-2020` et `cnpf-chenes-blancs-2020` VERIFIED (user_supplied, downloaded = false) ; préparation 2 documents, 15 citations ; inventaire 5D-A 12/12 (632 entrées, BLOCKED 0) ; auto-contrôle inventaire 23/23 ; run-5c interne PASS (T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12) ; 5D-A1 10/10 ; PASS | fichiers bruts (statuts VERIFIED : rapportés) |

### 0.3 Dette technique non bloquante : RUNNER_OFFLINE_HARDENING_CANDIDATE

Voir `RUNNER_OFFLINE_HARDENING_CANDIDATE.md`. Non corrigée dans cette clôture (Dockerfile inchangé).

### 0.4 Fichiers gelés pendant la clôture

`0023_pedo_foundation.sql`, `step5d_c2a_pedo_foundation.test.sql` (après COLLATE "C"), `selftest-c2a-mutations.sh`,
`run-db-tests.sh` : non modifiés par la clôture. Migrations 0001 → 0022s inchangées.

---

## A. Périmètre

Socle technique seulement : référentiels et méthodes **versionnés**, **adoption** par l'organisation, **normalisations**,
**calculs**, **interprétations**, **preuves**, provenance figée, NON_EVALUABLE, corrections et historique, fraîcheur de la
source C1 (STALE_SOURCE), RLS, même organisation, audit.

Hors périmètre (non commencés) : C2b (chargement de référentiels et de méthodes réels), C3 (C3a corpus national des
guides et catalogues de stations ; C3b unités stationnelles et clés), B1, D2b, 5D-E. Aucun guide, catalogue ni
référentiel réel n'est importé. Aucune station, aucun diagnostic stationnel, aucune recommandation d'essence, aucun
score.

Principe central : **RAW ≠ NORMALIZED ≠ CALCULATED ≠ INTERPRETED ≠ DIAGNOSED.** C1 est lu, jamais écrit.

---

## B. Arbitrages utilisateur du 2026-10-07 (enregistrés)

| Réf. | Décision utilisateur | Traduction dans C2a |
|---|---|---|
| **D-6** | Référentiel pédologique 2008 (AFES / INRA, Baize & Girard coord., éd. 2008) = PRIMARY_FRENCH_PEDOLOGICAL_REFERENCE ; aucun type de sol attribué automatiquement ; résultats POSSIBLE / PROBABLE / AMBIGUOUS / NON_EVALUABLE avec critères ; WRB = CROSSWALK_REFERENCE, jamais fusionné | `ref.pedo_vocabulary` `rp2008_reference@2008` et `rp2008_horizon@2008` (PRIMARY, **METADATA_ONLY**) ; `wrb@unverified` (SECONDARY_CROSSWALK_REFERENCE) ; méthode `rp2008_reference_attachment@1` METADATA_ONLY : seul NON_EVALUABLE est enregistrable (C2A-I13) ; AMBIGUOUS sans code (C2A-I09) |
| Droits RP 2008 | publication protégée : pas de définitions, textes, schémas, illustrations ni clés complètes ; extraction structurée importante = RIGHTS_REVIEW_REQUIRED | rights_basis PROTECTED_PUBLICATION, distribution NOT_DISTRIBUTABLE, source_status RIGHTS_REVIEW_REQUIRED ; **aucun code chargé** (C2A-S05) |
| **D-19** | TRIANGLE DE L'AISNE / JAMAGNE, variante forestière à 15 classes, identité explicite `AISNE_JAMAGNE_15` ; jamais « AISNE » seul | `aisne_jamagne_15@1` (PRIMARY, decision_ref D-19) ; aucun référentiel nommé `aisne` (C2A-S02) |
| Conflit 15 / 16 | à documenter ; la variante à 16 classes = ALTERNATIVE_REFERENCE_VARIANT, jamais équivalente | `aisne_jamagne_16@1` (ALTERNATIVE_REFERENCE_VARIANT, CANDIDATE). Sources : 15 classes chez Gaudin, *Texturothèque* v1.2 (CNPF, 2025) ; 16 classes (initialement 14) chez Richer de Forges et al. 2008, *EGS* 15(2). Aucune correspondance automatique entre les deux variantes |
| Frontières | classification seulement avec frontières exactes, testables, sourcées | **non établies** → méthode `texture_class_aisne_jamagne_15@1` METADATA_ONLY, `sum_tolerance` null ; TEXTURE_CALCULATION = NON_EVALUABLE (C2A-K01, K02, S10) |
| Niveaux de texture | `texture_as_written` (C1) ≠ texture normalisée depuis la description de terrain ≠ texture calculée depuis la granulométrie ; une texture tactile ne produit jamais de pourcentages | brut : C1 ; normalisée : `core.pedo_normalization` attribut TEXTURE_FIELD (refusé sur un horizon LABORATORY, C2A-N06) ; calculée : `core.pedo_calculated_value` TEXTURE_CLASS_FROM_GRANULOMETRY (texture_source = GRANULOMETRY_CALCULATED obligatoire, C2A-K09) |
| Granulométrie | classification automatique seulement avec fractions + définition des fractions + méthode d'analyse + protocole / version | `core.pedo_granulometry_protocol` (limites en µm, base, méthode, protocole, version — tous obligatoires) ; calcul exige 3 mesures MEASURED (argile, limon, sable, `pct`) du même horizon + protocole actif (C2A-K04 à K08) |
| Tolérance | `sum_tolerance` = paramètre de méthode et de version ; pas de 2 % universel ; jamais de renormalisation silencieuse | lue dans `specification.sum_tolerance` ; absente → refus ; somme hors tolérance → refus (C2A-K07) ; aucune renormalisation |
| **D-33** | humus : typologie des formes d'humus forestières du RP 2008 = PRIMARY_FRENCH_FOREST_HUMUS_REFERENCE ; niveau simplifié MULL / MODER / MOR / AMPHI seulement si le rattachement est possible ; jamais déduit du pH, de l'essence, de la flore ou de la couleur de la litière | `rp2008_humus_forms@2008` (METADATA_ONLY) ; `humus_simplified@1` (CODES_LOADED : 4 codes) ; seule une **normalisation humaine explicite** peut poser MULL (C2A-N15) ; rattachement par règle refusé (C2A-I14) ; NON_EVALUABLE avec critères OL / OF / OH (C2A-I15). Aucune règle ne lit le pH, l'essence ou la flore |
| Humusica | Humusica 2018 = SECONDARY_CROSSWALK_REFERENCE ; aucune équivalence automatique | `humusica@2018` (SECONDARY_CROSSWALK_REFERENCE, licence à vérifier) ; aucune table de correspondance |
| OL / OF / OH dans C1 | vérifier sans modifier C1 | **représentation partielle** : `core.soil_horizon.horizon_code_as_written` accepte « OL », « OF », « OH », mais `upper_depth_value >= 0` ne permet pas d'exprimer des épaisseurs **au-dessus** de la surface minérale ; `soil_observation.humus_as_written` et `litter_as_written` restent le support. Documenté ; C1 **non modifié** ; point ouvert pour un lot ultérieur |
| Hydromorphie | deux domaines séparés : (A) interprétation pédologique (horizons et caractères d'oxydoréduction RP 2008) ; (B) qualification réglementaire « zone humide » (GEPPA / arrêté du 24 juin 2008 modifié) ; pas d'échelle FAIBLE / MOYENNE / FORTE inventée ; indices C1 conservés | sujets distincts HYDROMORPHY_PEDOLOGICAL / WETLAND_REGULATORY_ASSESSMENT ; référentiels de sujets distincts (`rp2008_redox`, `geppa_1981_wetland`) ; le référentiel de l'un est refusé pour l'autre (C2A-I02, I03) ; GEPPA METADATA_ONLY → NON_EVALUABLE (C2A-I04, I05) ; aucune échelle d'intensité |
| RU — méthode principale | BRUAND_DUVAL_COUSIN_2004 (SOLHYDRO) = PRIMARY_PROJECT_RU_METHOD, sous réserve de transcription exacte, paramètres, provenance, version, droits ; deux variantes | `ru_bruand_2004_texture_horizon@1` (PRIMARY_PROJECT_METHOD) et `ru_bruand_2004_texture_horizon_bulk_density@1` (METHOD_VARIANT, `requires_bulk_density` = true) ; **METADATA_ONLY** (table numérique non chargée, droits non établis) ; calcul refusé (C2A-K17) |
| Densité apparente | MEASURED / REFERENCE / ESTIMATED_BULK_DENSITY ; une valeur tabulée n'est jamais une mesure | `bulk_density_nature` ; MEASURED exige une mesure BULK_DENSITY active de l'horizon (C2A-K13) ; méthode qui l'exige → refus sans nature (C2A-K12) |
| Éléments grossiers | jamais de conversion % surface → % volume ; planche = ESTIMATED_SURFACE_PROPORTION ; méthode volumique + seule une surface → RU NON_EVALUABLE ; Bruand 2004 = référence terre fine ; Tetegan = FUTURE_METHOD_CANDIDATE, non fusionné | `coarse_fragments_basis_used` : RU / terre fine non NON_EVALUABLE exigent VOLUME (contrainte) et la base VOLUME doit être celle de l'horizon C1 (trigger, C2A-K10, K11) ; NON_EVALUABLE accepté (C2A-K16) ; `coarse_fragments_tetegan@candidate` (FUTURE_METHOD_CANDIDATE) |
| Tableau Jamagne / Baize | REFERENCE_METHOD_CANDIDATE et LEGACY_FORESTRY_REFERENCE ; non principal ; provenance gardée ; non invalidé | `ru_jamagne_baize_table@1` (project_role LEGACY_FORESTRY_REFERENCE, source_status REFERENCE_METHOD_CANDIDATE, USER_SUPPLIED, METADATA_ONLY) ; **aucune valeur transcrite en base** (le manifeste hors git reste la seule transcription) |
| Al Majou | RU_METHOD_CANDIDATE, non activée | `ru_al_majou@candidate` (CANDIDATE, non adoptée ; exécution refusée, C2A-K00) |
| Droits RU | vérifier `rights_basis` / `license` / `distribution_status` avant toute table numérique ; sinon architecture, identité, entrées / sorties et tests synthétiques seulement ; ne jamais inventer de licence | toutes les licences non établies sont `UNKNOWN` ; seules des méthodes TEST_ONLY (dans la transaction de test) sont exécutables |
| Profondeur exploitable | pas de formule générique ; distinguer profondeur observée, arrêt de tarière, enracinement, élément limitant, roche, nappe, profondeur interprétée | les profondeurs observées restent dans C1 ; `effective_depth@none` METADATA_ONLY : seul NON_EVALUABLE (C2A-I06, I08) ; une méthode qui ne déclare pas EFFECTIVE_DEPTH est refusée (C2A-I07) ; la profondeur d'arrêt C1 reste inchangée |
| RU de profil | somme des seuls horizons d'épaisseur et de données connues ; aucune extrapolation ; PARTIAL_RESULT ou NON_EVALUABLE | RU_PROFILE exige `intermediates.summed_values` = RU d'horizon COMPUTED actives de ce profil (C2A-K18b, K19) ; PARTIAL_RESULT exige des critères manquants (C2A-K18) |
| g/cm³ | à ajouter ultérieurement dans `ref.unit` par une nouvelle migration seulement ; adapter le contrôle 21 → 22 avec justification ; auditer d'abord les tests dépendants | **REPORTÉ (non ajouté dans C2a)**, voir § E.3 |
| OPEN / NON_BLOCKING | vocabulaire topographique (valeurs C1 gardées, normalisations versionnées, choix final avec C3) ; D-16 CRS ; confinement ; flux latéraux (− 0 + as_written) ; drainage (METHOD_DEPENDENT) | `releve_variables_stationnelles@1` CANDIDATE METADATA_ONLY ; `core.coordinate_crs_resolution` et `core.derived_position` **DEFER** ; `drainage@none` METADATA_ONLY → NON_EVALUABLE seulement ; confinement et flux latéraux : aucune normalisation |

---

## C. Registre maître

Ligne **D-33 — Référentiel humus** ajoutée après D-32 dans `5D_ARCHITECTURE_METIER_FORESTIERE.md` (aucune autre ligne
modifiée). D-19 reste le triangle de texture ; l'attribution du référentiel humus à D-33 (et non D-19) est celle établie
à la clôture de C1 (§ AP de la documentation C1). D-6 et D-19 restent rédigées comme avant dans le registre ; leur
arbitrage est enregistré ici (§ B) et dans `STATUS.md`.

---

## D. Audit préalable au SQL

| Point | Constat |
|---|---|
| Numéro de migration | dernier : `0022s_soil_observations_spatial.sql` → **0023** libre ; `check-migration-order` : OK (34 fichiers) |
| Migrations gelées | 0001 → 0022s non modifiées (0021, 0022, 0022s : empreintes vérifiées, § L) |
| Tables C1 | 6 tables + vues `soil_observation_current`, `soil_horizon_current`, `site_topography_current` (+ `soil_observation_position` spatiale) |
| `ref.unit` | 21 unités ; dépendances du compte : R56 (`rls_audit.test.sql`), **C1-43c (test C1 gelé)**, catalogue TypeScript `packages/units/src/catalog.ts` comparé à `db-reference.json` |
| Méthodes / calculs existants | aucun objet pédologique ; `@foret/rule-corpus` (règles) sans rapport |
| Audit | `audit.capture()` réutilisé |
| RLS | patron 5 politiques (`tenant_read / insert / update / delete`, `owner_all`) ; `ref.*` sans RLS, `SELECT` seul pour `foret_app` |
| Même organisation | clés composites `(x, property_id)` + `(property_id, organization_id)` ; contrôles SECURITY DEFINER pour les références polymorphes (source C1, preuves) |
| Pièces jointes | `core.check_attachment_link_org()` remplacé **additivement** (diff = 4 types `pedo_*` ajoutés ; cas D1b, D2a, C1 inchangés) |
| Versionnage | patron de lignée / correction C1 réutilisé (`lineage_id`, `supersedes_id`, `core.guard_soil_record()`, réglage `core.soil_supersede_id`) |
| Gardes de nommage figées | C1-00d (`pedolog`, `texture_ref`, `humus_ref`, `station`…), C1-38 (`texture|triangle`), C1-36 (fonctions `reserve|texture…`), C1-29b, C1-28, C1-37, D2A-00d, E2E-C1-03 → tables **`pedo_*`**, table d'interprétation nommée `pedo_assessment` (et non `pedological_interpretation`, qui contient `pedolog`), aucune fonction nommée `texture` ou `reserve` |

### D.1 Tables candidates de la conception

| Table candidate (conception) | Décision | Réalisation |
|---|---|---|
| `ref.pedo_vocabulary` | CREATE | idem |
| `ref.pedo_vocabulary_term` | CREATE | idem (codes et libellés courts ; jamais de définitions) |
| `ref.pedo_method` + `ref.pedo_method_version` | **MERGE** | `ref.pedo_method_version` (identité `method_code` + `method_version`) |
| `core.pedo_method_adoption` | CREATE | idem (organisation ; gestion seulement) |
| `core.soil_normalization` | CREATE (renommée) | `core.pedo_normalization` |
| `core.soil_calculation_run` | CREATE (renommée) | `core.pedo_calculation_run` |
| `core.soil_calculated_value` | CREATE (renommée) | `core.pedo_calculated_value` |
| `core.pedological_interpretation` | CREATE (renommée) | `core.pedo_assessment` |
| `core.pedological_evidence` | CREATE (renommée) | `core.pedo_evidence` |
| `core.granulometry_protocol_declaration` | CREATE (renommée) | `core.pedo_granulometry_protocol` |
| `core.coordinate_crs_resolution` | **DEFER** | D-16 ouverte ; aucune transformation sans CRS établi |
| `core.derived_position` | **DEFER** | idem |

Renommage des tables `core.soil_*` candidates en `core.pedo_*` : les tables `core.soil\_%` sont soumises aux gardes
de colonnes figées C1-36 / C1-29b (`interpret`, `useful_water`…), que des tables d'interprétation et de RU
violeraient par nature.

---

## E. Migration `0023_pedo_foundation.sql`

### E.1 Objets

- **Référentiels** (`ref`, sans RLS, `SELECT` seul pour l'application) : `pedo_vocabulary` (code@version unique, sujet
  fermé, rôle de projet, `decision_ref`, statut de contenu METADATA_ONLY / CODES_LOADED, cycle de vie, remplacement,
  champs de droits `rights_basis`, `license`, `distribution_status`, `corroboration_status`, `source_status`),
  `pedo_vocabulary_term`, `pedo_method_version` (nature NORMALIZATION / CALCULATION / INTERPRETATION, `produces`,
  `specification` jsonb, METADATA_ONLY / SPECIFICATION_LOADED). Garde `ref.guard_pedo_reference()` : aucune suppression ;
  contenu immuable ; seuls le cycle de vie, le remplacement et les notes évoluent ; codes immuables.
- **Données d'organisation** (`core`, RLS forcée, 5 politiques, `SELECT, INSERT` seulement, audit, garde) :
  `pedo_method_adoption`, `pedo_granulometry_protocol`, `pedo_normalization`, `pedo_calculation_run`,
  `pedo_calculated_value`, `pedo_assessment`, `pedo_evidence`.
- **Fonctions** : `core.pedo_method_is_adopted()` ; `core.stamp_pedo_decision()` (sans SECURITY DEFINER : le décideur
  humain est l'utilisateur courant de l'application — leçon D2a) ; `core.before_pedo_record()` (SECURITY DEFINER).
- **Vue** `core.pedo_derived_source_status` (security_invoker) : `source_is_current = false` = **STALE_SOURCE**.
- `core.check_attachment_link_org()` : remplacement additif.

### E.2 Gardes (toutes testées)

1. Source C1 : existe, même propriété et organisation, **active** (une source remplacée est refusée) ; lignée source et
   version d'UG posées par la base.
2. Méthode : connue, de la bonne nature, produisant la quantité / l'attribut / le sujet, **adoptée** par
   l'organisation, ni REPLACED ni DEPRECATED ; METADATA_ONLY → **seul NON_EVALUABLE**.
3. Normalisation : valeur source **copiée par la base** (valeur client ignorée) ; référentiel du bon sujet avec codes
   chargés ; valeur vide → NON_EVALUABLE ; texture de laboratoire refusée en TEXTURE_FIELD.
4. Calcul : empreinte SHA-256 des entrées posée par la base ; COMPUTED / PARTIAL_RESULT / NON_EVALUABLE (NON_EVALUABLE
   sans valeur : 0 ≠ inconnu) ; unité obligatoire pour une valeur ; classe de texture : 3 mesures, protocole, tolérance de
   la méthode ; RU : éléments grossiers volumiques de l'horizon, texture normalisée ou calculée active, densité de nature
   connue si exigée, densité MEASURED adossée à une mesure ; RU de profil : RU d'horizon citées, sans extrapolation.
5. Interprétation : statut DETERMINED / PROBABLE / POSSIBLE / AMBIGUOUS / PARTIAL_MATCH / NON_EVALUABLE ; référentiel
   du **même sujet** (hydromorphie ≠ zone humide) ; AMBIGUOUS sans code, groupe d'alternatives posé par la base ;
   PARTIAL_MATCH avec critères manquants ; profondeurs (EFFECTIVE_DEPTH, CARBONATE_DEPTH) en cm / m.
6. Décisions humaines : décideur et date posés par la base ; décideur déclaré sans décision humaine refusé (faux
   validateur) ; adoption réservée à la gestion.
7. Historique : aucune modification ni suppression (même propriétaire) ; correction = nouvel enregistrement, même
   lignée, même source, motif obligatoire ; méthode remplacée : anciens résultats intacts ; source C1 corrigée : dérivés
   STALE_SOURCE, ni modifiés ni effacés.

### E.3 Unité g/cm³ : REPORTÉE (justification)

Décision utilisateur : ajout par une nouvelle migration seulement, contrôle 21 → 22 adapté avec justification, après
audit des tests dépendants. Audit : trois dépendants — R56 (`rls_audit.test.sql`), **C1-43c** (test C1, gelé par la
consigne de ce lot : « ne pas modifier C1 »), et le catalogue TypeScript `packages/units/src/catalog.ts` (cohérence
`db-reference.json`). L'ajout dans C2a aurait exigé de modifier un test C1 gelé. **Non ajouté** ; C2a n'en a pas
besoin (aucune densité n'est calculée : Bruand 2004 METADATA_ONLY ; la nature de la densité est portée par
`bulk_density_nature`, sa valeur éventuelle par la mesure C1 `unit_as_written`). À faire dans un lot dédié : migration
`ref.unit` + R56 + C1-43c (autorisation explicite requise) + catalogue TypeScript.

---

## F. Amorçage (métadonnées seulement)

11 référentiels, 13 méthodes ; **un seul contenu chargé** : les 4 codes du niveau simplifié humus (regroupement du
projet) ; **une seule méthode exécutable** : `slope_unit_conversion@1` (identité trigonométrique exacte, testée :
10 % → 5,7106°). Tout le reste est METADATA_ONLY (droits ou spécification non établis), donc non exécutable.

| Code | Rôle | Statut |
|---|---|---|
| `rp2008_reference`, `rp2008_horizon`, `rp2008_humus_forms`, `rp2008_redox` @2008 | PRIMARY_PROJECT_REFERENCE | METADATA_ONLY, RIGHTS_REVIEW_REQUIRED |
| `wrb@unverified` | SECONDARY_CROSSWALK_REFERENCE | METADATA_ONLY, VERSION_TO_VERIFY |
| `aisne_jamagne_15@1` | PRIMARY_PROJECT_REFERENCE (D-19) | METADATA_ONLY, BOUNDARIES_NOT_ESTABLISHED |
| `aisne_jamagne_16@1` | ALTERNATIVE_REFERENCE_VARIANT | METADATA_ONLY |
| `humus_simplified@1` | PRIMARY (D-33, regroupement) | CODES_LOADED (MULL, MODER, MOR, AMPHI) |
| `humusica@2018` | SECONDARY_CROSSWALK_REFERENCE | METADATA_ONLY, LICENSE_TO_VERIFY |
| `geppa_1981_wetland@2009` | PRIMARY (réglementaire) | METADATA_ONLY, CRITERIA_NOT_LOADED |
| `releve_variables_stationnelles@1` | CANDIDATE | METADATA_ONLY, USER_SUPPLIED_REFERENCE |
| méthodes Bruand 2004 (2 variantes) | PRIMARY_PROJECT_METHOD / METHOD_VARIANT | METADATA_ONLY, RIGHTS_REVIEW_REQUIRED |
| `ru_jamagne_baize_table@1` | LEGACY_FORESTRY_REFERENCE / REFERENCE_METHOD_CANDIDATE | METADATA_ONLY |
| `ru_al_majou`, `coarse_fragments_tetegan` @candidate | CANDIDATE / FUTURE_METHOD_CANDIDATE | METADATA_ONLY, NOT_STUDIED |
| `texture_class_aisne_jamagne_15@1` | PRIMARY_PROJECT_METHOD | METADATA_ONLY |
| `effective_depth@none`, `drainage@none` | CANDIDATE | METADATA_ONLY, NO_METHOD |
| `rp2008_reference_attachment`, `rp2008_humus_attachment`, `rp2008_redox_interpretation`, `geppa_wetland_assessment` @1 | PRIMARY_PROJECT_METHOD | METADATA_ONLY |
| `slope_unit_conversion@1` | TECHNICAL_CONVERSION | SPECIFICATION_LOADED |

Points ouverts consignés dans les métadonnées : variante du triangle utilisée par Bruand 2004 à vérifier contre
AISNE_JAMAGNE_15 ; édition WRB ; licence Humusica ; références exactes Al Majou et Tetegan.

---

## G. Tests

`packages/db/test/step5d_c2a_pedo_foundation.test.sql` (empreinte finale `fe5ec6f4…`, § 0.1) : **120 contrôles** (une transaction annulée, contrôle de résidu
C2A-99). Méthodes et référentiels TEST_ONLY créés dans la transaction ; données synthétiques (préfixe `c2a…`).

| Groupe | Contrôles | Couvre |
|---|---|---|
| C2A-00a–g | 7 | structure, RLS, gardes, droits d'écriture, interdits de nommage (station, diagnostic, score, aptitude…), C1 sans clé / colonne / trigger C2a |
| C2A-S00–S10 | 11 | arbitrages : D-6, D-19 = AISNE_JAMAGNE_15, 16 classes ALTERNATIVE, D-33, Humusica, Bruand, Jamagne / Baize, hydromorphie ≠ zone humide, g/cm³ reporté, méthodes non exécutables |
| C2A-R01–R06 | 6 | version obligatoire, contenu immuable, aucune suppression, application sans écriture |
| C2A-A01–A04 | 4 | adoption (décideur posé), motif, doublon, méthode inconnue |
| C2A-P01–P04 | 4 | protocole granulométrique |
| C2A-N01–N15 | 15 | normalisation distincte du brut, brut jamais écrasé, méthode obligatoire / adoptée / connue, texture de laboratoire ≠ terrain, NON_EVALUABLE motivé, référentiel du bon sujet, RP 2008 non chargé, faux décideur, même organisation, humus simplifié humain |
| C2A-K00–K23 (+ K18b) | 25 | calcul ≠ mesure, triangle non exécuté sans frontières, NON_EVALUABLE ≠ 0, granulométrie, texture tactile ≠ granulométrie, surface ≠ volume, densité, Bruand non exécutable, PARTIAL_RESULT, profil sans extrapolation, pente |
| C2A-I01–I15, E01–E03 | 18 | interprétation ≠ calcul, hydromorphie ≠ zone humide, arrêt de tarière ≠ profondeur exploitable, AMBIGUOUS, PARTIAL_MATCH, jugement humain, faux validateur, RP 2008 et humus METADATA_ONLY, preuves |
| C2A-H01–H16 | 16 | corrections, gardes, audit, méthode remplacée sans réécriture d'historique, source C1 corrigée → STALE_SOURCE |
| C2A-T01–T03 | 3 | pièces jointes même organisation |
| C2A-L01–L08 | 8 | RLS (lecture seule, autre organisation, collaboratrice), adoption par organisation |
| E2E-C2A-01–02 | 2 | brut → normalisé → calculé → interprété ; aucune station, essence ni score |
| C2A-99 | 1 | aucun résidu |

Contrôles négatifs (refus attendus, `expect_error`) : **69** ; contrôles de valeur : 51.

### G.1 Auto-contrôle par mutations

`packages/db/scripts/selftest-c2a-mutations.sh` (ajouté à `docker/runner/run-db-tests.sh`) : gabarit = migrations +
tous les tests existants sauf C2a ; témoin 120/120 PASS ; **24 mutations, 24 détectées** :

dérivé sans méthode ; version facultative ; adoption ignorée ; brut écrasé ; NON_EVALUABLE → 0 ; texture tactile
utilisée comme granulométrie ; surface → volume ; RU sans densité exigée ; méthode METADATA_ONLY exécutée ; arrêt de
tarière → profondeur exploitable (méthode quelconque) ; méthode remplacée réutilisée ; historique réécrit ; fuite RLS ;
même organisation retirée ; faux validateur ; hydromorphie et zone humide confondues ; station créée ; recommandation
d'essence créée ; texture de laboratoire normalisée comme terrain ; somme renormalisée ; granulométrie sans protocole ;
densité déclarée mesurée sans mesure ; RU de profil extrapolée ; source C1 remplacée réutilisée.

---

## H. Droits

- RP 2008 : aucune page, définition, clé, schéma ni illustration reproduits ; métadonnées bibliographiques seulement.
- Bruand, Duval, Cousin 2004 : aucune table numérique chargée ; RIGHTS_REVIEW_REQUIRED.
- Tableau Jamagne / Baize (document utilisateur) : aucune valeur en base ni dans git ; le manifeste reste hors git
  (`data/reference/user_supplied/5D_C1/`).
- Aucune licence inventée : `UNKNOWN` ou `TO_VERIFY` partout où elle n'est pas établie.
- Aucun PDF utilisateur copié, déplacé ni modifié.

---

## I. Non-régression locale (PostgreSQL 16.15 sans PostGIS)

| Chaîne | Résultat |
|---|---|
| Ordre des migrations | OK (34 fichiers) |
| `test-db.sh` | 0023 APPLIED, seconde passe idempotente ; base **1031/1031** (911 avant C2a + 120 C2a) ; spatial NOT_EXECUTED_MISSING_POSTGIS |
| Tests C1 (gelés), D2a, D1b | inclus dans 1031/1031, sans modification |
| Auto-contrôles | D1 10/10 (témoin 223), D2a 12/12 (témoin 105), C1 15/15 (témoin 131), **C2a 24/24** (témoin 120) |
| Unitaires | 245/245 |
| Combes de bout en bout | 26/26 |
| `run-5b` | 290/290, BLOCKED 2 (B16, B34, historiques), INFO 20 |
| `run-5da` (enchaîne `run-5c`) | 5C T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; 5D-A 10/10, inventaire 12/12, auto-contrôle 23/23 |
| Spatial (dont C1-S, search_path) | **non exécuté localement** (PostGIS absent) : Docker requis |

Preuves brutes : `docs/step-5/evidence/local-5d-c2a-2026-10-07/`.

---

## J. Limites et points ouverts avant C2b

1. Frontières exactes et tolérance de somme du triangle AISNE_JAMAGNE_15 (source primaire, version, géométrie).
2. Variante du triangle utilisée par Bruand 2004 (15, 16 ou autre) ; transcription exacte, paramètres et droits de
   la table SOLHYDRO.
3. Droits d'extraction structurée du RP 2008 (horizons, références, formes d'humus, caractères rédoxiques).
4. Critères GEPPA / arrêté de 2008 à charger (texte réglementaire public) : forme et version consolidée.
5. Unité g/cm³ (§ E.3) : lot dédié avec autorisation de modifier C1-43c.
6. OL / OF / OH : épaisseurs au-dessus de la surface minérale non exprimables dans C1.
7. D-16 (CRS), vocabulaire topographique, confinement, flux latéraux, drainage : ouverts, non bloquants.
8. Méthode de profondeur exploitable : aucune adoptée.

---

## K. Suite

C3 confirmé : **C3a** = corpus national des guides et catalogues de stations ; **C3b** = unités stationnelles et
clés. Aucun guide importé. C2b, C3, B1, D2b et 5D-E **non commencés**.

---

## L. Preuves

Dossier local `docs/step-5/evidence/local-5d-c2a-2026-10-07/` (sorties brutes locales, `SHA256SUMS.txt`,
`DELIVERABLES.sha256`, historique). Dossier Docker `docs/step-5/evidence/docker-5d-c2a-2026-10-07/` (§ 0).

## N. Commandes Docker exécutées par l'utilisateur

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

Résultats : § 0.
