# Étape 5A — Plan SQL final (migrations 0014–0017)

Statut : **IMPLÉMENTÉ — VALIDÉ sous Docker PostGIS le 2026-10-04 (base 433/433, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4).** Ce plan met en
œuvre `5A_SCHEMA_PROPOSE.md` (révision 3, validée). Aucune ligne réelle n'est insérée par ces migrations ni par
les tests (données 100 % synthétiques, annulées en fin de fichier). L'implémentation diffère du plan initial sur
les points listés au § 9 ; en cas de divergence, le § 9 et le code font foi.

## 0. Principes d'écriture

- Chaque migration : `SET ROLE foret_owner` … `RESET ROLE` ; aucune modification des migrations 0001–0013 ;
  aucune table de l'étape 4 touchée.
- Réutilisation des mécanismes 4A : `ref.guard_versioned`, `ref.setup_child`, `ref.check_active`,
  `ref.check_same_scope`, `app.decision_author()`, `audit.capture()`. Les nouvelles règles de visibilité (C4) sont
  posées par de nouvelles procédures, sans changer celles de 4A.
- Codes d'erreur : `23514` (contrainte métier), `42501` (droit, RLS, séparation des personnes), `23503`
  (référence absente ou invisible), `23505` (doublon).
- Constat hors périmètre, non corrigé en 5A : les référentiels 4A (`ref.*` versionnés) laissent lire une ligne
  plateforme quel que soit son statut ; il n'en existe aucune aujourd'hui. Alignement sur C4 à décider plus tard.

## 1. `0014_ref_territory.sql` — territoires (groupes d'essences : déplacés en 0015, correction B)

**Objets**

1. `ref.territory` : `id`, `kind` (CHECK 5 valeurs), `code`, `name`, `validity daterange NOT NULL`,
   `source_label NOT NULL`, `source_ref jsonb NOT NULL` (`kind`, `ref`) ; contraintes
   `territory_code_format` (format par type : département `^[0-9]{2}[AB]?$|^97[0-9]$`, région `^[0-9]{2}$`,
   commune `^[0-9][0-9AB][0-9]{3}$`, SER et pays : non vide), `territory_no_overlap`
   `EXCLUDE USING gist (kind WITH =, code WITH =, validity WITH &&)`.
2. `ref.territory_relation` : `subject_id`, `object_id` (FK), `relation` (CHECK `within`, `intersects`,
   `equals`), `validity`, `source_label`, `source_ref` NOT NULL ; `territory_relation_distinct CHECK (subject_id <> object_id)` ;
   `territory_relation_no_overlap EXCLUDE (subject_id =, object_id =, relation =, validity &&)` ;
   déclencheur `territory_relation_kinds` : `within` interdit d'un type « plus grand » vers un plus petit
   (pays ⊄ région…) ; aucune règle SER ↔ administratif imposée (relations déclarées et sourcées).
3. Fonctions `ref.territory_within(a uuid, b uuid, at date) RETURNS boolean` (récursive sur `within` / `equals`,
   bornée en profondeur) et `ref.territory_touches(a, b, at)`. `STABLE`, `search_path` fixé.
4. `ref.species_group` : `ref.add_versioned_columns` (portée, statut, source, auteur) + `code`, `version`,
   `label`, `definition NOT NULL` ; puis remplacement de la politique de lecture par la politique C4
   (§ 5) ; activation : `source_ref` obligatoire et ≥ 1 membre (déclencheur `species_group_activation`) ;
   empreinte calculée par `corpus.canonical_*` (créées en 0015) → l'activation d'un groupe n'est possible
   qu'une fois 0015 appliquée (aucune donnée avant).
5. `ref.species_group_member` : `group_id`, `species_code → ref.species(stable_code)`, `UNIQUE (group_id, species_code)` ;
   `ref.setup_child('species_group_member', 'species_group', 'group_id')`.

**Droits** : `ref.territory`, `ref.territory_relation` : `SELECT` pour `foret_app`, écriture réservée au
propriétaire (chargement sourcé, comme `ref.commune`). Groupes : écriture par circuit (0015).

**Tests** : QT01–QT07, QG01–QG04.

## 2. `0015_corpus_sources.sql` — schéma, relecture, documents, citations, termes

**Fondations**

1. `CREATE SCHEMA corpus` ; `GRANT USAGE` à `foret_app`.
2. Forme canonique en SQL, identique à `@foret/canonical` :
   `corpus.normalize_decimal(numeric) RETURNS text`, `corpus.canonical_json(jsonb) RETURNS text`
   (clés triées `COLLATE "C"`, clés ASCII imposées, aucun espace, entiers seulement, échappement JSON identique),
   `corpus.content_hash(jsonb) RETURNS char(64)` = `encode(sha256(convert_to(canonical_json(x), 'UTF8')), 'hex')`.
   Égalité avec TypeScript vérifiée par les tests (vecteurs figés, chaînes accentuées, caractères de contrôle).
3. `corpus.reviewer_grant` (`organization_id` NULL = plateforme) ; `reviewer_grant_platform_admin` : une
   habilitation plateforme n'est créée que par un `platform_admin` ; `UNIQUE (coalesce(organization_id, '0…'), user_id, capability) WHERE revoked_at IS NULL`.
4. `corpus.review_policy` : portée, `min_distinct_people CHECK IN (2, 3) DEFAULT 2`, `effective_from` ;
   fonction `corpus.policy_for(org uuid, at timestamptz) RETURNS int` (défaut 2).
5. `corpus.review_event` : append-only (`corpus.make_append_only`), RLS par portée de l'objet.
6. Fonctions de circuit, `SECURITY DEFINER`, `search_path` fixé, auteur = `app.current_user_id()` :
   `corpus.review(object_kind, object_id, action, note)` → contrôle habilitation (`corpus.has_capability`),
   transition permise (table de transitions § 4.1 de la proposition), séparation selon la politique, note
   obligatoire, écrit les colonnes `*_by` / `*_at` et l'événement. **Seul chemin** pour changer
   `review_status` (déclencheur `review_status_only_via_review` sur chaque table relue).
7. Procédures de mise en place : `corpus.setup_reviewed_table(t)` (colonnes de portée, statut, relecture,
   empreinte, provenance de promotion ; gardes ; RLS C4 ; audit) et `corpus.setup_child(t, parent, col)`.
8. Déclencheur générique `corpus.forbid_scope_change` : `organization_id` et `scope` immuables (toute ligne).

**Tables**

9. `corpus.source_document` (via `setup_reviewed_table`) : colonnes § 3.4 de la proposition ;
   contraintes `document_family CHECK (rule_family IN ('regulatory','cnpf_technical','other_technical'))`,
   `document_type CHECK (…)`, `document_legal_status CHECK (…)`, `document_dates CHECK (in_force_to IS NULL OR in_force_to > in_force_from)`,
   `document_natural_key UNIQUE (coalesce(organization_id,…), issuer, document_code, edition_as_written)` ;
   déclencheur d'activation : fichier, ≥ 1 territoire, `validated`, séparation des personnes, parent ACTIVE ou activé
   dans la même transaction, famille de l'annexe = famille du parent.
10. `corpus.document_territory` (enfant).
11. `corpus.citation` : `pdf_page_from int NOT NULL CHECK (≥ 1)`, `pdf_page_to int CHECK (≥ pdf_page_from)`,
    `page_label_from text`, `page_label_to text` (texte libre non vide si présent), `excerpt` avec
    `citation_excerpt_length` (plafond hors `regulatory`, valeur de plafond à fixer à la validation, ex. 300
    caractères), `extraction_method CHECK`, séparation `checked_by ≠ transcribed_by` par `corpus.review`.
12. `corpus.term` (via `setup_reviewed_table`) : `term_kind CHECK`, `vocabulary_document_id`,
    `citation_id NOT NULL` ; `term_station_catalog CHECK (term_kind <> 'station' OR vocabulary_document_id IS NOT NULL)` ;
    déclencheur : citation appartenant à `vocabulary_document_id` pour une station.

**Tests** : QD01–QD08, QC01–QC09, QW01–QW14, QL01–QL06 (parties documents), QH05 (forme canonique).

## 3. `0016_corpus_rules.sql` — variables, règles, portées, paramètres, relations

1. `corpus.variable` (via `setup_reviewed_table`) : § 3.8 ; `variable_metric CHECK ((origin = 'inventory_metric') = (metric_code IS NOT NULL))`,
   FK `metric_code → ref.metric`, `canonical_unit → ref.unit`, `variable_quantity CHECK ((value_type = 'quantity') = (canonical_unit IS NOT NULL))`.
2. `corpus.species_group_citation (species_group_id → ref.species_group, citation_id)`.
3. `corpus.rule` : `code`, portée, `rule_family CHECK (4 valeurs)` ; clé naturelle unique par portée.
4. `corpus.rule_version` (via `setup_reviewed_table`) : § 3.9 ;
   - `rule_version_force_family CHECK` (obligation / prohibition / conformity_condition ⇔ `regulatory` ;
     recommendation / reference_value / method ⇔ familles techniques ; manager_choice ⇔ `manager_decision`) ;
   - `effective daterange GENERATED ALWAYS AS (daterange(effective_from, effective_to, '[)')) STORED` ;
   - `rule_version_no_overlap EXCLUDE USING gist (rule_id WITH =, effective WITH &&) WHERE (status = 'ACTIVE')` ;
   - `rule_version_scope_modes CHECK` (trois modes non NULL) ;
   - `rule_version_condition_shape CHECK (jsonb_typeof(condition) = 'object' AND NOT jsonb_path_exists(condition, 'strict $.**.literal'))` ;
   - garde ACTIVE : seule mise à jour permise = `effective_to` NULL → date ≥ `effective_from`, via
     `corpus.close_rule_version(id, date, motif)` (journalisée) ; tout le reste refusé.
5. Enfants (`corpus.setup_child`, figés avec la version) : `rule_territory`, `rule_species`, `rule_species_group`,
   `rule_stage`, `rule_station`, `rule_parameter`, `rule_citation`.
   - `rule_parameter` : `name ~ '^[a-z][a-z0-9_]*$'`, `UNIQUE (rule_version_id, name)`, `unit → ref.unit`,
     `parameter_bounds CHECK (value_min IS NULL OR value_max IS NULL OR value_min <= value_max)`,
     `parameter_value_present CHECK` (au moins une borne ou des valeurs de catégorie),
     `citation_id NOT NULL`.
   - `rule_citation.role CHECK IN ('statement','scope','definition')`.
6. Activation (`corpus.check_rule_version_activation`, déclencheur sur passage à ACTIVE) : prérequis 1 à 8
   (§ 4.4 de la proposition) ; validation de la condition déléguée à `corpus.validate_condition(jsonb, version_id)`
   (opérateurs connus, variables ACTIVE, paramètres existants, `quantity_kind` paramètre = variable via
   `ref.unit.kind`) ; calcul de `content_hash` = `corpus.content_hash(corpus.rule_version_content(id))`.
7. `corpus.rule_relation` : `relation CHECK (6 valeurs)`, `created_by` imposé, `note` obligatoire pour
   `conflicts_with`, `deviates_from`, `contradicts_regulatory` ; `relation_distinct CHECK (from ≠ to)` ;
   `contradicts_regulatory` : `from` de famille `manager_decision`, `to` de famille `regulatory` et de force
   `obligation` / `prohibition` (sinon refus) ; append-only.
8. `corpus.rule_version_content(id) RETURNS jsonb` : contenu métier en clés naturelles (§ 8 de la proposition).

**Tests** : QV01–QV06, QA01–QA16, QH01–QH04, QL (règles).

## 4. `0017_corpus_manager.sql` — gestionnaire, conflits, promotion

1. `corpus.manager_decision` : `organization_id NOT NULL`, `property_id` (FK composite propriété ↔ organisation),
   `decided_by` imposé, `decided_at`, `motive NOT NULL` (non vide), `rule_version_id` de famille
   `manager_decision`, `superseded_at` ; append-only sauf `superseded_at` (une fois).
2. `corpus.conformity_conflict` : `relation_id UNIQUE`, `manager_decision_id`, `regulatory_version_id`,
   `status CHECK IN ('open','acknowledged','closed')`, `acknowledged_by/at/note`, `closed_at`, `closed_reason` ;
   déclencheur `AFTER INSERT ON corpus.rule_relation WHEN relation = 'contradicts_regulatory'` → crée le conflit
   `open` ; transitions : `open → acknowledged` (note, manager), `→ closed` uniquement par déclencheur
   (`superseded_at` posé sur la décision, version réglementaire archivée ou close) ; pas de `DELETE`.
   Aucune détection sémantique : seule la relation humaine crée un conflit.
3. Vue `corpus.open_conformity_conflicts` (`security_invoker`).
4. Promotion : `corpus.promotion` (§ 7 de la proposition) et `corpus.promote(object_kind, object_id, note)`
   (`SECURITY DEFINER`) : validateur plateforme ; source ACTIVE, non synthétique, pas une décision du
   gestionnaire ; dépendances en plateforme ACTIVE ou dans la même promotion ; copie en DRAFT / `checked` avec
   `promoted_from_*` ; à l'activation de la cible, `content_hash` cible = `source_content_hash`, sinon refus.

**Tests** : QM01–QM08, QP01–QP10.

## 5. Politiques RLS (C4)

Pour toute table relue `corpus.*` et `ref.species_group` :

```sql
-- lecture à l'usage normal
USING (status = 'ACTIVE' AND (organization_id IS NULL OR organization_id = app.current_org_id()))
-- lecture étendue (DRAFT, candidate, ARCHIVED) : habilitation de la portée
OR corpus.has_any_capability(organization_id)   -- NULL = habilitation plateforme
```

Écriture : uniquement par les fonctions de circuit et de promotion ; `INSERT` direct permis au transcripteur en
DRAFT / `candidate` de sa portée ; jamais d'`UPDATE` de portée. Décisions du gestionnaire et conflits : organisation
seulement, écriture par les managers.

## 6. Tests et outillage (réalisés)

| Fichier / outil | Contenu | Nombre | Résultat local |
| --- | --- | --- | --- |
| `packages/db/test/step5a_corpus.test.sql` | QT, QW, QD, QC, QG, QA, QH, QV, QM, QP, QL (synthétiques, comptes distincts) | 124 | 124/124 PASS |
| `packages/canonical/test/canonical.test.ts` | CN01–CN06 (vecteurs figés, refus des flottants, décimaux) | 7 contrôles | PASS |
| `packages/inventory-engine/test/` | IE45 : empreinte d'entrée HAND figée (non-régression de l'extraction) | 1 | PASS |
| `packages/rule-corpus/test/rule-corpus.test.ts` | PC01–PC14 (grammaire, littéraux, unités, empreinte, NOT_EVALUABLE) | 16 contrôles | PASS |
| `tooling/check-migration-order.ts` | 0014–0017 sans référence en avant | — | OK (26 fichiers) |
| `tooling/e2e/combes-e2e.sh` + `selftest-e2e.sh` | non-régression Combes | — | 26/26, 4/4 |

Contrôles base en local : **383/383** (259 existants + 124 nouveaux ; les 50 contrôles spatiaux ne s'exécutent
pas sans PostGIS). Unitaires : **229/229**. Attendu sous Docker après 5A : contrôles base **433** (309 + 124),
spatial 21/21, search_path 18/18, spatial étape 4 7/7, bout en bout 26/26, harnais 4/4.

## 7. Ordre de réalisation

1. `@foret/canonical` (extraction, vecteurs figés) → tests unitaires et non-régression Combes.
2. 0014 + tests QT, QG (activation des groupes testée après 0015).
3. 0015 + tests QD, QC, QW, QL partiels, QH05.
4. 0016 + `@foret/rule-corpus` + tests QV, QA, QH.
5. 0017 + tests QM, QP.
6. Passage local complet, puis livraison pour le passage Docker.

## 8. Points soumis avec ce plan (tranchés)

1. Plafond de longueur des extraits hors réglementaire (proposé : 300 caractères).
2. Lecture des versions ARCHIVED pour rejouer une évaluation passée : fonction d'historique en 5E (proposé), ou
   lecture étendue dès 5A.

Réponses apportées (validation du 2026-10-03) : 1. plafond de 300 caractères hors réglementaire, règle interne de
prudence et de traçabilité, pas une garantie juridique (`corpus.excerpt_limit()`) ; 2. pas d'élargissement de la
RLS aux versions ARCHIVED en 5A, fonction d'historique en lecture seule en 5E.

## 9. Écarts entre ce plan et l'implémentation

1. **Mécanismes propres au corpus** au lieu de `ref.guard_versioned` / `ref.setup_child` de 4A :
   `corpus.add_reviewed_columns(table)` (colonnes du circuit, contraintes `scope_org`, `hash_when_active`,
   `active_reviewed`, `two_people`, garde `corpus.guard_reviewed`, RLS C4, droits, audit) et
   `corpus.setup_child(table, parent, colonne)`. `ref.species_group` utilise les mêmes mécanismes.
2. **Groupes d'essences en 0015** (correction B), après les fondations du corpus ; `ref.species_group_citation`
   en 0016 sous le nom `corpus.species_group_citation`.
3. **Activation par `corpus.review(…, 'activate')`** : l'activation appelle `corpus.activation_check_<type>`,
   calcule `content_hash = corpus.content_hash(corpus.content_<type>(id))` puis, pour une cible de promotion,
   `corpus.check_promotion_target` (empreinte **et** période comparées séparément, correction D). Les citations
   passent de `checked` à ACTIVE sans étape `validate`.
4. **Citation** (correction E) : `file_page_from/to` (entier ≥ 1, optionnel), `printed_page_from/to` (texte),
   `article`, `section`, `locator` ; contrainte `citation_has_locator` (au moins un localisateur) ; page de
   fichier exigée quand le document porte `requires_file_page` (premier lot SRGS).
5. **Aucun nœud numérique** dans une condition, à toute profondeur (correction C) :
   `NOT jsonb_path_exists(condition, 'strict $.** ? (@.type() == "number")')`, en plus de la validation
   grammaticale de `corpus.check_condition` à l'activation.
6. **Territoires** (correction A) : `corpus.rule_territory_applies(version, lieux, date)` = territoire de chaque
   document d'énoncé ET chaque clause (OU à l'intérieur d'une clause) ; `intersects` n'étend jamais une portée ;
   `ref.territory_touches` sert uniquement au contrôle « la clause touche le territoire du document » à
   l'activation.
7. **Décisions du gestionnaire** : `corpus.record_manager_decision()` crée la version ACTIVE avec
   `review_status = 'decided'` (hors circuit à deux personnes) ; l'application ne peut pas créer de règle de
   famille `manager_decision` (RLS) et une telle version parvenue au circuit est refusée à l'activation.
8. **Déclencheurs dépendant de l'appelant en `SECURITY INVOKER`** : `corpus.guard_child` et
   `corpus.check_relation` testent `current_user` ; en `SECURITY DEFINER` ils voyaient toujours le
   propriétaire. Pour `guard_child`, le drapeau de session `corpus.copying` (réglable par toute session) aurait
   alors suffi à modifier les éléments d'un objet ACTIVE. Corrigé avant toute exécution validée ; test QW21.
9. La garde des objets ACTIVE ignore la colonne générée `effective` (dérivée de `effective_from/effective_to`),
   seule `effective_to` pouvant être posée une fois par `corpus.close_rule_version()`.
