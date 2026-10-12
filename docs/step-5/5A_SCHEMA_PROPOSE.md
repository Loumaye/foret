# Étape 5A — Schéma du corpus de règles : proposition détaillée (révision 3)

Statut : **révision 3, VALIDÉE** (2026-10-03) ; implémentation validée sous Docker PostGIS le 2026-10-04 (433/433) — implémentée par les migrations 0014–0017 (voir `5A_PLAN_SQL.md` § 9 pour les écarts) ; aucune règle réelle,
aucun seuil réel. Architecture de référence : `ARCHITECTURE_CORPUS_REGLES.md` (révision 2, validée).
Plan SQL correspondant : `5A_PLAN_SQL.md`.

## 0. Décisions intégrées (révision 2)

| # | Décision | Où |
| --- | --- | --- |
| D1 | Validation réelle à **2 personnes minimum** : `checked_by ≠ transcribed_by`, `validated_by ≠ transcribed_by` ; le validateur peut être le vérificateur s'il détient les deux habilitations ; trois colonnes séparées ; politique à 3 personnes prévue | § 4.3, `corpus.review_policy` |
| D2 | Premier lot réel en portée **organisation pilote** ; **promotion** explicite vers la plateforme ; aucune mutation de portée d'un objet existant | § 7 |
| D3 | `ref.territory` unique et typée, SER IGN dès 5B, **relations territoriales versionnées et sourcées** (`parent_id` seul ne suffit pas) | § 3.1 |
| D4 | Littéraux numériques **interdits** dans les conditions ; toute valeur passe par un paramètre sourcé ; conversions d'unités par `@foret/units` | § 5 |
| D5 | `@foret/canonical` extrait, empreinte **strictement rétrocompatible** avec 4C, vecteurs de test figés | § 8 |
| C1 | `effective_from` / `effective_to` sur `rule_version` | § 3.9 |
| C2 | `ref.species_group` et ses membres, versionnés et sourcés | § 3.2 |
| C3 | Portée stationnelle : termes de station liés à leur catalogue + `rule_station` | § 3.7, § 3.9 |
| C4 | RLS : à l'usage normal, seuls les objets **ACTIVE** sont visibles ; DRAFT / candidate réservés aux personnes habilitées | § 6 |
| C5 | Pagination : libellé de page imprimée (texte) + numéro de page PDF (entier) | § 3.6 |
| C6 | `contradicts_regulatory` = relation **humaine explicite** ; la base crée le conflit à partir d'elle, sans détection sémantique | § 3.12 |
| C7 | Promotion organisation → plateforme avec provenance ; `content_hash` conservé si le contenu métier est identique | § 7 |
| F1 | Extraits non réglementaires plafonnés à **300 caractères** par défaut (règle interne de prudence et de traçabilité, pas une garantie juridique) ; politique propre possible pour le réglementaire | § 3.5 |
| F2 | Versions ARCHIVED : **pas d'élargissement de la RLS** en 5A ; conservées, immuables ; relecture exacte en 5E par une fonction d'historique dédiée, en lecture seule et contrôlée | § 6 |
| A | Portée territoriale : sémantique **ET entre clauses, OU dans une clause**, toujours en ET avec le territoire du document ; `intersects` n'étend jamais une portée ; `territory_touches()` = outil de diagnostic, jamais condition suffisante | § 3.9 bis |
| B | Ordre des migrations : 0014 territoires seuls ; groupes d'essences en 0015 après les fondations `corpus` | § 3, plan SQL |
| C | Conditions : **aucun nœud JSON numérique** à aucune profondeur ; grammaire `{var}` / `{param}` contrôlée par le validateur pur | § 5 |
| D | `content_hash` = empreinte du **contenu transcrit** (exclut `effective_to`) ; une évaluation conserve l'intervalle effectif utilisé ; une promotion compare les périodes séparément | § 7, § 8 |
| E | Citations : localisation générale (page de fichier, page imprimée, article, section, localisation) ; au moins un localisateur exploitable ; page de fichier exigée quand le document l'impose (`requires_file_page`, premier lot SRGS) | § 3.5 |

## 1. Découpage de l'étape 5

| Sous-étape | Contenu | Données réelles |
| --- | --- | --- |
| **5A** | schémas `ref` (territoires, groupes d'essences) et `corpus`, relecture, promotion, contraintes, paquets purs ; tests synthétiques | aucune |
| 5B | documents du premier lot (SRGS applicable à la Saône-et-Loire, acte d'approbation, annexes, glossaire) ; territoires sourcés (COG INSEE, SER IGN) et relations | documents ; aucune règle ACTIVE |
| 5C | transcription des règles du SRGS | ACTIVE seulement après relecture par une seconde personne |
| 5D | références CNPF pilotes : Douglas, chênes | idem |
| 5E | opérateurs d'évaluation sans seuil ; `NOT_COMPUTABLE` → `NOT_EVALUABLE` ; restitution en couches | — |

## 2. Conventions communes

- Portée `platform` ou `organization` (`organization_id` NULL ⇔ plateforme). **Portée et organisation
  immuables** pour toute ligne, quel que soit son statut : changer de portée = promotion (§ 7), qui crée un nouvel objet.
- Cycle de vie `DRAFT → ACTIVE → ARCHIVED` ; ligne ACTIVE figée (seules transitions permises : ACTIVE → ARCHIVED,
  et la clôture de `effective_to` d'une version de règle, § 3.9).
- Auteurs imposés par la base (utilisateur du contexte), jamais fournis par le client.
- Empreinte de contenu sur clés naturelles (§ 8) ; ni UUID, ni auteur, ni date d'enregistrement, ni portée.
- RLS forcée, audit `audit.capture` sur chaque table.

## 3. Tables

### 3.1 Territoires (`ref`, migration 0014)

**`ref.territory`**

| Colonne | Contenu |
| --- | --- |
| `id` | uuid |
| `kind` | `country`, `region`, `department`, `sylvoecoregion`, `commune` |
| `code`, `name` | code et nom officiels tels que publiés (INSEE, IGN) |
| `validity` | daterange ; `EXCLUDE (kind, code, validity &&)` |
| `source_label`, `source_ref` | référentiel et millésime (ex. COG INSEE d'une année, SER IGN d'une version) — obligatoires |

**`ref.territory_relation`** (versionnée, sourcée)

| Colonne | Contenu |
| --- | --- |
| `subject_id`, `object_id` | deux territoires distincts |
| `relation` | `within` (inclus entièrement), `intersects` (recouvrement partiel), `equals` |
| `validity` | daterange ; aucune relation identique superposée (EXCLUDE) |
| `source_label`, `source_ref` | origine de la relation (COG pour l'administratif, croisement SER × département documenté pour le sylvoécologique) — obligatoires |

Fonctions : `ref.territory_within(a, b, at)` (fermeture transitive de `within`/`equals`) et
`ref.territory_touches(a, b, at)` (`within`, `equals` ou `intersects` dans un sens ou l'autre). Une SER et un
département se croisent par `intersects` ; aucune inclusion n'est déduite d'une hiérarchie implicite.

### 3.2 Groupes d'essences (`ref`, migration 0015, après les fondations `corpus`)

**`ref.species_group`** — versionné (convention 4A), `code`, `version`, `label`, `definition`, portée,
`source_ref` obligatoire à l'activation (ex. un groupe défini par un document du corpus, cité en 0016 par
`corpus.species_group_citation`).
**`ref.species_group_member`** — `(group_id, species_code → ref.species(stable_code))`, enfant figé avec sa tête.
Distinct de la colonne botanique `ref.species.species_group` (`conifer` / `broadleaf`), qui n'est pas un groupe sourcé.

### 3.3 Habilitations et politique de relecture (`corpus`, 0015)

**`corpus.reviewer_grant`** : `organization_id` (NULL = habilitation plateforme), `user_id`, `capability`
(`transcriber`, `checker`, `validator`), `granted_by`, `granted_at`, `revoked_at`, `note`. Une habilitation
plateforme ne peut être accordée que par un `platform_admin`.

**`corpus.review_policy`** : portée (organisation ou plateforme), `min_distinct_people` ∈ {2, 3}, défaut 2.
À 2 : `checker ≠ transcriber` et `validator ≠ transcriber`. À 3 : en plus `validator ≠ checker`. La politique
applicable est celle en vigueur au moment de la validation et elle est journalisée avec la validation.

### 3.4 `corpus.source_document` (0015)

| Colonne | Contenu |
| --- | --- |
| `id`, portée, `status`, `content_hash` | conventions |
| `rule_family` | `regulatory`, `cnpf_technical`, `other_technical` (`manager_decision` interdit) |
| `issuer` | organisme émetteur tel qu'écrit |
| `document_code`, `edition_as_written` | identité naturelle (avec `issuer`) |
| `document_type` | `code_forestier`, `srgs`, `approval_act`, `annex`, `glossary`, `guide_sylvicole`, `fiche_essence`, `catalogue_stations`, `tarif`, `publication`, `other` |
| `title` | titre |
| `publication_date`, `approval_act_ref`, `approval_date` | dates ; acte d'approbation |
| `in_force_from`, `in_force_to`, `legal_status` | `in_force`, `superseded`, `repealed`, `draft_text`, `unknown` |
| `parent_document_id` | annexe, glossaire, acte d'approbation → document principal |
| `supersedes_document_id` | édition précédente |
| `attachment_id` | `core.attachment` (SHA-256) ; obligatoire pour activer |
| `url`, `retrieved_at` | collecte |
| `is_synthetic` | documents de test ; jamais utilisables pour une évaluation réelle |
| `requires_file_page` | les citations de ce document doivent porter une page de fichier (E) |
| `attachment_sha256` | empreinte du fichier, copiée depuis `core.attachment` (portée par une copie promue en plateforme) |
| `transcribed_by` (enregistrement des métadonnées), `checked_by`, `validated_by` | circuit de relecture (§ 4), mêmes colonnes que les autres objets relus |

`corpus.document_territory (document_id, territory_id)` : ≥ 1 pour activer.

### 3.5 `corpus.citation` (0015)

| Colonne | Contenu |
| --- | --- |
| `document_id` | document (ACTIVE pour activer la citation) |
| `file_page_from`, `file_page_to` | numéro de page **du fichier** (entier ≥ 1), facultatif ; `file_page_to ≥ file_page_from` |
| `printed_page_from`, `printed_page_to` | **libellé de page imprimée** (texte : « 12 », « A-3 », « xii »), facultatif |
| `article`, `section`, `locator` | article, chapitre, tableau, ligne, figure, facultatifs |
| contrainte | **au moins un localisateur exploitable** (page de fichier, page imprimée, article, section ou localisation non vide) |
| exigence de document | si `source_document.requires_file_page` (premier lot SRGS en PDF : vrai, posé par la procédure d'import 5B), `file_page_from` obligatoire |
| `excerpt` | citation exacte courte ; **300 caractères au plus** hors réglementaire (règle interne, F1) |
| `extraction_method` | `manual_transcription`, `pdf_text`, `ocr`, `ai_candidate` |
| `transcribed_by`, `checked_by` | `checked_by ≠ transcribed_by` |

### 3.6 Lien groupes d'essences ↔ citations (0016)

`corpus.species_group_citation (species_group_id, citation_id)` : un groupe défini par un document cite son passage.

### 3.7 `corpus.term` (0015) — glossaire, stades, stations

| Colonne | Contenu |
| --- | --- |
| `code`, `version`, portée, statut | identité versionnée |
| `term_kind` | `stage`, `structure`, `station`, `treatment`, `other` |
| `label_as_written`, `definition_excerpt` | tels qu'écrits |
| `vocabulary_document_id` | document qui définit le vocabulaire : **obligatoire pour `station`** (catalogue ou guide de stations) |
| `citation_id` | obligatoire ; pour `station`, la citation appartient à `vocabulary_document_id` |
| circuit | identique aux règles (§ 4) |

### 3.8 `corpus.variable` (0016)

`code`, `version`, statut ; `value_type` (`quantity`, `boolean`, `category`, `date`) ; `quantity_kind`,
`canonical_unit` (`ref.unit`) ; `origin` (`inventory_metric` → `ref.metric`, `property_attribute`,
`stand_attribute`, `manual_input`) ; `metric_code` ; `definition` ; `citation_id` facultatif.
À l'évaluation (5E), une variable `NOT_COMPUTABLE` rend la règle `NOT_EVALUABLE` avec le motif d'origine.

### 3.9 `corpus.rule` et `corpus.rule_version` (0016)

`corpus.rule` : identité stable (`code`, portée, `rule_family`).

| Colonne de `rule_version` | Contenu |
| --- | --- |
| `rule_id`, `version`, `status`, `content_hash` | conventions |
| `rule_family` | identique à la règle et à chaque document cité |
| `normative_force` | `obligation`, `prohibition`, `conformity_condition` / `recommendation`, `reference_value`, `method` / `manager_choice` (cohérence famille ↔ force contrôlée) |
| `rule_kind` | `threshold`, `range`, `eligibility`, `itinerary_step`, `rotation`, `documentation_requirement`, `other` |
| `statement_as_written` | énoncé transcrit |
| **`effective_from`**, **`effective_to`** | période d'effet de la version (`effective_from` obligatoire pour activer ; `effective_to` NULL = sans fin connue) ; colonne générée `effective` (daterange `[from, to)`) |
| `species_scope_mode` | `listed`, `group`, `all` (explicite) |
| `stage_scope_mode` | `listed`, `all` (explicite) |
| `station_scope_mode` | `listed`, `not_restricted` (explicite) |
| `condition` | arbre JSON (§ 5) |
| `interpretation_note` | lecture retenue |
| `review_status` | § 4.1 |
| `transcribed_by/at`, `checked_by/at`, `validated_by/at` | imposés par la base |
| `review_policy_applied` | politique (2 ou 3 personnes) appliquée à la validation |
| `supersedes_version_id` | version précédente |
| `promoted_from_version_id` | provenance d'une promotion (§ 7) |

Règles de période :
- deux versions ACTIVE d'une même règle ne se recouvrent pas (`EXCLUDE (rule_id =, effective &&) WHERE status = 'ACTIVE'`) ;
- la période est incluse dans la période de vigueur de chaque document cité ;
- `effective_to` d'une version ACTIVE peut être **fixé une seule fois** (NULL → date ≥ `effective_from`) par
  `corpus.close_rule_version(id, date, motif)`, journalisé ; c'est la seule modification permise d'une version
  ACTIVE, et elle n'entre pas dans `content_hash` (l'empreinte couvre `effective_from`).

Tables filles (figées avec la version) :
- `rule_territory (rule_version_id, clause_no, territory_id)` — clauses territoriales (§ 3.9 bis) ;
- `rule_species (…, species_code)` ou `rule_species_group (…, species_group_id)` — groupe ACTIVE ;
- `rule_stage (…, term_id)` — terme ACTIVE `stage` / `structure` ;
- **`rule_station (…, term_id)`** — terme ACTIVE `station`, lié à son catalogue ;
- `rule_parameter` — **les seuils** : `name`, `value_type`, `unit` (`ref.unit`), `value_min`, `value_max`,
  `min_inclusive`, `max_inclusive`, `category_values`, `value_as_written`, `citation_id` obligatoire ;
- `rule_citation (…, citation_id, role)` — `role` ∈ `statement`, `scope`, `definition` ; ≥ 1 `statement` (sauf `manager_decision`).

### 3.9 bis Sémantique territoriale (correction A)

Une version de règle s'applique à un lieu L à la date D si et seulement si :

1. **pour chaque document cité en `statement`**, L est inclus (`within` / `equals`, fermeture transitive) dans au
   moins un territoire de ce document ; **et**
2. **pour chaque clause** `clause_no` de `rule_territory`, L est inclus dans au moins un territoire de la clause.

Soit : `(territoires du document) ET clause₁ ET clause₂ …`, avec un OU à l'intérieur d'une clause. Une règle
« région BFC + SER G23 » s'écrit en deux clauses `{BFC}` et `{G23}` et signifie `BFC ET G23`. Une SER qui traverse
plusieurs régions n'est **jamais** couverte entièrement par le SRGS d'une seule région : le ET avec le territoire
du document l'interdit. `intersects` ne sert qu'au diagnostic.

À l'activation, chaque clause doit contenir au moins un territoire qui « touche » un territoire de chaque document
cité (`ref.territory_touches`) : condition **nécessaire** de cohérence (sinon portée vide), jamais suffisante ni
extensive. Le lieu est décrit par l'ensemble des territoires connus qui le contiennent (commune, département,
région, SER) ; la fonction `corpus.rule_territory_applies(version, territoires du lieu, date)` applique la règle
ci-dessus (utilisée par 5E).

### 3.10 `corpus.rule_relation` (0016)

`from_version_id`, `to_version_id`, `relation` : `derived_from`, `refines`, `supersedes`, `conflicts_with`,
`deviates_from`, `contradicts_regulatory` ; `created_by` (imposé), `note` obligatoire pour `conflicts_with`,
`deviates_from`, `contradicts_regulatory`. Aucune relation ne fusionne ni ne masque une règle.

### 3.11 `corpus.review_event` (0016)

Journal append-only : `object_kind` (`document`, `citation`, `term`, `variable`, `species_group`, `rule_version`,
`promotion`), `object_id`, `action` (`transcribe`, `submit`, `check`, `request_changes`, `validate`, `reject`,
`mark_ambiguous`, `activate`, `archive`, `close_effective`, `promote`), `actor_id`, `at`, `policy`, `note`.

### 3.12 Décisions du gestionnaire et conflits (0017)

**`corpus.manager_decision`** : `organization_id`, `property_id` (facultatif), `decided_by` (imposé),
`decided_at`, `motive` (obligatoire), `rule_version_id` (version de famille `manager_decision`),
`superseded_at`. Enregistrée même si elle contredit le réglementaire.

**`corpus.conformity_conflict`** : créé **par déclencheur** à l'insertion d'une relation
`contradicts_regulatory` posée **par un humain** (`created_by`), de la version `manager_decision` vers une version
`regulatory` de force `obligation` ou `prohibition` (sinon la relation est refusée). La base **ne détecte aucune
contradiction sémantique** : sans relation humaine, pas de conflit. `status` : `open` → `acknowledged`
(accusé motivé, conflit toujours visible) → `closed` (uniquement automatique : décision remplacée ou version
réglementaire archivée / close). Ni suppression, ni modification hors ces transitions.

## 4. Circuit de relecture

### 4.1 `review_status` (règles, termes, variables, groupes d'essences)

```
candidate ─transcribe─► transcribed ─check─► checked ─validate─► validated ─activate─► ACTIVE
                          ▲                    │
                          └──request_changes───┘
candidate / transcribed / checked ─► ambiguous (note ; jamais activable)
candidate / transcribed / checked ─► rejected  (note ; terminal)
```

Contenu modifiable en `candidate` / `transcribed` seulement ; figé dès `checked`.

### 4.2 Documents et citations

Documents : `registered_by` → `checked_by` (≠ `registered_by`) → `validated_by` (≠ `registered_by`) → ACTIVE.
Citations : `transcribed_by` → `checked_by` (≠). Même politique de personnes que les règles.

### 4.3 Séparation des personnes (politique 2, défaut)

| Étape | Exigence |
| --- | --- |
| transcription | habilitation `transcriber` |
| vérification | habilitation `checker` ; `checked_by ≠ transcribed_by` |
| validation | habilitation `validator` ; `validated_by ≠ transcribed_by` ; `validated_by = checked_by` **permis** si la personne détient `checker` et `validator` (politique 3 : interdit) |
| activation | par un `validator`, objet `validated`, prérequis § 4.4 |

Pour les règles réelles, aucune simulation : sans seconde personne, une règle reste au plus `transcribed`.
Les tests utilisent des documents `is_synthetic = true` et des comptes distincts.

### 4.4 Prérequis d'activation d'une version de règle

1. `validated`, auteurs séparés selon la politique.
2. Famille identique à celle de chaque document cité ; documents ACTIVE.
3. ≥ 1 citation `statement` (sauf `manager_decision`, qui exige une décision liée).
4. `effective_from` renseigné ; période dans la vigueur de chaque document cité ; pas de recouvrement ACTIVE.
5. ≥ 1 clause territoriale ; chaque clause touche les territoires de chaque document cité (diagnostic nécessaire, § 3.9 bis) ; la portée effective est toujours le ET avec le territoire du document.
6. Portées essences, stades, stations explicites ; groupes et termes ACTIVE.
7. Chaque paramètre : unité compatible avec la variable comparée (même `quantity_kind`), citation.
8. Condition valide (§ 5) ; aucun littéral.
9. Aucune règle d'un document synthétique dans une portée réelle (contrôle à l'évaluation 5E et à la promotion).

## 5. Conditions

Opérateurs (aucune valeur) : `and`, `or`, `not`, `cmp` (`<`, `<=`, `=`, `>=`, `>`, `<>`), `between`, `in`,
`is_known`. Opérandes : `{ "var": code }`, `{ "param": nom }`, expressions `@foret/expression` sur variables et
paramètres. **Aucun nœud JSON numérique**, à aucune profondeur (pas seulement `literal`) : contrôle en base par
`jsonb_path_exists(condition, 'strict $.** ? (@.type() == "number")')`, puis grammaire complète par le validateur pur. Les comparaisons se font en unités canoniques : le
paramètre est converti par `@foret/units` depuis son unité vers l'unité canonique de la variable ; une
conversion impossible (grandeurs différentes) est une erreur de validation.

Exemple structurel fictif :

```json
{ "and": [ { "is_known": { "var": "stand_n_ha" } },
           { "cmp": ">", "left": { "var": "stand_n_ha" }, "right": { "param": "n_ha_max" } } ] }
```

## 6. RLS (correction C4)

| Objet | Lecture à l'usage normal (`foret_app`, membre) | Lecture étendue | Écriture |
| --- | --- | --- | --- |
| plateforme | **ACTIVE seulement** | DRAFT / candidate / ARCHIVED : titulaires d'une habilitation **plateforme** | promotion (§ 7) et circuit par habilitations plateforme |
| organisation | ACTIVE de son organisation | DRAFT / candidate / ARCHIVED : titulaires d'une habilitation de **l'organisation** | circuit par habilitations de l'organisation |
| décisions du gestionnaire, conflits | organisation seulement | — | managers de l'organisation |

Versions ARCHIVED : aucune extension de lecture en 5A (F2). Elles restent conservées et immuables ; en 5E, une
fonction d'historique dédiée, en lecture seule et contrôlée, relira exactement les versions citées par une
évaluation passée.

## 7. Promotion organisation → plateforme (correction C7)

- `corpus.promote(object_kind, object_id, note)` : réservé à un `validator` **plateforme** ; l'objet source est
  ACTIVE en portée organisation et **reste inchangé**.
- Crée un **nouvel** objet en portée plateforme (nouvel UUID), statut DRAFT, `review_status = checked`, avec
  `promoted_from_*` = source ; copie les tables filles.
- Dépendances : un objet ne se promeut que si ses dépendances (documents, citations, termes, variables, groupes)
  sont déjà en plateforme (ACTIVE) ou promues dans la même opération ; sinon refus.
- **`corpus.promotion`** : `source_kind`, `source_id`, `source_organization_id`, `target_id`,
  `source_content_hash`, `requested_by`, `requested_at`, `validated_by`, `validated_at`, `note`.
- Activation de la cible : validation plateforme (politique plateforme) puis deux contrôles séparés :
  `target.content_hash = promotion.source_content_hash` (l'empreinte ignore UUID et portée) **et**, pour une
  version de règle, période cible = période source (`effective_from`, `effective_to` enregistrés dans la
  promotion) ; tout écart refuse l'activation.
- Interdit : `UPDATE` de `organization_id` / portée sur toute ligne (déclencheur), promotion d'un objet
  synthétique, promotion d'une décision du gestionnaire.

## 8. Empreinte et `@foret/canonical`

- `@foret/canonical` : forme canonique `inputs-v1` et SHA-256, extraits de `@foret/inventory-engine` qui les
  réexporte. **Rétrocompatibilité stricte** : vecteurs figés (SHA-256 de référence, cas IE01/IE02, empreinte Combes
  `ed4797…` strict et `eb4054…` usable_plots_only) testés dans le nouveau paquet ; CE12 / CE91 inchangés.
- `content_hash` est l'empreinte du **contenu transcrit**. Il exclut `effective_to` (clôture postérieure possible) :
  une évaluation (5E) doit donc conserver, en plus de l'empreinte, l'intervalle effectif réellement utilisé.
- `content_hash` d'une version de règle : forme canonique de son contenu métier avec clés naturelles (famille,
  code, version, force, type, énoncé, `effective_from`, portées par codes (clauses territoriales comprises), condition, paramètres, citations par
  `issuer` + `document_code` + édition + pages + localisation). Exclus : UUID, portée, auteurs, dates
  d'enregistrement, notes, `effective_to`.

## 9. Tests (5A, synthétiques) — tests réellement écrits

Base, fichier `packages/db/test/step5a_corpus.test.sql` : **124 contrôles**, données synthétiques
annulées en fin de fichier ; comptes distincts (alice transcriptrice, carol vérificatrice/validatrice, dave
lecture seule, bob autre organisation, pat administrateur plateforme). Chaque refus a été contrôlé sur son motif
(message d'erreur), pas seulement sur son code SQLSTATE. Cette numérotation remplace celle de la révision 3.

| Groupe | Tests |
| --- | --- |
| QT territoires (9) | QT01 Territoire sans source refusé ; QT02 Même territoire sur des périodes qui se recouvrent refusé ; QT03 Relation sans source refusée ; QT04 Relation d'un territoire à lui-même refusée ; QT05 Département « within » une commune refusé (types administratifs) ; QT06 Inclusion transitive : commune → département → région → pays ; QT07 SER × région en « intersects » : aucune inclusion déduite dans un sens ou l'autre ; diagnostic « touches » vrai ; QT08 Relation datée : vraie dans sa validité, fausse hors validité ; QT09 Référentiel territorial : écriture refusée au rôle applicatif |
| QW habilitations, circuit (21) | QW01 Création d'un objet du corpus sans habilitation « transcriber » refusée ; QW02 Habilitation accordée par un non-manager refusée ; QW03 Habilitation plateforme par un non-administrateur refusée ; QW04 Transcription déclarée par un autre que le transcripteur refusée ; QW05 Vérification par le transcripteur refusée ; QW06 Modification directe d'une colonne du circuit refusée (review_status) ; QW07 Vérification par une seconde personne habilitée ; QW08 Modification du contenu après vérification refusée ; QW09 Validation par le transcripteur refusée (même habilité validateur) ; QW10 Politique 2 personnes : le vérificateur valide s'il détient aussi l'habilitation « validator » ; QW11 Trois colonnes séparées : transcrit par alice, vérifié et validé par carol, ACTIVE, empreinte posée ; QW12 Demande de correction sans note refusée ; QW13 Demande de correction motivée : retour à « transcribed », vérificateur effacé, journalisé ; QW14 Marquée ambiguë (note obligatoire) ; QW15 Version ambiguë jamais activable ; QW16 Rejet sans note refusé ; QW17 Journal de relecture non modifiable par le rôle applicatif ; QW18 Habilitation révoquée inopérante ; QW19 Politique 3 personnes : le vérificateur ne peut pas valider ; QW20 Politique de relecture non modifiable (ajout seul) ; QW21 Drapeau corpus.copying posé par l'application : la garde des éléments d'un objet ACTIVE tient |
| QD documents (9) | QD01 Auteur imposé par la base : transcribed_by = utilisateur du contexte (alice), pas la valeur fournie ; QD02 Document de famille manager_decision refusé ; QD03 Empreinte du fichier recopiée depuis la pièce jointe ; QD04 Pièce jointe d'une autre organisation refusée ; QD05 Document ACTIVE figé ; QD06 Activation d'un document sans fichier refusée ; QD07 Activation d'un document sans territoire refusée ; QD08 Annexe d'une autre famille que son document principal : activation refusée ; QD09 issuer et rule_family indépendants (même émetteur, familles différentes possibles) |
| QC citations, termes (13) | QC01 Citation sans aucun localisateur refusée ; QC02 Document exigeant une page de fichier : citation par article seul refusée ; QC03 Page de fichier < 1 refusée ; QC04 Plage de pages inversée refusée ; QC05 Localisation générale acceptée : page imprimée seule (« xii »), localisation seule ; QC06 Extrait > 300 caractères hors réglementaire refusé (règle interne) ; QC07 Extrait de 400 caractères accepté pour un document réglementaire ; QC08 Citation vérifiée par son transcripteur refusée ; QC09 Citation d'un document non ACTIVE : activation refusée ; QC10 Citation : pas d'étape « validate » (activation après vérification) ; QC11 Terme sans citation refusé ; QC12 Terme de station sans catalogue refusé ; QC13 Terme de station cité hors de son catalogue refusé |
| QG groupes d'essences (4) | QG01 Membre hors du référentiel d'essences refusé ; QG02 Activation d'un groupe sans source refusée ; QG03 Groupe ACTIVE figé, membres compris ; QG04 Nouvelle version du groupe = nouvel objet avec ses membres |
| QA activation, portée territoriale (24) | QA00 Variable de grandeur sans unité canonique refusée ; QA01 Activation sans citation d'énoncé refusée ; QA02 Famille de la règle ≠ famille du document cité : activation refusée ; QA03 Citation d'un document « superseded » : activation refusée ; QA04 Activation sans clause territoriale refusée ; QA05 Clause « région 92 » sans lien avec le document (région 91) : portée vide, activation refusée ; QA06 SER qui intersecte la région du document : version activée (clause SER ET région) ; QA07 Portée effective = document ET clauses : commune dans la région 91 ET dans la SER → applicable ; QA08 Lieu dans la SER mais hors de la région du document : non applicable (intersects n'étend pas la portée) ; QA09 Lieu dans la région mais hors de la SER : non applicable (ET entre clauses) ; QA10 Portée essences « listed » sans essence : activation refusée ; QA11 Groupe d'essences non ACTIVE : activation refusée ; QA12 Stade non ACTIVE : activation refusée ; QA13 Terme de stade utilisé comme station : activation refusée ; QA14 Paramètre de grandeur sans unité refusé ; QA15 Paramètre sans citation refusé ; QA16 Densité de tiges comparée à une surface terrière : grandeurs incompatibles, activation refusée ; QA17 Condition citant une variable inconnue : activation refusée ; QA18 Valeur numérique nue dans une condition imbriquée refusée ; QA18b Valeur numérique dans un tableau annexe d'un nœud refusée ; QA19 Force « recommendation » sur une règle réglementaire refusée ; QA20 Documents synthétique et réel mélangés : activation refusée ; QA21 Règle de famille manager_decision créée hors de corpus.record_manager_decision() : refusée ; QA21b Version manager_decision parvenue au circuit (insertion simulée) : activation refusée |
| QH empreinte, forme canonique (6) | QH01 Ajout d'un élément à une version ACTIVE refusé ; QH02 Seuil modifié → empreinte différente ; QH03 Empreinte recalculée identique à l'empreinte enregistrée (déterministe) ; QH05 Empreinte calculée par la base = empreinte calculée par @foret/rule-corpus (PC11) ; QH06 Forme canonique SQL = @foret/canonical (vecteur CN02b : échappements, non-ASCII, emoji) ; QH07 Forme canonique SQL : nombre non entier refusé |
| QV période d'effet (8) | QV01 Deux versions ACTIVE d'une même règle qui se recouvrent : refus ; QV02 Clôture de période sans habilitation « validator » refusée ; QV03 Clôture une fois : effective_to posé, empreinte inchangée (contenu transcrit), journalisée ; QV04 Seconde clôture refusée ; QV05 Version 2 activée après la fin de la version 1 (périodes contiguës) ; QV06 Toute autre modification d'une version ACTIVE refusée ; QV07 Activation sans effective_from refusée ; QV08 Période antérieure à la vigueur du document : activation refusée |
| QM gestionnaire, conflits (11) | QM01 Décision sans motif refusée ; QM02 Décision par un non-manager refusée ; QM03 Décision enregistrée (auteur, date, motif) ; version « decided » ACTIVE de famille manager_decision ; QM04 Relation humaine « contradicts_regulatory » → conflit ouvert ; l'obligation reste ACTIVE et visible ; QM05 Sans relation humaine, aucun conflit (aucune détection sémantique) ; QM06 « contradicts_regulatory » vers une recommandation technique refusé ; QM07 « deviates_from » vers une recommandation : enregistré, sans conflit de conformité ; QM08 Conflit non supprimable par le rôle applicatif ; QM09 Relation d'une décision posée par un non-manager refusée ; QM10 Accusé de réception motivé : le conflit reste visible ; QM11 Décision remplacée → conflit fermé automatiquement, motif « decision_superseded » |
| QP promotion (11) | QP01 Promotion sans habilitation « validator » plateforme refusée ; QP02 Objet synthétique jamais promu ; QP03 Source non ACTIVE refusée ; QP04 Dépendance non promue (citation avant son document) refusée ; QP05 Cible plateforme : nouvel objet (autre UUID, portée plateforme), source inchangée, même empreinte ; QP06 Version de règle promue : même empreinte que la source (UUID, portée, règle tête différents), même période ; QP07 Provenance enregistrée : source, organisation, empreinte source, demandeur ; QP08 Décision du gestionnaire jamais promue ; QP09 Contenu de la cible modifié : activation refusée (empreinte ≠ source) ; QP10 Période de la cible ≠ période de la source : activation refusée (contrôle séparé de l'empreinte) ; QP11 Changement de portée d'une ligne existante refusé, même pour le propriétaire |
| QL RLS, audit (8) | QL01 Autre organisation : aucun objet du corpus d'A visible ; QL02 Plateforme : ACTIVE visible de tous (document, citation, variable, version), brouillon promu invisible sans habilitation plateforme ; QL03 Écriture dans le corpus d'une autre organisation refusée ; QL04 Organisation, membre non habilité : ACTIVE visibles, brouillons et objets refusés invisibles ; QL05 Habilité : brouillons et archives visibles ; ARCHIVED figé ; QL06 Version ARCHIVED invisible à l'usage normal (pas d'élargissement de la RLS en 5A) ; QL07 Audit : insertions journalisées pour chaque table du corpus ; QL08 Sans contexte : aucun objet d'organisation visible |

Paquets purs :
- `@foret/canonical` : CN01–CN06 (7 contrôles) — vecteurs SHA-256 figés, forme canonique figée, empreintes Combes 4C figées,
  refus des flottants, décimaux normalisés, identité avec les sorties historiques de `@foret/inventory-engine`.
- `@foret/rule-corpus` : PC01–PC14 (16 contrôles) — opérateurs et arités ; littéral refusé à toute profondeur ; variable /
  paramètre inconnus ; conversion `@foret/units` d'un paramètre vers l'unité canonique ; grandeurs incompatibles ;
  conditions imbriquées ; forme canonique et empreinte (invariance UUID/portée, sensibilité seuil, `effective_from`
  dans l'empreinte, `effective_to` hors empreinte) ; contrat de type `NOT_EVALUABLE` avec motif hérité.

Non-régression : contrôles existants inchangés (259 en local sans PostGIS, 309 sous Docker) ; IE45 fige l'empreinte
d'entrée HAND du moteur 4C ; Combes de bout en bout 26/26 et auto-contrôle 4/4 (exécutés en local).
