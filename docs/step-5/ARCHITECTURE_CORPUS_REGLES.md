# Étape 5 — Corpus de règles et références sylvicoles : architecture proposée

Statut : **VALIDÉE (révision 2, 2026-10-03) avec les modifications de l'utilisateur, intégrées ci-dessous et
récapitulées au § 0**. Rien n'est implémenté : ni schéma, ni règle, ni moteur sylvicole. Schéma détaillé :
`5A_SCHEMA_PROPOSE.md`. Aucune valeur sylvicole ou réglementaire n'est saisie dans ce document : les exemples sont
structurels et marqués « fictif ».

## 0. Modifications de validation (révision 2)

1. Plus de préséance totale : trois **couches d'évaluation**. `regulatory` = contraintes de conformité ;
   `manager_decision` = choix du gestionnaire dans la marge réglementaire ; `cnpf_technical` et `other_technical`
   = recommandations et références **affichées en parallèle**. Une source technique ne disparaît jamais parce
   qu'une autre serait « prioritaire ».
2. `authority` est renommé **`rule_family`** ; `issuer` (organisme émetteur) reste un champ distinct.
3. Schéma `corpus` séparé de `ref` ; `corpus` utilise `ref` pour essences, unités, métriques, territoires.
4. Une `manager_decision` contraire à une obligation ou interdiction réglementaire est **enregistrée** (auteur,
   date, motif) mais produit un **conflit / non-conformité explicite** ; elle ne neutralise jamais la règle.
5. Pas de second lecteur simulé pour les règles réelles : sans relecture par une seconde personne, une règle
   réelle ne peut pas devenir ACTIVE. Les tests du circuit utilisent des règles synthétiques et des comptes distincts.
6. `validated_by` explicite, distinct de `transcribed_by` et `checked_by`.
7. Le moteur futur ne contient aucun seuil sylvicole : seulement des opérateurs d'évaluation ; toutes les valeurs
   viennent du corpus versionné.
8. Propagation `NOT_COMPUTABLE` → `NOT_EVALUABLE` avec le motif d'origine.
9. Premier lot réel : SRGS applicable à la Saône-et-Loire, son acte d'approbation, ses annexes et glossaire ; puis
   deux références CNPF pilotes (Douglas, chênes). Pas de chargement du corpus CNPF entier.

Les sections suivantes sont à lire avec ces modifications : elles prévalent sur toute formulation antérieure
(« préséance », « authority »).

## 1. Objectif

Constituer le corpus dont le futur moteur sylvicole lira **toutes** ses règles et valeurs de référence, de sorte que :

- chaque règle ou référence vienne d'une source identifiée, avec page ;
- les quatre familles restent séparées et jamais confondues ;
- rien ne soit actif sans relecture et validation humaines ;
- le moteur ne contienne aucun seuil en dur : il évalue des règles versionnées, comme le moteur 4C évalue des
  estimateurs versionnés.

## 2. Les quatre familles (séparation stricte)

| Famille (`rule_family`) | Exemples de documents | Portée normative | Peut être contredite par |
| --- | --- | --- | --- |
| `regulatory` — règles réglementaires / SRGS | Code forestier, SRGS approuvé de la région, arrêtés, réglementations de zonage | obligation, interdiction ou condition de conformité du PSG | rien dans le corpus ; un écart est une **non-conformité signalée** |
| `cnpf_technical` — références techniques CNPF | guides et itinéraires sylvicoles, fiches essences, catalogues ou guides de stations publiés par le CNPF | recommandation, valeur de référence technique | une décision du gestionnaire **motivée** |
| `other_technical` — autres références techniques | INRAE, IGN, ONF, FCBA, tarifs de cubage, publications | recommandation, valeur de référence, méthode | une décision du gestionnaire motivée |
| `manager_decision` — décisions du gestionnaire | choix d'objectifs, de seuils ou d'itinéraire propres à une propriété ou une organisation | choix opposable au plan, dans la marge laissée par le réglementaire | une décision plus récente du gestionnaire |

Règles de séparation :

1. **Une règle appartient à une seule famille**, déterminée par le document qui l'impose, pas par son auteur
   d'origine. Une valeur CNPF reprise par le SRGS devient une règle `regulatory` citant le SRGS, reliée à la
   référence CNPF par une relation `derived_from`. Les deux restent des objets distincts.
2. La famille d'une règle doit être celle de son document source (contrôle en base). Une `manager_decision` n'a
   pas de document publié : elle porte une décision humaine (auteur, date, motif) au lieu d'une citation.
3. Évaluation en couches (§ 0.1) : conformité réglementaire, choix du gestionnaire, références techniques en
   parallèle. Une décision du gestionnaire ne peut jamais neutraliser une obligation réglementaire : la
   contradiction est enregistrée comme conflit et rendue visible (§ 0.4).
4. Aucune famille n'est déduite automatiquement. Une extraction assistée par IA ne produit que des `candidate`.

## 3. Modèle de données proposé (nouveau schéma `corpus`)

Mêmes principes que les référentiels `ref` de 4A : portée plateforme ou organisation, RLS, audit,
`DRAFT → ACTIVE → ARCHIVED`, versions figées après activation, `content_hash` sans UUID, auteur ni date.

### 3.1 `corpus.source_document` — le document

| Champ | Contenu |
| --- | --- |
| `rule_family` | une des quatre familles (`manager_decision` exclue : pas de document publié) |
| `issuer` | organisme émetteur (ministère, préfecture de région, CNPF, INRAE…) tel qu'écrit |
| `document_type` | vocabulaire contrôlé : `code`, `srgs`, `arrete`, `guide_sylvicole`, `fiche_essence`, `catalogue_stations`, `tarif`, `publication`… |
| `title`, `edition` | titre et édition / version telle qu'écrite |
| `publication_date`, `approval_act`, `approval_date` | date de publication ; pour un SRGS : acte d'approbation et date |
| `in_force_from`, `in_force_to`, `legal_status` | période de validité ; `in_force`, `superseded`, `repealed`, `draft` |
| `supersedes_document_id` | chaînage des éditions successives |
| `territory` | portée géographique (référentiel versionné, § 3.5) |
| `attachment_id` | fichier source dans `core.attachment` (SHA-256, taille), accès restreint ; jamais redistribué |
| `url`, `retrieved_at` | origine et date de collecte |

### 3.2 `corpus.citation` — le passage précis

`document_id`, `page` (ou plage), `section` / `article`, `locator` (tableau, ligne, figure), `excerpt` (courte
citation exacte, limitée pour les documents protégés par le droit d'auteur ; texte réglementaire public intégral
possible), `extraction_method` (`manual_transcription`, `pdf_text`, `ocr`, `ai_candidate`), `transcribed_by`,
`checked_by` (second lecteur, différent du premier).

### 3.3 `corpus.rule` — la règle ou référence versionnée

| Champ | Contenu |
| --- | --- |
| `code`, `version` | identité stable et version ; une modification crée une nouvelle version |
| `rule_family` | famille ; doit égaler celle du document cité (sauf `manager_decision`) |
| `normative_force` | `obligation`, `prohibition`, `conformity_condition` (réglementaire) ; `recommendation`, `reference_value`, `method` (technique) ; `manager_choice` |
| `rule_kind` | `threshold`, `range`, `eligibility`, `itinerary_step`, `rotation`, `documentation_requirement`… |
| `territory` | ensemble de territoires d'application (§ 3.5) ; jamais « partout » par défaut |
| `species_scope` | codes d'essences du référentiel (`ref.species`), groupe d'essences, ou « toutes » **explicitement** |
| `stage_scope` | stades / structures d'un vocabulaire versionné et sourcé (§ 3.5) |
| `station_scope` | types de stations, facultatif, renvoyant au catalogue cité |
| `conditions` | expression typée (`@foret/expression`) sur des **variables déclarées** (§ 3.4) |
| `outputs` | seuils et valeurs : grandeur, unité (`@foret/units`), bornes, inclusif/exclusif, tolérance éventuelle, valeur telle qu'écrite |
| `citations` | ≥ 1 citation obligatoire pour toute famille sauf `manager_decision` |
| `decision_id` | pour `manager_decision` : décision humaine (auteur, date, motif, portée propriété ou organisation) |
| `interpretation_note` | lecture retenue quand le texte est ambigu ; une règle `ambiguous` ne peut pas être activée |
| `validation_status` | `candidate` → `transcribed` → `checked` (second lecteur) → `validated` (personne habilitée) → ACTIVE ; ou `rejected` / `ambiguous` |
| `content_hash` | empreinte du contenu métier, comme `inputs_hash` en 4C |

### 3.4 `corpus.variable` — le dictionnaire des grandeurs

Chaque variable utilisable dans une condition est déclarée une fois : code, définition, unité, et origine.
L'origine est soit une métrique du moteur d'inventaire (`n_ha`, `g_ha`, `hdom`, `dg`…), soit une donnée foncière,
soit une donnée saisie. Si la valeur d'entrée est `NOT_COMPUTABLE` (par exemple G/ha sans convention de classes),
l'évaluation de la règle est `NOT_EVALUABLE` avec le motif hérité, jamais un faux « conforme ».

### 3.5 Référentiels de portée (versionnés et sourcés)

- **Territoires** : région (code INSEE), département, sylvoécorégion (référentiel IGN), commune, propriété ;
  versionnés (les découpages changent).
- **Stades / structures** : vocabulaire contrôlé, avec source, pour éviter des stades implicites.
  Les termes déjà rencontrés (gaulis, perchis, jeune futaie, futaie adulte, taillis…) ne sont repris qu'une fois sourcés.
- **Essences** : `ref.species` existant ; les groupes d'essences sont une table versionnée, pas une liste en dur.

### 3.6 `corpus.rule_relation`

`derived_from` (règle réglementaire reprenant une référence CNPF), `refines` (précision territoriale ou par
station), `supersedes` (nouvelle édition), `conflicts_with` (contradiction relevée, à arbitrer par une personne).
Une relation ne fusionne jamais deux règles.

## 4. Contrôles prévus en base (à tester avant tout contenu réel)

1. Famille de la règle = famille de son document ; une `manager_decision` n'a pas de document et a une décision.
2. Activation impossible sans : ≥ 1 citation avec page (hors décision), second lecteur ≠ transcripteur,
   validateur humain, territoire, portée essences et stades explicites, unités cohérentes, statut ≠ `ambiguous`.
3. Variables, territoires, stades et essences cités : ACTIVE et visibles (même portée).
4. Un document `superseded` ou `repealed` ne peut pas porter de nouvelle règle ACTIVE.
5. Règles ACTIVE figées ; correction = nouvelle version ; empreinte indépendante des UUID, auteurs et dates.
6. Une `manager_decision` qui contredit une `obligation` ou une `prohibition` est refusée, ou enregistrée comme non-conformité explicite (à trancher, § 7).
7. RLS par organisation pour les décisions du gestionnaire ; corpus réglementaire et technique en portée plateforme.

## 5. Contrat d'évaluation (prévu pour le moteur sylvicole, non implémenté)

Évaluation déterministe d'un ensemble de règles ACTIVE sur une unité (peuplement, parcelle, propriété).
Résultat par règle : `NOT_APPLICABLE` (hors portée), `NOT_EVALUABLE` (variable manquante, avec motif),
ou `SATISFIED` / `NOT_SATISFIED`. Chaque résultat garde la version de la règle, ses citations et les résultats
d'inventaire utilisés. Les règles de familles différentes sont toutes rendues ; aucune n'est choisie
silencieusement à la place d'une autre.

## 6. Méthode de constitution du corpus

1. Dépôt du document (fichier, SHA-256, métadonnées) ; aucun document deviné ou reconstitué.
2. Transcription règle par règle avec citation et page ; une aide IA éventuelle ne produit que des `candidate`.
3. Relecture par une seconde personne, puis validation par une personne habilitée.
4. Tests : pour chaque règle activée, un cas synthétique qui la déclenche et un qui ne la déclenche pas.
5. Premier lot proposé : le SRGS applicable à Combes (Saône-et-Loire) et les références CNPF des essences
   présentes, **à partir des documents que tu fourniras** ; je ne les rechercherai ni ne les résumerai de mémoire.

## 7. Points à valider

1. Les quatre familles, la règle « une règle = une famille, celle du document qui l'impose » et l'ordre de préséance.
2. Le schéma `corpus` séparé (proposé) plutôt qu'une extension de `ref`.
3. Le cycle de validation à deux personnes (transcription ≠ relecture) plus validateur ; en développement, qui joue ces rôles ?
4. Le sort d'une décision du gestionnaire contraire au réglementaire : refusée, ou acceptée comme non-conformité signalée ?
5. Le premier lot de documents et leur fourniture (SRGS de la région, guides CNPF).
