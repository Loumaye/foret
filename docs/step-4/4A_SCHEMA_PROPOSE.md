# Étape 4A — schéma de données (révision 3, validée pour implémentation)

Statut : **révision 3**. L'utilisateur a validé la révision 2 et demandé 5 compléments, intégrés au § 7, puis autorisé l'écriture de 0010–0012 sans nouveau tour de validation. **En cas de conflit avec les sections 0 à 6, le § 7 prévaut.**

- **Révision 1 :** schéma globalement validé par l'utilisateur, avec 5 corrections structurelles demandées.
- **Révision 2 (ce document) :** intègre ces corrections et les décisions Combes D1–D6. Le § 6 résume le delta.

## 0. Principes de structure

- **Données d'inventaire d'une organisation** dans le nouveau schéma `inv` : RLS par organisation et par propriété, audit sur chaque table.
- **Référentiels versionnés** (protocoles, schémas de classes, estimateurs, tarifs, définitions de Hdom, typologies) dans `ref`, avec **deux portées** :
  - `platform` : `organization_id` NULL, écrit seulement par `foret_owner` ;
  - `organization` : `organization_id` renseigné, écrit par l'organisation.

  Ils sont tous versionnés et sourcés, avec un statut `DRAFT` / `ACTIVE` / `ARCHIVED`. **Aucune valeur préchargée.**
- **Quatre couches de valeurs, dans des tables distinctes :**

  | Couche | Tables |
  | --- | --- |
  | 1. Mesure brute | `inv.plot` (champs saisis), `inv.plot_column`, `inv.tally` |
  | 2. Valeur Excel historique | `inv.historical_value` |
  | 3. Résultat recalculé | `inv.computation_run`, `inv.computation_result` |
  | 4. Décision humaine | `inv.assignment_group` confirmé, `inv.species_label_interpretation` confirmée, `inv.plot_calculation_decision`, validation de convention de classes, `inv.result_validation` |

- **Pas de référence polymorphe `type + id`.** Chaque portée a sa propre colonne avec une FK réelle, et une contrainte impose qu'une seule portée soit renseignée.
- **Ajout de fiches sans migration :** placettes, essences, classes, strates, sessions et versions de protocole sont des lignes.
- **« Non connu » est toujours explicite** (`unknown`, ou NULL accompagné d'un statut).

## 1. Migration 0010 — référentiels et descriptions déclarées

### Colonnes communes aux référentiels `ref` (portée double)

| Colonne | Règle |
| --- | --- |
| `organization_id` uuid NULL | NULL = plateforme |
| `scope` text | `platform` \| `organization` ; CHECK `(scope = 'platform') = (organization_id IS NULL)` |
| `code`, `version` | unicité : index partiel (code, version) WHERE platform, et (organization_id, code, version) WHERE organization |
| `status` | `DRAFT` \| `ACTIVE` \| `ARCHIVED` |
| `source_ref` jsonb | obligatoire dès `ACTIVE` (fragment de document, protocole d'organisation ou jeu synthétique) |
| `content_hash` char(64) | SHA-256 du contenu canonique, calculé à l'activation, puis figé |
| RLS | lecture : lignes plateforme + lignes de sa propre organisation ; écriture : ses propres lignes uniquement, tant qu'elles sont `DRAFT` |

Tables concernées :

| Table | Contenu propre |
| --- | --- |
| `ref.dbh_class_scheme` + `ref.dbh_class` | classes `label_as_written`, `sort_order`, `min_cm` / `max_cm` NULL ; `convention_status` `unknown` \| `validated` + décision humaine (auteur, date, note) |
| `ref.inventory_protocol` + `ref.inventory_protocol_version` | champs de la révision 1 (méthode, plan de placette, pente, fraction, hauteurs, `documentation_status`…). La sémantique des cellules vides passe dans une table de décisions (ci-dessous) |
| `ref.protocol_version_decision` | décisions humaines attachées à une version **avant** son activation : `aspect` (`empty_cell_semantics`, `area_fraction_semantics`, `slope_correction`…), `value`, `decided_by`, `decided_at`, `note`. Figées avec la version |
| `ref.estimator_definition` | `EstimatorDefinition` (jsonb validé en TypeScript) |
| `ref.hdom_definition` | `HdomRule` |
| `ref.volume_tariff` + `ref.volume_tariff_version` | champs de la révision 1 ; `ACTIVE` ⇒ source et au moins un test |
| `ref.typology` + `ref.typology_version` + `ref.typology_type` | inventaire typologique futur |

### Lien protocole ↔ schéma de classes ↔ estimateur

`ref.inventory_protocol_version` porte :

- `dbh_class_scheme_id` NOT NULL ;
- `historical_estimator_id` NULL : l'estimateur que la source semble avoir utilisé, à titre documentaire, jamais appliqué par défaut.

### `core.declared_stand_description` et `core.declared_stand_value`

Inchangés par rapport à la révision 1 : les 13 types du PSG et les chiffres cités dans leurs descriptions. Le moteur ne les lit jamais.

## 2. Migration 0011 — terrain

### `inv.inventory_campaign`

Changement de la révision 2 : `primary_protocol_version_id` devient **NULL possible**. C'est un protocole principal, indicatif ; le protocole qui s'applique est porté par chaque placette.

Autres colonnes inchangées : propriété, code, pièce source, période observée, statut.

### `inv.field_session` (nouvelle) — session terrain

| Colonne | Règle |
| --- | --- |
| id, organization_id, property_id, campaign_id | FK composites |
| observed_on | date NULL |
| label_as_written | text NULL |
| protocol_version_id | NULL → ref (protocole de la session, s'il est connu) |

### `inv.stratum`

Changement de la révision 2 : nouvelle colonne `protocol_version_id` NULL → ref (protocole de la strate, s'il est connu).

### `inv.plot` — colonnes modifiées

| Colonne | Règle |
| --- | --- |
| field_session_id | NULL → `inv.field_session` |
| **protocol_version_id** | **NOT NULL** → ref : le protocole effectivement applicable à cette placette |
| **protocol_basis** | `plot_sheet` (lu sur la fiche, par exemple la grille de classes imprimée) \| `field_session` \| `stratum` \| `campaign_primary` |
| protocol_basis_evidence | jsonb (cellules lues) |

- Cohérence imposée par trigger : si `protocol_basis = 'stratum'`, alors `protocol_version_id` est celui de la strate, et de même pour la session et la campagne.
- Le protocole d'une placette fait partie de l'enregistrement brut : il est immuable après import.

### `inv.plot_column` — remplace `inv.plot_column_set`

Une ligne par colonne d'essence **imprimée** sur la fiche : (plot_id, species_label_id, source_locator).

### `inv.tally`

- FK composite (plot_id, species_label_id) → `inv.plot_column` : un comptage n'existe que dans une colonne présente sur la fiche.
- `dbh_class_id` : trigger vérifiant que la classe appartient au schéma du **protocole de la placette**.

### `inv.species_label` et `inv.species_label_interpretation` (nouvelle)

- **`inv.species_label`** ne garde que le libellé tel qu'écrit.
- **`inv.species_label_interpretation`** porte les interprétations, **une ligne par aspect** :

| Colonne | Règle |
| --- | --- |
| id, organization_id, species_label_id | |
| aspect | `species` \| `stem_state` |
| species_code | → `ref.species` ; renseigné si et seulement si aspect = `species` |
| stem_state | `live` \| `dead_standing` ; renseigné si et seulement si aspect = `stem_state` |
| status | `candidate` \| `confirmed` \| `rejected` |
| basis, evidence | `deduced` \| `human_decision` |
| decided_by, decided_at, decision_note | obligatoires si `confirmed` ou `rejected` |
| superseded_at | NULL |

Au plus une interprétation `confirmed` active par (libellé, aspect). « Douglas sec » reçoit ainsi deux candidats, `species = pseudotsuga_menziesii` (code à confirmer dans le référentiel) et `stem_state = dead_standing`, tracés séparément.

### `inv.assignment_group` et `inv.assignment_target` (nouvelles) — remplacent `inv.plot_assignment`

**`inv.assignment_group`** — une hypothèse de rattachement :

| Colonne | Règle |
| --- | --- |
| id, organization_id, property_id | |
| plot_id, stratum_id | NULL ; CHECK `num_nonnulls(plot_id, stratum_id) = 1` |
| level | `cadastral_parcel` \| `forest_parcel` \| `management_unit` \| `declared_stand` |
| status | `confirmed` \| `candidate` \| `ambiguous` \| `unknown` |
| basis | `written_on_sheet` \| `deduced` \| `human_decision` |
| rule_code, evidence | |
| decided_by, decided_at, decision_note | obligatoires si et seulement si `confirmed` |
| superseded_at | NULL |

**`inv.assignment_target`** — les cibles d'une hypothèse :

| Colonne | Règle |
| --- | --- |
| group_id | FK |
| cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id | NULL, chacune avec sa vraie FK ; CHECK `num_nonnulls(…) = 1` ; la colonne renseignée doit correspondre au `level` du groupe (trigger) |

Règles par statut (contrainte différée, vérifiée en fin de transaction) :

| Statut du groupe | Nombre de cibles | Exemple Combes |
| --- | --- | --- |
| `unknown` | 0 | placette sans parcelle écrite |
| `candidate` | exactement 1 | n° 47 → parcelle forestière 8 |
| `ambiguous` | 2 ou plus, **dans la même hypothèse** | n° 9 → parcelle forestière 1 **ou** 2 |
| `confirmed` | exactement 1, décision humaine | — (aucune à l'import) |

Plusieurs groupes actifs `candidate` ou `ambiguous` peuvent coexister pour une même placette ou strate et un même niveau quand l'information est contradictoire (D6). Au plus un groupe `confirmed` actif par (portée, niveau) ; sa création marque les autres groupes `superseded_at`, sans les supprimer.

### `inv.plot_calculation_decision` (nouvelle) — D3

| Colonne | Règle |
| --- | --- |
| plot_id | |
| decision | `exclude` \| `include` |
| reason | NOT NULL |
| decided_by, decided_at | NOT NULL |
| superseded_at | NULL |

Par défaut, une placette est incluse. Seule une décision humaine l'exclut, et cette décision entre dans `inputs_hash`.

### `inv.historical_value` — portées explicites

| Colonne | Règle |
| --- | --- |
| campaign_id | NOT NULL |
| plot_id, stratum_id | NULL ; CHECK `num_nonnulls(plot_id, stratum_id) <= 1` (aucune des deux = portée campagne) ; FK composites (plot_id, campaign_id) et (stratum_id, campaign_id) |
| autres colonnes | inchangées |

### `inv.import_batch` et `inv.import_finding`

`inv.import_finding` reçoit les mêmes portées explicites (campaign_id NOT NULL, plot_id / stratum_id NULL, au plus un des deux).

## 3. Migration 0012 — calculs

### `inv.computation_run`

| Colonne | Règle |
| --- | --- |
| id, organization_id, property_id, campaign_id | |
| engine_version | text NOT NULL |
| hash_spec_version | text NOT NULL (`inputs-v1`) |
| inputs_canonical | text NOT NULL : document canonique complet (§ 3bis) |
| inputs_hash | char(64) ; CHECK `inputs_hash = encode(sha256(convert_to(inputs_canonical, 'UTF8')), 'hex')` |
| requested | jsonb : métriques, niveaux d'agrégation, estimateurs demandés |
| created_by, created_at | hors hash |

Append-only : ni UPDATE ni DELETE.

### `inv.computation_result` — portées explicites, méthode et provenance

| Colonne | Règle |
| --- | --- |
| run_id, campaign_id | |
| plot_id, stratum_id | NULL ; au plus un des deux ; FK composites avec la campagne |
| metric_code | → `ref.metric` ; ajout de `plot_area_ha` (surface effective) |
| estimator_id | NULL → ref ; obligatoire pour une valeur agrégée |
| species_label_id, species_code, dbh_class_id | NULL |
| status | `COMPUTED` \| `NOT_COMPUTABLE` |
| value, unit | `COMPUTED` ⇔ valeur présente |
| reason_code | obligatoire si `NOT_COMPUTABLE` |
| **method_code** | NOT NULL, ex. `area_entered`, `area_flat_circle_fraction`, `ratio_sum_n_over_sum_area`, `mean_of_plot_densities` |
| **input_provenance** | jsonb NOT NULL : lignes et cellules sources utilisées |

### `inv.result_validation`

Colonnes `result_id` et `run_id` NULL ; CHECK `num_nonnulls(result_id, run_id) = 1`. Le reste est inchangé.

### Vue `inv.historical_comparison`

Inchangée : met côte à côte valeur Excel et valeur recalculée, sans verdict.

## 3bis. Définition exacte de `inputs_hash` (`inputs-v1`)

**Calcul :** `inputs_hash = SHA-256(UTF-8(inputs_canonical))`. `inputs_canonical` est un JSON canonique :

- clés triées ;
- aucun espace ;
- nombres écrits comme la représentation texte exacte du `numeric` PostgreSQL, jamais via un flottant ;
- tableaux triés par identifiant ;
- dates ISO 8601.

**Contenu, toutes sections obligatoires** (une dépendance absente est écrite `null`, jamais omise) :

| Section | Contenu |
| --- | --- |
| `spec` | `inputs-v1` |
| `engine` | `engine_version`, versions des modules de calcul et des formules d'expansion utilisées |
| `request` | campagne, placettes et strates demandées (triées), métriques, niveaux d'agrégation, estimateurs demandés |
| `plots` | par placette : id, `protocol_version_id`, `protocol_basis`, `area_entered_ha`, `radius_m_entered`, `slope_pct_entered`, `area_fraction_entered`, strate, colonnes imprimées (`plot_column`), comptages (label, classe, effectif) triés |
| `plot_decisions` | décisions d'inclusion ou d'exclusion actives : id, décision, auteur, date |
| `assignments` | groupes **confirmés** utilisés pour agréger par parcelle forestière, UG ou type (id, cible, auteur, date) ; les candidats n'entrent pas dans un calcul agrégé |
| `protocols` | pour chaque version utilisée : id, `content_hash`, décisions de version (`empty_cell_semantics`…) |
| `dbh_class_schemes` | id, `content_hash`, `convention_status`, classes (libellé, ordre, bornes) |
| `estimators` | id et contenu complet de chaque estimateur demandé |
| `species_interpretations` | pour chaque libellé utilisé : interprétations `confirmed` actives (aspect, valeur, id de décision) ou `null` |
| `tariffs` | versions de tarif retenues (id, `content_hash`, statut) ou `null` |
| `hdom` | définition retenue (id, `content_hash`) ou `null` |
| `parameters` | tout autre paramètre déterministe (surfaces de strate validées si une extrapolation est demandée…) |

**Exclu du hash :** horodatage et auteur de l'exécution, valeurs historiques Excel, valeurs déclarées du PSG, constats d'import (sauf s'ils ont conduit à une décision d'exclusion, déjà présente dans `plot_decisions`), commentaires.

**Tests prévus :**

- **Égalité :** deux exécutions identiques donnent le même hash.
- **Chaque section compte :** modifier chacune des sections fait changer le hash (une sonde par section).
- **Ce qui est exclu ne compte pas :** modifier une valeur historique ou une description déclarée laisse le hash inchangé.

## 4. Invariants — liste complète (révision 2)

| # | Invariant | Mécanisme |
| --- | --- | --- |
| I1 | Une version de référentiel (protocole, schéma de classes, estimateur, tarif, Hdom, typologie), **de portée plateforme ou organisation**, est figée dès qu'elle est `ACTIVE` ou utilisée ; son `content_hash` est figé | trigger |
| I2 | Placette → campagne → propriété → organisation cohérentes ; session et strate de la même campagne | FK composites |
| I3 | Mesure brute immuable après import, protocole de la placette compris | trigger |
| I4 | Comptage : entier ≥ 0, dans une colonne imprimée sur la fiche, sur une classe du schéma **du protocole de la placette** | CHECK + FK composite + trigger |
| I5 | Aucune position inventée | CHECK 0011s |
| I6 | L'import n'écrit jamais `confirmed` ; `confirmed` = décision humaine, une seule cible, au plus un groupe confirmé actif par (portée, niveau) ; l'historique est conservé | CHECK, index unique partiel, fonction de confirmation |
| I7 | `unknown` = 0 cible ; `candidate` = 1 ; `ambiguous` ≥ 2 dans le même groupe ; plusieurs groupes candidats autorisés si l'information est contradictoire | contrainte différée |
| I8 | Libellé conservé tel qu'écrit ; interprétations d'essence et d'état séparées, chacune tracée ; aucune fusion (par exemple Douglas sec + Douglas) sans interprétations confirmées | CHECK + index partiel + moteur |
| I9 | Bornes de classes NULL tant que la convention n'est pas validée ; validation complète, sans chevauchement, avec auteur | CHECK + trigger |
| I10 | G/ha, Dg : `NOT_COMPUTABLE` tant que le schéma de la placette n'est pas `validated` | moteur + CHECK |
| I11 | Hdom et volume : `NOT_COMPUTABLE` sans les données, la définition ou le tarif `ACTIVE` compatible | moteur |
| I12 | Valeurs historiques et déclarées jamais lues par le moteur | moteur + test |
| I13 | Exécution immuable ; `inputs_hash` = SHA-256 de `inputs_canonical` (contrôlé en base) ; contenu défini au § 3bis | CHECK + append-only + tests |
| I14 | Provenance de toute ligne brute ou historique, et lot d'import | NOT NULL |
| I15 | Ajout de fiches, de protocoles ou de classes sans migration ni modification des données existantes | test de non-régression |
| I16 | RLS et audit sur toutes les nouvelles tables | comme 0006–0008 |
| I17 | Aucune référence polymorphe : portées explicites avec FK, au plus une portée fine renseignée | CHECK `num_nonnulls` + FK composites |
| I18 | Un référentiel est visible s'il est de portée plateforme ou de sa propre organisation ; une campagne, placette ou exécution ne peut référencer que ceux-là ; un référentiel plateforme n'est modifiable que par `foret_owner` | RLS + trigger |
| I19 | La surface effective d'une placette est un résultat recalculé, avec sa méthode et ses cellules sources ; jamais une valeur Excel recopiée | `computation_result` (`plot_area_ha`, `method_code`, `input_provenance`) |
| I20 | Une placette est exclue d'un calcul seulement par une décision humaine active, elle-même dans le hash | `inv.plot_calculation_decision` |
| I21 | « Cellule vide = 0 » s'applique seulement si la version de protocole de la placette porte cette décision humaine ; colonne absente ≠ cellule vide ; en l'absence de décision, `EMPTY_CELL_SEMANTICS_UNKNOWN` | `ref.protocol_version_decision` + `inv.plot_column` + moteur |

## 5. Décisions Combes (validées par l'utilisateur, révision 2)

| # | Décision |
| --- | --- |
| D1 | Cellule vide dans une colonne imprimée = 0, **uniquement pour les versions du protocole Combes**, enregistrée comme décision humaine sur ces versions. Une colonne absente reste différente d'une cellule vide. |
| D2 | Surface saisie quand elle existe (42 placettes) ; π × R² × fraction pour les 3 placettes à formule sans pente ; les 8 placettes en pente restent `PLOT_AREA_UNDETERMINED` jusqu'à clarification. La surface effective est un résultat avec méthode et provenance (I19). |
| D3 | Placettes douteuses importées avec un constat `warning` ; exclusion uniquement par décision humaine (I20). |
| D4 | Deux estimateurs calculés séparément, sans défaut universel : `ratio_estimator` (Σn / Σsurface) et moyenne des densités par placette. Pour Combes, le premier est enregistré comme `historical_estimator_id` (estimateur historique déduit du classeur). |
| D5 | « Douglas sec » conservé tel quel dans le brut ; deux interprétations candidates tracées (essence Douglas, état `dead_standing`) ; aucune fusion avec le Douglas vivant avant confirmation. |
| D6 | Toutes les correspondances feuille → type PSG en `candidate` ; plusieurs groupes candidats si l'information est contradictoire (par exemple Robinier → T8 et Robinier → T9). |

**Conséquence pour Combes :** deux versions du protocole déduit, toutes deux `inferred`, distinguées par leur grille de classes imprimée.

| Version | Grille de classes | Placettes |
| --- | --- | --- |
| v1 | 10 → 90 | 42 placettes, mars à août 2024 |
| v2 | 5 → 85 | 11 placettes, septembre 2024 : Aulnaie, Robinier, Futaie adulte de chêne n° 10 et 11 |

Le protocole de chaque placette est `plot_sheet` : il est déduit de la grille imprimée sur sa fiche. Les deux schémas de classes restent `convention_status = unknown`.

## 6. Delta par rapport à la révision 1

| Correction | Changement |
| --- | --- |
| 1. Protocole à plusieurs niveaux | `campaign.primary_protocol_version_id` devient facultatif ; nouvelle table `inv.field_session` ; `stratum.protocol_version_id` ; **`plot.protocol_version_id` NOT NULL + `protocol_basis`** ; contrôle des classes par rapport au protocole de la placette |
| 2. Groupes d'affectation | `inv.plot_assignment` est remplacée par `inv.assignment_group` (hypothèse, statut) et `inv.assignment_target` (cibles) ; elles servent aussi aux strates |
| 3. Référentiels plateforme et organisation | protocoles, schémas de classes, estimateurs, tarifs, Hdom et typologies dans `ref`, avec `scope` et `organization_id`, RLS, `content_hash`, source obligatoire dès `ACTIVE` |
| 4. Pas de polymorphisme | `scope_type` / `scope_id` remplacés par `plot_id` / `stratum_id` (campagne obligatoire) avec `num_nonnulls` et FK composites ; cibles d'affectation avec une colonne FK par niveau ; `result_validation` avec `result_id` / `run_id` exclusifs |
| 5. `inputs_hash` | défini au § 3bis ; document canonique conservé en base et hash vérifié par contrainte |
| Décisions | nouvelles tables `ref.protocol_version_decision` (D1), `inv.plot_calculation_decision` (D3), `inv.species_label_interpretation` (D5) ; `historical_estimator_id` (D4) ; `method_code` et `input_provenance` sur les résultats (D2) |

## 7. Révision 3 — compléments intégrés (prévalent sur les sections précédentes)

### 7.1 Mesures arbre par arbre

`ref.inventory_protocol_version.measurement_mode` : `class_tally` | `individual_tree` | `typological` | `mixed`.

- `class_tally` ou `mixed` ⇒ `dbh_class_scheme_id` obligatoire.
- `inv.tally` n'est accepté que si le protocole de la révision de placette est en mode `class_tally` ou `mixed`.
- La nouvelle table `inv.tree_measurement` n'est acceptée que si ce mode est `individual_tree` ou `mixed`.
- **Combes = `class_tally` :** aucune ligne arbre n'est possible pour ses placettes.

`inv.tree_measurement` :

| Colonne | Règle |
| --- | --- |
| plot_revision_id, species_label_id | libellé brut |
| tree_ref_as_written | NULL |
| dbh_cm | NULL, > 0 |
| dbh_measure_height_m | NULL, > 0 |
| total_height_m | NULL, > 0 |
| state_as_written, quality_as_written | NULL |
| distance_m | NULL, ≥ 0 |
| azimuth_value, azimuth_unit | `deg` \| `gon` ; renseignés ensemble |
| extra_variables | jsonb (variables du protocole) |
| source_locator | NOT NULL |

Au moins une mesure doit être présente. Une ligne arbre est immuable, comme toute la mesure brute.

### 7.2 Diamètre représentatif : conventions versionnées

Le schéma de classes (`ref.dbh_class_scheme` + `ref.dbh_class`) ne contient que les **libellés tels qu'écrits**. Il est immuable et sert aux comptages.

La convention est un objet **versionné à part** :

- **`ref.dbh_class_convention`** : scheme_id, version, portée, statut, `representative_rule` (`class_midpoint` \| `declared_per_class` \| `other`), description, source, **décision humaine obligatoire pour `ACTIVE`** (auteur, date, note), `content_hash`.
- **`ref.dbh_class_convention_value`** : convention_id, dbh_class_id, `min_cm`, `max_cm` (NULL = classe ouverte), **`representative_dbh_cm` NOT NULL**, avec min ≤ représentatif < max.

L'activation exige :

- une valeur pour **chaque** classe du schéma ;
- des bornes croissantes, sans chevauchement ;
- une règle et une décision humaine.

G/ha, Dg et share_g ne peuvent être `COMPUTED` que si l'exécution référence une convention `ACTIVE` du schéma concerné. Garde-fou en base : trigger sur `inv.computation_result`. Sinon : `NOT_COMPUTABLE` (`DBH_CLASS_CONVENTION_NOT_VALIDATED`).

Ce découplage permet de valider la convention **après** l'import, sans toucher au schéma ni aux comptages déjà enregistrés.

### 7.3 `inputs_hash` (dépendances mathématiques) et `provenance_snapshot` (audit)

**`inputs_canonical`** ne contient que des éléments qui peuvent changer un résultat. Les objets y sont désignés **par leur contenu** :

- référentiels par `content_hash` ;
- libellés d'essence et de classe tels qu'écrits ;
- cibles d'affectation par leur code métier ;
- placettes par le contenu canonique de leur révision active.

**Aucun UUID technique, auteur ni horodatage n'y figure.** Une décision y apparaît par son effet métier :

- placette exclue : contenu de la placette dans `excluded_plots` ;
- interprétation confirmée : (libellé, aspect, valeur) ;
- affectation confirmée : (placette, niveau, code cible).

**`provenance_snapshot`** est un jsonb NOT NULL, immuable, attaché à `inv.computation_run`. Il contient :

- les UUID des révisions, des décisions et des référentiels ;
- les auteurs, dates et motifs ;
- les lots d'import.

Tests :

- une même décision recréée avec un autre UUID, un autre auteur et une autre date donne le **même** hash ;
- une décision dont l'effet change donne un hash différent.

### 7.4 Révisions du brut

- **`inv.plot`** = identité stable (organisation, propriété, campagne). C'est la cible des affectations et des décisions.
- **`inv.plot_revision`** = contenu observé, entièrement immuable : champs saisis, protocole, strate, session, lot, source.
  - Révision 1 : `supersedes_revision_id` NULL.
  - Révision n : `supersedes_revision_id` = la révision n−1 **de la même placette** ; `revision_reason` obligatoire ; `supersedes_revision_id` UNIQUE, donc pas de branche.
- **Révision active :** celle qu'aucune autre ne remplace (vue `inv.plot_active_revision`). Il y en a exactement une par placette.
- **Comptages, colonnes et arbres** appartiennent à une révision. Une correction = nouvelle révision complète, l'ancienne est conservée.
- **Aucun UPDATE ni DELETE** sur révisions, colonnes, comptages, arbres, valeurs historiques, exécutions et résultats.

### 7.5 Incertitude des résultats

`inv.computation_result` reçoit :

| Colonne | Règle |
| --- | --- |
| uncertainty_status | `computed` \| `not_computed` \| `not_applicable` |
| standard_error | NULL, ≥ 0 |
| ci_lower, ci_upper, ci_level | renseignés ensemble ; lower ≤ upper ; 0 < level < 1 |
| uncertainty_method | NULL |
| uncertainty_parameters | jsonb NULL |
| n_plots | int NULL |

Règles :

- `computed` ⇒ `COMPUTED`, méthode présente, et erreur-type ou intervalle présent ;
- aucune incertitude sur un résultat `NOT_COMPUTABLE`.

### 7.6 Invariants ajoutés ou modifiés (révision 3)

| # | Invariant |
| --- | --- |
| I3 (modifié) | Révisions, colonnes, comptages, arbres, valeurs historiques, exécutions et résultats : ni UPDATE ni DELETE ; correction = nouvelle révision chaînée |
| I9 (modifié) | Schéma de classes = libellés immuables ; bornes et diamètres représentatifs uniquement dans une convention versionnée, complète, sans chevauchement, validée par une personne |
| I10 (modifié) | G/ha, Dg, share_g `COMPUTED` seulement si l'exécution référence une convention `ACTIVE` du schéma (garde-fou en base) |
| I11 (renforcé) | hdom `COMPUTED` seulement si l'exécution référence une définition de Hdom ; v_ha seulement si elle référence au moins une version de tarif `ACTIVE` (garde-fou en base) |
| I13 (modifié) | `inputs_hash` = SHA-256(`inputs_canonical`) contrôlé en base ; contenu métier seulement ; audit dans `provenance_snapshot` |
| I22 | Mode de mesure du protocole : comptages seulement en `class_tally` ou `mixed`, arbres seulement en `individual_tree` ou `mixed` |
| I23 | Une seule révision active par placette ; chaîne linéaire (pas de branche, pas de saut, même placette) |
| I24 | Incertitude cohérente : seulement sur `COMPUTED`, méthode obligatoire, intervalle complet et ordonné |
| I25 | L'auteur d'une décision humaine (`decided_by`) est toujours l'utilisateur du contexte, imposé par la base, jamais fourni par le client |
