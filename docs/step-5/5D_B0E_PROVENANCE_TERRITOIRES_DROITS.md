# 5D-B0e — Provenance, territoires et droits du corpus flore

Date : 2026-10-07. Lot de conception et de contrôle. Aucun SQL, aucune migration, aucune table modifiée. Ce n'est pas un audit juridique.

Modèle machine-lisible : `docs/step-5/flore/5D_B0E_provenance_rights_territory_model.json`.

## A. Statut

> **Statut : 5D-B0e — MODÈLE PROVENANCE / TERRITOIRES / DROITS STABILISÉ POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS (décision B), NON VALIDÉ JURIDIQUEMENT.**

Contrôles B0e appliqués au pilote : 0 erreur. Tests négatifs B0e **14/14**. Les couches géographiques GRECO et SER vectorielles sont en `BLOCKED_GEODATA`.

## B. Provenance

Champs requis sur toute assertion : `source_id`, `work_id`, `extraction_method`, `extracted_by`, `extracted_at`, `data_nature`, `confidence`, `review_status`.

Champs conditionnels :

- `file_sha256` si la donnée vient d'un fichier ;
- `file_page` si le fichier est paginé ;
- `printed_folio` si la page est imprimée ;
- `section`, `item_position` selon le document.

`data_nature` : `TRANSCRIBED`, `OBSERVED`, `DERIVED`, `REFORMULATED`, `NORMALIZED`, `USER_PROVIDED_INFORMATION`.

**Normalisation** — champs requis : `normalization_method`, `normalization_version`, `normalized_by`, `normalized_at`, `source_vocabulary`, `confidence`.

**Corroboration et conflit** — un `corroboration_record` (5D-B0d) est reproductible : `assertion_ids`, `comparison_ids`, méthode, auteur, date, `human_validation`. Aucune validation humaine n'est simulée (contrôle `C-NO-SIMULATED-HUMAN`).

## C. Source work / dataset

Objet `source_work`.

- Types : `BOOK`, `DATABASE`, `PUBLICATION`, `STATION_CATALOG`, `TAXONOMIC_REFERENCE`, `DATASET`, `REGULATORY_DOCUMENT`, `TECHNICAL_GUIDE`, `OTHER`.
- Champs : `source_id`, `source_type`, `title`, `publisher`, `authors`, `version`, `publication_date`, `retrieved_at`, `official_url`, `local_file_sha256`, `file_expected`, `territory_scope`, `rights`, `dependency_notes`, `supersedes_source_id`, `notes`.
- **Versions** : chaque version a son propre identifiant, relié par `supersedes_source_id`. Les assertions d'une version antérieure ne sont jamais écrasées (catalogue 2015 et 2024 coexistent).
- **Aucune licence n'est portée par la source** : elle appartient à une distribution (`C-LICENSE-PER-DISTRIBUTION`).

## D. Distributions

Objet `distribution_record` : `distribution_id`, `source_id`, `provider`, `url`, `retrieved_at`, `license_name`, `license_url`, `license_evidence`, `terms_status`, `file_sha256`, `source_file`, `notes`.

`terms_status` : `LICENSE_STATED`, `TERMS_STATED_NO_LICENSE`, `NEEDS_CONFIRMATION`, `PROPRIETARY_NO_LICENSE`, `UNKNOWN`.

Règles :

- une licence exige une preuve (`license_evidence`) propre à **cette** distribution ;
- elle n'est jamais transférée à une autre distribution ;
- un `source_file` exige son empreinte.

## E. Territoires source

Chaque territoire porte toujours `source_territory_name`, le nom tel qu'écrit, jamais supprimé. Il porte aussi :

- `territory_type` ;
- `scope_level` (`NATIONAL` / `REGIONAL` / `LOCAL` / `UNKNOWN`) ;
- `scope_qualifiers` (par exemple le domaine altitudinal « plaines et collines ») ;
- éventuellement `canonical_territory_ref`, `mapping_status`, `mapping_method` et `mapping_evidence`.

Types retenus :

- `COUNTRY`, `REGION`, `DEPARTMENT`, `COMMUNE` ;
- `GRECO`, `SER`, `FOREST_REGION`, `MASSIF`, `NATURAL_SMALL_REGION` ;
- `STATION_CATALOG` ;
- `ALTITUDINAL_DOMAIN` et `PROTECTED_AREA` (ajoutés) ;
- `OTHER`, `UNKNOWN`.

Pourquoi ces ajouts :

- `COMMUNE` existe déjà dans `ref.territory` ;
- `ALTITUDINAL_DOMAIN` est nécessaire pour la portée de la Flore forestière T1 ;
- `PROTECTED_AREA` correspond aux zonages à venir (M7, 5C).

## F. Territoires canoniques

- Le rattachement canonique est **optionnel**, et interdit sans chaîne source (`C-TERRITORY-SOURCE-NAME`).
- `mapping_status` : `MAPPED`, `CANDIDATE_NOT_VERIFIED`, `NOT_MAPPED`, `BLOCKED_GEODATA`, `NOT_APPLICABLE`.
- Plusieurs territoires peuvent s'appliquer en même temps : commune ⊂ département ⊂ région, commune ⊂ SER ⊂ GRECO, massif. Aucune hiérarchie unique n'est imposée entre types.
- On garde la sémantique de 5A : `within`, `intersects`, `equals` ; `intersects` n'élargit jamais une portée.
- La portée d'une assertion ne dépasse jamais celle de sa source (`C-TERRITORY-SCOPE`).

## G. Administratif

Audit du dépôt (lecture seule) :

- `ref.territory` (0014) a pour `kind` : `country`, `region`, `department`, `sylvoecoregion`, `commune`. Les codes sont contrôlés et la validité datée.
- `ref.territory_relation` porte `within`, `intersects` et `equals` ; le trigger ne hiérarchise que les types administratifs.
- Le COG 2026 est disponible (`data/corpus/fr-cog-2026`).

Recommandation :

- **REUSE** pour pays, région, département et commune (exemple du pilote : SRGS → région 27 « Bourgogne-Franche-Comté », vérifiée dans le COG 2026, `MAPPED`) ;
- **DO_NOT_REUSE** `ref.territory` pour porter la *portée* d'une assertion flore : c'est une propriété de l'assertion, qui pointe éventuellement vers un territoire.

## H. GRECO

- Absent de `ref.territory` (aucun `kind`).
- Présent dans les documents 5B : annexe 1 du SRGS BFC (« GRECO et leurs essences »), annexe 11 (communes par GRECO, texte). Un écart « 10 / 12 GRECO » entre le SRGS et la publication IGN avait été relevé en 5B.
- Recommandation : **EXTEND_LATER**, nouveau `kind` `greco` sourcé (IGN).
- Couche géographique officielle non obtenue : **BLOCKED_GEODATA**. Le modèle conceptuel n'est pas bloqué.

## I. SER

- `kind` `sylvoecoregion` existant ; seule la SER G23 « Morvan et Autunois » est chargée (5B). Les relations commune ↔ SER restent BLOCKED (B16 / B34).
- Le jeu IGN « Sylvoécorégions » (86 SER + 5 SER d'alluvions récentes) est constaté sur data.gouv.fr sous Licence Ouverte 2.0, mais seulement en service de tuiles (WMTS). La couche vectorielle n'a pas été obtenue : **BLOCKED_GEODATA** pour les appartenances.
- Recommandation : **REUSE** du `kind` existant.
- Au pilote : « Bourbonnais » est conservé tel qu'écrit, type `SER`, `NOT_MAPPED`. Aucun code n'est inventé.

## J. Régions forestières

- Pas de `kind`. Le SRGS BFC indique que des SER regroupent d'« anciennes régions forestières » (IFN).
- Recommandation : **EXTEND_LATER**. Ne pas les assimiler aux SER : une relation sourcée devra être chargée.

## K. Massifs

- Pas de `kind`. L'annexe 11 rattache des communes au « Massif central » (texte vérifié en 5B), sans géométrie.
- Recommandation : **EXTEND_LATER**, `kind` `massif` avec appartenances sourcées ; jamais déduit d'une région administrative.

## L. Catalogues de stations

- `corpus.term` (0015) impose un document de vocabulaire pour `term_kind = station`, et `corpus.document_territory` lie un document à son territoire d'application.
- Recommandation : **SPECIALIZED_MODEL_REQUIRED**. Un catalogue est une source (`source_type = STATION_CATALOG`) avec version, territoire d'application, méthode et provenance.
- Ses unités stationnelles relèvent de 5D-C. Une donnée de catalogue local ne devient jamais nationale.

## M. Mapping territoire

Chaîne obligatoire : `source_territory_name` → (`canonical_territory_ref`, `mapping_status`, `mapping_method`, `mapping_evidence`).

Pilote :

| Source | Nom source | Type | Canonique | Statut |
|---|---|---|---|---|
| Flore forestière T1 | France — plaines et collines | COUNTRY + qualificatif ALTITUDINAL_DOMAIN | country FR | CANDIDATE_NOT_VERIFIED (ligne en base non vérifiée) |
| SRGS BFC 2023 | Bourgogne-Franche-Comté | REGION | region 27 | MAPPED (COG 2026, empreinte enregistrée) |
| SRGS BFC 2023 (assertions) | Bourbonnais | SER | — | NOT_MAPPED |
| Guide CNPF Douglas | non précisé | UNKNOWN | — | NOT_MAPPED |

## N. Droits

Quatre dimensions séparées, sans champ unique `rights_status` (contrôlé) : `rights_basis`, `distribution_status`, `corroboration_status`, `source_exclusive`.

- `rights_basis` : `PROPRIETARY_PUBLICATION`, `OPEN_LICENSE`, `PUBLIC_REUSE_TERMS`, `PUBLIC_DOMAIN`, `USER_PROVIDED`, `PROJECT_ORIGINAL`, `UNKNOWN`. Aucun ajout nécessaire.
- Les droits existent à trois niveaux : source, distribution et **assertion**. Une métadonnée bibliographique peut être diffusable alors qu'un extrait reste `RIGHTS_REVIEW_REQUIRED`.

## O. Diffusion

`distribution_status` : `DISTRIBUTABLE`, `INTERNAL_USE`, `RIGHTS_REVIEW_REQUIRED`, `DO_NOT_DISTRIBUTE`, `UNKNOWN`.

Règles contrôlées :

- une publication propriétaire n'est jamais `DISTRIBUTABLE` sans référence d'autorisation explicite ;
- des droits `UNKNOWN` ou `USER_PROVIDED` ne sont jamais `DISTRIBUTABLE` d'office ;
- une donnée reformulée, dérivée ou structurée d'une source propriétaire n'est pas libre pour autant ;
- **corroboration ≠ droit de diffusion**.

On distingue quatre contextes d'usage :

- extraction fonctionnelle interne ;
- corpus structuré ;
- diffusion externe ;
- redistribution commerciale.

`RIGHTS_REVIEW_REQUIRED` n'empêche ni l'usage interne ni le développement. Il empêche seulement de conclure qu'une diffusion externe est autorisée.

**300 caractères** : `PROJECT_INTERNAL_CONSERVATIVE_LIMIT` (`legal_threshold = false`). Ce n'est pas un seuil légal ; la limite est contrôlée sur `source_term`.

## P. Corroboration

Voir 5D-B0d (G–H). `corroboration_status` : `SINGLE_SOURCE`, `MULTI_SOURCE_CONFIRMED`, `MULTI_SOURCE_CONFLICT`, `NOT_CHECKED`, `NOT_APPLICABLE`.

Une donnée corroborée par cinq sources peut rester `RIGHTS_REVIEW_REQUIRED` (test E06).

## Q. source_exclusive

Valeur calculée (5D-B0d, section J), datée, avec ses comparaisons de base. Elle peut changer dans le temps sans effacer l'historique. Elle est indépendante des droits.

## R. TAXREF

- Source `src:taxref-18.0` (`TAXONOMIC_REFERENCE`, usage `IDENTITY_ONLY`). Ce n'est jamais une source écologique (test N10).
- Trois distributions **séparées** :
  - ZIP local PatriNat (dépôt manuel) : `NEEDS_CONFIRMATION`, empreinte `a6963ea1…a7a7` ;
  - data.gouv.fr : Licence Ouverte 2.0, preuve propre ;
  - GBIF IPT : CC-BY 4.0, preuve propre.
- Les licences data.gouv et GBIF ne sont pas transférées au ZIP (test E05).
- `rights_basis` de la source = `UNKNOWN`, `distribution_status` = `INTERNAL_USE`.

## S. Flore forestière française

- Données issues exclusivement de l'ouvrage : `rights_basis = PROPRIETARY_PUBLICATION`, `distribution_status = RIGHTS_REVIEW_REQUIRED`, au niveau de la source comme de chaque assertion.
- Distribution « photographies fournies par l'utilisateur » : `PROPRIETARY_NO_LICENSE`.
- Les assertions dérivées (classes B0c) restent sous ces droits : la reformulation n'est pas une autorisation (test E07).

## T. Contrôles

`5D_B0DE_checks.py` : 0 erreur sur le pilote.

- Contrôles : `C-TERRITORY-SOURCE-NAME`, `C-TERRITORY-TYPE`, `C-RIGHTS-BASIS`, `C-DISTRIBUTION-STATUS`, `C-PROPRIETARY-NOT-DISTRIBUTABLE`, `C-UNKNOWN-NOT-DISTRIBUTABLE`, `C-LICENSE-PER-DISTRIBUTION`, `C-PROVENANCE`, `C-FILE-HASH`, `C-CORROBORATION-NOT-RIGHTS`, `C-REFORMULATION-NOT-LICENSE`, `C-EXCERPT-LIMIT-QUALIFIED`, `C-RIGHTS-SINGLE-FIELD`.
- Tests négatifs B0e **14/14** :
  - territoire canonique sans chaîne source ;
  - source locale présentée comme nationale ;
  - publication propriétaire `DISTRIBUTABLE` ;
  - droits `UNKNOWN` `DISTRIBUTABLE` ;
  - licence GBIF appliquée au ZIP TAXREF ;
  - donnée corroborée crue libre ;
  - donnée reformulée crue libre ;
  - provenance absente ;
  - `source_file` sans empreinte ;
  - champ unique `rights_status` ;
  - `rights_basis` absent ;
  - type de territoire absent ;
  - licence portée par la source ;
  - extrait de plus de 300 caractères.

## U. Compatibilité projet

| Structure | Recommandation |
|---|---|
| `ref.territory` | REUSE (administratif, SER) ; EXTEND_LATER (GRECO, région forestière, massif, petite région naturelle, domaine altitudinal) ; DO_NOT_REUSE pour la portée d'une assertion |
| `ref.territory_relation` | REUSE |
| `corpus.source_document` (5B) | EXTEND_LATER : pensé pour les documents réglementaires et techniques (édition, statut juridique, empreinte) ; ni distribution ni licence par canal ; ne pas y détourner les sources flore |
| `corpus.document_territory` | REUSE (conceptuel) |
| `corpus.citation` | REUSE (conceptuel) : page, folio, section, `locator`, extrait ≤ 300 (limite interne) |
| `corpus.term` (station) | réservé à 5D-C ; SPECIALIZED_MODEL_REQUIRED pour les catalogues |
| `ref.species` | DO_NOT_REUSE comme taxon flore (essence sylvicole ≠ CanonicalTaxon) |

Les autres lots :

- **5D-C** : préférence du taxon ≠ observation du sol ; aucune inférence stationnelle ici.
- **B1** : observation avec `taxon_as_observed`, cf., aff., strate, abondance, recouvrement, localisation, visite ; non créé.
- **D2** : jonction flore ↔ peuplement via `management_unit_version`, `field_visit` et placette uniquement.
- **5D-E** : ces lots ne décident rien.

## V. Décisions ouvertes

1. Licence du ZIP TAXREF local (à confirmer auprès de PatriNat).
2. Conditions de réutilisation du SRGS et des guides CNPF (`UNKNOWN` aujourd'hui).
3. Base de diffusion de la Flore forestière (accord éditeur ou non).
4. Acquisition des couches IGN vectorielles (SER, GRECO) pour lever `BLOCKED_GEODATA`.
5. Ajout futur des `kind` GRECO, région forestière et massif dans `ref.territory`, par migration dédiée (non faite).
6. Vérification en base de la ligne pays FR.

## W. Statut final

**B — OUI SOUS CONDITIONS.** Le modèle permet l'extraction progressive en gardant la traçabilité de la provenance, des territoires et des droits.

Conditions :

- géodonnées GRECO / SER bloquées ;
- licences et conditions à confirmer (TAXREF local, CNPF) ;
- nouveaux types de territoire en attente de migration ;
- aucune diffusion externe conclue.

Le juridique ne bloque pas le développement interne.

**STOP — 5D-C, 5D-D2, B1 et 5D-E ne sont pas commencés.**
