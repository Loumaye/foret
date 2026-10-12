# 5D-C1 — Observation du sol et de la station : implémentation

Date : 2026-10-07.
Migrations : `0022_soil_observations.sql` (non spatiale) et `0022s_soil_observations_spatial.sql` (PostGIS).
Conception amont : `5D_C_STATION_SOL.md` (B, sous conditions).

## A. Statut

**5D-C1 — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

- Statut précédent (2026-10-07, avant validation Docker) : PARTIEL — validé localement, validation Docker en attente.
- Validation Docker exécutée par l'utilisateur le 2026-10-07 (`run-4d`, `run-5b`, `run-5c`, `run-5da`) depuis le dépôt canonique : quatre runners PASS (§ 0).

**Ce que C1 valide** : techniquement, une structure de saisie des observations et mesures de sol et de station (contraintes, provenance, RLS, historique, position).

**Ce que C1 ne valide PAS** :
- une classification pédologique ;
- un référentiel scientifique de sols ;
- un triangle textural ;
- une méthode d'hydromorphie ;
- une méthode de réserve utile ;
- un catalogue de stations ;
- un diagnostic stationnel.

## 0. Validation Docker (exécutée par l'utilisateur, consignée le 2026-10-07)

Deux sources de preuve, distinguées :
- **Résultat rapporté par l'utilisateur** (sortie console non déposée en fichier) : `evidence/docker-5d-c1-2026-10-07/USER_EXECUTED_DOCKER_VALIDATION.md`.
- **Sorties brutes réellement produites** : fichiers écrits par les runners dans le dépôt, copiés sans modification dans `evidence/docker-5d-c1-2026-10-07/docker-runner-artifacts/` (PostgreSQL 16.4 Debian, PostGIS 3.4.3).

| Runner | Résultat rapporté par l'utilisateur | Corroboration par sortie brute archivée |
|---|---|---|
| `run-4d` | PASS : ordre des migrations OK (33 fichiers) ; `0022` et `0022s` APPLIED ; seconde passe idempotente ; base 1002/1002 ; spatial 21/21 ; search_path 18/18 ; positions placettes 7/7 ; spatial D1b 26/26 ; **spatial C1 15/15** ; auto-contrôles D1 10/10, D2a 12/12, **C1 15/15** (témoin 146 contrôles, FAIL 0) ; Combes 26/26 ; harnais 4/4 | `migrations.log` : 0022 et 0022s APPLIED puis « déjà appliquée » ; `db-checks.jsonl` : 1002 contrôles, 1002 PASS (C1 131 dont E2E-C1 3 ; C1-S 15 ; UV-S 26 ; SR 18 ; SG 7 ; D2A 102) ; `db-tests.status` COMPLETED ; `spatial-tests.status` EXECUTED ; `c1-mutation-selftest.txt` : témoin 146 contrôles FAIL 0, 15/15 ; `d1-` 10/10 ; `d2a-` 12/12 ; `e2e/status.json` 26/26 (PostGIS 3.4.3). L'ordre « 33 fichiers » et le décompte 21/21 ne sont que dans la console : rapportés. |
| `run-5b` | PASS : 290/290 ; BLOCKED 2 ; INFO 20 ; auto-contrôle 13/13 | `5b/status.json`, `5b/checks-5b.txt` (B16, B34), `5b/selftest-5b.jsonl` |
| `run-5c` | PASS : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; 0 BLOCKED ; 0 INFO ; empreintes 12/12 | `5c/status.json`, `5c/summary.txt`, `5c/frozen-5c.txt` — écrits par le run-5c **enchaîné par run-5da** (13:41 UTC), qui a recouvert ceux du run-5c autonome ; le résultat du run-5c autonome est donc rapporté |
| `run-5da` | PASS : run-5c PASS ; 5D-A1 10/10 ; inventaire 12/12 ; auto-contrôle 23/23 ; empreintes 12/12 | `5da/status.json`, `5da/summary.txt`, `5da/checks-5da.txt`, `5da/frozen-after-5da.txt`, `5da/run-5c-status.json` |

**Les 2 BLOCKED de 5B sont historiques** et ne sont pas un échec C1 :
- B16 : relations SER ↔ communes non établies, faute de couche géographique officielle ;
- B34 : appartenance des communes à la SER G23 non vérifiable, faute de cette couche.

**Preuves C1 établies sous Docker** :
- migrations : 0022 et 0022s appliquées ; idempotence ; 1002/1002 contrôles base ;
- spatial : C1 15/15 ; EPSG:2154 (`geo.point_l93`) ; EPSG:4326 refusé ; UNKNOWN + géométrie refusé ; MEASURED sans géométrie, méthode ou source refusé ; DESCRIBED avec géométrie refusé ; positions propres distinctes et SAME_AS_VISIT sans copie ;
- coordonnées : CRS inconnu protégé, aucune conversion automatique des X / Y (C1-31b–f, C1-S07) ;
- RLS (C1-23, C1-24, C1-S10), même organisation (C1-04, C1-S11), `search_path` (C1-S12), GiST (C1-S13) ;
- auto-contrôle C1 15/15 ;
- planche visuelle = ESTIMATED, jamais MEASURED (C1-35) ; aucune inférence texture → RU (C1-36) ;
- pH réellement mesuré uniquement (C1-12, C1-13) ; carbonates avec preuve (C1-14, C1-15) ;
- historique et corrections (C1-26, C1-48) ; aucune fausse validation humaine (C1-21b, C1-27) ;
- aucun diagnostic pédologique automatique (C1-29) ; aucun `station_candidate` (C1-28) ; aucune recommandation d'essence (C1-00d, E2E-C1-03).

Remarques sur les fichiers non archivés :
- `docs/phase-a/results/migration-order.txt` (« 22 fichiers ») est écrit par `tooling/phase-a-run-all.sh` et non par run-4d : fichier historique, non utilisé.
- `unit-tests.summary.txt` porte la même durée que lors de la validation D2a : il n'est pas établi qu'il ait été régénéré par ce run-4d, il n'est donc pas archivé.

## B. Objectif

C1 est la couche terrain fondamentale sol / pédologie / station. Elle porte :
- ce qui est **observé**, **mesuré** ou **estimé** ;
- avec sa **provenance**, sa **localisation** et sa **représentativité** déclarée.

Elle ne produit rien d'autre. En particulier, aucun des éléments suivants n'existe dans C1 :
- diagnostic pédologique ou type de sol système ;
- `station_candidate`, `station_diagnosis` ou catalogue ;
- moteur stationnel ou climatique ;
- recommandation d'essence ou compatibilité essence × station ;
- subdivision d'UG ;
- règle texture → réserve utile ;
- relevé floristique.

## C. Dépendances

- 5D-D1b (versions d'UG, visites et révisions, pièces jointes) : validé sous Docker.
- 5D-D2a (patron d'ajout seul, de correction et de garde) : validé sous Docker. `0021` est inchangée.
- 5D-C conception : B. C1 en est le premier sous-lot.

**Écart de périmètre assumé.** La conception plaçait la topographie et les variables de la fiche stationnelle en C2. La demande C1 les inclut, comme observations. Elles sont donc en C1 ; les normalisations restent en C2.

## D. Documents utilisateur étudiés (4/4) — USER_SUPPLIED_REFERENCE

Les quatre documents ont été lus en entier, sans déduire leur rôle de leur nom de fichier.

- Les droits de redistribution ne sont **pas établis**. Aucune page, image ni copie n'a été versée dans le dépôt.
- Le manifeste source-aware est hors git : `data/reference/user_supplied/5D_C1/5D_C1_user_references.json`. Il contient pour chaque document : SHA-256, provenance, références imprimées et transcription interne.

| Fichier (SHA-256) | Titre réellement observé | Auteurs / organisme / date imprimés | Nature | Statut |
|---|---|---|---|---|
| `Aide_releve_pedologique.pdf` (`487540ac…`) | « Aide aux commentaires du relevé pédologique » | aucun | grille numérique : 12 rubriques, chacune suivie de conséquences et d'interprétations | USER_SUPPLIED_REFERENCE ; droits UNKNOWN |
| `CHARTS FOR ESTIMATING PROPORTIONS.pdf` (`afd1c73c…`) | « Estimation du pourcentage de taches ou d'éléments grossiers dans le sol » ; « (Extrait de "Revised Standard Soil Color Chart") » | aucun auteur ni date ; source citée : *Revised Standard Soil Color Chart*, sans édition | photo d'une planche (« ANNEXE 3 ») ; carrés de référence 1, 2, 3, 5, 7, 10, 15, 20, 25, 30, 40 et 50 % ; légende anglaise et japonaise « charts for estimating proportions of mottles and coarse fragments » | USER_SUPPLIED_REFERENCE ; droits UNKNOWN |
| `FallbackPDF.pdf` (`b86d0924…`) | aucun titre (en-tête « *** ») | « d'après JAMAGNE et al. (BTI Ministère de l'Agriculture, n° 324-325, Nov.-Déc. 1977), cité et corrigé par D. BAIZE, 1988 » ; « service de cartographie des sols de l'Aisne (MAUCORPS) » ; pied de page « FIF - ENGREF, Bernard JABIOL - 1990 » | photo d'un tableau : classe de texture → CC %, PF %, eau utile %, Da, RU (mm/cm) | **REFERENCE_METHOD_CANDIDATE_FOR_C2** ; droits UNKNOWN |
| `RELEVE DES VARIABLES STATIONNELLES.pdf` (`c17c5437…`) | « Relevé des variables stationnelles » | aucun | photo d'une **fiche vierge** : localisation, géomorphologie × échelle, position topographique, remarques ou croquis, relevé floristique | USER_SUPPLIED_REFERENCE ; droits UNKNOWN |

**Document 1 — classement des rubriques et des conséquences.** La grille sert à auditer la complétude de C1. Aucune de ses conséquences ne devient une règle.

| Rubrique | Nature dans C1 | Conséquences listées → classement |
|---|---|---|
| Litière | OBSERVATION_TERRAIN : `litter_as_written`, `humus_as_written` | décomposition, minéraux, aération → FUTURE_C2 ; « pH (acide ; neutre ; basique) » → MESURE seulement si mesuré, jamais déduit ; macrofaune → OBSERVATION (`biological_activity_as_written`) ; climat (engorgement) → FUTURE_C2 ; essence (décomposition) → FUTURE_5D_E |
| Profondeur | OBSERVATION / MESURE : profondeur atteinte et motif d'arrêt, profondeurs d'horizon | enracinement, réserve en eau, réserve minérale → FUTURE_C2 ; stabilité du peuplement, résistance à la sécheresse, choix des essences → FUTURE_5D_E |
| Texture | OBSERVATION (tactile) ; MESURE (granulométrie de laboratoire) | porosité, réserve en eau, drainage, réserve minérale, hydromorphie, pH → FUTURE_C2 ; portance, période d'exploitation, tassement, stabilité → FUTURE_5D_E |
| Éléments grossiers | ESTIMATION (planche) / OBSERVATION | drainage, enracinement, réserve minérale, pH → FUTURE_C2 ; portance (tassement) → FUTURE_5D_E |
| Structure | OBSERVATION | enracinement, réserve minérale, drainage → hydromorphie, oxygénation, porosité → FUTURE_C2 ; état sanitaire, stabilité → FUTURE_5D_E |
| Compacité | OBSERVATION (tactile) ; MESURE (pénétrométrie, `PENETRATION_RESISTANCE`) | asphyxie, drainage, profondeur de la réserve → FUTURE_C2 ; fertilité → FUTURE_C3 ; système racinaire (stabilité, alimentation), résistance à la sécheresse, travail du sol → FUTURE_5D_E |
| Calcaire | OBSERVATION (test acide) / MESURE | « riche minéralement », « pH > 7 » → FUTURE_C2 (jamais déduit) ; « calcifuge (choix des essences) » → FUTURE_5D_E |
| Hydromorphie | OBSERVATION : indices bruts | asphyxie, absence de faune, pauvreté chimique → FUTURE_C2 ; risque de tassement, stabilité, choix des essences, état sanitaire, période d'exploitation → FUTURE_5D_E |
| Racines | OBSERVATION | profondeur du sol forestier (profondeur exploitable), richesse minérale, obstacle / tassement → FUTURE_C2 ; stabilité → FUTURE_5D_E |
| pH | MESURE | types d'humus, calcaire ?, richesse minérale, évolution du sol → FUTURE_C2 ; choix des essences → FUTURE_5D_E |
| Réserve utile | CALCUL / INTERPRÉTATION, absent de C1 | RU → FUTURE_C2 ; production, choix des essences, résistance à la sécheresse, état sanitaire → FUTURE_5D_E |
| Conclusion | DIAGNOSTIC, absent de C1 | fertilité → FUTURE_C3 ; enracinement → FUTURE_C2 ; exploitation, choix des essences → FUTURE_5D_E |

**Document 2 — planche visuelle.** Son contenu porte explicitement sur les **taches** (*mottles*) et les **éléments grossiers** (*coarse fragments*). C1 l'accepte pour ces deux usages et pour aucun autre :
- éléments grossiers : `soil_horizon.coarse_fragments_*` ;
- taches et marbrures : `soil_feature_observation.proportion_*`.

Une valeur issue de la planche porte obligatoirement :
- `*_method = 'VISUAL_PROPORTION_CHART'` ;
- `*_nature = 'ESTIMATED'` (MEASURED est refusé) ;
- la source (`*_reference`) et la page (`*_reference_page`) ;
- la valeur en `pct` (`ref.unit`) et la confiance.

**Document 3 — tableau texture / eau utile / réserve utile.**
- Contenu : 16 lignes (15 classes, dont « Alo » en deux lignes, sédimentaire et altération), transcrites dans le manifeste local avec le statut TRANSCRIBED_FROM_PHOTO_UNREVIEWED. Particularités de lecture : « LlS » et « Ll » se lisent « LIS » / « LI » sur le scan ; « ALS » est manuscrit.
- Variables et unités : CC % (mesurée à pF 2,5 d'après la remarque imprimée), PF %, eau utile %, Da (sans unité imprimée), RU en mm/cm.
- Cohérence interne vérifiée, mais non adoptée :
  - eau utile = CC − PF sur les 16 lignes ;
  - RU ≈ eau utile × Da / 10, à 0,025 près (arrondis imprimés).
- Portée : départementale (Aisne) ; moyennes de mesures ; classes du triangle de l'Aisne (Jamagne).
- Décision : **aucune règle texture → RU dans C1**. Le tableau est classé REFERENCE_METHOD_CANDIDATE_FOR_C2.

**Document 4 — fiche stationnelle.** Elle est vierge : aucune donnée n'est saisie. Toutes ses rubriques ont un champ « tel qu'écrit » dans C1 (§ X à § AC), sauf le relevé floristique, classé FUTURE_B1. Aucun système de coordonnées n'y est imprimé : CRS UNKNOWN.

**Champs ajoutés grâce aux fiches.**
- `litter_as_written`, `biological_activity_as_written` (document 1).
- Champs de planche `*_reference` et `*_reference_page`, avec ESTIMATED imposé (document 2).
- Tables `site_topography_observation` et `site_geomorphology_observation` : `observation_scale_as_written`, `slope_position_as_written`, `longitudinal_profile_as_written`, `contour_position_as_written`, `confinement_as_written`, `lateral_flow_as_written`, `light_at_ground_*`, `record_number_as_written`, `map_as_written`, `author_as_written`, `coordinate_x/y_as_written` avec `coordinate_crs_status` (document 4).

## E. Audit de l'existant

| Concept | Existant | Classement |
|---|---|---|
| Version d'UG | `core.management_unit_version` (D1b) | REUSE_EXISTING ; FK composite (version, propriété) |
| Visite, révision | `core.field_visit`, `core.field_visit_revision` (D1b) : date, observateur, lieu et coordonnées en texte, point L93 (`0020s`) | REUSE_EXISTING ; la position de la visite est lue sans copie (SAME_AS_VISIT) |
| Pièces jointes | `core.attachment`, `core.attachment_link`, `core.check_attachment_link_org()` | REUSE_EXISTING ; fonction remplacée de façon additive (cas D1b et D2a identiques, 6 types C1 ajoutés) |
| Unités | `ref.unit` (21 unités) | REUSE_EXISTING ; **non étendu** (contrôle R56 = 21) ; pH sans unité ; g/cm³ en `unit_as_written` |
| Audit, RLS, horodatage | `audit.capture()`, politiques D1b, `core.stamp_recorded()` | REUSE_EXISTING |
| Affectations incertaines | `inv.assignment_group/target` | REUSE_EXISTING, non utilisé par C1, aucune écriture |
| Domaine géométrique | `geo.point_l93` (EPSG:2154) | REUSE_EXISTING (`0022s`) |
| Observation de sol | — | NEW_TABLE_REQUIRED : `core.soil_observation` |
| Horizon | — | NEW_TABLE_REQUIRED : `core.soil_horizon` |
| Indices d'hydromorphie et assimilés | — | NEW_TABLE_REQUIRED : `core.soil_feature_observation` |
| Mesure | — | NEW_TABLE_REQUIRED : `core.soil_measurement` |
| Topographie, variables stationnelles | — | NEW_TABLE_REQUIRED : `core.site_topography_observation` |
| Géomorphologie multi-échelle | — | NEW_TABLE_REQUIRED : `core.site_geomorphology_observation` |
| Interprétations, RU, drainage, humus normalisé, station | — | NOT_IN_C1 (C2 / C3) |
| Relevé floristique | — | NOT_IN_C1 (B1) |

Choix du schéma `core` : les nouvelles tables y sont automatiquement couvertes par les contrôles transversaux existants (R59, R60 : RLS forcée et politique `foret_app` sur toute table à `organization_id` ; SR04 : `search_path`).

## F. Tables réutilisées

`core.management_unit_version`, `core.field_visit`, `core.field_visit_revision`, `core.attachment`, `core.attachment_link`, `core.app_user`, `core.membership`, `core.property`, `ref.unit`, `audit.audit_event`.

Aucune table existante n'est modifiée. Seule la fonction `core.check_attachment_link_org()` est remplacée.

## G. Tables nouvelles (6)

`core.soil_observation`, `core.soil_horizon`, `core.soil_feature_observation`, `core.soil_measurement`, `core.site_topography_observation`, `core.site_geomorphology_observation`.

Vues `security_invoker` :
- `core.soil_observation_current` ;
- `core.soil_horizon_current` ;
- `core.site_topography_current` ;
- `core.soil_observation_position` (`0022s`).

## H. `soil_observation`

Une observation est un point, un profil, un sondage ou une coupe observé à un moment donné.

**Type**
- `observation_type` : SOIL_PIT, AUGER, ROAD_CUT, NATURAL_EXPOSURE, SURFACE_OBSERVATION, OTHER, UNKNOWN.
- `observation_type_as_written` ; il est obligatoire si le type est OTHER.

**Rattachement et provenance**
- Version d'UG obligatoire. Une UG sans version est refusée, et la table n'a pas de colonne `management_unit_id`.
- `source_kind` : FIELD_OBSERVATION, FIELD_MEASUREMENT, LAB_RESULT, DOCUMENT_TRANSCRIPTION, OTHER.
  - Les deux premiers exigent une révision de visite.
  - DOCUMENT_TRANSCRIPTION **interdit** la visite : un ancien PSG n'est pas un sondage terrain.
  - Les sources non terrain exigent une pièce ou une localisation.
- `source_kind` (d'où vient la donnée) est distinct de `confidence` (HIGH, MEDIUM, LOW).
- Plusieurs observations par révision de visite (sondage A, sondage B, profil C).
- `operator_user_id` doit être membre de l'organisation ; `operator_as_written` est libre.
- Dates : `observed_on`, `date_as_written` ou date de la révision ; au moins une des trois.

**Profondeur atteinte**
- `observed_depth_status` (VALUE, NOT_MEASURED, UNKNOWN), `observed_depth_value` et unité cm / m.
- `stopping_reason` : ROCK, STONE, COMPACTION, ROOT, WATER, TOOL_LIMIT, UNKNOWN, OTHER, accompagné de `stopping_reason_as_written`.
- ROCK et OTHER exigent le texte source : jamais « roche-mère » sans confirmation écrite.
- **Profondeur atteinte ≠ profondeur du sol** : aucune colonne de profondeur de sol ou de profondeur exploitable.

**Autres champs**
- Nappe (§ S), humus (§ W), classification écrite (§ AQ), représentativité (§ AE).
- `remarks_raw` : conservé à l'identique, retours à la ligne compris.
- `lineage_id` : identité stable à travers les corrections (§ AG).

## I. Localisation

`position_status` :
- **SAME_AS_VISIT** : la position est celle de la révision de visite, lue par la vue `soil_observation_position` sans copier la géométrie. Une révision de visite est exigée.
- **MEASURED / ESTIMATED** : position propre. Elle exige `position_method` (GNSS, MAP_DIGITIZED, ESTIMATED_ON_MAP, SOURCE_COORDINATES_CONVERTED, OTHER) et `position_source`. Une position MEASURED ne peut pas avoir pour méthode ESTIMATED_ON_MAP.
- **DESCRIBED** : exige `position_description_as_written` (par exemple « 20 m sous la piste »). Aucune coordonnée n'en est tirée.
- **UNKNOWN** : aucune géométrie.

Nouvelle géométrie : **OUI**, `soil_observation.geom geo.point_l93` (EPSG:2154), avec index GiST, dans `0022s`. Plusieurs sondages d'une même visite doivent pouvoir avoir des positions propres distinctes.

Sans PostGIS, `0022` interdit MEASURED et ESTIMATED (`soil_observation_position_needs_geometry`). `0022s` remplace cette contrainte par la cohérence statut ↔ géométrie, comme `0020` / `0020s`.

## J. Coordonnées source sans CRS

- `coordinate_x_as_written` et `coordinate_y_as_written` sont du texte.
- `coordinate_crs_status` :
  - UNKNOWN (défaut) : pas d'EPSG ;
  - AS_WRITTEN_IN_SOURCE : exige `coordinate_crs_as_written` ;
  - ESTABLISHED : exige `coordinate_crs_epsg` et `coordinate_crs_evidence`.
- Une position « convertie depuis les coordonnées de la fiche » (SOURCE_COORDINATES_CONVERTED) exige un CRS ESTABLISHED, les X et Y écrits et une note de conversion tracée.
- Aucun Lambert-93, Lambert II ni WGS84 n'est supposé. Aucune conversion automatique.
- Mêmes champs sur `site_topography_observation` (X / Y de la fiche).

## K. Horizons

- Un horizon est toujours **observé** : aucun horizon n'est généré.
- `horizon_order` est unique parmi les horizons actifs d'une même observation (index unique partiel sur `parent_lineage_id`).
- Profondeurs :
  - haut ≥ 0 ; bas > haut ; unité obligatoire dès qu'une profondeur existe ;
  - `lower_boundary_status` : OBSERVED, NOT_REACHED, UNKNOWN ; OBSERVED ⇔ profondeur basse renseignée ;
  - observation partielle acceptée (horizon sans profondeur, bas non atteint).
- Code : `horizon_code_as_written`. `normalized_horizon_code` exige `horizon_vocabulary` au format `code@version`. Aucun référentiel n'est choisi (D-6).
- Couleur : `color_as_written`. `munsell_code` seulement s'il est relevé (format contrôlé) ; « brun foncé » n'est jamais converti.

## L. Texture

- `texture_as_written` est conservée telle quelle.
- `texture_method` : FIELD_TACTILE, LABORATORY, DOCUMENTARY, UNKNOWN, OTHER.
- `texture_normalized_code` est facultatif ; il exige `texture_vocabulary` (`code@version`) et la valeur écrite.
- Aucune classe de texture n'est figée dans une contrainte. Aucune table de texture ni de triangle n'existe (C1-38) : le triangle Jamagne / Aisne reste REFERENCE_CANDIDATE.
- La granulométrie de laboratoire (CLAY / SILT / SAND_PERCENT) est une `soil_measurement`. Elle n'est jamais fabriquée depuis la texture tactile.

## M. Structure

`structure_as_written`, plus `structure_normalized_code` et `structure_vocabulary`, facultatifs et versionnés.

## N. Éléments grossiers

Champs : `coarse_fragments_as_written`, `coarse_fragments_value` (0–100), `coarse_fragments_unit` = `pct`, `coarse_fragments_basis` (VISUAL_AREA, VOLUME, MASS, OTHER), `coarse_fragments_nature` (MEASURED, ESTIMATED), `coarse_fragments_method` (VISUAL_PROPORTION_CHART, VISUAL_FREE, SIEVING, LABORATORY, OTHER), `coarse_fragments_reference` et `_reference_page`, `coarse_fragments_confidence`.

Règles :
- une valeur exige unité, base, nature, méthode et confiance ;
- une méthode visuelle impose ESTIMATED ;
- la planche exige source et page ;
- « très caillouteux » reste texte, sans pourcentage.

## O. Racines

`rooting_as_written`, `root_presence` (PRESENT, ABSENT, NOT_OBSERVED, UNKNOWN), `root_abundance_as_written`, `rooting_limitation_observed` (booléen nullable). Aucun diagnostic d'enracinement.

## P. Compaction

`compaction_as_written` reste une appréciation tactile. Une mesure instrumentée va dans `soil_measurement`, type `PENETRATION_RESISTANCE`.

## Q. Humidité

`moisture_as_written`. « Humide » n'est jamais converti en « hydromorphe ».

## R. Hydromorphie

`core.soil_feature_observation` est une table **typée** et non un modèle EAV. Le choix est justifié :
- les indices sont répétables par horizon (plusieurs taches, concrétions…) ;
- des colonnes sur l'horizon auraient multiplié les groupes de champs ;
- le type est fermé et les colonnes sont typées.

Contenu :
- `feature_type` : MOTTLES (taches), MARBLING (marbrures), DISCOLORATION, CONCRETIONS, REDUCED_MATRIX, FREE_WATER, OTHER.
- `feature_as_written` (obligatoire), `presence`, `abundance_as_written`, `color_as_written`.
- Proportion (planche possible, ESTIMATED imposé), profondeur d'apparition.

**Aucune classe faible / moyenne / forte** et aucune colonne d'intensité : la table de correspondance reste ouverte.

## S. Eau / nappe

- `water_table_status` : PRESENT, ABSENT, NOT_OBSERVED, UNKNOWN (défaut).
- La profondeur n'est admise que si le statut est PRESENT, avec unité et méthode.
- PRESENT et ABSENT exigent une méthode ; `water_table_observed_at` est facultatif.
- UNKNOWN ≠ ABSENT. 0 cm (nappe affleurante) est une valeur.
- Une profondeur de nappe mesurée peut aussi être une `soil_measurement` (WATER_TABLE_DEPTH).

## T. Carbonates

`carbonate_status` : POSITIVE, NEGATIVE, NOT_TESTED, UNKNOWN (défaut).

- POSITIVE et NEGATIVE exigent `carbonate_evidence` : ACID_TEST, LAB_ANALYSIS ou DOCUMENTED_SOURCE.
- ACID_TEST exige `carbonate_reaction_as_written` et `carbonate_method_as_written`.
- Laboratoire et source exigent `carbonate_source_as_written`.
- NOT_TESTED et UNKNOWN n'admettent aucune preuve.
- NOT_TESTED ≠ NEGATIVE. Jamais déduit de la flore.

## U. `soil_measurement`

Une mesure est rattachée à une observation et, si besoin, à un horizon de la **même lignée** (contrôle par trigger).

- `measurement_type` : PH, CLAY_PERCENT, SILT_PERCENT, SAND_PERCENT, ORGANIC_MATTER, CARBONATE_CONTENT, BULK_DENSITY, WATER_TABLE_DEPTH, PENETRATION_RESISTANCE, OTHER (avec texte).
- `data_nature` = MEASURED, seule valeur admise : une estimation ne peut pas devenir une mesure.

Champs exigés :
- `value` ;
- unité (`unit_code` de `ref.unit` ou `unit_as_written`) ;
- `method_kind` (FIELD_KIT, FIELD_METER, FIELD_INSTRUMENT, LABORATORY, OTHER_INSTRUMENT ; **aucune nature d'inférence**) et `method_as_written` ;
- une date (`measured_on` ou `date_as_written`) ;
- `confidence`.

Champs facultatifs : `device_or_lab` (obligatoire pour LAB_RESULT), `precision_as_written`, `medium`, `sample_ref_as_written`.

Pourcentages entre 0 et 100 ; 0 est une valeur.

## V. pH

- Uniquement mesuré : type PH, sans unité (échelle pH), valeur entre 0 et 14.
- `medium` obligatoire : WATER, KCL, CACL2, OTHER ou UNKNOWN.
- Méthode, date et confiance obligatoires.
- Un pH « déduit de la flore » est impossible : aucune nature de méthode ne le permet (C1-13e). Rien ne produit un pH depuis la végétation, l'humus, la géologie ou une impression.

## W. Humus

- `humus_as_written` et `litter_as_written`.
- `humus_normalized_code` exige `humus_vocabulary_ref` et `humus_vocabulary_version`.
- Le vocabulaire B0c `humus_form@1` (préférences des plantes) n'est pas réutilisé.

## X. Topographie — `site_topography_observation`

Même rattachement que l'observation de sol : version d'UG, visite, source ; lien facultatif à une observation de sol active.

Champs de la fiche : `record_number_as_written`, `location_as_written`, `map_as_written`, `author_as_written`.

- **Altitude** : `altitude_value` + `m` + `altitude_method` (GNSS, DEM, MAP, ALTIMETER, DECLARED, UNKNOWN). Une valeur exige une méthode autre qu'UNKNOWN ; une altitude de carte reste MAP, jamais GNSS.
- **Pente** : `slope_value` + unité (`slope_pct`, `deg`, `gon`) + `slope_method`. Elle est distincte de la pente de placette d'inventaire et n'est jamais recopiée.
- **Exposition** : `aspect_as_written` (« SE » conservé, sans azimut). `aspect_azimuth_value` (dans [0 ; 360[ ou [0 ; 400[) exige unité et méthode. NORMALIZED_FROM_CLASS exige une règle tracée.
- **Position** : `slope_position_as_written` (situation sur le versant), `topographic_position_as_written`, et une normalisation facultative versionnée.

## Y. Géomorphologie multi-échelle

`core.site_geomorphology_observation` : une ligne par forme × échelle cochée.

- `form_as_written` (obligatoire) et `observation_scale_as_written` (dam, hm, km tels qu'écrits).
- Normalisation facultative versionnée. Aucun référentiel figé.

## Z. Profil / courbes de niveau

`longitudinal_profile_as_written` (convexe, légèrement convexe, concave, légèrement concave, rectiligne, sans objet, autre) et `contour_position_as_written` (saillant, rentrant, sans objet, autre). Ce sont des observations topographiques, sans diagnostic.

## AA. Confinement

`confinement_as_written`. Aucune valeur numérique dérivée.

## AB. Circulations latérales

- `lateral_flow_as_written` : « − », « 0 », « + » tels qu'écrits. C'est une appréciation de terrain, sans interprétation hydrologique.
- `lateral_flow_normalized` exige un vocabulaire versionné ; la légende n'est pas établie.

## AC. Éclairement direct au sol

- `light_at_ground_class_as_written` (> 80 %, 20 à 80 %, < 20 %, nul) et `light_at_ground_method`. C'est une estimation de terrain.
- `light_at_ground_normalized_class` exige un vocabulaire.
- Aucun lien avec l'affinité lumineuse d'un taxon ; aucune colonne d'affinité (C1-34).

## AD. Géologie

- `geology_as_written`, `geology_source_kind` (FIELD_OBSERVATION, MAP, DOCUMENT, GEODATA, OTHER), `geology_source_reference`, `geology_confidence`.
- MAP, DOCUMENT et GEODATA exigent une référence. Terrain ≠ carte ≠ ancien PSG.

## AE. Représentativité

- `representativeness_status` : POINT_ONLY, LOCAL_PATCH, REPRESENTATIVE_OF_SUBUNIT, REPRESENTATIVE_OF_MU, UNKNOWN (défaut).
- Au-delà de POINT_ONLY / UNKNOWN : `representativeness_declared_by`, `_declared_at` et `_reason` sont exigés.
  - Pour l'application, le déclarant et la date sont **posés par la base** (trigger `soil_observation_a_validation`, sans SECURITY DEFINER) : un déclarant fourni par le client est remplacé.
  - Pour POINT_ONLY / UNKNOWN, aucun déclarant n'est admis.
- Jamais calculée. Aucune UG n'est créée, modifiée ni subdivisée (C1-22).

## AF. Provenance

| Question | Réponse portée par C1 |
|---|---|
| Qui ? | `recorded_by` (posé par la base), `operator_user_id`, `operator_as_written`, observateur de la révision |
| Quand ? | `observed_on`, `date_as_written`, date de la révision, `measured_on`, `recorded_at` |
| Où ? | `position_status`, `geom` ou position de la visite, description, X / Y écrits avec leur CRS |
| Comment ? | type d'observation ; méthodes de texture, d'estimation, de mesure, d'altitude, de pente, d'exposition |
| Visite ? | `field_visit_id`, `field_visit_revision_id` |
| Version d'UG ? | `management_unit_version_id` (obligatoire) |
| Confiance ? | `confidence`, `coarse_fragments_confidence`, `geology_confidence` |
| Source ? | `source_kind`, `source_attachment_id`, `source_locator`, références de planche, `carbonate_source_as_written` |

## AG. Historique / corrections

- Ajout seul pour l'application (SELECT et INSERT seulement).
- La garde `core.guard_soil_record()` refuse toute suppression et toute modification, propriétaire compris, sauf la clôture technique par correction.

**Correction** = nouvel enregistrement `supersedes_id` avec motif obligatoire :
- l'ancien est clos par la base et conservé ;
- chaîne linéaire (une seule correction par enregistrement) ;
- `superseded_at` client refusé.

**Différence voulue avec D2a : la lignée.**
- Chaque enregistrement porte `lineage_id`, posé par la base : son identifiant, ou celui de l'enregistrement corrigé.
- Les enfants portent `parent_lineage_id`.
- Corriger l'enveloppe d'une observation (faute de saisie sur la profondeur) **ne détache pas** ses horizons. La vue `soil_horizon_current` les rattache à l'enregistrement courant de la lignée (C1-26).
- Les nouveaux enfants se rattachent à l'enregistrement actif. Une correction d'enfant reste dans la même lignée parente.
- Une correction de faute n'est pas une nouvelle observation terrain : une nouvelle observation est une nouvelle lignée.

**Audit** : `audit.capture()` sur les six tables, insertions et clôtures comprises.

## AH. RLS

- RLS activée et forcée ; cinq politiques identiques à D1b et D2a.
- Même organisation garantie par :
  - FK composites via la propriété (version d'UG, visite, révision, observation parente, horizon) ;
  - triggers (pièce source, opérateur membre de l'organisation, horizon de la même lignée).
- Tests : C1-04 à 04e, C1-23, 23b, C1-24 à 24d, C1-S10, C1-S11.

## AI. Attachments

`core.attachment_link` est réutilisé, sans nouvelle table de fichiers. Il permet de joindre une photo de profil ou d'horizon, un test carbonate, un résultat de laboratoire, une photo de contexte ou un croquis.

Les 6 types C1 sont contrôlés : objet présent dans l'organisation (23503), pièce de l'organisation (42501). Non-régression D1b et D2a : C1-25e, C1-25f.

## AJ. Tests

**Suite non spatiale `packages/db/test/step5d_c1_soil_observations.test.sql`**
- **131 contrôles, 131 PASS** en local, dont 80 négatifs (erreur SQLSTATE attendue).
- C1-01 à C1-38 sont tous présents.
- Ajouts : C1-00a–d, C1-39 à C1-48 (arrêt de tarière, altitude, pente, exposition, géologie, laboratoire, unités, Munsell, orphelin, audit, garde propriétaire), E2E-C1-01–03 et C1-99 (aucun résidu).

**Suite spatiale `packages/db/test/spatial_step5d_c1.test.sql` (C1-S01 à S15)**
- Couverture : EPSG:2154, SRID 4326 refusé, UNKNOWN + géométrie refusé, MEASURED sans géométrie refusé, méthode et source exigées, DESCRIBED sans géométrie, conversion sans CRS refusée, positions distinctes, position de visite sans copie, immuabilité, RLS, même organisation, `search_path`, GiST, domaine.
- Elle est enregistrée dans `test-db.sh` et `verify-spatial.ts` (C1-S 15/15 exigé).
- **Sous Docker (PostGIS 3.4.3) : 15/15 PASS** (§ 0). Avant Docker, exécution à blanc avec PostGIS simulé (`dryrun-spatial-c1-stubs.sh`) : 13/15, les écarts C1-S02 (code 22023) et C1-S13 (GiST) étant inhérents à la simulation ; ils passent sous PostGIS réel.

**Auto-contrôle par mutations `packages/db/scripts/selftest-c1-mutations.sh`** (ajouté à `run-db-tests.sh`)
- Local : témoin 131 contrôles, FAIL 0, 15/15. **Docker : témoin 146 contrôles (131 + 15 spatiaux), FAIL 0, 15/15 mutations détectées.**
- Mutations : version d'UG facultative, visite facultative, même organisation de la visite, pH sans méthode, carbonate sans preuve, profondeurs incohérentes, fuite RLS, faux déclarant, représentativité non justifiée, géométrie incohérente, horizon orphelin, correction écrasant l'ancien, planche traitée comme mesure, texture → RU automatique, CRS inventé.
- Avec PostGIS, l'auto-contrôle exécute aussi les tests spatiaux C1.

**E2E de TEST « sondage pédologique »**
- Données : version d'UG `TEST-SOL`, révision de visite, sondage tarière, 2 horizons, texture telle qu'observée, éléments grossiers estimés à la planche, taches, humus, topographie, exposition, pH de kit (TEST).
- Aucun type de sol, station, essence, diagnostic ni recommandation : PASS 3/3.

## AK. Non-régression

Sous Docker : voir § 0 (quatre runners PASS).

Locale, PostgreSQL 16.15 sans PostGIS :

| Suite | Résultat |
|---|---|
| Ordre des migrations | OK (33 fichiers) |
| Base complète (`test-db.sh`, deux passes, idempotence) | 911/911 PASS (780 + 131 C1) |
| Auto-contrôles D1 / D2a / C1 | 10/10, 12/12, 15/15 |
| Unitaires | 245/245 |
| Combes de bout en bout | 26/26 ; harnais 4/4 |
| 5B | 290/290, 2 BLOCKED historiques (B16, B34 : SER ↔ communes ; non causés par C1), 20 INFO ; 13/13 |
| 5C / 5D-A | 5C : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; 5D-A : 10/10, inventaire 12/12, auto-contrôle 23/23, empreintes 12/12 |
| Spatial (D1b, search_path, C1) | NOT_EXECUTED_MISSING_POSTGIS |

**Fichiers gelés** (vérifiés sur l'ordinateur de l'utilisateur, § AR) : migrations 0001 à 0021, données flore, TAXREF, PDF sources.

## AL. Informations FUTURE_C2

Normalisations et référentiels :
- humus ; texture / triangle ;
- horizons ; structure ;
- position topographique ; géomorphologie ;
- circulations latérales ; éclairement ;
- table hydromorphie → classes ;
- profondeur exploitable ; drainage ;
- méthode RU (RU_MEASURED, RU_CALCULATED, RU_ESTIMATED_FROM_REFERENCE, RU_DECLARED, UNKNOWN) ;
- tableau Jamagne / Baize (document 3) ;
- conséquences « réserve en eau / minérale, porosité, aération, asphyxie, pH, richesse » du document 1.

## AM. Informations FUTURE_C3

Catalogue de stations ; `station_candidate` ; `station_diagnosis` ; fertilité et « conclusion » du document 1 ; SUBDIVISION_CANDIDATE.

## AN. Informations FUTURE_B1

Relevé floristique de la fiche stationnelle : n°, nom de l'espèce, ab/do.

B1 devra porter : `taxon_as_observed`, CanonicalTaxon éventuel, abondance-dominance, strate, confiance, révision de visite, version d'UG, localisation.

C1 retient seulement qu'un relevé stationnel et un relevé floristique peuvent partager la même révision de visite.

## AO. Informations FUTURE_5D_E

Choix des essences (calcifuge), stabilité du peuplement, résistance à la sécheresse, production, état sanitaire, période d'exploitation, portance, tassement, travail du sol (document 1).

## AP. Décisions reportées (aucune prise)

**Conflit de numérotation D-19 — résolu (documentaire, aucune décision métier prise).**

Audit de toutes les occurrences de « D-19 » dans `docs/`, `packages/`, `tooling/` et `data/conception/` :
- **registre maître** : `5D_ARCHITECTURE_METIER_FORESTIERE.md` (tableau des décisions) — « D-19 | Triangle de texture de référence (et version) pour les classes de texture » ;
- même sens dans `5D_C_STATION_SOL.md` (§ G, § AC), `5D_GAPS_SOURCES.md`, `5D_MATRICE_DONNEES_METIER.md` et `conception/5D_C_station_soil_model.json` ;
- aucune occurrence dans les migrations ni les tests ;
- l'usage « D-19 = référentiel humus » n'apparaît que dans une demande ultérieure, reprise ici en § AP.

Conclusion :
- **D-19 = triangle de texture de référence (et version)**, identifiant historique conservé ;
- **D-33 = référentiel / classification des humus**, nouvel identifiant. D-1 à D-32 sont attribués dans le registre maître et aucune occurrence de D-33 n'existe dans le dépôt.
- Dans `5D_C_STATION_SOL.md`, D-6 englobait « référentiel pédologique, d'humus et méthode RU ». Le registre maître limite D-6 au référentiel pédologique et à la méthode RU. Le volet humus relève désormais de D-33, et D-6 n'est pas modifié sur le fond.
- Le registre maître n'est pas modifié par cette clôture. Il faudra y ajouter la ligne D-33 lors de sa prochaine révision.

| Code | Objet | Statut |
|---|---|---|
| D-5 | catalogues / guides de stations | OPEN (C3) |
| D-6 | référentiel pédologique et méthode de réserve utile | OPEN |
| D-19 | triangle de texture de référence et version (Jamagne / Aisne = REFERENCE_CANDIDATE) | OPEN |
| D-33 | référentiel / classification des humus (renommage : anciennement appelé « D-19 » dans la demande C1) | OPEN |
| C-1 | table / règles de correspondance hydromorphie | OPEN |
| C-2 | vocabulaire de la position topographique | OPEN |
| C-3 | règle scientifique de représentativité | OPEN |
| D-16 | CRS des X / Y des anciennes fiches | OPEN |
| D-17 | vocabulaire du confinement ; unité / représentation de l'exposition | OPEN |
| D-18 | nature du bilan des circulations latérales | OPEN |
| — | méthode texture → réserve utile (tableau Jamagne / Baize = REFERENCE_METHOD_CANDIDATE_FOR_C2, non actif) | OPEN (C2) |
| — | g/cm³ (et autres unités) dans `ref.unit` | OPEN |
| D1-16 | FK simples vers `core.attachment` | OPEN (lot sécurité) |

## AQ. Limites

- Aucune validation pédologique ni juridique.
- `classification_as_written` conserve un type de sol **écrit dans une source citée**. Ce n'est jamais un diagnostic du système.
- La transcription du document 3 est faite depuis une photo et n'a pas été relue par un humain. Elle reste hors dépôt.
- Les documents utilisateur ont des droits inconnus et ne sont pas redistribués.
- Les valeurs normalisées ne sont validées contre aucun vocabulaire réel : seul le format `code@version` est contrôlé.

## AR. Statut final

**5D-C1 — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Preuves :
- Docker : `docs/step-5/evidence/docker-5d-c1-2026-10-07/` (sorties brutes des runners + résultat rapporté par l'utilisateur) ;
- locales : `docs/step-5/evidence/local-5d-c1-2026-10-07/`, conservées telles quelles.

## AS. Suite

Aucun de ces lots n'est commencé.

- **5D-C2** — normalisations, référentiels, interprétations (hydromorphie, drainage, profondeur exploitable, méthode RU) : peut être **préparé**. Il exige d'abord des choix de l'utilisateur : D-6, D-19, D-33, table hydromorphie, vocabulaire topographique, D-16 à D-18, méthode RU, unités.
- **5D-C3** — stations. C'est le lot où seront intégrés progressivement les **guides de stations forestières**, les **catalogues de stations** et les **clés de détermination stationnelle** (D-5). Aucun import ni aucune implémentation maintenant. Découpage conceptuel prévu :
  - **5D-C3a** — inventaire / corpus des guides et catalogues de stations (provenance, droits, territoires) ;
  - **5D-C3b** — structure des unités stationnelles et des clés de détermination ;
  - ensuite seulement : `station_candidate`, `station_diagnosis`.
- **5D-D2b** : techniquement possible séparément (D-24, protocole, identité d'arbre à trancher).
- **5D-B1** : peut être conçu séparément (relevé floristique, même révision de visite).
- **5D-E** : non commencé.
