# 5D-B0a — Stabilisation du format source flore

> **Statut : 5D-B0a — FORMAT SOURCE FLORE VALIDÉ POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT** (validation humaine de conception technique, 2026-10-06).
> Cette validation ne vaut **pas** validation botanique experte, ni validation juridique, ni validation humaine des 1 008 cellules du pilote, ni choix TAXREF, ni validation des futures herbacées.
> Ce lot ne crée ni migration, ni table, ni seed, ni import. Il ne touche ni `ref.species`, ni `corpus.rule*`, ni 5C, ni D1b. Il n'extrait pas massivement le corpus.
> Aucune validation humaine n'est simulée. Les doubles lectures de ce lot sont des **AI_SECOND_PASS**, pas des validations.
> Statut amont, inchangé : **5D-B0 — AUDIT DU CORPUS FLORE VALIDÉ POUR LA CONCEPTION TECHNIQUE, NON VALIDÉ JURIDIQUEMENT.**

**Livrables du lot**

| Fichier | Contenu | Données de l'ouvrage ? |
|---|---|---|
| `docs/step-5/5D_B0A_FORMAT_SOURCE_FLORE.md` | la présente spécification | non (quelques identifiants factuels cités en exemple) |
| `docs/step-5/flore/5D_B0A_flora_source_record.schema.json` | JSON Schema (draft-07) du format intermédiaire | **non** : structure uniquement |
| `data/flore/pilote/5D_B0A_pilote_reference.jsonl` | ouvrage, fichiers, méthode de grille Fig. 3, registre de variables | identifiants bibliographiques et libellés d'axes |
| `data/flore/pilote/5D_B0A_pilote_fiches.jsonl` | 21 fiches pilotes (`plant_source_sheet`) | oui : noms imprimés, folios, matrices, quelques courts extraits. **Hors git**, `RIGHTS_REVIEW_REQUIRED` |
| `data/flore/pilote/5D_B0A_pilote_derives.jsonl` | 21 dérivations de grilles (couche application) | dérivés des matrices |

Les fichiers pilotes sont rangés dans `data/`, **hors git** (`.gitignore`), comme les autres données issues de documents sources. Seul le schéma est versionné.

---

## A. Objectifs et périmètre

Ce lot définit le **format source stable** du corpus flore propre au projet PSG :

- **quoi** conserver (champs noyau, champs optionnels, champs exclus) ;
- **sous quelle structure** (objets et relations) ;
- **avec quelle provenance** (par fiche, assertion et cellule) ;
- **avec quels statuts** (nature, revue, évaluabilité, confiance, droits) ;
- **comment** gérer les grilles (matrice 8 × 6, normalisation, dérivés) ;
- **comment** le format reste extensible à toute la flore future.

Hors périmètre :

- tables SQL et import ;
- rattachement TAXREF (5D-B0b) ;
- moteurs floristique et stationnel ;
- extraction massive ;
- observations terrain (5D-B1).

---

## B. Rappel : le corpus actuel est incomplet

**Les ≈ 290 fiches actuellement photographiées forment un CORPUS PILOTE INCOMPLET.** Elles couvrent surtout :

- des bryophytes ;
- des ptéridophytes ;
- des gymnospermes ;
- des ligneux angiospermes.

**La plus grosse partie du futur module flore n'est pas encore fournie**, en particulier toute la partie **« LES ESPÈCES HERBACÉES »**, dont l'intercalaire est visible par transparence après le folio 895.

- CORPUS ACTUEL ≠ CORPUS FINAL.
- **Aucun total définitif n'est supposé.** Le corpus final peut compter plusieurs centaines de taxons de plus, sans doute plus d'un millier de fiches, de nouvelles familles, de nouvelles variantes de fiche et des informations encore jamais observées.
- **Le modèle n'est pas optimisé pour les 290 fiches.** Un champ absent du pilote n'est pas pour autant un champ qui n'existera jamais.

---

## C. Périmètre biologique futur

Le format accepte, **sans structure dédiée à un groupe** :

- bryophytes (mousses, hépatiques, sphaignes) ;
- ptéridophytes (fougères, prêles) ;
- gymnospermes ;
- angiospermes ligneuses (arbres, arbustes, arbrisseaux, lianes) ;
- **espèces herbacées** (annuelles, bisannuelles, vivaces, géophytes, hémicryptophytes, thérophytes…) ;
- rangs et statuts : hybrides, agrégats, sous-espèces, variétés, formes, sections, cultivars.

Il reste extensible à d'autres tomes, d'autres flores, d'autres territoires, d'autres groupes et d'autres référentiels taxonomiques.

**Aucun champ ne suppose « taxon = essence forestière »** :

- pas de `conifer` / `broadleaf` ;
- pas de champ dendrométrique ;
- pas de dépendance à `ref.species`.

Le rôle « essence sylvicole » est un **rôle distinct**, porté ailleurs (section Z).

---

## D. Principes source / application

| Couche | Contenu | Exemples | Règle |
|---|---|---|---|
| **SOURCE** | ce qui est observé ou transcrit depuis une source | nom imprimé, famille imprimée, folio, teinte d'une cellule, valeur écologique telle qu'écrite, syntaxon, territoire écrit | **immuable** une fois relu ; corrigée par révision, jamais écrasée |
| **APPLICATION** | ce qui est normalisé, rattaché ou dérivé | `canonical_taxon_id`, OPTIMAL / TOLERATED, enveloppes, vocabulaire normalisé, `AppPlantProfile` | **recalculable** depuis la source ; jamais réinjecté dans la source |

Conséquences pratiques :

1. La normalisation est un **champ à côté** de la valeur source (`normalized_value`), avec sa propre provenance (`normalization`).
2. Les données dérivées sont dans des **enregistrements séparés** (`grid_derivation`), avec l'empreinte de leur entrée (`input_sha256`). Elles ne sont pas stockées dans la fiche source.
3. Le rattachement taxonomique est un **enregistrement séparé** (`canonical_match`), versionné par référentiel.

Chaîne :

PDF source → fiche source identifiée → extraction des seules informations fonctionnelles → données structurées → normalisation → corroboration → corpus propre à l'application.

---

## E. Modèle `PlantSourceSheet`

**Définition** : une fiche d'un taxon dans une source documentaire. Elle est identifiée par l'ouvrage et le folio. Le nom du PDF n'est qu'un localisateur technique.

| Champ | Oblig. | Description |
|---|---|---|
| `sheet_id` | ✔ | identifiant interne stable, par ex. `fff-t1:0095` (ouvrage + folio) |
| `sheet_type` | ✔ | `SPECIES_SHEET` / `GROUP_SHEET` / `OTHER` |
| `source.work_id` | ✔ | → `source_work` |
| `source.file_sha256` | ✔ | empreinte du PDF ; le nom de fichier **n'est pas** une métadonnée |
| `source.file_page` | ✔ | page dans le fichier |
| `source.printed_folio` | ✔ | folio lu. Si `null`, `printed_folio_status` vaut `ILLEGIBLE` ou `ABSENT`. |
| `source.capture.quality` / `flags` | ✔ | `GOOD` / `DEGRADED` / `POOR` / `UNREADABLE` + indicateurs (`ROTATED`, `FACING_PAGE_VISIBLE`, `PARTIAL_FRAME`, `PERSPECTIVE`, `SHOW_THROUGH`, `DUPLICATE_CAPTURE`…) |
| `source.alternate_captures[]` | — | autres prises de la même page (doublons **liés**, jamais supprimés) |
| `template_variants[]` | — | variantes de gabarit V1–V9 (5D-B0, section F). Liste ouverte. |
| `taxon` | ✔ | identité taxonomique source (section F) |
| `synonyms[]` | ✔ (peut être vide) | synonymes imprimés |
| `vernacular_names[]` | — | noms vernaculaires |
| `statements[]` | ✔ (peut être vide) | assertions (sections H à Q) |
| `grids[]` | ✔ (peut être vide) | observations d'écogrammes (section I) |
| `review` | ✔ | statut de revue, passes de vérification, `human_validation` |
| `rights` | ✔ | droits et diffusion (section S) |
| `created_at` / `updated_at` | ✔ / — | horodatage ; une correction crée une révision (`supersedes_sheet_revision`) |

`transcription_status` est porté par `review.verification_passes[]` (quelles passes ont été faites, sur quel périmètre). `review_status` est porté par `review.review_status`.

---

## F. Taxonomie source

**Règle : `name_as_written` est toujours conservé et fait référence.** Le découpage est une aide. Il est facultatif et ne remplace jamais la chaîne.

| Champ | Oblig. | Contenu |
|---|---|---|
| `taxon.name_as_written` | ✔ | nom scientifique complet tel qu'imprimé, coquilles comprises (« susbp. ») |
| `taxon.family_as_written` | ✔ (peut être `null` si illisible) | en-tête de famille tel qu'imprimé (« FABACÉES (Papilionacées) », « SPHAGNACÉES (section Acutifolia) », « AMBLYST[…] » si rogné) |
| `taxon.genus_heading_as_written` | — | en-tête de genre |
| `taxon.bracket_variant_as_written` | — | variante entre crochets (`[integerrima]`, `[Aune]`) |
| `taxon.parse_status` | ✔ | `PARSED` / `PARTIAL` / `UNPARSED` |
| `taxon.parsed` | — | `genus`, `specific_epithet`, `authorship`, `rank` (GENUS…AGGREGATE, CULTIVAR, OTHER, UNKNOWN), `infraspecific[]` (`subsp.` / `var.` / `f.` / `cv.` / `nothosubsp.`, avec `rank_as_written`), `hybrid_marker`, `aggregate_marker`, `sensu_lato`, `section`, `included_taxa_as_written[]` |
| `synonyms[].position` | ✔ | ordre d'impression (le nom retenu par la source n'est pas un synonyme) |
| `synonyms[].name_as_written` | ✔ | chaîne exacte (« B. aphylla Hedw. var. viridis DC. ») |
| `synonyms[].markers[]` | ✔ | `AUCT`, `PP`, `SL`, `AGGR`, `HYBRID`, `ABBREVIATED_GENUS`, `DIFFERENT_RANK`, `TRUNCATED`, `OTHER` |
| `vernacular_names[]` | — | `lang` (BCP 47 : `fr`, `en`, `nl`, `de`…), `name_as_written`, `is_primary` (gras), `qualifier_as_written` (« (c) », « (p) », « [hybride] ») |

Points vérifiés sur le pilote :

- genre abrégé dans un synonyme (« P. excelsa ») : marqué `ABBREVIATED_GENUS` et **non développé automatiquement** ;
- auteur « et al. » ;
- agrégat avec une liste de taxons inclus (*Rosa canina* aggr.) ;
- hybride « × » ;
- synonyme de rang différent (*C. balansae … subsp. europaeus*) ;
- synonyme tronqué par la capture (« Ce[…] », folio 691) ;
- famille rognée (folio 99).

Les noms étrangers et l'étymologie sont `OPTIONAL_SOURCE_METADATA` (section Q.2).

---

## G. Futur taxon canonique (préparation seulement)

Le rattachement est un enregistrement séparé, **`canonical_match`**, un par fiche **et** par version de référentiel :

| Champ | Contenu |
|---|---|
| `sheet_id`, `source_name_as_written` | ce qui est rattaché (jamais modifié) |
| `taxonomy_reference`, `taxonomy_reference_version` | par ex. TAXREF + version. **Aucune version choisie dans B0a.** |
| `canonical_taxon_identifier` / `canonical_reference_identifier` | par ex. CD_NOM / CD_REF |
| `canonical_taxon_name` | nom retenu par le référentiel |
| `candidates[]` | candidats en cas d'ambiguïté |
| `match_status` | `MATCHED` / `AMBIGUOUS` / `NOT_FOUND` / `NOT_APPLICABLE` / `PENDING_REVIEW` |
| `match_method` | `EXACT_NAME` / `NAME_WITHOUT_AUTHOR` / `SYNONYM` / `MANUAL` / `FUZZY_CANDIDATE` / `NONE` |
| `match_confidence`, `reviewed_by`, `reviewed_at`, `provenance` | traçabilité |

Le schéma interdit `MATCHED` sans `reviewed_by` et `reviewed_at` : **pas de taxon canonique imposé sans revue**.

Plusieurs versions de référentiel coexistent par simple ajout d'enregistrements. Un changement de version **ne modifie aucune fiche source**.

Aucun rattachement n'est fait dans ce lot.

---

## H. Assertions écologiques

Il n'y a **pas une colonne par phrase**. On utilise un modèle générique d'assertion (`statement`), typé par `kind` et `variable` :

| Champ | Oblig. | Contenu |
|---|---|---|
| `statement_id` | ✔ | identifiant stable |
| `kind` | ✔ | `ECOLOGICAL`, `INDICATOR`, `BIOTOPE`, `VEGETATION_FORMATION`, `PHYTOSOCIOLOGY`, `DISTRIBUTION`, `BIOLOGY`, `CONSERVATION`, `OPTIONAL_SOURCE_METADATA`, `UNCLASSIFIED` |
| `variable` | ✔ | identifiant déclaré dans le **registre de variables** (`variable_definition`) |
| `source_value` | selon politique | valeur telle qu'écrite, **≤ 300 caractères** (règle interne du projet, pas un seuil légal) |
| `source_value_policy` | ✔ | `SHORT_EXCERPT` / `CODED` / `OMITTED_RIGHTS` / `NOT_APPLICABLE` |
| `normalized_value`, `unit` | — | valeur structurée (code, liste, intervalle `{min,max,unit}`…) |
| `normalization_status` | ✔ | `NOT_NORMALIZED` / `NORMALIZED` / `AMBIGUOUS` / `NOT_NORMALIZABLE` |
| `normalization` | si NORMALIZED | méthode, auteur, date, version de vocabulaire |
| `evaluability` | ✔ | `EVALUABLE` / `NON_EVALUABLE` / `UNKNOWN` / `AMBIGUOUS` |
| `territory` | ✔ | section U (`UNKNOWN` autorisé) |
| `provenance` | ✔ | section R |
| `review_status`, `rights` | ✔ | sections V, S |

**Registre de variables** (`variable_definition`) : `variable`, `statement_kind`, `value_type` (`text` / `code` / `code_list` / `range` / `number` / `boolean`), `unit`, `allowed_codes`, `status` (`PROVISIONAL` / `STABLE` / `DEPRECATED`), `replaced_by`.

- Variables amorcées (statut PROVISIONAL) : `indicator_character`, `humus`, `biological_form`, `altitude`, `conservation_mention`, `light`, `soil_moisture`, `hydromorphy`, `trophic_status`, `acidity`, `substrate`.
- À ajouter quand on les rencontre : `atmospheric_humidity`, `base_richness`, `nitrogen`, `calcium`, `carbonate`, `soil_texture`, `soil_depth`, `climate`, `continentality`, `biological_amplitude`, etc.

**Mécanisme pour les champs futurs non observés** : une nouvelle variable rencontrée dans les herbacées, par exemple `flood_tolerance` ou `nitrophily`, s'ajoute par **une ligne dans le registre**, sans changer le schéma. Le vocabulaire **n'est pas figé** : une variable passe de PROVISIONAL à STABLE quand ses valeurs normalisées sont arrêtées. Un énoncé qu'on ne sait pas encore classer va en `kind = UNCLASSIFIED` (revue obligatoire), au lieu d'être perdu ou forcé.

C'est volontairement **limité** : pas de clés libres arbitraires dans les objets (`additionalProperties: false` partout), seulement des variables déclarées.

---

## I. Matrice écologique

**Objet de premier rang** : `grid_observation`, rattaché à une **méthode** (`grid_method`) :

```
grid_method  "gridmethod:fff-t1-fig3"   (Fig. 3, folio 26 ; table hydrique folio 27)
  rows    : XX(1) · X(2) · m_haut(3.1) · m_bas(3.2) · f(4) · h(5) · hh(6) · H(7)
            chaque ligne : code, hydric_code_source, order, subrow, label_source
  columns : AA(1) · A(2) · aa(3) · a(4) · n(5) · b(6)
            chaque colonne : code, trophic_code_source, order, label_source
  shade_vocabulary : DARK→OPTIMAL · LIGHT→TOLERATED · WHITE→OUTSIDE_RANGE
                     UNCERTAIN→NON_EVALUABLE · UNREADABLE→NON_EVALUABLE
  shade_meaning_provenance : [USER_PROVIDED_INFORMATION]   document_corroboration : PENDING
  reading_rule : rule_id "coverage-0.7-0.2"

grid_observation (dans la fiche)
  grid_id, method_id, presence (PRESENT|ABSENT|UNREADABLE), readability (FULL|PARTIAL|NONE),
  anomalies[], shade_meaning_provenance, document_corroboration, reading_rule_id,
  provenance (fichier, page, folio, section, méthode, lecteur, date, confiance),
  verification { passes[], cells_not_listed_agree },
  cells[48] : { row_code, column_code, shade_source, shade_normalized, confidence,
                transcription_method, [coverage_estimate], [divergence, passes[]], [source_locator] }
```

- **48 cellules exactement** pour la méthode Fig. 3. Ce n'est jamais une valeur résumée. La matrice est toujours reconstructible.
- **Cohérence imposée par le schéma** : DARK ⇒ OPTIMAL, LIGHT ⇒ TOLERATED, WHITE ⇒ OUTSIDE_RANGE, UNCERTAIN / UNREADABLE ⇒ NON_EVALUABLE.
- **Signification des teintes** :
  - provenance USER_PROVIDED_INFORMATION ;
  - corroboration documentaire PENDING ;
  - aucune page de légende citée.
  - Si la légende est retrouvée : `shade_meaning_provenance` passe à `[USER_PROVIDED_INFORMATION, DOCUMENT_CONFIRMED]` (historique conservé).
- **WHITE / OUTSIDE_RANGE** signifie seulement « non représenté comme optimal ou toléré par la source ». **Ce n'est ni** « impossible », **ni** « interdit », **ni** « impossible à planter », **ni** une incompatibilité absolue.
- **Autres écogrammes** (autre tome, autre flore, catalogue régional) : on déclare un **nouveau `grid_method`** avec ses propres axes. Le schéma ne fige la taille 8 × 6 que pour `gridmethod:fff-t1-fig3`. Pour les autres méthodes, la complétude est contrôlée par rapport aux axes déclarés (contrôle C-GRID-COMPLETE).

### I.1 Règle de lecture (issue du pilote)

Le pilote montre que **le bloc grisé est souvent décalé de 0,2 à 0,5 cellule** par rapport aux traits de la grille (repérage d'impression ou perspective de la photo). Les folios 81, 95, 99, 277, 285, 311 et 555 sont concernés. On applique donc une règle explicite :

| Couverture estimée de la cellule par une teinte | Valeur |
|---|---|
| ≥ 0,7 | teinte correspondante (DARK ou LIGHT) |
| ≤ 0,2 | WHITE (ou l'autre teinte dominante) |
| entre les deux, ou mélange foncé / clair sans teinte ≥ 0,7 | **UNCERTAIN** |
| passes en désaccord | **UNCERTAIN** + `divergence = true` + détail des `passes[]` |

`coverage_estimate` (0–1) est prévu, facultatif. Cette règle est une **règle de lecture du projet**, à faire valider (section AD).

---

## J. Valeurs dérivées

Elles sont dans un enregistrement séparé, **`grid_derivation`**, de nature `DERIVED`. Il est recalculable et n'est jamais la seule donnée conservée :

| Champ | Définition |
|---|---|
| `optimal_envelope` | cellules OPTIMAL (`ligne:colonne`) |
| `tolerance_envelope` | cellules OPTIMAL + TOLERATED |
| `outside_range` | cellules OUTSIDE_RANGE |
| `non_evaluable_cells` | cellules NON_EVALUABLE. **Exclues de toute enveloppe.** |
| `hydric_optimal_classes` / `hydric_tolerated_classes` | projection sur l'axe hydrique (m_haut / m_bas → m) |
| `trophic_optimal_classes` / `trophic_tolerated_classes` | projection sur l'axe trophique |
| `algorithm_id`, `algorithm_version`, `input_sha256`, `computed_at` | reproductibilité : `input_sha256` est l'empreinte de la matrice normalisée en entrée |

- **Contrôle** : si la matrice change, `input_sha256` ne correspond plus et le dérivé est déclaré périmé (C-DERIVED-STALE).
- **Avertissement** : les projections par axe **perdent la structure conjointe**. Au folio 377, la zone optimale est en L : « hydrique X…hh » et « trophique AA…a » ne veulent **pas** dire que toutes les combinaisons sont optimales. Tout raisonnement fin doit utiliser la **matrice** ou les **enveloppes de cellules**, pas les projections.
- Une éventuelle « amplitude écologique » (nombre de cellules, étendue par axe) sera un dérivé de même nature, défini en 5D-B0c.

---

## K. Caractère indicateur

On utilise un **type distinct** d'assertion : `kind = INDICATOR`, `variable = indicator_character`.

- On conserve : valeur source courte (par ex. « acidiphile mésohygrophile »), normalisation éventuelle (vocabulaire à définir en B0c), territoire, provenance, confiance, statut de revue.
- **Une indication n'est jamais** un diagnostic de station, une règle de gestion ou une prescription sylvicole. Le folio 27 rappelle d'ailleurs que les groupes généraux sont une synthèse théorique, à remplacer par les groupes écosociologiques régionaux là où un catalogue existe.

---

## L. Groupes indicateurs

On prépare deux enregistrements :

- **`indicator_group`** : `group_id`, `label_as_written`, `group_kind` (`GENERAL_SOURCE_GROUP` — par exemple les 15 groupes de la Fig. 4 —, `REGIONAL_ECOSOCIOLOGICAL_GROUP`, `STATION_CATALOG_GROUP`, `OTHER`), `version`, `method_id`, `territory`, `provenance`, `rights`.
- **`indicator_group_membership`** : `group_id` + `member_ref` (fiche source, nom tel qu'écrit, ou rattachement canonique) + `provenance`.

Un taxon peut appartenir à **plusieurs groupes**, selon la source, le territoire, la méthode et la version. **Aucun groupe universel n'est imposé.** Rien n'est créé dans ce lot.

---

## M. Biotopes

- Une assertion `kind = BIOTOPE` (variable `biotope`) contient la chaîne source courte et, plus tard, un **biotope normalisé** issu d'un vocabulaire projet (`normalized_value` + `normalization`).
- Biotope ≠ formation végétale ≠ phytosociologie ≠ station ≠ habitat réglementaire. Chacun a son `kind`. **Aucun passage automatique** de l'un à l'autre.

## N. Formations végétales

- Une assertion `kind = VEGETATION_FORMATION` conserve la chaîne source (par ex. « hêtraies-sapinières acides »).
- La normalisation est possible plus tard, **jamais forcée**. Ce n'est ni une station du catalogue, ni un peuplement, ni un habitat Natura 2000.

## O. Phytosociologie

- Une assertion `kind = PHYTOSOCIOLOGY` porte `syntaxon_as_written` (graphie conservée, par ex. « Aceri-fagion »). Les compagnons « souvent avec » vont dans `related_source_taxa[]`, sans rattachement.
- **Pas de déduction automatique** du rang (classe, ordre, alliance, sous-alliance) ni d'un code d'habitat. Un futur référentiel syntaxonomique se branchera par un enregistrement de rattachement, sur le modèle de `canonical_match`.

## P. Distribution

- Assertions `kind = DISTRIBUTION` : mention géographique source, fréquence ou rareté (si utile), **altitude** (`range`, `{min,max,unit}` seulement si elle est donnée explicitement), étages, chorologie, territoires cités (`territory`).
- Exemple pilote, folio 95 : « de 600 à 1 800 m » → `{min: 600, max: 1800, unit: "m"}`, avec la provenance de normalisation.
- **Les cartes originales ne sont pas intégrées. Aucune vectorisation.** On peut au plus noter, plus tard, `map_present` / `map_type` dans les métadonnées optionnelles.

## Q. Biologie

### Q.1 Données biologiques

Assertions `kind = BIOLOGY`, variables du registre :

- `biological_form` (type biologique de Raunkiær ou formes de bryophytes) ;
- `life_span`, `annuality`, `perenniality` ;
- `size_range` ;
- `phenology` ;
- `reproduction`, `pollination`, `dispersal` ;
- `dynamics`, `life_strategy`.

Les herbacées (thérophytes, géophytes, hémicryptophytes, annuelles, bisannuelles…) entrent **sans refonte** : ce sont des valeurs de `biological_form` ou de nouvelles variables du registre.

**Une valeur inconnue n'est pas une erreur** : `source_value = null`, `source_value_policy = NOT_APPLICABLE`, `evaluability = UNKNOWN`. Le schéma l'accepte (test négatif, section AC).

### Q.2 Données non prioritaires

Ces données sont `OPTIONAL_SOURCE_METADATA` :

- étymologie ;
- noms étrangers ;
- description morphologique détaillée ;
- usages médicinaux ou traditionnels ;
- histoire ;
- illustrations.

**Elles ne sont pas extraites par défaut.** Si une donnée de ce type a déjà été transcrite, on la garde avec `kind = OPTIONAL_SOURCE_METADATA` (ou `metadata_class` pour les noms). **Elle n'alimente pas l'`AppPlantProfile`.**

Les illustrations, cartes et scans ne sont jamais intégrés.

---

## R. Provenance

**Objet `provenance` obligatoire** sur chaque assertion, chaque grille, chaque normalisation et chaque rattachement :

| Champ | Oblig. | Note |
|---|---|---|
| `work_id` | ✔ | ouvrage |
| `file_sha256`, `file_page`, `printed_folio` | ✔ si la méthode est une lecture de document | imposé par le schéma pour VISUAL_READING, MANUAL_TRANSCRIPTION, OCR_CANDIDATE, AI_CANDIDATE |
| `section_as_written` | — | rubrique imprimée |
| `item_position` | — | n° d'item ou rang du tiret |
| `locator` | — | localisation libre complémentaire |
| `extraction_method` | ✔ | `VISUAL_READING` / `MANUAL_TRANSCRIPTION` / `OCR_CANDIDATE` / `AI_CANDIDATE` / `USER_PROVIDED` / `IMPORTED_REFERENCE` / `COMPUTED` |
| `extracted_by`, `extracted_at` | ✔ | agent (`ai:claude/5D-B0a`, ou humain) et horodatage |
| `data_nature` | ✔ | section V |
| `confidence` | ✔ | HIGH / MEDIUM / LOW |

`review_status`, `source_exclusive` et `rights` sont portés par l'assertion ou la fiche, à côté de la provenance.

**Règle** : une valeur sans provenance **ne peut pas** être présentée comme donnée du corpus. Le schéma la rejette. Une assertion peut recevoir **plusieurs provenances** par des assertions jumelles (section T).

---

## S. Droits et diffusion

**Analyse de la liste B0.** `rights_status` mélangeait trois dimensions :

| Valeur B0 | Dimension réelle |
|---|---|
| OPEN_SOURCE_CONFIRMED, PUBLIC_REUSE_CONFIRMED | **base juridique** de la réutilisation |
| INTERNAL_USE, RIGHTS_REVIEW_REQUIRED, DO_NOT_DISTRIBUTE | **décision de diffusion** |
| MULTI_SOURCE_CONFIRMED | **niveau de corroboration** |
| UNKNOWN | les trois |

Problème : une donnée peut être à la fois « confirmée par plusieurs sources » **et** « à revoir pour la diffusion ». Un champ unique force un choix et perd l'information.

**Séparation retenue** (objet `rights`) :

| Champ | Valeurs |
|---|---|
| `rights_basis` | `PROPRIETARY_PUBLICATION`, `OPEN_LICENSE`, `PUBLIC_REUSE_TERMS`, `PUBLIC_DOMAIN`, `USER_PROVIDED`, `PROJECT_ORIGINAL`, `UNKNOWN` |
| `distribution_status` | `DISTRIBUTABLE`, `INTERNAL_USE`, `RIGHTS_REVIEW_REQUIRED`, `DO_NOT_DISTRIBUTE`, `UNKNOWN` |
| `corroboration_status` | `SINGLE_SOURCE`, `MULTI_SOURCE_CONFIRMED`, `MULTI_SOURCE_CONFLICT`, `NOT_CHECKED`, `NOT_APPLICABLE` |
| `source_exclusive` | `{value, computed_at, basis}` (section T) |

**Garde-fous du schéma** :

- `PROPRIETARY_PUBLICATION` ou `UNKNOWN` ⇒ `distribution_status ≠ DISTRIBUTABLE` ;
- `source_exclusive = true` ⇒ `corroboration_status ∈ {SINGLE_SOURCE, NOT_CHECKED}`.

L'ancien `rights_status` reste **dérivable** pour affichage. Valeur par défaut pour les données de la *Flore forestière française* : `PROPRIETARY_PUBLICATION` / `RIGHTS_REVIEW_REQUIRED` / `SINGLE_SOURCE`, `source_exclusive = true`.

**Aucune de ces valeurs n'est une validation juridique.**

---

## T. Multi-sources et `source_exclusive`

- **Unité** : une assertion appartient à **une** source. Plusieurs sources pour un même taxon et une même variable donnent **plusieurs assertions**, chacune avec sa provenance et son territoire. Par exemple, sur un même taxon :
  - source A : optimum hydrique « f » ;
  - source B : « f/h » ;
  - source C : indication régionale.
- Le regroupement se fait plus tard via `canonical_match` (même taxon canonique) + `variable`. **Aucune valeur gagnante automatique.** Les divergences passent en `corroboration_status = MULTI_SOURCE_CONFLICT`, à soumettre à l'utilisateur.
- **`source_exclusive`** est une **valeur calculée** (avec `computed_at` et `basis`). Elle vaut `true` tant qu'aucune autre source **indépendante** n'établit la même information. Elle peut passer à `false` quand une source indépendante concorde. **Toutes les provenances restent conservées.** Le recalcul se fait à chaque ajout de source.

---

## U. Territoires

L'objet `territory` est porté par chaque assertion :

| Champ | Contenu |
|---|---|
| `source_territory_name` | chaîne telle qu'écrite (« Auvergne », « Vosges », « quart sud-est ») ou `null` si non précisé |
| `territory_kind` | `COUNTRY`, `REGION`, `DEPARTMENT`, `GRECO`, `SER`, `FOREST_REGION`, `MASSIF`, `NATURAL_SMALL_REGION`, `STATION_CATALOG`, `OTHER`, `UNKNOWN` |
| `mapping_status` | `NOT_MAPPED`, `CANDIDATE`, `MAPPED_REVIEWED`, `NOT_MAPPABLE` |
| `canonical_territory_id`, `mapping_provenance` | obligatoires dès que le territoire est rattaché |

- Le schéma **interdit** un territoire rattaché sans chaîne source.
- La chaîne source est **toujours conservée**, même sans correspondance canonique.
- Une donnée locale ne devient jamais nationale.
- Le rattachement à `ref.territory` (administratif) ou à un référentiel futur (GRECO / SER / massifs) relève de 5D-B0e.

---

## V. Statuts et confiance

Ce sont **quatre dimensions indépendantes, jamais fusionnées** :

| Dimension | Champ | Valeurs |
|---|---|---|
| Nature de donnée | `data_nature` | `OBSERVED_FROM_SOURCE` (lecture d'un élément non textuel, par ex. une teinte), `TRANSCRIBED` (texte recopié), `USER_PROVIDED`, `NORMALIZED`, `DERIVED` |
| Statut de revue | `review_status` | `UNREVIEWED`, `PENDING_REVIEW`, `REVIEWED`, `CONFLICT` |
| Évaluabilité | `evaluability` | `EVALUABLE`, `NON_EVALUABLE`, `UNKNOWN`, `AMBIGUOUS` |
| Confiance | `confidence` | `HIGH`, `MEDIUM`, `LOW` |

S'y ajoutent les passes de vérification (`AI_FIRST_PASS`, `AI_SECOND_PASS`, `HUMAN_PASS`) et `human_validation` (booléen).

Une `AI_SECOND_PASS` **n'est pas** une revue humaine : `review_status` reste `UNREVIEWED`.

---

## W. Format physique intermédiaire

| Critère | CSV | JSON | JSONL | YAML |
|---|---|---|---|---|
| Données imbriquées (synonymes, assertions, 48 cellules) | ✗ (plusieurs fichiers et jointures) | ✔ | ✔ | ✔ |
| Validation automatique | faible | ✔ JSON Schema | ✔ JSON Schema, ligne par ligne | ✔ via conversion |
| Traitement par lot et flux | ✔ | ✗ gros fichier unique | ✔ | ✗ lent |
| Diff et revue | ✔ | ✔ si indenté, un document par fichier | ~ (une ligne par fiche) | ✔ |
| Reprise après erreur | ✔ | ~ | ✔ (ligne fautive isolée) | ~ |
| Pièges de typage | — | faibles | faibles | élevés (dates, « no », indentation) |
| Import PostgreSQL futur | COPY | jsonb | jsonb, une ligne par enregistrement | conversion |

**Recommandation : enregistrements JSON validés par JSON Schema, en deux formes physiques équivalentes.**

1. **Forme de travail (référence)** : un fichier JSON indenté par fiche, clés triées. Par exemple `data/flore/sources/fff-t1/fiches/0095.json`, plus `reference/` pour l'ouvrage, les fichiers, les méthodes et le registre de variables, et `matches/<référentiel>-<version>/` pour les rattachements. Avantages : diff lisible, mise à jour d'un seul taxon, conflits localisés.
2. **Forme d'échange** : JSONL (un enregistrement par ligne), générée par concaténation. Elle sert à la validation par lot, au chargement en base (`jsonb`) et à l'archivage d'un état.

Les deux formes portent **exactement le même schéma** : un enregistrement = un objet `record_type`.

Le pilote est livré en JSONL (forme d'échange) parce qu'il est petit. La forme « un fichier par fiche » est recommandée **dès le début de l'extraction progressive**.

**Emplacement** :

- `data/flore/…`, hors git, pour toute donnée issue d'un ouvrage aux droits non établis ;
- `docs/step-5/flore/` pour le schéma uniquement.

**Version du format** : `schema_version = "5D-B0a/1"`. Une évolution incompatible change de version majeure et passe par une migration de fichiers documentée.

---

## X. Scalabilité

Mesures faites sur le pilote et sur 3 000 copies synthétiques **structurelles** du pilote (générées puis supprimées, jamais versées) :

| Mesure | Valeur |
|---|---|
| Taille moyenne d'une fiche (JSON compact, 48 cellules, quelques assertions) | ≈ 10 Ko |
| 300 fiches | ≈ 3 Mo |
| 1 000 fiches | ≈ 10 Mo |
| 1 500 fiches | ≈ 15 Mo |
| 3 000 fiches (mesuré) | **31 Mo**, validées en **36 s** (Python, un seul cœur, `jsonschema` 4.x) |

Évaluation :

- **Taille** : sans difficulté jusqu'à plusieurs milliers de fiches. En forme de travail, chaque fichier fait environ 10–20 Ko.
- **Validation** : linéaire et parallélisable par fichier. On peut ne valider que les fichiers modifiés.
- **Mise à jour d'un taxon** : un seul fichier touché. Révision tracée par `updated_at` / `supersedes_sheet_revision`.
- **Reprise après erreur** : une fiche invalide n'empêche pas le reste du lot.
- **Multi-sources** : ajout de fiches ou d'assertions, sans réécriture.
- **Nouvelles variables** : une ligne dans le registre.
- **Changement de référentiel taxonomique** : nouveau dossier `matches/<réf>-<version>/`, aucune fiche modifiée.

Le format est donc praticable pour 300, 1 000, 1 500 et plusieurs milliers de taxons.

---

## Y. `AppPlantProfile`

**Définition** : une **vue applicative dérivée**, recalculable, **pas une fiche documentaire**. Elle agrège, pour un **taxon canonique** (ou, à défaut, une fiche source) :

| Bloc | Contenu | Origine |
|---|---|---|
| Identité | `canonical_taxon`, nom français principal, famille, **grand groupe biologique** (bryophyte, ptéridophyte, gymnosperme, angiosperme ligneuse, angiosperme herbacée, autre, inconnu) | `canonical_match` + fiches sources |
| Écologie | enveloppes hydrique et trophique, matrice utile (enveloppes de cellules), lumière, hydromorphie, substrats, altitude | `grid_derivation` + assertions |
| Indication | caractères indicateurs, groupes écologiques (par source et territoire) | assertions INDICATOR + `indicator_group_membership` |
| Milieux | biotopes utiles | assertions BIOTOPE normalisées |
| Traçabilité | provenance résumée, nombre de sources, `confidence` agrégée, `distribution_status` le plus restrictif des entrées | assertions |

Règles :

- **Chaque valeur pointe vers ses assertions sources** (liste d'identifiants). Aucune valeur n'existe sans elles.
- Sources divergentes : le profil **expose la divergence**. Il ne tranche pas.
- Le même modèle sert pour un arbre, un arbuste, une fougère, une mousse ou une herbacée. **Aucun bloc n'est spécifique aux ligneux.**
- **Rôle « essence sylvicole »** : il n'est **pas** dans le profil flore. C'est un **lien optionnel** vers le référentiel des essences (`ref.species`), porté par une table de correspondance future. Un même taxon peut avoir les deux rôles, mais ils restent distincts.
- `AppPlantProfile` n'est ni créé ni calculé dans ce lot.

---

## Z. Compatibilité B1 / C / D2 / E

- **5D-B1 (relevés terrain)** :
  - le corpus de référence est **indépendant** de la propriété, de l'UG, de la visite, de la strate et du type de relevé ;
  - la future `FieldObservation` portera ces informations (propriété, version d'UG, visite, placette, strate, taxon observé tel que noté, cf. / aff., abondance, recouvrement, observateur…) et pointera vers le corpus via `canonical_match` ou un nom source ;
  - toutes les strates sont prévues (arbres, arbustes, herbacées, fougères, mousses) ;
  - les **herbacées** pourront constituer l'essentiel du cortège diagnostique.
- **5D-C (sol / station)** : les variables du registre (`soil_moisture`, `hydromorphy`, `humus`, `acidity`, `trophic_status`, `substrate`, `soil_texture`, `soil_depth`, `altitude`, `climate`…) et les codes d'axes de la Fig. 3 sont **comparables** aux observations pédologiques futures. Aucun moteur de comparaison n'est construit.
- **5D-D2 (peuplement / inventaire)** : **aucun lien** entre flore et inventaire dendrométrique. Les deux modules se rejoindront uniquement par la **même version d'UG** via les observations terrain.
- **5D-A / 5D-E (itinéraires, compatibilité)** : un profil écologique **ne devient jamais un itinéraire**. La chaîne reste : station × sol × flore × peuplement × essence × références × règles → compatibilité → scénarios → **décision du gestionnaire**. Une herbacée est un **indicateur** (acidité, eau, trophie, hydromorphie, fertilité, perturbation, milieu) ou un **membre du cortège**, jamais une essence de production. **Taxon de flore ≠ essence sylvicole.**

---

## AA. Échantillon pilote

**L'échantillon teste la structure sur les données disponibles. Il n'est PAS représentatif de la future flore herbacée.**

21 fiches. Grilles lues en **AI_FIRST_PASS** sur des aperçus de 1500 px, puis en **AI_SECOND_PASS** indépendante sur de nouveaux rendus des PDF originaux (2600 px, contraste rehaussé). Ces rendus ont été produits sur le poste de l'utilisateur, dans un dossier temporaire hors dépôt.

| Folio | Taxon (tel qu'imprimé, abrégé) | Groupe | Cas testés |
|---|---|---|---|
| 81 | *Anomodon attenuatus* | bryophyte | V1, V4 ; bloc décalé ; bande claire douteuse en XX ; indicateur, humus, forme biologique |
| 89 | *Bazzania trilobata* | **hépatique** | 2 synonymes ; grille simple |
| 95 | *Buxbaumia viridis* | bryophyte | protection (liste nationale, annexe II) ; **altitude normalisée** ; synonyme de rang variété |
| 99 | *Campyliadelphus chrysophyllus* | bryophyte | **2 teintes** ; famille rognée |
| 205 | *Sphagnum fimbriatum* | bryophyte | **section** dans l'en-tête de famille |
| 277 | *Equisetum arvense* | **prêle** | bord de bloc partiel |
| 283 | *Equisetum telmateia* subsp. *telmateia* | prêle | synonyme `auct.` ; **transparence du verso** |
| 285 | *Gymnocarpium dryopteris* | fougère | **3 synonymes** ; 2 teintes |
| 309 | *Pteridium aquilinum* | fougère | **zones disjointes** ; 2 teintes ; divergences |
| 311 | *Thelypteris palustris* | fougère | **page pivotée** |
| 377 | *Picea abies* … susbp. *abies* | **gymnosperme** | coquille imprimée ; **zone en L** |
| 403 | *Pseudotsuga menziesii* var. *menziesii* | gymnosperme | rang variété ; 2 synonymes |
| 481 | *Adenocarpus complicatus* | ligneux | 2 teintes ; qualificatifs vernaculaires « (c) / (p) » non documentés |
| 537 | *Cotoneaster integerrimus* s.l. | ligneux | **sensu lato** ; variante entre crochets ; 2 teintes |
| 555 | *Cytisus oromediterraneus* … et al. | ligneux | `auct.` ; synonyme de rang différent ; **valeurs difficiles** (12 UNCERTAIN, 3 divergences) |
| 579 | *Erica vagans* | ligneux | page pivotée ; 2 teintes sur toute la largeur |
| 673 | *Populus* ×*canadensis* | ligneux | **hybride** ; cellules à teintes mêlées |
| 691 | *Prunus avium* | ligneux | **capture très imparfaite** (perspective, cadrage partiel) : grille PARTIAL, 24 UNCERTAIN |
| 723 | *Quercus palustris* | ligneux | **doublon de capture** lié (2 prises concordantes) |
| 725 | *Quercus petraea* | ligneux | 2 synonymes ; 2 teintes (la zone claire couvre la majeure partie de la grille) |
| 769 | *Rosa canina* aggr. | ligneux | **agrégat** avec taxons inclus ; 2 teintes ; 5 divergences |

Bilan des 21 grilles (1 008 cellules) :

| Teinte | Cellules |
|---|---|
| WHITE | 640 |
| DARK | 193 |
| LIGHT | 68 |
| UNCERTAIN | 107 |

**12 cellules** sont en divergence entre les deux passes (folios 309, 555, 769). Toutes sont marquées UNCERTAIN.

La validation est concluante :

- **0 erreur de schéma** ;
- **0 violation** des contrôles complémentaires (références, complétude 8 × 6, variables déclarées, fraîcheur des dérivés).

Les assertions textuelles du pilote sont **volontairement limitées** à quelques valeurs courtes (indicateur, humus, forme biologique, altitude, mentions de protection). On ne reconstitue ni paragraphe, ni carte, ni illustration, ni page.

### AA.1 Problèmes rencontrés sur le pilote

1. **Décalage du grisé par rapport au quadrillage** (≈ 0,2–0,5 cellule) sur au moins 7 fiches. Conséquences :
   - beaucoup de cellules de bord sont UNCERTAIN ;
   - la règle de lecture « couverture 0,7 / 0,2 » est nécessaire ;
   - elle doit être validée par l'utilisateur ou par une relecture humaine.
2. **Anomalie du folio 283 résolue** : la « ligne supplémentaire » notée en B0 est la **grille du verso vue par transparence**. Ce n'est pas une ligne réelle (anomalie `SHOW_THROUGH_VERSO_GRID`).
3. **Folio 311** : grille à **une seule teinte**. La note B0 « 2 teintes ? » est infirmée.
4. **Folio 99** : la cellule `XX/X × b` passe de « foncé » (exemple indicatif de B0) à **UNCERTAIN** (couverture ≈ 0,5 aux deux passes). L'exemple B0 n'était qu'indicatif ; B0 n'est pas modifié.
5. **Folio 81** : une bande plus claire en haut du bloc pourrait être une seconde teinte ou un artefact d'impression. Elle est codée UNCERTAIN.
6. **Cellules à teintes mêlées** (673, 725 X) : codées UNCERTAIN, faute de teinte ≥ 0,7.
7. **Folio 691** : grille illisible en détail. `readability = PARTIAL`, aucune enveloppe exploitable. C'est le comportement attendu.
8. **Taxonomie** : genres abrégés dans les synonymes, « et al. », agrégat, hybride, rang différent, synonyme tronqué, coquille. Tout est absorbé **sans perte**, grâce à `name_as_written` et aux marqueurs.
9. **Qualificatifs « (c) » / « (p) »** : conservés en `qualifier_as_written`. Leur sens n'est pas documenté.
10. **Projection par axe trompeuse** pour les zones non rectangulaires (377) : avertissement en section J.

---

## AB. Robustesse pour les futures herbacées

**Test conceptuel, sans aucune donnée herbacée inventée.** Pour une future fiche herbacée, on vérifie pour chaque besoin s'il faut un changement de schéma :

| Besoin | Où il entre | Changement de schéma ? |
|---|---|---|
| taxon herbacé (espèce, sous-espèce, hybride, agrégat) | `taxon` + `parsed.rank` | non |
| type biologique (thérophyte, géophyte, hémicryptophyte…) | `BIOLOGY` / `biological_form` | non |
| annuelle, bisannuelle, vivace | `BIOLOGY` / `life_span` (registre) | non (1 ligne de registre) |
| phénologie | `BIOLOGY` / `phenology` | non (registre) |
| grille écologique Fig. 3 | `grid_observation` (même méthode) | non |
| autre écogramme (catalogue régional) | nouveau `grid_method` | non |
| caractère indicateur, nitrophilie, perturbation | `INDICATOR` / variables du registre | non |
| biotope (lisière, clairière, sol hydromorphe…) | `BIOTOPE` | non |
| formation végétale | `VEGETATION_FORMATION` | non |
| phytosociologie | `PHYTOSOCIOLOGY` + `syntaxon_as_written` | non |
| altitude | `DISTRIBUTION` / `altitude` (`range`) | non |
| plusieurs territoires | une assertion par territoire, `territory` | non |
| plusieurs sources | assertions et fiches multiples, `source_exclusive` recalculé | non |
| rubrique inconnue à ce jour | `UNCLASSIFIED` + revue, puis variable déclarée | non |
| valeur absente | `evaluability = UNKNOWN` | non |

**Résultat : aucune future herbacée envisageable ne demande de refonte structurelle.** Les ajouts passent par le **registre de variables** et, pour un autre écogramme, par un **nouveau `grid_method`**. Ce sont des **données**, pas des changements de schéma.

**Limite honnête** : le gabarit réel des fiches herbacées n'a pas été vu. Un écart de gabarit (une rubrique nouvelle, une grille différente) est **absorbable** par ces mécanismes, mais il devra être **constaté** sur les premières fiches herbacées fournies (section AE).

**Réponses explicites** :

- **Des centaines d'herbacées supplémentaires** : oui. Même structure, volume mesuré en X.
- **D'autres tomes** : oui. Un nouveau `source_work`, éventuellement avec `parent_work_id`, un nouveau préfixe de `sheet_id` et les méthodes de grille propres à ce tome.
- **D'autres flores** : oui. `source_work` + `grid_method` + variables, sans changement de schéma.
- **D'autres écogrammes** : oui. Un `grid_method` avec ses axes ; la complétude est contrôlée par rapport aux axes déclarés. Seule la méthode Fig. 3 a sa contrainte 8 × 6 inscrite dans le schéma ; une méthode très utilisée pourra recevoir la sienne par ajout.
- **D'autres variables écologiques** : oui, par le registre.
- **Plusieurs sources pour un même taxon** : oui. Assertions par source, regroupement par taxon canonique, pas de valeur gagnante.
- **Plusieurs territoires** : oui. Un `territory` par assertion, chaîne source toujours conservée.
- **Plusieurs versions TAXREF** : oui. `canonical_match` par version, fiches sources intactes.

---

## AC. Contrôles qualité

### AC.1 Contrôles par le schéma (JSON Schema draft-07)

| Contrôle | Résultat du test négatif |
|---|---|
| taxon source absent | détecté |
| provenance absente sur une assertion | détecté |
| folio absent pour une lecture de document | détecté |
| folio `null` sans statut | détecté |
| grille Fig. 3 ≠ 48 cellules | détecté |
| code de ligne invalide | détecté |
| code de colonne invalide | détecté |
| teinte invalide | détecté |
| normalisation incompatible (DARK → TOLERATED) | détecté |
| statut de diffusion absent | détecté |
| `source_exclusive = true` + MULTI_SOURCE_CONFIRMED | détecté |
| ouvrage propriétaire marqué DISTRIBUTABLE | détecté |
| valeur normalisée sans provenance de normalisation | détecté |
| territoire rattaché sans chaîne source | détecté |
| synonyme sans position ni chaîne (fusion non traçable) | détecté |
| taxon canonique `MATCHED` sans revue | détecté |
| type biologique inconnu (`UNKNOWN`) | **accepté**, comme voulu |
| rattachement `PENDING_REVIEW` sans identifiant | **accepté**, comme voulu |

### AC.2 Contrôles complémentaires (inter-enregistrements)

À outiller dans un lot ultérieur. Ils ont été exercés sur le pilote par un script de vérification temporaire de la session, **non versé au dépôt**.

| ID | Contrôle |
|---|---|
| C-REF-WORK / C-REF-FILE / C-REF-METHOD | les références `work_id`, `file_sha256` et `method_id` existent |
| C-GRID-COMPLETE | les cellules couvrent exactement le produit lignes × colonnes de la méthode, sans doublon |
| C-VAR-UNDECLARED | toute variable d'assertion est déclarée au registre |
| C-DERIVED-STALE | l'`input_sha256` du dérivé correspond à la matrice actuelle. **Test négatif concluant** : une cellule modifiée rend le dérivé périmé. |
| C-SYN-MERGE | aucun rattachement canonique ne regroupe deux fiches sans un `canonical_match` relu pour chacune |
| C-DUP-CAPTURE | une même page (ouvrage + folio) n'a qu'une fiche ; les autres prises vont dans `alternate_captures` |

**Résultat sur le pilote : 0 erreur de schéma, 0 violation.**

---

## AD. Décisions ouvertes

**Nécessaires maintenant (avant l'extraction progressive)** :

1. **Règle de lecture des grilles** : valider le seuil « couverture ≥ 0,7 teinté / ≤ 0,2 blanc / sinon UNCERTAIN », ou fixer d'autres seuils. Elle conditionne la proportion de cellules UNCERTAIN (≈ 11 % sur le pilote).
2. **Contrôle humain d'un échantillon de grilles** : l'utilisateur accepte-t-il de vérifier visuellement quelques grilles du pilote (par ex. 309, 555, 769, qui ont des divergences) pour calibrer la règle ?
3. **Emplacement du corpus de travail** : `data/flore/` hors git (proposé), ou un dépôt privé dédié et versionné.

**Non bloquantes pour B0a** (traitées plus tard) :

- version TAXREF (B0b) ;
- droits de diffusion définitifs ;
- pages manquantes ;
- légende documentaire des teintes ;
- totalité des herbacées ;
- vocabulaires normalisés (B0c) ;
- référentiel GRECO / SER / massifs (B0e).

---

## AE. Sous-lot suivant proposé

**Décision B0a** — « Le format proposé est-il suffisamment stable pour commencer l'extraction structurée progressive du corpus flore complet, y compris la future masse d'espèces herbacées non encore fournie ? »

**B — OUI SOUS CONDITIONS.**

- **Pour** :
  - le schéma absorbe tous les cas pilotes sans exception ;
  - les mécanismes d'extension (registre de variables, `grid_method`, `canonical_match` par version, assertions multi-sources, territoires) couvrent les besoins herbacés sans refonte ;
  - la volumétrie est vérifiée jusqu'à 3 000 fiches.
- **Conditions** :
  1. valider la règle de lecture des grilles (AD-1), idéalement après un contrôle humain de quelques grilles (AD-2) ;
  2. trancher l'emplacement du corpus de travail (AD-3) ;
  3. confronter le format aux **premières fiches herbacées** dès qu'elles sont fournies, avant d'en extraire en masse ;
  4. garder les assertions textuelles au strict nécessaire fonctionnel (`RIGHTS_REVIEW_REQUIRED`).

Pourquoi pas **A** : la règle de lecture n'est pas encore validée par un humain, et le gabarit herbacé n'a pas encore été observé.

Pourquoi pas **C** : aucune refonte n'apparaît nécessaire.

**Le format est conçu pour le corpus flore complet, y compris la future masse d'espèces herbacées non encore fournie.**

**Sous-lot recommandé ensuite : 5D-B0c — Méthodes écologiques / grilles.**

- Il valide la règle de lecture et la relecture humaine du pilote.
- Il formalise la Fig. 4 (15 groupes) en `indicator_group`.
- Il arrête les premiers vocabulaires normalisés (humus, lumière, hydromorphie, formes biologiques).
- C'est le préalable direct à l'extraction progressive.

**5D-B0b (taxonomie / TAXREF)** peut être conduit **en parallèle** : il ne bloque pas l'extraction des fiches sources, seulement leur rattachement canonique.

## AF. Clôture (2026-10-06)

Décisions de l'utilisateur prises à la clôture :

| Point ouvert (AD) | Décision |
|---|---|
| AD-1 — règle de lecture | **acceptée comme règle technique provisoire v1 du projet**, identifiant `grid-reading-rule:v1` (alias historique du pilote : `coverage-0.7-0.2`, non réécrit). Formalisée dans 5D-B0c (`5D_B0C_METHODES_ECOLOGIQUES.md`, section I). Ce n'est ni une règle de l'ouvrage, ni une règle botanique, ni une norme CNPF. |
| AD-2 — contrôle humain des grilles | **pas encore fait.** Les lectures restent AI_FIRST_PASS + AI_SECOND_PASS ; aucune n'est requalifiée HUMAN_PASS ; les cellules ambiguës (notamment folios 309, 555, 769) restent UNCERTAIN. |
| AD-3 — emplacement du corpus de travail | **`data/flore/`, hors git** pour toute donnée issue d'un document aux droits non établis. Arborescence cible documentée dans 5D-B0c (section W) ; aucun déplacement de fichier effectué. |

Restent conditionnels : le test sur 10 à 20 premières fiches herbacées réelles, et l'absence d'extraction massive tant que 5D-B0c et 5D-B0b ne sont pas stabilisés.

## 5D-B0a/1.1 — EXTENSIONS RÉTROCOMPATIBLES (2026-10-06)

Décisions de l'utilisateur : D1–D2 format 1.1 rétrocompatible, données 1.0 valides, les 21 fiches pilotes ne sont pas réécrites ; D3 extensions S1–S4 acceptées ; D4 S5 = problème d'outillage, aucune donnée métier modifiée ; D5 `grid-reading-rule:v1` reste la règle technique provisoire ; D6 folios et groupes ambigus restent UNCERTAIN.

### Stratégie de version

| Fichier | Rôle |
|---|---|
| `flore/5D_B0A_flora_source_record.schema.json` (`$id` `urn:foret:5d-b0a:flora-source-record:1`) | **gelé**, inchangé (même empreinte) ; valide les enregistrements 1.0 |
| `flore/5D_B0A_flora_source_record.v1_1.schema.json` (`$id` `urn:foret:5d-b0a:flora-source-record:1.1`) | **courant** ; accepte `schema_version` `5D-B0a/1` **et** `5D-B0a/1.1` |

- Compatibilité ascendante : tout enregistrement 1.0 valide sous v1 est valide sous v1.1 (pilote : 0 erreur sous les deux).
- Compatibilité descendante contrôlée : un enregistrement déclarant `5D-B0a/1` ne doit pas utiliser de champ 1.1 (contrôle `C11-VERSION-FEATURES`).
- Aucune migration de données : le pilote reste en 1.0, empreintes inchangées.

### S1 — Règle de lecture versionnée

- Nouveau type d'enregistrement `grid_reading_rule` (1.1 seulement) : `rule_id`, `rule_version`, `rule_status`, `shaded_if_coverage_gte`, `white_if_coverage_lte`, `otherwise`, `passes_disagree`, `created_at`, `provenance_type`, et en option `aliases`, `supersedes_rule_id`, `decided_by`, `notes`.
- Registre : `data/flore/reference/fff-t1/grid_reading_rules.jsonl` — `grid-reading-rule:v1`, version 1, `PROVISIONAL_ACCEPTED`, ≥ 0,70 grisé, ≤ 0,20 blanc, sinon UNCERTAIN, désaccord des passes → UNCERTAIN.
- Alias historique `coverage-0.7-0.2` reconnu ; les matrices du pilote ne sont pas réécrites.
- `grid_method.reading_rule` accepte en option `rule_version`, `rule_status`, `created_at`, `provenance_type`, `aliases`, `notes` ; `grid_observation` accepte `reading_rule_ref {rule_id, rule_version}`.

### S2 — Groupes indicateurs

- `indicator_group` gagne : `project_order`, `source_number` (chaîne ou null), `source_number_status` (`PRINTED` / `NOT_PRINTED` / `ILLEGIBLE`), `figure_ref`, `source_position {band, slot, reading_order_rule}`, `review_status`, `human_validation`, `label_reading`, `grids[]` (`grid_observation`).
- `NOT_PRINTED` ⇒ `source_number = null`. L'ordre 01–15 de la Fig. 4 est un **ordre du projet** (`project_order`), jamais un numéro de l'ouvrage.

### S3 — Géométrie source (optionnelle, complémentaire, non normative)

- Par cellule : `shade_coverage {DARK, LIGHT, WHITE}` dans [0, 1], somme ≤ 1 (contrôle `C11-COVERAGE-SUM`), `method`, `confidence`, `source_shape_ids`, `white_is_complement`.
- Par grille : `source_shapes[]` — `shape_id`, `shade_source`, `geometry_type` (`POLYGON`, `RECTANGLE`), `coordinates`, `coordinate_space = GRID_RECTIFIED` (Fig. 3 : x ∈ [0, 6], y ∈ [0, 8]), `confidence`, `extraction_method`, `provenance`.
- Pas de raster, pas de base64, pas de reproduction de page.
- La géométrie **ne convertit jamais** automatiquement une cellule. Toute dérivation future depuis la géométrie (`derived_from = SOURCE_SHAPES`) doit déclarer `algorithm_id`/version, `input_geometry_sha256` et la règle de lecture (`reading_rule_id`, `reading_rule_version`).
- Droits : `PROPRIETARY_PUBLICATION` / `RIGHTS_REVIEW_REQUIRED`.

### S4 — Historique de provenance des teintes

- `shade_meaning_provenance_history[]` (au moins une entrée si déclaré) : `provenance_type`, `status` (`CURRENT` / `CORROBORATING` / `SUPERSEDED` / `CONTRADICTED`), `source_ref` (obligatoire pour une source documentaire), `observed_at`, `note`.
- Le champ scalaire `shade_meaning_provenance` est conservé : il porte la valeur **courante** et doit égaler l'entrée `CURRENT` unique de l'historique (contrôles `C11-PROVENANCE-HISTORY-CURRENT`, `C11-PROVENANCE-SCALAR-MISMATCH`).

### S5 — `$id` et résolution des références

- Diagnostic (poste : Python 3.10.12, jsonschema 3.2.0) : le `$id` URN est conforme. `RefResolver` de jsonschema 3.x résout les `$ref` avec `urllib.parse.urljoin` ; le schéma `urn` n'étant pas déclaré relatif, `urljoin(<urn>, '#/definitions/id')` renvoie `'#/definitions/id'` sans base, d'où `RefResolutionError: unknown url type: ''`.
- Correction **dans l'outillage**, pas dans le schéma : `data/flore/validation/flora_schema_loader.py` (`validator_for`) enregistre explicitement le schéma sous son `$id` et sous la base vide dans le magasin du résolveur ; avec jsonschema ≥ 4.18, le validateur standard est utilisé.
- Le `$id` est conservé. L'ancien contournement (copie du schéma sans `$id`) est retiré du contrôle B0c.

### Extension `canonical_match` (pour 5D-B0b)

Champs optionnels : `taxonomy_reference_manifest_id`, `taxonomy_reference_file_sha256`, `taxonomy_reference_access`, `canonical_rank`, `rank_change_justification`, `query_keys[]`, `review_passes[]`, `blocking_reasons[]`, `supersedes_match_id`, `notes` ; méthodes `EXACT_NAME_NORMALIZED_TYPOGRAPHY` et `MANUAL_CANDIDATE`.

Nouvelles règles :

- `MATCHED` interdit un relecteur `ai:` et la méthode `FUZZY_CANDIDATE` ;
- `AMBIGUOUS` exige au moins deux candidats.

Voir `5D_B0B_TAXREF.md`.

**Amendement additif du 2026-10-07 (déblocage de 5D-B0b sur le vrai fichier TAXREF 18.0)** — ajouts optionnels, aucun champ retiré :

- `query_keys[].transforms`, `query_keys[].author_as_written` ;
- `canonical_reference_rank`, `canonical_reference_name`, `source_name_status_in_reference`, `author_check`, `synonym_checks[]` ;
- raisons de blocage `SYNONYM_CONFLICT`, `NO_AGGREGATE_CONCEPT_IN_REFERENCE`, `AUTHOR_MISMATCH`, `RANK_DIFFERS_IN_REFERENCE`, `SOURCE_NAME_IS_SYNONYM_IN_REFERENCE`, `CONCEPT_BROADER_THAN_REFERENCE`.

Revalidation après amendement : pilote 1.0 (0 erreur sous v1 et v1.1), Fig. 4 1.1, règle v1 ; tests 1.1 20/20.

### Différences 1 → 1.1

| Élément | 1.0 | 1.1 |
|---|---|---|
| `schema_version` | `5D-B0a/1` | `5D-B0a/1` ou `5D-B0a/1.1` |
| types d'enregistrement | 9 | 10 (+ `grid_reading_rule`) |
| règle de lecture | `rule_id` + seuils | + version, statut, date, provenance, alias |
| `indicator_group` | minimal | + ordre projet, numéro source, position, figure, revue, `grids[]` |
| cellule | `coverage_estimate` | + `shade_coverage` (optionnel) |
| grille | cellules | + `source_shapes[]`, `reading_rule_ref`, historique de provenance (optionnels) |
| dérivation | depuis les cellules | + `derived_from`, empreinte géométrique, règle (si géométrie) |
| `canonical_match` | statut, méthode, revue | + manifeste, accès, clés, passes, blocages, rang, remplacement |

### Tests 1.1

`data/flore/validation/5D_B0A11_checks.py` (résultat `5D_B0A11_checks_result.json`) — **20/20** :

- enregistrement 1.0 accepté ; enregistrement 1.1 accepté ; formes absentes acceptées ; polygone valide accepté ;
- coordonnées hors grille rejetées ; couverture < 0 et > 1 rejetées ; somme incohérente détectée ;
- historique valide accepté ; historique vide déclaré rejeté ;
- groupe avec `grid_observation` accepté ; numéro projet distinct du numéro source ;
- règle v1 complète ; alias ancien reconnu ; plus des variantes.

### Données

- Pilote B0a (fiches, dérivés, référence) : **non modifié**, empreintes identiques.
- Fig. 4 : `fig4_indicator_groups.v1_1.jsonl` (15 groupes 1.1, ordre projet 1–15, `NOT_PRINTED`, `UNREVIEWED`, `human_validation = false`).
  - Cellules identiques à B0c.
  - Formes source (rectangles, `GRID_RECTIFIED`) sur les groupes 06, 10, 11, 13 seulement.
  - Aucune cellule UNCERTAIN forcée.
  - Les fichiers Fig. 4 de B0c restent en place, inchangés.

**STOP — aucune implémentation dans ce lot.**
