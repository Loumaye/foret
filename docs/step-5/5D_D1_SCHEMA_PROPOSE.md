# 5D-D1a — Proposition de schéma : versions d'UG, successions, lecture à date, visite terrain, rattachements

**5D-D1a — SCHÉMA VALIDÉ POUR IMPLÉMENTATION** (2026-10-05, après la révision 2 ci-dessous). Portée : **validation
technique de conception uniquement** ; **aucune migration n'est encore écrite** ; **non validé juridiquement** ;
**5D-D1b non commencé**.

Date : 2026-10-05. **SCHÉMA DE CONCEPTION, NON IMPLÉMENTÉ.** Ce document ne crée aucune migration, aucune table,
aucun code, aucun test SQL, aucune donnée, aucun backfill. Aucune donnée Combes n'est modifiée, aucune règle, aucune
référence 5D-A. Les noms d'objets sont proposés à validation ; ils ne sont figés qu'en 5D-D1b.

**Révision 1 de la proposition (2026-10-05)**, sur demande de l'utilisateur, l'architecture générale étant retenue :

1. `valid_from` NULL = début non établi, **jamais** « depuis toujours » : `validity` est NULL dans ce cas, la version
   est temporellement non évaluable et sort de l'exclusion (§ 3.3) ;
2. `valid_to_recorded_at` remplace `closed_at` : la base sait depuis quand elle connaît la fin (§ 3.4) ;
3. visite : identité stable `core.field_visit` + révisions immuables `core.field_visit_revision` (§ 5.2) ;
4. succession `recomposition` (≥ 2 → ≥ 2) (§ 4) ;
5. `forest_parcel_id` porté par chaque version (§ 3.6) ;
6. supersessions par FK composites (même UG, même propriété ; même visite) (§ 3.7, § 4.1, § 5.2) ;
7. `form_ref jsonb` retiré : fiche telle qu'écrite seulement (§ 5.3) ;
8. D1-4 résolue ; D1-1 à D1-15 mises à jour (§ 16) ; plan de tests révisé (§ 14).

**Révision 2 (durcissement d'intégrité, 2026-10-05)** :

1. une version d'UG est source d'au plus une succession active et cible d'au plus une succession active (trigger
   différé avec verrou de ligne, au niveau de la version **logique**) (§ 4.3) ;
2. aucun `source_attachment_id` sur les nouveaux objets : pièces **exclusivement** par `core.attachment_link` (§ 8.1) ;
3. `version_no` = numéro d'**état métier** ; `record_no` = numéro de **correction** de cet état ; chaînes de correction
   `n → n + 1` imposées par FK composite + CHECK, sans trigger ; idem `revision_no` des visites (§ 3.9, § 5.2) ;
4. unicité des rattachements confirmés par **trois index uniques partiels**, un par type de sujet (§ 7.2) ;
5. les lectures à date exposent l'**incertitude temporelle** à côté d'un résultat daté (§ 3.5, § 11).

Sources lues : `5D_ARCHITECTURE_METIER_FORESTIERE.md` (R3, VALIDÉ POUR L'ARCHITECTURE MÉTIER : § 3 patrons, § 5 UG et
temporalité, § 6.3.5 rattachement, § 14.2 saisie terrain, § 16 roadmap, § 17 décisions) ; `5D_MATRICE_DONNEES_METIER.md`
(§ 1, § 2.1) ; `5D_GAPS_SOURCES.md` ; `STATUS.md` ; `docs/step-4/ANALYSE_FICHE_INVENTAIRE.md` (§ 3 rattachements).

Schéma audité : migrations `packages/db/migrations/0001` à `0019` (identiques octet pour octet dans le dépôt canonique
et dans la copie d'analyse) et le schéma réellement appliqué sous Docker PostGIS, `docs/phase-a/results/schema.sql`
(pg_dump, 13 812 lignes, 0001 → 0019 au statut `APPLIED`, `migration-status.txt`).

---

## 1. Audit de l'existant

### 1.1 Migrations et prochain numéro

| Constat | Valeur |
| --- | --- |
| Fichiers de migration | 28 : `0001`…`0008`, **pas de `0009`**, `0010`…`0019` ; migrations spatiales suffixées `s` (`0001s`, `0004s`, `0005s`, `0006s`, `0007s`, `0008s`, `0011s`) ; compléments `b` / `c` (`0004b`, `0005b`, `0005c`) |
| Dernière migration appliquée | `0019_corpus_effect_exception` |
| **Prochain numéro réel** | **`0020`** (et `0020s` pour la partie spatiale). `0009` n'est **pas** réutilisable : sur une base existante il s'appliquerait après `0019`, sur une base neuve avant `0010` ; l'ordre divergerait |
| Convention spatiale | une migration `NNNNs` s'exécute juste après `NNNN` avec PostGIS, et après toutes les autres sans PostGIS ; elle ne doit référencer aucune colonne ni table créée par une migration non spatiale de numéro supérieur (`tooling/check-migration-order.ts`) |
| Rôles | DDL sous `SET ROLE foret_owner` ; l'application tourne en `foret_app` (RLS) |

### 1.2 Foncier et unités (`core`)

| Objet | Colonnes utiles | Clés et contraintes | Mutabilité | Constat pour D1 |
| --- | --- | --- | --- | --- |
| `core.management_unit` | `id`, `organization_id`, `property_id`, `forest_parcel_id` (NOT NULL), `code`, `area_declared_ha`, `status` (`active` / `retired`), `created_at`, `stand_type_code`, `stand_type_label`, `geometry_status` (`absent` / `pending_gis_file` / `present`), `geometry_note` ; spatial (0006s) : `geom geo.multipolygon_l93`, `geo_import_feature_id`, `area_sig_ha` (générée, `geo.area_ha(geom)`) | PK `id` ; UNIQUE `(forest_parcel_id, code)` ; UNIQUE `(id, property_id)` ; FK `(forest_parcel_id, property_id)` → `forest_parcel` ; FK `(property_id, organization_id)` → `property` ; CHECK `geometry_status = 'present' ⇔ geom IS NOT NULL` | **modifiable** (politiques `tenant_update`, tests L12, L31, G08 qui font des `UPDATE`) ; audit `audit.capture()` | **une seule valeur par attribut, aucune période** : c'est l'identité **et** l'état courant. 27 UG Combes. Ne pas la remplacer |
| `core.forest_parcel` | `id`, `code`, `name`, `area_declared_ha`, géométrie comme ci-dessus | UNIQUE `(property_id, code)`, `(id, property_id)` | modifiable | non versionnée ; hors périmètre D1 |
| `core.cadastral_parcel` | section, numéro, INSEE / commune, surfaces, géométrie | UNIQUE `(id, property_id)` | modifiable | hors périmètre D1 |
| `core.mu_cadastral_link` | `management_unit_id`, `cadastral_parcel_id`, `area_declared_ha` | UNIQUE `(management_unit_id, cadastral_parcel_id)` | modifiable | lien porté par l'**identité**, pas par une version (décision D1-11) |
| `core.data_provenance` | `entity_type` (texte `^[a-z_]+$`), `entity_id`, `field_name`, `value_text`, `source_attachment_id`, `page`, `locator`, `excerpt`, `method` (`manual_transcription`, `pdf_text_extraction`, `visual_reading`, `deduction`, `user_statement`), `status`, `recorded_at`, `recorded_by` | FK `(property_id, organization_id)` ; index `(entity_type, entity_id, field_name)` | modifiable | réutilisable pour la provenance champ par champ d'une version d'UG (`entity_type = 'management_unit_version'`), **sans pièce** (`user_statement`) tant que sa FK simple vers `core.attachment` n'est pas durcie (D1-16, § 8.1) |
| `core.reconstruction_finding` | `kind` (`extracted`, `ambiguity`, `missing`, `area_difference`, `refused_hypothesis`, `requires_gis`, `out_of_scope`), `code`, `message`, `details`, `status` (`open` / `resolved` / `accepted`), résolution attribuée | FK `(property_id, organization_id)` | modifiable (résolution) | réutilisable pour signaler une incohérence foncière ou temporelle découverte (P9) ; aucune nouvelle table de constats |
| `core.attachment` / `core.attachment_link` | pièce (`organization_id`, `kind` ENUM, `sha256`, `sensitivity`, `taken_at`, `geom point_l93`) ; **aucun `property_id`** ; clés : PK `id`, UNIQUE `(organization_id, storage_key)` ; lien polymorphe `(attachment_id, entity_type, entity_id)` | UNIQUE `(attachment_id, entity_type, entity_id)` ; trigger `check_attachment_link_org` (pièce de la même organisation que le lien) | lien modifiable | **seul mécanisme retenu** pour les pièces des nouveaux objets (§ 8.1). Constat : 10 FK existantes `REFERENCES core.attachment(id)` sont simples (une FK n'applique pas la RLS) ; hors périmètre D1 (D1-16) |
| `core.property` | `psg_start`, `psg_end` (CHECK fin > début), surfaces déclarées | UNIQUE `(id, organization_id)` | modifiable | la période du PSG est une **déclaration** ; elle ne fixe aucune date de version |

### 1.3 Inventaire (`inv`)

| Objet | Rôle | Constat pour D1 |
| --- | --- | --- |
| `inv.inventory_campaign` | campagne dendrométrique (`code`, `observed_from` / `observed_to`, protocole principal, pièce source, statut d'import) | spécifique à l'inventaire ; **ne pas** en faire une visite |
| `inv.field_session` | jour de terrain d'une campagne (`campaign_id` NOT NULL, `observed_on`, `label_as_written`, `protocol_version_id` vers `ref.inventory_protocol_version`, `import_batch_id`) ; **immuable** (`inv.forbid_mutation`) | liée à une campagne et à un protocole d'inventaire : pas générique (§ 5.2) |
| `inv.plot` / `inv.plot_revision` | identité de placette + révisions immuables (`supersedes_revision_id` UNIQUE, `revision_reason` obligatoire si correction) ; `observed_on`, `date_as_written`, `*_as_written`, position (`position_status` `unknown` / `measured` / `digitized` ⇔ `geom point_l93`) ; vue `inv.plot_active_revision` | **patron P1** à reprendre pour la visite (révision par supersession) |
| `inv.assignment_group` | hypothèse de rattachement d'un **sujet** (`plot_id` XOR `stratum_id`) à un **niveau** (`cadastral_parcel`, `forest_parcel`, `management_unit`, `declared_stand`) ; `status` (`unknown`, `candidate`, `ambiguous`, `confirmed`) ; `basis` (`written_on_sheet`, `deduced`, `human_decision`) ; `rule_code`, `evidence` ; décision humaine datée et motivée ; `superseded_at` | **patron P2**, à généraliser (§ 7) |
| `inv.assignment_target` | cible(s) d'un groupe : exactement une colonne parmi `cadastral_parcel_id`, `forest_parcel_id`, `management_unit_id`, `declared_stand_description_id` | à étendre d'une colonne `management_unit_version_id` |

Mécanismes déjà en place sur les rattachements (à conserver tels quels) :

| Mécanisme | Effet |
| --- | --- |
| CHECK `status = 'confirmed' ⇔ basis = 'human_decision'` ; `human_decision ⇔ decided_by, decided_at, decision_note` | aucun confirmé sans décision humaine motivée |
| CHECK `status <> 'confirmed' OR import_batch_id IS NULL` + trigger `before_assignment_group` | un import ne crée jamais de rattachement confirmé |
| trigger différé `check_assignment_cardinality` | `unknown` = 0 cible, `candidate` / `confirmed` = 1, `ambiguous` ≥ 2 |
| trigger `check_assignment_target` | la colonne cible correspond au niveau |
| index unique partiel `assignment_group_one_confirmed` sur `(COALESCE(plot_id, stratum_id), level)` WHERE `confirmed` et non clos | au plus un confirmé actif par sujet et niveau |
| trigger `after_assignment_confirmed` | une confirmation clôt (`superseded_at`) les hypothèses non confirmées du même sujet et niveau |
| trigger `allow_only_supersede` ; cibles immuables (`forbid_mutation`) | seule la clôture d'un groupe est permise ; jamais de suppression |

État Combes (référence `tooling/e2e/combes-golden.json`) : 169 groupes, 205 cibles, **0 confirmé** ; 27 UG ; 0 placette
positionnée ; 1 campagne, 9 strates, 53 placettes. **Rien de cela n'est touché par D1.**

### 1.4 Sécurité, audit, identité, temporalité

| Élément | Existant | Réutilisation |
| --- | --- | --- |
| Contexte de session | `app.set_context(user, org)`, `app.current_user_id()`, `app.current_org_id()`, `app.current_member_role()` (table `app.session_context`, par backend et transaction) | tel quel |
| Droits | `app.can_manage()` (platform_admin, manager), `app.can_write()` (+ collaborator), `app.can_access_property(property_id, 'read' / 'write')` (accès par propriété via `core.property_access`) | tel quel |
| Auteur d'une décision | `app.decision_author()` (utilisateur courant si `foret_app`) ; triggers `inv.stamp_decision` / `before_assignment_group` qui posent `decided_by`, `decided_at` | même patron |
| Politiques RLS | sur chaque table métier : `owner_all` (foret_owner) ; `tenant_read` (org = courante ET `can_access_property(property_id)`) ; `tenant_insert` / `tenant_update` (… `'write'`) ; `tenant_delete` (org ET `can_manage()`) | mêmes quatre politiques, générées comme en 0006 / 0011 |
| Cohérence d'organisation | **par clés étrangères composites** : `(property_id, organization_id)` → `core.property(id, organization_id)` et `(x_id, property_id)` → `x(id, property_id)` ; pièces jointes : trigger `check_attachment_link_org` | même patron : aucun nouveau mécanisme |
| Audit | `audit.audit_event` (partitionné par mois, `FORCE ROW LEVEL SECURITY`, ancienne et nouvelle ligne en JSONB, `reason` = `app.change_reason`) ; trigger `audit.capture()` AFTER INSERT/UPDATE/DELETE | un trigger `*_audit` par nouvelle table |
| Immuabilité | `inv.forbid_mutation()`, `inv.allow_only_supersede()`, `audit.forbid_mutation()` | à reprendre (fonctions équivalentes dans `core`, ou appel des fonctions `inv` : décision D1-12) |
| Temporalité existante | `ref.commune` / `ref.territory` : `validity daterange` + `EXCLUDE USING gist (code WITH =, validity WITH &&)` ; `corpus.rule_version` : `effective_from` / `effective_to date`, `effective daterange GENERATED ('[)')`, CHECK fin > début, EXCLUDE sans chevauchement, clôture unique par fonction | **patron à reprendre** pour la validité des versions d'UG |
| Extensions | `pgcrypto` (`gen_random_uuid()`), **`btree_gist`** (exclusions avec `=` sur uuid), `citext`, PostGIS (spatial) | disponibles |
| Géométries | domaines `geo.multipolygon_l93` (MultiPolygon, 2154, `ST_IsValid`) et `geo.point_l93` ; `geo.area_ha()` ; contrôles par fonctions de rapport à tolérance obligatoire (`core.check_mu_overlaps`, `check_mu_outside_forest_parcel`, `check_mu_gaps`…) ; import `core.import_geojson_polygon` (géométrie originale conservée, réparation seulement si autorisée) | domaines et fonctions de rapport réutilisés ; aucune contrainte topologique forte |
| Identifiants | UUID `gen_random_uuid()` ; codes métier texte non vides, uniques par parent | idem |

---

## 2. Vue d'ensemble du schéma proposé (révision 1)

```
core.property ─┬─ core.forest_parcel ◄──────────────────────────────┐ (parcelle applicable à CETTE version)
               │        ▲ (état courant hérité, modifiable)          │
               │        │                                             │
               ├─ core.management_unit  ── IDENTITÉ STABLE (inchangée ; état courant hérité, non temporel)
               │        │ 1
               │        │ n
               │  core.management_unit_version ── ÉTAT PENDANT UNE PÉRIODE
               │     forest_parcel_id ─────────────────────────────────┘
               │     valid_from / valid_to ; validity = NULL si début non établi
               │     recorded_at / valid_to_recorded_at / superseded_at
               │     supersedes_version_id → même UG, même propriété (FK composite)
               │        ▲ source | target
               │  core.management_unit_succession_link
               │        │
               │  core.management_unit_succession  (subdivision | merge | rectification | recomposition)
               │        │ 1..n                      supersedes_succession_id → même propriété (FK composite)
               │  core.management_unit_succession_reason (code normalisé libre + texte ; D-8 ouvert)
               │
               └─ core.field_visit  ── IDENTITÉ STABLE DE VISITE (minimale)
                        │ 1
                        │ n
                  core.field_visit_revision ── ÉTAT IMMUABLE (date, auteur, n° de relevé, fiche telle qu'écrite,
                        ▲                     lieu, position, note, origine de saisie) ; supersedes → même visite
                        │ (révision sur laquelle repose l'hypothèse, facultative)
               inv.assignment_group (ÉTENDU : sujet plot | stratum | field_visit ;
                        │            niveau + 'management_unit_version' ; purpose observed_location | analytic_projection)
                        │ 1..n
               inv.assignment_target (+ management_unit_version_id)

Réutilisés sans changement : core.data_provenance, core.attachment_link, core.reconstruction_finding,
audit.audit_event, app.*, politiques RLS, domaines geo.*.
Lots futurs (non créés) : relevés C1 / C2 / B2 / D2 → field_visit_revision_id (+ field_visit_id) ;
diagnostics C3 / D3 → management_unit_version_id ; PSG figé → cite des lignes immuables.
```

**Nouveaux objets nécessaires (6 tables)** : `core.management_unit_version`, `core.management_unit_succession`,
`core.management_unit_succession_link`, `core.management_unit_succession_reason`, `core.field_visit`,
`core.field_visit_revision`. **Objets étendus** : `inv.assignment_group`, `inv.assignment_target` (colonnes, CHECK,
index, deux fonctions de trigger). Aucun autre objet existant n'est modifié.

---

## 3. Versions d'UG et temporalité

### 3.1 Identité et version

- `core.management_unit` **reste l'identité stable** (id, propriété, organisation). Elle n'est ni supprimée ni
  remplacée. Ses colonnes d'état (`forest_parcel_id`, `code`, `area_declared_ha`, `geom`, `status`, `stand_type_*`)
  restent l'**état courant hérité de l'étape 3**, non temporel et **modifiable** (tests L12, L31, G08 ; reconstruction
  Combes ; fonctions `core.check_mu_*`).
- `core.management_unit_version` porte **l'état pendant une période**. Elle ne lit jamais l'état courant hérité : une
  modification ultérieure de `core.management_unit` (code, parcelle, géométrie) **n'altère aucune version**. Les
  **lectures temporelles utilisent exclusivement les versions** (D1-7).
- Une UG peut n'avoir **aucune** version (toutes les UG existantes, § 9) : la lecture à date répond « aucune version
  enregistrée ».
- Aucune synchronisation automatique dans un sens ou dans l'autre ; une vue de divergence les compare (§ 11).

### 3.2 Colonnes proposées de `core.management_unit_version`

| Colonne | Type | Justification |
| --- | --- | --- |
| `id` | uuid PK `gen_random_uuid()` | convention |
| `organization_id`, `property_id` | uuid NOT NULL | cohérence d'organisation par FK composites ; RLS |
| `management_unit_id` | uuid NOT NULL | identité ; FK `(management_unit_id, property_id)` → `core.management_unit(id, property_id)` |
| **`forest_parcel_id`** | uuid NOT NULL | **parcelle forestière applicable à CETTE version** ; FK `(forest_parcel_id, property_id)` → `core.forest_parcel(id, property_id)` (même propriété, donc même organisation par transitivité). Indépendante de l'état courant mutable de l'identité (§ 3.6) |
| `version_no` | integer NOT NULL > 0 | **numéro d'état métier** de l'UG (§ 3.9) ; identique pour toutes les corrections d'un même état |
| `record_no` | integer NOT NULL > 0 | **numéro de correction** de cet état : 1 = premier enregistrement, n + 1 = correction de n (§ 3.9) ; UNIQUE `(management_unit_id, version_no, record_no)` |
| `valid_from` | date NULL | début de validité ; **NULL = début NON ÉTABLI** (jamais « depuis toujours ») |
| `valid_to` | date NULL | fin exclusive ; NULL = aucune fin enregistrée |
| `validity` | daterange GENERATED ALWAYS AS (`CASE WHEN valid_from IS NULL THEN NULL ELSE daterange(valid_from, valid_to, '[)') END`) STORED | **NULL quand le début n'est pas établi** : la version est alors temporellement non évaluable (§ 3.3) |
| `valid_to_recorded_at` | timestamptz NULL | **instant où la base a connu `valid_to`** (§ 3.4) |
| `code` | text NOT NULL non vide | le code peut changer d'une période à l'autre |
| `label` | text NULL | libellé de période s'il existe |
| `area_declared_ha` | numeric(12,4) NULL ≥ 0 | surface **déclarée** de la période, distincte de la surface SIG |
| `basis` | text NOT NULL ∈ (`document`, `human_decision`, `technical_import`) | nature de l'origine |
| `justification` | text NULL ; obligatoire si `basis = 'human_decision'` | motif écrit |
| (pas de `source_attachment_id`) | — | documents sources par `core.attachment_link` (`entity_type = 'management_unit_version'`) (§ 8.1) ; provenance champ par champ dans `core.data_provenance` : sans pièce, seule la méthode `user_statement` est admise par la contrainte existante `data_provenance_source_required` ; l'usage avec pièce attend D1-16 (FK simple) |
| `decided_by`, `decided_at` | | posés par trigger pour `human_decision` |
| `recorded_at` | timestamptz NOT NULL DEFAULT now() | temps d'enregistrement de la ligne |
| `recorded_by` | uuid DEFAULT `app.decision_author()` | auteur de l'écriture |
| `supersedes_version_id`, `supersedes_record_no` | uuid NULL ; integer NULL ; `supersedes_version_id` UNIQUE | correction ; **FK composite** `(supersedes_version_id, management_unit_id, property_id, version_no, supersedes_record_no)` → `management_unit_version(id, management_unit_id, property_id, version_no, record_no)` ; CHECK `record_no = supersedes_record_no + 1` (§ 3.7, § 3.9) |
| `supersede_reason` | text ; obligatoire si `supersedes_version_id` | motif de correction |
| `superseded_at` | timestamptz NULL | clôture de l'enregistrement remplacé |
| **spatial (0020s)** `geom`, `geometry_status`, `geometry_note`, `geo_import_feature_id`, `area_sig_ha` (générée) | comme l'existant | géométrie propre à la période ; `present ⇔ geom` ; SRID, type et validité par le domaine `geo.multipolygon_l93` |

Non retenus : `source_attachment_id` (§ 8.1) ; `status` de version (la période suffit) ; `stand_type_*` (relève de D2 / D3) ; liens cadastraux par
version (D1-11) ; `closed_at` (remplacé par `valid_to_recorded_at`, § 3.4).

### 3.3 NULL de validité ≠ infini

Dans PostgreSQL, une borne NULL d'un `daterange` signifie « non bornée ». `daterange(NULL, x)` affirmerait donc une
validité **depuis toujours**, ce que le modèle interdit. D'où la colonne générée conditionnelle :

```
validity = CASE WHEN valid_from IS NULL THEN NULL
                ELSE daterange(valid_from, valid_to, '[)') END
```

| Cas | `validity` | Lecture à une date T |
| --- | --- | --- |
| début connu, fin connue | `[from, to)` | valable si `T ∈ [from, to)` |
| début connu, pas de fin enregistrée | `[from, )` | valable si `T >= from` (version ouverte) |
| **début non établi** (fin connue ou non) | **NULL** | **jamais** retenue comme version valable à T : résultat **NON ÉVALUABLE**, avec la liste des versions à début non établi |

Conséquences :

- La version à début non établi reste **visible dans l'historique** (« début non établi », et fin si connue).
- Elle **ne participe pas** à l'exclusion temporelle : `EXCLUDE … WHERE (superseded_at IS NULL AND validity IS NOT NULL)`.
  (Une valeur NULL ne produit de toute façon aucun conflit d'exclusion ; le prédicat rend la règle explicite.)
- Un **contrôle de qualité** signale : plusieurs versions actives non évaluables d'une même UG ; une version non
  évaluable coexistant avec des versions datées ; une version ouverte (`valid_to` NULL) alors qu'une version datée
  postérieure existe.
- Une fin connue sans début (`valid_from` NULL, `valid_to` renseigné) est admise : la version reste non évaluable.
- `valid_to > valid_from` est imposé seulement quand les deux sont connus.

### 3.4 Connaissance de `valid_to` dans le temps : `valid_to_recorded_at`

Objectif : reconstruire « l'état du monde à T, tel que la base le connaissait à R ».

| Situation | `valid_to` | `valid_to_recorded_at` |
| --- | --- | --- |
| aucune fin | NULL | NULL |
| fin connue dès l'insertion | renseignée | **= `recorded_at`** (posé par trigger à l'insertion, jamais fourni par le client) |
| fin ajoutée plus tard (clôture) | renseignée par la fonction de clôture | **= instant de la clôture** |

CHECK : `(valid_to IS NULL) = (valid_to_recorded_at IS NULL)` ; `valid_to_recorded_at >= recorded_at`.

Écritures autorisées après l'insertion (une seule fois chacune, par fonction dédiée, auditée, motif dans
`app.change_reason`) :

1. **clôture** : `valid_to` NULL → date, `valid_to_recorded_at` = now() — **seule modification métier autorisée
   sur la borne de fin** ;
2. **remplacement** : `superseded_at` NULL → now(), lors de l'insertion d'une correction.

Tout le reste est immuable (trigger). Une table bitemporelle complète n'est pas nécessaire : ce mécanisme suffit.

### 3.5 Lectures à date

**Selon l'état actuel de la base** (version de l'UG U à T) :

```
superseded_at IS NULL AND validity IS NOT NULL AND validity @> T
```

**Telle que la base la connaissait à R** :

```
recorded_at <= R AND (superseded_at IS NULL OR superseded_at > R)
AND valid_from IS NOT NULL AND T >= valid_from
AND (valid_to IS NULL OR valid_to_recorded_at > R OR T < valid_to)
```

(la fin ne s'applique que si `valid_to_recorded_at <= R`).

Résultats possibles, toujours explicites : **une version** ; **aucune version enregistrée** ; **non évaluable**
(seules des versions à début non établi existent, listées) ; **conflit** (plus d'une version, possible seulement
« telle que connue à R » pendant une correction : signalé, jamais tranché).

**Incertitude temporelle exposée dans le résultat** : quand une version datée correspond à T **et** qu'il existe,
pour la même UG, une ou plusieurs versions actives à début non établi, le résultat reste la version datée, mais il
porte explicitement l'incertitude (champ booléen d'incertitude + liste des versions non évaluables coexistantes +
code d'avertissement ; noms définitifs fixés en D1b). « MATCH daté avec version non évaluable coexistante » n'est
donc jamais présenté comme « MATCH certain ». Aucune interprétation supplémentaire : l'outil ne dit pas laquelle
est vraie. L'information figure aussi dans `mu_temporal_issues`, mais **pas seulement** là. La période du PSG
(`core.property.psg_start` / `psg_end`) n'entre jamais dans ces conditions.

### 3.6 Parcelle forestière d'une version

- `forest_parcel_id` est **porté par chaque version**, NOT NULL, et lu par les lectures temporelles. L'identité garde
  son propre `forest_parcel_id` (état courant hérité, modifiable) : le modifier n'altère aucune version.
- Cela ne signifie pas qu'une UG change normalement de parcelle. Un changement de parcelle passe par une **succession
  `rectification`** (§ 4) ; deux versions consécutives d'une même UG sur des parcelles différentes **sans** succession
  sont **signalées** par la vue de contrôle, sans être bloquées (reconstruction historique).
- **Géométrie et contrôle « version dans parcelle »** : le rapport spatial compare la géométrie de la version à la
  géométrie de **sa** parcelle (`version.forest_parcel_id`). Limite documentée : la parcelle forestière n'est pas
  versionnée ; le contrôle utilise sa géométrie courante. Aucune contrainte forte.
- **Lecture à date** : la parcelle retournée est celle de la version, jamais celle de l'identité.

### 3.7 Supersession : même UG, même propriété, même état, numéro suivant

- UNIQUE `(id, management_unit_id, property_id, version_no, record_no)` sur `management_unit_version` ;
- FK composite `(supersedes_version_id, management_unit_id, property_id, version_no, supersedes_record_no)` →
  `management_unit_version(id, management_unit_id, property_id, version_no, record_no)` : **une correction ne peut
  viser qu'un enregistrement de la même UG, de la même propriété et du même état métier** ;
- CHECK `record_no = supersedes_record_no + 1` et `(supersedes_version_id IS NULL) = (record_no = 1)` (avec
  `supersedes_record_no` NULL ⇔ `supersedes_version_id` NULL) : la chaîne `1 → 2 → 3` est imposée, `1 → 3` impossible ;
- UNIQUE `supersedes_version_id` : une seule correction par enregistrement (chaîne linéaire) ;
- trigger différé : chaque ligne remplacée doit avoir son `superseded_at` posé, et seule une ligne qui a un successeur
  peut être remplacée.

Ces contrôles sont **déclaratifs** (FK + CHECK + UNIQUE) : aucune comparaison par trigger n'est nécessaire pour la
chaîne des numéros.

### 3.8 Pas d'écrasement : l'exemple 2026 → 2031

1. 2026 : version V1 de A (`valid_from` = date décidée, `valid_to` NULL). Une visite de 2026 est rattachée à V1.
2. 2031, en une transaction : clôture de V1 (`valid_to`, `valid_to_recorded_at` = now()) ; création des identités A1,
   A2 et de leurs premières versions ; succession `subdivision` (source V1, cibles A1 v1 et A2 v1) et ses motifs.
3. Lue « telle que connue en 2027 », V1 est ouverte ; lue aujourd'hui, elle est close en 2031. La visite de 2026
   **reste rattachée à V1** ; aucune ligne d'observation ni de rattachement n'est modifiée. Une projection vers A1 / A2
   est un **nouveau** groupe (§ 7).

### 3.9 Sémantique de `version_no` et `record_no` : état suivant ≠ correction

| Concept | Colonne | Création | Exemple |
| --- | --- | --- | --- |
| **État métier suivant** (nouvelle période, nouvelle géométrie, nouveau code…) | nouveau `version_no`, `record_no = 1` | une nouvelle ligne sans `supersedes_*` ; `version_no` n'existe pas encore pour l'UG (UNIQUE partiel `(management_unit_id, version_no) WHERE record_no = 1`) | A v1 (2026) puis A v2 (2031, après rectification de limite) |
| **Correction d'un enregistrement** (erreur de saisie d'un état déjà enregistré) | même `version_no`, `record_no + 1` | ligne qui supersède l'enregistrement précédent du **même** état | A v1 r1 (surface mal saisie) → A v1 r2 (surface corrigée) |

Précisions :

- `version_no` est un **rang d'enregistrement des états**, attribué à la création de l'état ; il ne dit **rien** de
  l'ordre chronologique, qui se lit par `validity` (un état ancien reconstitué tardivement peut recevoir un
  `version_no` plus grand qu'un état plus récent). Les trous de numérotation sont admis et signalés par la vue de
  qualité.
- Une citation qui doit suivre les corrections désigne l'état logique `(management_unit_id, version_no)` ; une
  citation qui fige ce qui a été lu (PSG, calcul) désigne l'enregistrement (`id`).
- Les contrôles qui portent sur un **état** (unicité de succession, § 4.3) raisonnent sur `(management_unit_id,
  version_no)` et non sur l'`id` d'un enregistrement, pour qu'une correction ne permette pas de contourner la règle.
- Visites : `revision_no` ne concerne que les **corrections** d'une même visite (une nouvelle visite est une nouvelle
  identité) ; chaîne `n → n + 1` imposée de la même manière (§ 5.2).

---

## 4. Successions

### 4.1 Objets

**`core.management_unit_succession`** :

| Colonne | Type | Note |
| --- | --- | --- |
| `id`, `organization_id`, `property_id` | uuid | FK `(property_id, organization_id)` ; UNIQUE `(id, property_id)` |
| `kind` | text NOT NULL ∈ (`subdivision`, `merge`, `rectification`, `recomposition`) | **type structurel** (CHECK) ; pas de `other` |
| `effective_on` | date NULL | date de l'événement ; NULL = non établie |
| `justification` | text NOT NULL non vide | |
| `basis` | text NOT NULL ∈ (`document`, `human_decision`) | `human_decision` ⇒ `decided_by`, `decided_at` posés par trigger |
| (pas de `source_attachment_id`) | — | pièces par `core.attachment_link` (`entity_type = 'management_unit_succession'`) |
| `recorded_at`, `recorded_by` | | |
| `supersedes_succession_id`, `supersede_reason`, `superseded_at` | | correction ; **FK composite** `(supersedes_succession_id, property_id)` → `management_unit_succession(id, property_id)` ; CHECK ≠ `id` |

**`core.management_unit_succession_link`** : `succession_id`, `management_unit_version_id`, `role` ∈ (`source`,
`target`) ; UNIQUE `(succession_id, management_unit_version_id)` (jamais source et cible à la fois) ; FK composites
`(succession_id, property_id)` et `(management_unit_version_id, property_id)` ; immuable.

**`core.management_unit_succession_reason`** : `succession_id`, `reason_code` text NULL (`^[a-z][a-z0-9_]*$`, sans
liste fermée), `reason_text` text NULL, CHECK `num_nonnulls(reason_code, reason_text) >= 1` ; plusieurs lignes par
succession ; immuable. **Le motif métier reste séparé du type** ; D-8 n'est pas figé.

### 4.2 Cardinalités (trigger différé en fin de transaction)

| Type | Sources | Cibles |
| --- | --- | --- |
| `subdivision` | 1 | ≥ 2 |
| `merge` | ≥ 2 | 1 |
| `rectification` | 1 | 1 |
| `recomposition` | ≥ 2 | ≥ 2 |

Contrôles applicatifs (vue, validation humaine) : dates des sources, des cibles et `effective_on` cohérentes quand
elles sont connues.

### 4.3 Une version, au plus une succession active de chaque côté

Règle : un **état** de version d'UG `(management_unit_id, version_no)` est **source d'au plus une** succession non
remplacée et **cible d'au plus une** succession non remplacée. Il peut être cible d'un événement (sa création) puis
source d'un événement ultérieur. Exemple admis : V1 → (subdivision) → V2, puis V2 → (subdivision) → V3 + V4. Exemple
refusé : V1 source d'une subdivision active **et** d'une rectification active.

Analyse :

| Solution | Verdict |
| --- | --- |
| Index unique sur `succession_link (management_unit_version_id, role)` | insuffisant : `superseded_at` est sur la table parent ; une succession remplacée bloquerait à tort sa correction ; ne voit pas deux enregistrements d'un même état |
| Recopier `superseded_at` dans les liens + index unique partiel | possible, mais introduit une dénormalisation à maintenir par trigger, et un index partiel n'est pas différable (ordre d'écriture imposé lors d'une correction) |
| **Trigger de contrainte différé (fin de transaction)** | **retenu** : même patron que `inv.check_assignment_cardinality` |

Trigger retenu (`CONSTRAINT TRIGGER … DEFERRABLE INITIALLY DEFERRED`, sur INSERT de `management_unit_succession_link`
et sur la pose de `superseded_at` d'une succession) :

1. pour chaque état concerné, **verrouille** les enregistrements de cet état (`SELECT … FOR UPDATE` sur
   `management_unit_version` ; un verrou de ligne n'est pas une modification et ne déclenche pas le trigger
   d'immuabilité) : deux transactions concurrentes qui visent le même état sont sérialisées ;
2. compte, pour cet état et ce rôle, les successions **non remplacées** (`superseded_at IS NULL`) qui le citent par
   l'un quelconque de ses enregistrements ;
3. refuse si le compte dépasse 1.

Une succession remplacée est ignorée ; sa correction (même transaction ou ultérieure) est admise si elle est elle-même
cohérente. Les diagnostics cités comme preuves viendront par une table additive quand ils existeront
(5D-C3 / D3) ; d'ici là : `justification`, motifs, pièces jointes (`core.attachment_link`).

---

## 5. Visite terrain commune

### 5.1 Choix de l'objet : option C (transverse, dans `core`)

| Option | Analyse | Verdict |
| --- | --- | --- |
| A. Généraliser `inv.field_session` | campagne d'inventaire et protocole d'inventaire obligatoires, schéma `inv`, données Combes : relâcher ces contraintes testées | rejetée |
| B. Objet `core` qui remplace les sessions | duplication et migration des données Combes | rejetée |
| **C. Objet `core` nouveau ; `inv.field_session` s'y rattachera en D2 (facultatif)** | aucun changement de `inv.field_session` en D1 ; aucune visite inventée pour Combes | **retenue** |

### 5.2 Identité et révision : modèle B retenu

| Modèle | Avantages | Inconvénients | Verdict |
| --- | --- | --- | --- |
| A. une ligne = une révision | une seule table | une correction crée un nouvel `id` : les relevés C1 / C2 / B2 / D2 et les rattachements qui citent la visite pointeraient vers une ligne remplacée ; pas d'identité stable à citer | rejeté |
| **B. `core.field_visit` (identité) + `core.field_visit_revision` (état immuable)** | identité stable pour les rattachements et les relevés ; révisions citables ; **même patron que `inv.plot` + `inv.plot_revision`** | deux tables | **retenu** |

**`core.field_visit`** (identité minimale, immuable) :

| Colonne | Note |
| --- | --- |
| `id`, `organization_id`, `property_id` | FK `(property_id, organization_id)` ; UNIQUE `(id, property_id)` |
| `created_at`, `created_by` | technique |

**`core.field_visit_revision`** (état immuable) :

| Colonne | Type | Note |
| --- | --- | --- |
| `id`, `organization_id`, `property_id` | uuid | UNIQUE `(id, property_id)`, `(id, visit_id)` |
| `visit_id` | uuid NOT NULL | FK `(visit_id, property_id)` → `core.field_visit(id, property_id)` |
| `revision_no` | integer NOT NULL > 0 | UNIQUE `(visit_id, revision_no)` |
| `supersedes_revision_id`, `supersedes_revision_no` | uuid NULL ; integer NULL ; `supersedes_revision_id` UNIQUE | **FK composite** `(supersedes_revision_id, visit_id, supersedes_revision_no)` → `field_visit_revision(id, visit_id, revision_no)` : même visite ; CHECK `revision_no = supersedes_revision_no + 1` ; CHECK `(supersedes_revision_id IS NULL) = (revision_no = 1)` et `(supersedes_revision_id IS NULL) = (supersedes_revision_no IS NULL)` : chaîne `1 → 2 → 3` imposée, `1 → 3` refusée, sans trigger |
| `revision_reason` | text | obligatoire si `supersedes_revision_id` |
| `observed_on` | date NULL | NULL = inconnue, jamais déduite |
| `observed_time` | time NULL | |
| `date_as_written` | text NULL | |
| `observer_user_id` | uuid NULL → `core.app_user` | |
| `observer_as_written` | text NULL | auteur tel qu'écrit, **facultatif** (D1-4 résolue) |
| `visit_ref_as_written` | text NULL | n° de relevé tel qu'écrit |
| `form_as_written` | text NULL | fiche ou protocole **tel qu'écrit** (§ 5.3) |
| `place_as_written` | text NULL | forêt, parcelle tels qu'écrits ; jamais transformés en rattachement |
| `coordinates_as_written` | text NULL | x, y, carte tels qu'écrits (D-16) |
| `position_status`, `position_source`, `position_method` | | comme `inv.plot_revision` |
| **spatial (0020s)** `geom` | `geo.point_l93` NULL | seulement si la position est établie ; `unknown ⇔ geom IS NULL` |
| `note` | text NULL | |
| `capture_channel` | text NULL ∈ (`office_entry`, `import`, `mobile_device`) | |
| `device_ref` | text NULL | |
| (pas de `source_attachment_id`) | — | fiche scannée et autres pièces par `core.attachment_link` (`entity_type = 'field_visit_revision'`) (§ 8.1) |
| `recorded_at`, `recorded_by` | | |

Révision active : celle qu'aucune autre ne remplace (vue `core.field_visit_active_revision`, comme
`inv.plot_active_revision`). Incomplétude autorisée : toutes les colonnes descriptives sont facultatives.

**Citation par les relevés futurs** : un relevé C1 / C2 / B2 / D2 portera `field_visit_id` **et**
`field_visit_revision_id`, liés par la FK composite `(field_visit_revision_id, field_visit_id)` →
`field_visit_revision(id, visit_id)` : il cite l'identité stable et la révision effectivement utilisée.

### 5.3 Fiche ou protocole : pas de pseudo-référence en D1

Le champ `form_ref jsonb {kind, ref}` de la version initiale est **retiré** : PostgreSQL ne peut pas vérifier une
telle référence, et D1 ne doit pas créer une référence canonique invérifiable.

- D1 conserve `form_as_written` (texte tel qu'écrit, facultatif).
- Le lien canonique vers une **version de fiche** (patron P8) sera ajouté par le lot qui créera réellement ce
  référentiel (5D-C0 / C2), en colonne FK additive.
- Pas de FK vers `ref.inventory_protocol_version` sur la visite : elle rendrait la visite dépendante de l'inventaire.
  Pour un relevé dendrométrique, le protocole reste porté par `inv.field_session` / `inv.plot_revision`, qui seront
  reliés à la visite en D2.

---

## 6. Saisie hors ligne (réservé à 5D-F)

L'identifiant généré sur l'appareil, la synchronisation sans écrasement et l'arbitrage de deux saisies concurrentes
relèvent de 5D-F, qui s'appuiera sur `capture_channel`, `device_ref` et les révisions de visite.

---

## 7. Rattachements incertains : généraliser `inv.assignment_group`

### 7.1 Principe

Le patron existant porte déjà les quatre statuts, la base, la preuve, la décision humaine datée, les cardinalités,
l'unicité du confirmé et la clôture sans suppression. Il est **étendu** dans `inv` (D1-10), sans second système.

### 7.2 Extensions proposées (additives)

| Objet | Changement | Effet sur l'existant |
| --- | --- | --- |
| `inv.assignment_group` | `field_visit_id uuid NULL`, FK `(field_visit_id, property_id)` → `core.field_visit(id, property_id)` : **sujet = identité stable de la visite** (comme `plot_id` pour une placette) | aucun (NULL) |
| | `field_visit_revision_id uuid NULL` : révision sur laquelle repose l'hypothèse ; FK composite `(field_visit_revision_id, field_visit_id)` → `field_visit_revision(id, visit_id)` ; CHECK `field_visit_revision_id IS NULL OR field_visit_id IS NOT NULL` | aucun |
| | CHECK sujet : `num_nonnulls(plot_id, stratum_id, field_visit_id) = 1` | conforme |
| | CHECK niveau : + `management_unit_version` | conforme |
| | `purpose text NOT NULL DEFAULT 'observed_location'` ∈ (`observed_location`, `analytic_projection`) | DEFAULT = sens actuel (backfill technique) |
| | index `assignment_group_one_confirmed` (sur `COALESCE(plot_id, stratum_id)`) **remplacé par trois index uniques partiels explicites**, un par type de sujet : `(plot_id, level, purpose) WHERE status = 'confirmed' AND superseded_at IS NULL AND plot_id IS NOT NULL` ; idem `stratum_id` ; idem `field_visit_id` | même sémantique pour les 169 groupes existants (tous `observed_location`, 0 confirmé) ; plus de fausse unicité si une placette, une strate et une visite partageaient le même UUID |
| | fonction `inv.after_assignment_confirmed` : compare aussi `field_visit_id` et `purpose` | équivalente |
| `inv.assignment_target` | `management_unit_version_id uuid NULL`, FK `(…, property_id)` → `core.management_unit_version(id, property_id)` | aucun |
| | CHECK : exactement une des 5 colonnes cibles | conforme |
| | index `assignment_target_uq` avec la nouvelle colonne | équivalent |
| | fonction `inv.check_assignment_target` : branche `management_unit_version` | équivalente |

Le niveau existant `management_unit` (identité) reste ; les rattachements Combes à ce niveau ne sont **jamais**
convertis en rattachements de version.

**Pourquoi trois index plutôt qu'un `COALESCE` ou un discriminateur** : le `COALESCE` confond les types de sujet ; une
collision d'UUID n'est pas seulement théorique dans ce projet, qui emploie des UUIDv5 déterministes (lots 5C). Un
discriminateur de type (`subject_kind`) ajouterait une colonne redondante avec la contrainte « exactement un sujet ».
Trois index partiels sont explicites et sans colonne nouvelle. `inv.after_assignment_confirmed` compare déjà chaque
colonne séparément (`IS NOT DISTINCT FROM`) ; on y ajoute `field_visit_id` et `purpose`. L'index
`assignment_target_uq` (sur `COALESCE` des colonnes cibles) reste sûr : toutes les cibles d'un groupe sont du même
niveau, donc de la même colonne (trigger `check_assignment_target`) ; il est recréé avec la colonne de version.

**Rattachement à une révision précise de visite** : retenu sous forme **facultative** (`field_visit_revision_id`). Le
sujet reste la visite ; la révision citée dit sur quel état (lieu tel qu'écrit, coordonnées) l'hypothèse a été
formulée. Si une révision ultérieure change ces informations, l'ancien groupe n'est pas modifié : la vue des
rattachements non résolus signale qu'il repose sur une révision qui n'est plus active.

### 7.3 Ce que le modèle exprime

| Cas | Représentation |
| --- | --- |
| Rattachement écrit sur la fiche | `basis = written_on_sheet`, `candidate` ; `confirmed` seulement par décision humaine |
| Hypothèse déduite | `candidate`, `deduced`, `rule_code`, `evidence` |
| Ambiguïté (ex. 15 placettes H 4) | `ambiguous`, ≥ 2 cibles |
| Aucun indice (ex. 4 placettes sans parcelle) | `unknown`, 0 cible |
| Décision ultérieure | nouveau groupe `confirmed` motivé ; hypothèses du même sujet, niveau et objet closes, jamais supprimées |
| Visite rattachée à la version en vigueur | sujet `field_visit_id`, niveau `management_unit_version`, `purpose = observed_location` |
| Projection analytique 2031 vers A1 / A2 | **nouveau** groupe `purpose = analytic_projection` ; le groupe vers V1 est intact |

### 7.4 Cohérence temporelle

« La version cible contient la date de la visite » est un **contrôle applicatif** (vue) et une **validation
humaine**, pas une contrainte SQL : dates et bornes peuvent être inconnues. Une cible dont `validity` est NULL est
signalée « non évaluable ».

### 7.5 Lots futurs

| Niveau spatial de l'objet futur | Clé portée | Exemples |
| --- | --- | --- |
| relevé ponctuel ou de placette | `field_visit_id` + `field_visit_revision_id` (FK composite) ; lien à l'UG par le rattachement de la visite | profil de sol (C1), variables stationnelles (C2), relevé botanique (B2), observation de placette (D2) |
| inventaire dendrométrique | `inv.plot_revision` / `inv.field_session` (existant) ; lien facultatif session → visite en D2 | — |
| état ou diagnostic d'unité | `management_unit_version_id` | observation d'unité (D2), diagnostic stationnel (C3), de peuplement (D3) |

Aucune observation n'est obligée d'appartenir à une UG.

---

## 8. RLS et multi-organisation

- Chaque nouvelle table (6) : `organization_id`, `property_id` NOT NULL ; RLS ; politiques `owner_all`, `tenant_read`,
  `tenant_insert`, `tenant_update`, `tenant_delete` identiques à celles des tables `core` (0006) et `inv` (0011).
- **Aucune visite ne peut viser une version d'UG d'une autre organisation** : FK composites `(x_id, property_id)`
  (même propriété) et `(property_id, organization_id)` → `core.property` (organisation de la propriété). Idem pour
  succession ↔ version, révision ↔ visite, version ↔ parcelle, supersessions.
- Pièces jointes : § 8.1.
- `observer_as_written` : protégé par la RLS de la propriété ; aucune vue publique ; pas de chiffrement en D1 (D1-4).
- Audit : `audit.capture()` sur chaque nouvelle table ; motifs de clôture et de remplacement par `app.change_reason`.
- Aucun nouveau mécanisme de sécurité.

### 8.1 Pièces jointes : option B retenue

Schéma réel : `core.attachment` porte `organization_id` mais **pas de `property_id`** ; ses seules clés sont la PK `id`
et UNIQUE `(organization_id, storage_key)`. Une FK simple `REFERENCES core.attachment(id)` est vérifiée par
PostgreSQL **sans RLS** : elle accepterait l'`id` d'une pièce d'une autre organisation.

| Option | Analyse | Verdict |
| --- | --- | --- |
| A. FK composite `(source_attachment_id, organization_id)` → `attachment(id, organization_id)` | exige d'ajouter UNIQUE `(id, organization_id)` à une table existante ; vérifie l'organisation mais **ne peut pas** vérifier la propriété (la pièce n'en a pas) ; crée un second chemin de rattachement à côté de `attachment_link` | rejetée |
| **B. Aucun `source_attachment_id` ; pièces exclusivement par `core.attachment_link`** | mécanisme existant, déjà contrôlé par `check_attachment_link_org` (pièce et lien de la même organisation) ; plusieurs pièces par objet ; aucune modification de `core.attachment` ; aucun troisième mécanisme | **retenue** |

Limites, dites honnêtement :

- une pièce appartient à une **organisation**, pas à une propriété : la notion « pièce d'une autre propriété de la
  même organisation » n'existe pas dans le schéma actuel et ne peut pas être refusée ; seule l'organisation est
  contrôlée ;
- `attachment_link.entity_id` est polymorphe et sans FK : il n'est pas vérifié par le trigger existant. Pour les
  `entity_type` créés par D1 (`management_unit_version`, `management_unit_succession`, `field_visit_revision`),
  D1b **pourra** ajouter un contrôle que l'entité existe dans la même organisation, dans le trigger existant ou par
  une fonction de vérification : à décider en D1b (D1-17), sans nouveau mécanisme parallèle ;
- les 10 FK simples existantes vers `core.attachment(id)` (dont `core.data_provenance.source_attachment_id`) ne sont
  pas modifiées par D1 (D1-16).

---

## 9. Backfill

| Type | Définition | D1b |
| --- | --- | --- |
| **Technique déterministe** | dérivé mécaniquement, sans changement de sens | `purpose = 'observed_location'` par DEFAULT sur les 169 groupes existants |
| **Métier** | version d'UG, date, succession, visite, rattachement de version, confirmation | **interdit sans validation humaine** ; **aucun** en D1b |

Aucune version initiale automatique pour les 27 UG Combes (D1-1) : la lecture à date répond « aucune version
enregistrée », ce qui est exact.

---

## 10. Contraintes d'intégrité

| Contrainte | Niveau |
| --- | --- |
| `valid_to > valid_from` quand les deux sont connus | **SQL forte** (CHECK) |
| `validity` NULL si `valid_from` NULL (colonne générée conditionnelle) | **SQL forte** |
| `(valid_to IS NULL) = (valid_to_recorded_at IS NULL)` ; `valid_to_recorded_at >= recorded_at` ; posé par trigger, jamais par le client | **SQL forte** |
| Pas de chevauchement de deux versions actives **évaluables** d'une même UG : `EXCLUDE USING gist (management_unit_id WITH =, validity WITH &&) WHERE (superseded_at IS NULL AND validity IS NOT NULL)`, DEFERRABLE INITIALLY DEFERRED | **SQL forte** |
| Plusieurs versions actives non évaluables, coexistence avec des versions datées, version ouverte avant une version datée postérieure, trous | **contrôle applicatif** (vue de qualité) |
| Une seule clôture, une seule supersession, aucune autre mise à jour, aucune suppression | **SQL forte** (trigger, fonctions `core` propres, D1-12) |
| Supersession de version : même UG, même propriété, même état (`version_no`), `record_no = précédent + 1` (FK composite + CHECK) ; ≠ soi-même ; ligne remplacée active | **SQL forte** (déclaratif + trigger différé de clôture) |
| Nouvel état : `version_no` inédit pour l'UG (UNIQUE partiel `WHERE record_no = 1`) | **SQL forte** |
| Trous dans `version_no` ; ordre de `version_no` différent de l'ordre chronologique | **contrôle applicatif** (signalé, légitime en reconstruction) |
| Un état est source d'au plus une succession active et cible d'au plus une | **SQL forte** (trigger de contrainte différé + verrou de ligne, § 4.3) |
| Pièces jointes des nouveaux objets : même organisation | **SQL forte** (trigger existant de `core.attachment_link`) |
| Supersession de succession : même propriété (FK composite) ; ≠ soi-même | **SQL forte** |
| Révision de visite : même visite, `revision_no = précédent + 1` (FK composite + CHECK) ; `revision_no = 1` ⇔ pas de supersession ; motif obligatoire | **SQL forte** (déclaratif) |
| Rattachement confirmé : au plus un par sujet, niveau et objet, **par type de sujet** | **SQL forte** (trois index uniques partiels) |
| `forest_parcel_id` de version : même propriété (FK composite) | **SQL forte** |
| Changement de parcelle sans succession `rectification` | **contrôle applicatif** (signalé) |
| `human_decision` ⇒ `decided_by`, `decided_at`, `justification` | **SQL forte** |
| Succession : cardinalités par type ; source ≠ cible ; même propriété | **SQL forte** (trigger différé, UNIQUE, FK composites) |
| Succession : cohérence des dates | **contrôle applicatif** + **validation humaine** |
| Code de version unique parmi les versions actives d'une propriété à une date | **contrôle applicatif** |
| Géométrie : SRID 2154, MultiPolygon / Point, valide ; `present ⇔ geom` | **SQL forte** (domaines, CHECK) |
| Version dans sa parcelle ; chevauchements entre UG à une date ; trous | **fonctions de rapport** à tolérance obligatoire |
| Visite → version : même organisation | **SQL forte** (FK composites) |
| Visite → version : date de visite dans la validité | **contrôle applicatif** + **validation humaine** |
| Rattachement confirmé seulement par décision humaine ; jamais par un import | **SQL forte** (existant) |

---

## 11. Lectures (proposées, non créées)

| Besoin | Forme |
| --- | --- |
| Version d'une UG à la date T, telle que connue à R | **fonction** `core.mu_version_at(mu_id, on_date, known_at DEFAULT now())` : statut `MATCH`, `NO_VERSION`, `NOT_EVALUABLE` (seules des versions à début non établi, listées), `CONFLICT` ; **en plus**, pour tout statut : indicateur d'incertitude temporelle, liste des versions actives non évaluables coexistantes, codes d'avertissement (noms fixés en D1b). `MATCH` + version non évaluable coexistante ⇒ indicateur vrai. **Ne retient jamais une version à `validity` NULL** ; applique `valid_to` seulement si `valid_to_recorded_at <= known_at` |
| État des UG d'une propriété à T, connu à R | **fonction** `core.property_mu_state_at(property_id, on_date, known_at DEFAULT now())` : une ligne par UG, mêmes statut **et indicateur d'incertitude**, avec la **parcelle de la version** |
| Historique complet d'une UG | **vue** `core.mu_version_history` : toutes les lignes, avec « début non établi », fin et date de connaissance de la fin |
| Versions actives | **vue** `core.mu_version_active` |
| Prédécesseurs / successeurs | **fonction** `core.mu_version_lineage(version_id, direction)` (CTE récursive, successions non remplacées ; raisonne sur l'état `(management_unit_id, version_no)`, donc suit les corrections) |
| Révision active d'une visite | **vue** `core.field_visit_active_revision` |
| Visites rattachées à une version | **vue** `core.field_visit_by_mu_version` (tous statuts et objets affichés) |
| Rattachements non résolus | **vue** `inv.assignment_unresolved` (placette, strate, visite ; signale une hypothèse fondée sur une révision de visite non active) |
| Qualité temporelle | **vue** `core.mu_temporal_issues` : versions non évaluables multiples ou mêlées à des versions datées, version ouverte avant une version postérieure, trous, dates de succession incohérentes, changement de parcelle sans rectification, visite hors validité, code en double |
| Divergence état courant hérité ↔ version active | **vue** `core.mu_legacy_vs_version` |

Toutes en `security_invoker`.

---

## 12. PSG figé (compatibilité, rien d'implémenté)

Une future version de PSG pourra citer des **lignes immuables** : versions d'UG, révisions de visite, exécutions et
résultats de calcul (déjà append-only), diagnostics, décisions, prescriptions (lots futurs). La seule écriture tardive
sur une version, sa clôture, est datée par `valid_to_recorded_at` : l'état cité est reconstructible tel qu'il était
connu à la date de génération. D1 ne crée aucun objet PSG.

---

## 13. Plan de la migration D1b (à écrire après validation)

Deux fichiers : **`0020_mu_versions_visits.sql`** et **`0020s_mu_versions_spatial.sql`** (géométries, GiST, rapports
spatiaux) ; `0020s` ne référence rien de plus récent que `0020`.

| Objet | PK / UNIQUE | FK | CHECK / EXCLUDE | Index | RLS / audit / immuabilité |
| --- | --- | --- | --- | --- | --- |
| `core.management_unit_version` | PK `id` ; UNIQUE `(id, property_id)`, `(id, management_unit_id, property_id, version_no, record_no)`, `(management_unit_id, version_no, record_no)`, `supersedes_version_id` ; UNIQUE partiel `(management_unit_id, version_no) WHERE record_no = 1` | `(property_id, organization_id)` → property ; `(management_unit_id, property_id)` → management_unit ; `(forest_parcel_id, property_id)` → forest_parcel ; `(supersedes_version_id, management_unit_id, property_id, version_no, supersedes_record_no)` → self ; auteurs (aucune pièce directe) | code ; surface ≥ 0 ; dates ; `validity` générée conditionnelle ; `valid_to` ⇔ `valid_to_recorded_at` ; `basis` ; décision ; `record_no = supersedes_record_no + 1` ; `record_no = 1` ⇔ pas de supersession ; ≠ id ; motif ; EXCLUDE partiel différé | btree `(management_unit_id)`, `(property_id)`, `(forest_parcel_id)` ; GiST d'exclusion ; **0020s** GiST `geom` | 4 politiques + owner ; `audit.capture()` ; trigger : seules clôture et supersession ; tampon `valid_to_recorded_at` |
| `core.management_unit_succession` | PK ; UNIQUE `(id, property_id)`, `supersedes_succession_id` | property ; `(supersedes_succession_id, property_id)` → self | `kind` (4) ; justification ; `basis` ; décision ; ≠ id | btree `(property_id)` | idem ; seule supersession |
| `core.management_unit_succession_link` | PK ; UNIQUE `(succession_id, management_unit_version_id)` | `(succession_id, property_id)`, `(management_unit_version_id, property_id)` | `role` | btree `(management_unit_version_id)` | idem ; immuable ; trigger différé de cardinalité (4 types) ; **trigger différé d'unicité par état et par rôle** (§ 4.3), aussi déclenché par la pose de `superseded_at` d'une succession |
| `core.management_unit_succession_reason` | PK | `(succession_id, property_id)` | format du code ; code ou texte | btree `(succession_id)` | idem ; immuable |
| `core.field_visit` | PK ; UNIQUE `(id, property_id)` | property | — | btree `(property_id)` | idem ; immuable |
| `core.field_visit_revision` | PK ; UNIQUE `(id, property_id)`, `(id, visit_id)`, `(id, visit_id, revision_no)`, `(visit_id, revision_no)`, `supersedes_revision_id` | `(visit_id, property_id)` → field_visit ; `(supersedes_revision_id, visit_id, supersedes_revision_no)` → self ; observateur, auteur (aucune pièce directe) | `revision_no = supersedes_revision_no + 1` ; révision n° 1 ⇔ pas de supersession ; motif ; position ; `capture_channel` | btree `(visit_id)`, `(property_id, observed_on)` ; **0020s** GiST `geom` | idem ; immuable |
| `inv.assignment_group` (étendu) | — | `(field_visit_id, property_id)` ; `(field_visit_revision_id, field_visit_id)` | sujet (3) ; niveau ; `purpose` ; révision ⇒ visite | `assignment_group_one_confirmed` supprimé et remplacé par **trois index uniques partiels** (plot, stratum, field_visit) ; btree `(field_visit_id)` | inchangé |
| `inv.assignment_target` (étendu) | — | `(management_unit_version_id, property_id)` | 5 colonnes | `assignment_target_uq` recréé ; btree `(management_unit_version_id)` | inchangé |
| `inv.check_assignment_target`, `inv.after_assignment_confirmed` | — | — | — | — | `CREATE OR REPLACE`, comportement identique pour l'existant |
| `core.attachment_link` | inchangée (D1-17 : contrôle éventuel de l'entité pour les nouveaux `entity_type`, décidé en D1b) | — | — | — | trigger existant `check_attachment_link_org` |
| Lectures du § 11 | — | — | — | — | `security_invoker` ; `GRANT` à `foret_app` |

**Idempotence** : application unique par le registre des migrations ; deux reconstructions complètes doivent donner
le même résultat ; aucune ligne insérée (seul le DEFAULT de `purpose`).
**Rollback logique** : tables nouvelles vides après migration ; une migration de retrait supprimerait vues, fonctions
et tables nouvelles et restaurerait les CHECK, index et fonctions `inv` de `0011`, tant qu'aucune ligne n'existe (test
de retrait). Jamais de `DROP` sur des données métier.

---

## 14. Plan de tests D1b (révisions 1 et 2)

Fichier proposé `packages/db/test/step5d_d1_mu_versions.test.sql` et un complément spatial. Données **synthétiques**
uniquement.

**Versions et temporalité**

| # | Test | Attendu |
| --- | --- | --- |
| UV01 | créer une UG et sa première version (dates connues) | OK ; `validity` = `[from, to)` |
| UV02 | version à `valid_from` NULL | OK ; `validity` NULL ; visible dans l'historique « début non établi » ; **`mu_version_at` à une date quelconque ne la retourne pas** : statut `NOT_EVALUABLE` (ou version datée si une autre existe) |
| UV03 | version à `valid_from` NULL et `valid_to` connu | OK ; toujours non évaluable |
| UV04 | seconde version après clôture de la première | OK |
| UV05 | lecture « au 1er janvier 2026 » | la bonne version |
| UV06 | `valid_to <= valid_from` | refus |
| UV07 | deux versions actives **datées** qui se chevauchent | refus (23P01) ; **deux versions à début non établi n'entrent pas dans l'exclusion** : acceptées et **signalées** par `mu_temporal_issues` |
| UV08 | version non évaluable + version datée de la même UG | acceptées ; signalées ; lecture à date = version datée seulement |
| UV09 | fin connue dès l'INSERT | `valid_to_recorded_at = recorded_at` ; une valeur fournie par le client est ignorée ou refusée ; lecture `known_at` < `recorded_at` : version inexistante ; ≥ : version close |
| UV10 | fin ajoutée plus tard par clôture | lecture `known_at` avant `valid_to_recorded_at` : version ouverte ; après : close |
| UV11 | seconde clôture ; `UPDATE` de code, parcelle, géométrie, surface ; `DELETE` | refus |
| UV12 | correction par supersession sans motif | refus ; avec motif : OK, ancienne close ; lecture connue avant / après la correction |
| UV12a | **sémantique de `version_no` / `record_no`** : nouvel état = nouveau `version_no`, `record_no = 1` ; correction = même `version_no`, `record_no + 1` | OK |
| UV12b | correction qui change de `version_no` ; correction `record_no` 1 → 3 ; nouvel état réutilisant un `version_no` existant avec `record_no = 1` | refus (FK composite, CHECK, UNIQUE partiel) |
| UV12c | chaîne de corrections 1 → 2 → 3 ; seconde correction de r1 alors que r2 existe | OK ; refus (UNIQUE `supersedes_version_id`) |
| UV13 | **correction d'une version d'une autre UG** (ou d'une autre propriété) | refus (FK composite) |
| UV14 | auto-supersession ; supersession d'une ligne déjà remplacée | refus |
| UV15 | **historique de `forest_parcel_id`** : version 1 sur P1, rectification vers une version sur P2 | les deux versions gardent leur parcelle ; lecture à date retourne la parcelle de la version |
| UV16 | changement de parcelle entre deux versions **sans** succession | accepté ; signalé |
| UV17 | **modification de l'état courant hérité** (`UPDATE core.management_unit` : code, parcelle, géométrie) | aucune version modifiée ; lectures temporelles inchangées ; divergence visible dans `mu_legacy_vs_version` |
| UV18 | `forest_parcel_id` d'une autre propriété | refus |

**Successions**

| # | Test | Attendu |
| --- | --- | --- |
| UV20 | subdivision 1 → 2 | OK |
| UV21 | subdivision 1 → 1 | refus |
| UV22 | fusion 2 → 1 | OK |
| UV23 | rectification 1 → 1 | OK |
| UV24 | **recomposition 2 → 2** | OK |
| UV25 | **recomposition 2 → 3** | OK |
| UV26 | recomposition 1 → 2 ou 2 → 1 | refus (relève de subdivision ou fusion) |
| UV27 | type `other` ou inconnu | refus |
| UV28 | source = cible | refus |
| UV29 | plusieurs motifs, code libre inédit, texte seul ; motif vide | OK ; refus |
| UV30 | correction d'une succession d'une autre propriété | refus (FK composite) |
| UV31 | historique intact après subdivision (version source inchangée hors `valid_to` / `valid_to_recorded_at`) | identique |
| UV32 | lignage : prédécesseurs et successeurs sur subdivision puis recomposition | ordre et nombre attendus |
| UV33 | **état source de deux successions actives** (subdivision + rectification) | refus en fin de transaction |
| UV34 | **état cible de deux successions actives** | refus |
| UV35 | même règle contournée par une correction de version (source par r1 puis par r2 du même état) | refus |
| UV36 | V1 → V2 (subdivision) puis V2 → V3 + V4 (subdivision) | OK (cible puis source) |
| UV37 | **succession remplacée puis nouvelle succession cohérente** sur le même état (même transaction, puis transaction ultérieure) | OK ; la succession remplacée est ignorée |
| UV38 | deux transactions concurrentes créant chacune une succession avec le même état source | une seule validée (verrou de ligne) |

**Visites et rattachements**

| # | Test | Attendu |
| --- | --- | --- |
| UV40 | visite (identité) + révision 1 incomplète (sans date, auteur, lieu) | OK |
| UV41 | révision 2 qui remplace la 1, motif obligatoire ; révision 2 sans supersession ; supersession d'une révision d'une autre visite | OK ; refus ; refus |
| UV41a | **révision 1 → 3 directement** | refus (CHECK `revision_no = supersedes_revision_no + 1`) |
| UV41b | **chaîne 1 → 2 → 3** ; seconde révision remplaçant la 1 alors que la 2 existe | OK ; refus |
| UV42 | `UPDATE` / `DELETE` d'une visite ou d'une révision | refus |
| UV43 | position connue sans source / méthode | refus |
| UV44 | `observer_as_written` absent ou présent | les deux acceptés |
| UV45 | rattachement d'une visite : `unknown` (0), `candidate` (1), `ambiguous` (≥ 2), `confirmed` (1, décision) | OK ; cardinalités fausses refusées |
| UV46 | `confirmed` sans décision humaine ; dans un lot d'import | refus |
| UV47 | **rattachement citant une révision précise** ; révision d'une autre visite ; révision sans visite | OK ; refus ; refus |
| UV48 | nouvelle révision de la visite après le rattachement | groupe inchangé ; signalé « révision non active » |
| UV49 | observation 2026 rattachée à V1, subdivision 2031 | rattachement V1 intact ; aucune ligne d'observation modifiée |
| UV50 | projection analytique vers A1 / A2 | nouveau groupe ; groupe `observed_location` inchangé ; un confirmé par objet |
| UV51 | cible version à `validity` NULL | acceptée ; signalée non évaluable |
| UV52 | visite d'une organisation B rattachée à une version de A | refus |
| UV53 | lecture d'une version, d'une visite ou d'une révision de A par B ; écriture en lecture seule | 0 ligne ; refus |
| UV54 | rattachements existants (`plot`, `stratum`, niveau `management_unit`) après migration | comportement identique |
| UV55 | **même UUID** porté par une placette, une strate et une visite (données synthétiques à UUID fixés) ; un rattachement confirmé pour chacun, même niveau et même objet | trois confirmés acceptés (aucune fausse collision) ; un second confirmé pour le même sujet refusé, pour chacun des trois types |
| UV56 | **non-régression des 169 groupes** de la référence Combes (rejoués dans la chaîne e2e) : nombres par niveau, statut, base ; empreinte `groups` de `combes-golden.json` ; 0 confirmé ; `purpose = observed_location` | identiques |
| UV57 | **pièce d'une autre organisation** liée à une version, une succession ou une révision de visite par `core.attachment_link` | refus (trigger existant) |
| UV58 | **lecture datée avec version non évaluable coexistante** | statut `MATCH` (version datée) **et** indicateur d'incertitude vrai, liste non vide ; sans version non évaluable : indicateur faux |
| UV59 | `property_mu_state_at` sur une propriété mêlant UG certaines, incertaines, non évaluables, sans version | statut et indicateur corrects par UG |

**Migration, Combes, non-régression**

| # | Test | Attendu |
| --- | --- | --- |
| UV60 | aucune ligne créée dans les nouvelles tables ; `purpose = observed_location` partout | vérifié |
| UV61 | données Combes : comptes et empreintes 3 / 4B / 4C inchangés (harnais e2e) | identiques |
| UV62 | tables 5C et 5D-A : empreintes figées 12/12 et chargement 5D-A inchangés | identiques |
| UV63 | **mutations négatives** (base jetable) : retirer l'EXCLUDE, la colonne générée conditionnelle (remplacée par `daterange(valid_from, …)` brut), le trigger d'immuabilité, la FK composite de supersession, le CHECK `n + 1`, le tampon `valid_to_recorded_at`, le trigger de cardinalité, le trigger d'unicité de succession, un des trois index de rattachement (remplacé par l'ancien `COALESCE`) | UV07, UV02, UV11, UV13, UV12b / UV41a, UV09 / UV10, UV21 / UV26, UV33 / UV34, UV55 doivent échouer |
| UV-S01 | géométrie : SRID autre que 2154, invalide, Polygon simple | refus |
| UV-S02 | `geometry_status` incohérent | refus |
| UV-S03 | `area_sig_ha` calculée, surface déclarée inchangée | OK |
| UV-S04 | rapport « version hors de sa parcelle » (parcelle de la version, pas de l'identité) ; chevauchements à une date ; tolérance obligatoire | signalés, non bloqués |
| UV-S05 | point de révision de visite : SRID, validité ; `unknown ⇔ geom IS NULL` | refus si incohérent |

---

## 15. Non-régression D1b

| Chaîne | Attendu (inchangé) |
| --- | --- |
| `run-4d` | base : 502 tests existants PASS + nouveaux tests UV (total 502 + n) ; spatial 21/21 ; search_path 18/18 ; spatial étape 4 7/7 ; Combes 26/26 ; harnais 4/4 ; tests 3 / 4 / 5A inclus |
| `run-5b` | 290/290 PASS, 2 BLOCKED (B16, B34), 20 INFO, auto-contrôle 13/13 |
| `run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes figées 12/12, 0 BLOCKED, 0 INFO |
| `run-5da` | A01–A10 10/10, empreintes 12/12, 632 relevés, auto-contrôle 23/23, PASS |
| Ordre des migrations | `check-migration-order` OK (30 fichiers) |
| Combes | `combes-golden.json` inchangé : 53 / 753 / 2 702, 169 groupes, 0 confirmé, 108 constats, empreintes brutes et de résultats identiques |

Point de vigilance : `tooling/inventory/checksum-4b.sql` empreinte les lignes complètes (`x::text`) de
`inv.assignment_group` / `assignment_target` avant et après calcul dans une même exécution : l'ajout de colonnes ne
change pas la comparaison. L'empreinte de référence `groups` porte sur des colonnes explicites : inchangée. À vérifier
en D1b. Rien n'est lancé dans cette passe.

---

## 16. Décisions humaines

### 16.1 Décisions propres à D1

| Code | Question | Choix proposé | Statut |
| --- | --- | --- | --- |
| D1-1 | Version initiale automatique pour les 27 UG Combes | **aucune** | **retenue** (schéma validé pour implémentation) |
| D1-2 | `purpose` `observed_location` / `analytic_projection` | **oui** | **retenue** (schéma validé pour implémentation) |
| D1-3 | Clôture | **clôture unique horodatée par `valid_to_recorded_at`** | **retenue** (schéma validé pour implémentation) |
| D1-4 | Auteur de visite tel qu'écrit | **`observer_as_written` facultatif**, conservé tel qu'écrit, donnée de provenance protégée par la RLS de la propriété, aucune exposition publique par défaut, pas de chiffrement spécifique en D1 | **RÉSOLUE** |
| D1-5 | Types structurels de succession | **`subdivision`, `merge`, `rectification`, `recomposition`** (pas de `other`) | **retenue** (schéma validé pour implémentation) |
| D1-6 | Granularité de la validité | **DATE** | **retenue** (schéma validé pour implémentation) |
| D1-7 | État courant de `core.management_unit` | **conservé temporairement**, sans synchronisation automatique ; les **lectures temporelles utilisent les versions** (y compris `forest_parcel_id`) | **retenue** (schéma validé pour implémentation) |
| D1-8 | Motifs | **`reason_code` texte normalisé + `reason_text`** | **retenue** (schéma validé pour implémentation) |
| D1-9 | Lien `inv.field_session` → `core.field_visit` | **facultatif, plus tard en D2** | **retenue** (schéma validé pour implémentation) |
| D1-10 | Mécanisme de rattachement | **conservé et étendu dans `inv`** | **retenue** (schéma validé pour implémentation) |
| D1-11 | Liens cadastraux par version | **reportés** | **retenue** (schéma validé pour implémentation) |
| D1-12 | Fonctions d'immuabilité | **propres à `core`** | **retenue** (schéma validé pour implémentation) |
| D1-13 | Visite : modèle identité + révision | **B** (`core.field_visit` + `core.field_visit_revision`) | **retenue** (schéma validé pour implémentation) |
| D1-14 | Référence canonique de fiche sur la visite | **aucune en D1** ; `form_as_written` ; FK ajoutée par le lot du référentiel de fiches | **retenue** (schéma validé pour implémentation) |
| D1-15 | Rattachement citant une révision de visite | **facultatif** (`field_visit_revision_id`) | **retenue** (schéma validé pour implémentation) |
| D1-16 | Durcir les 10 FK simples existantes vers `core.attachment(id)` (dont `core.data_provenance`) | **hors D1** ; à traiter dans un lot de sécurité dédié | **OUVERTE** |
| D1-17 | Vérifier en D1b l'existence et l'organisation de l'entité citée par `core.attachment_link` pour les nouveaux `entity_type` | à décider en D1b, dans le mécanisme existant | **OUVERTE** (détail d'implémentation) |
| D1-18 | Sémantique `version_no` (état métier) / `record_no` (correction) ; `revision_no` (correction de visite) | **retenue** (§ 3.9) | **retenue** (schéma validé pour implémentation) |
| D1-19 | Unicité des rattachements confirmés par trois index partiels | **retenue** (§ 7.2) | **retenue** (schéma validé pour implémentation) |
| D1-20 | Pièces jointes des nouveaux objets exclusivement par `core.attachment_link` | **retenue** (§ 8.1) | **retenue** (schéma validé pour implémentation) |

### 16.2 Décisions existantes non résolues ici

D-8, D-26 à D-32, et les décisions TAXREF, flore, station et pédologie (D-1 à D-7, D-19…). Les rattachements Combes
restent `candidate` / `ambiguous` / `unknown`.

---

## 17. Contrôles de cette passe

| Contrôle | Résultat |
| --- | --- |
| Migration (`0020`, `0020s`), table, code, test SQL créés | aucun |
| Donnée, backfill | aucun |
| Données Combes, règles, 632 références 5D-A | inchangées |
| Statut d'un rattachement modifié | aucun |
| Décision D-8, D-26 à D-32, flore / TAXREF / station / pédologie tranchée | aucune |
| 5D-D1b commencé | non |
| Statut | **5D-D1a — SCHÉMA VALIDÉ POUR IMPLÉMENTATION** : validation technique de conception uniquement ; aucune migration écrite ; non validé juridiquement ; D1b non commencé |
