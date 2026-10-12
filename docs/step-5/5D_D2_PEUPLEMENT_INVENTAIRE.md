# 5D-D2 — Peuplement et inventaire forestier (conception)

Date : 2026-10-07. Lot d'**audit et de conception** : aucune migration, table, colonne, trigger ou seed ; `packages/db` et Docker inchangés ; aucun moteur sylvicole, aucune recommandation, aucun programme.

Modèle machine-lisible : `docs/step-5/conception/5D_D2_stand_inventory_model.json`.

Tests conceptuels : `data/conception/5D_CD2_conceptual_checks.py` (hors git, enregistrements synthétiques).

## A. Statut

> **Statut : 5D-D2 — B — CONCEPTION STABLE SOUS CONDITIONS.**
>
> Ce qui est acquis :
>
> - mesures individuelles et comptages préservés (existants) ;
> - agrégats séparés et calculs versionnés (moteur 4C) ;
> - valeurs historiques conservées ;
> - temporalité et successions par D1b, NOT_COMPUTABLE supporté ;
> - diagnostic séparé de la recommandation.
>
> Ce qui retient en B :
>
> - les nouveaux objets d'observation de peuplement (état, composition, régénération, sanitaire, qualité, bois mort, arbres d'avenir, diagnostic) restent à créer ;
> - les vocabulaires de stade, structure et traitement sont à sourcer (D-9) ;
> - les décisions 4C sur classes, hauteurs et tarif sont ouvertes (D-10a à D-10f) ;
> - la grandeur mesurée (diamètre ou circonférence) est à déclarer (D-24) ;
> - le niveau cépée est à trancher (D-22).

## B. Objectifs

Représenter l'**état du peuplement**, l'**inventaire**, les **mesures**, les **calculs** et le **diagnostic** de peuplement, en s'arrêtant au diagnostic :

- 890 tiges/ha → MESURE / CALCUL ;
- « surdense » → DIAGNOSTIC ;
- « éclaircie souhaitable » → RECOMMANDATION (hors lot) ;
- « éclaircie prévue en 2028 » → DÉCISION / PROGRAMME (hors lot) ;
- « éclaircie réalisée le 15/02/2028 » → RÉALISATION (hors lot).

## C. Principes

- Nature de chaque valeur : OBSERVED, MEASURED, CALCULATED, ESTIMATED, DECLARED, IMPORTED_HISTORICAL. On ne les mélange jamais.
- État de chaque valeur : VALUE, ZERO_OBSERVED, NOT_MEASURED, UNKNOWN, NOT_COMPUTABLE, NOT_APPLICABLE. **0 ≠ inconnu ≠ non calculable ≠ non mesuré.**
- Brut immuable (P1), calcul versionné et reproductible (empreinte des entrées), hypothèse à statut (P2), aucun écrasement.
- On reprend l'audit 4B (`docs/step-4/ANALYSE_FICHE_INVENTAIRE.md`) et 5D-ARCH § 6 sans les refaire.

## D. D1b

- Tout état, métrique, observation et diagnostic se rattache à une **`management_unit_version`** (lecture à la date D1b), à une **`field_visit_revision`** s'il vient du terrain, et à une **`inventory_campaign`** pour l'inventaire.
- Placette → UG : `inv.assignment_group` / `assignment_target`. Les sujets sont plot, stratum ou field_visit ; la cible `management_unit_version` existe depuis 0020 ; `purpose` vaut observed_location ou analytic_projection. **Aucun second système d'affectation.**

## E. Audit `inv.*` (lecture seule)

| Table | Contenu | Recommandation |
|---|---|---|
| `inv.inventory_campaign` | propriété, code, protocole principal, période, pièce source, statut | **REUSE_EXISTING** |
| `inv.import_batch`, `inv.field_session` | lots d'import, sessions de terrain | **REUSE_EXISTING** |
| `inv.stratum` | strate telle qu'écrite, par campagne | **REUSE_EXISTING** |
| `inv.plot` + `inv.plot_revision` (+ `geom` point L93, 0011s) | identité stable, révisions immuables chaînées. Paramètres **saisis** : `area_entered_ha`, `radius_m_entered`, `slope_pct_entered`, `area_fraction_entered`. Position avec statut, source et méthode. Remarque telle qu'écrite | **REUSE_EXISTING** (les paramètres `_entered` sont DÉCLARÉS, pas MESURÉS) |
| `inv.species_label` + `species_label_interpretation` | libellé tel qu'écrit ; interprétation essence / état de tige à statut (candidate / confirmed / rejected), base, preuve | **REUSE_EXISTING** ; EXTEND_LATER vers le taxon canonique B0b |
| `inv.plot_column`, `inv.tally` | colonnes de fiche, comptages par classe et essence | **REUSE_EXISTING** (`inventory_count_class`) |
| `inv.tree_measurement` | mesure arbre par arbre : diamètre, hauteur, état et qualité tels qu'écrits, distance / azimut, variables additionnelles | **EXTEND_EXISTING** (circonférence, sanitaire, identité de l'arbre entre campagnes) |
| `inv.assignment_group` / `assignment_target` | rattachements incertains vers plusieurs niveaux, dont `management_unit_version` | **REUSE_EXISTING** |
| `inv.plot_calculation_decision` | exclusion / inclusion humaine d'une placette | **REUSE_EXISTING** |
| `inv.historical_value` | valeurs du classeur : formule, valeur en cache, drapeaux | **REUSE_EXISTING** (IMPORTED_HISTORICAL / HISTORICAL_CALCULATION) |
| `inv.import_finding` | constats d'import, gravité, statut, résolution | **REUSE_EXISTING** |
| `inv.computation_run` / `computation_result` | moteur versionné ; empreinte des entrées ; COMPUTED / NOT_COMPUTABLE + `reason_code` ; unité `ref.unit` ; `input_provenance` ; incertitude | **REUSE_EXISTING** (couche calculée de `stand_metric`) |
| `inv.result_validation`, vue `historical_comparison` | validation et comparaison avec l'historique | **REUSE_EXISTING** |
| `ref.inventory_protocol(_version)` | mode de mesure, échantillonnage (full_census, fixed_area_plot, concentric_plot, relascope, typological, custom, unknown), hauteurs, correction de pente, fraction, `documentation_status` documented / inferred / unknown | **REUSE_EXISTING** ; EXTEND_LATER (grandeur mesurée D-24, seuil minimal D-10c, facteur relascopique, transect) |
| `ref.dbh_class_scheme` / `dbh_class` / `dbh_class_convention` | classes et conventions validées | **REUSE_EXISTING** |
| `ref.hdom_definition`, `ref.estimator_definition`, `ref.volume_tariff(_version)` | définitions versionnées | **REUSE_EXISTING** |
| `ref.unit`, `ref.metric` | unités canoniques (cm, m, m², ha, m³, m²/ha, m³/ha, stems/ha, count, pct…) | **REUSE_EXISTING** |
| `core.declared_stand_description` / `declared_stand_value` | types et valeurs **déclarés** du PSG (page, extrait, qualificatif) | **REUSE_EXISTING** (DECLARED) |
| `core.attachment_link` | pièces jointes | **REUSE_EXISTING**, aucune table photo nouvelle |
| `ref.typology(_type)` | typologies versionnées | REUSE pour les types de peuplement sourcés |

Concepts absents :

- état de peuplement daté ;
- composition structurée ;
- régénération, sanitaire, qualité, stabilité, sous-étage, bois mort ;
- arbres d'avenir ;
- diagnostic de peuplement ;
- couche métier unifiée des métriques.

Risques de doublon :

- une table « photos » ;
- une table de métriques qui recopierait `computation_result` ;
- une seconde affectation ;
- une campagne multi-modules concurrente de la visite.

RLS (organisation / propriété via `inv.setup_property_table`), audit (`audit.capture`) et immuabilité (`inv.make_immutable`, `allow_only_supersede`) sont à reprendre pour tout nouvel objet.

## F. Campagne

`inventory_campaign` : **REUSE_EXISTING**.

- Plusieurs campagnes par propriété et par version d'UG (2026, 2031, 2036…). Une nouvelle campagne crée de nouvelles lignes et n'en modifie aucune.
- Le lien campagne ↔ visite passe par `assignment_group` (sujet `field_visit`), sans nouvelle clé.

## G. Méthode

`inventory_method` : **REUSE_EXISTING** (`ref.inventory_protocol_version`).

- Les modes et méthodes d'échantillonnage existants couvrent plein, placettes fixes, concentriques, relascope, typologique, autre et inconnu.
- À ajouter plus tard :
  - grandeur mesurée (diamètre / circonférence, D-24) ;
  - facteur relascopique et seuil de précomptage ;
  - transect ;
  - placettes permanentes ou temporaires (attribut de placette).
- Paramètres : surface, rayon, facteur, seuil, classes, protocole, unité, précision, opérateur, date.
- Une valeur sans méthode connue reste utilisable comme donnée historique, avec `documentation_status = unknown` (**METHOD_UNKNOWN**).

## H. Placettes

`inventory_plot` : **REUSE_EXISTING**. `inventory_sample_unit` : **MERGE** dans `inv.plot` / `plot_revision`.

- Rayon et surface **déclarés** (`*_entered`) ≠ mesurés, comme l'a constaté 4B (rayon 17,84 m écrit sur 4 feuilles seulement ; surfaces 0,12 / 0,11 / 0,105 d'origine inconnue).
- Position : statut unknown / measured / digitized, géométrie seulement si connue. Plusieurs placettes de l'audit n'ont pas de coordonnées.

## I. Mesures individuelles

`inventory_tree_measurement` : **EXTEND_EXISTING** (`inv.tree_measurement`).

- Existant : n° d'arbre, libellé d'essence (`species_label`), diamètre et hauteur de mesure, hauteur, état et qualité tels qu'écrits, distance / azimut, variables additionnelles, localisation source.
- À ajouter : circonférence (conversion = calcul), sanitaire, identité d'arbre suivie entre campagnes, lien `crop_tree_observation`.
- Les mesures individuelles sont **toujours conservées** (`C-INDIVIDUAL-PRESERVE`).

**Taxon ≠ essence** : on distingue `species_as_written` (libellé, jamais perdu), le taxon botanique canonique (B0b, facultatif) et l'essence forestière (`ref.species`, via `species_label_interpretation`).

## J. Comptages

`inventory_count_class` : **REUSE_EXISTING** (`inv.tally` + `plot_column` + `dbh_class_scheme` / `convention`).

- Le modèle accepte mesures arbre par arbre, comptages par classe, effectifs par essence et par état (`stem_state`), et le mode mixte (le protocole contrôle le mode).
- Une cellule vide ne vaut 0 que par décision de protocole (`ref.protocol_version_decision`).

## K. Composition

`stand_composition_entry` : **NEW_CONCEPT_REQUIRED**. Pour chaque essence :

- libellé tel qu'écrit, essence forestière, taxon canonique facultatif ;
- rôle (principale, secondaire, accompagnement, sous-étage) ;
- proportion, avec sa **base** (tiges, surface terrière, volume, couvert visuel, autre), son unité, sa méthode, sa source et sa confiance.

On ne compare jamais deux proportions de bases différentes (`C-PROPORTION-BASIS`).

## L. État de peuplement

`stand_state` : **NEW_CONCEPT_REQUIRED**. Description datée d'une version d'UG (ou d'une strate) :

- origine, traitement ;
- structure telle qu'écrite + normalisée : régulière, irrégulière, futaie, taillis, taillis-sous-futaie, mélange, autre, inconnue — vocabulaire sourcé (D-9) ;
- stade tel qu'écrit + normalisé : régénération, gaulis, perchis, jeune futaie, futaie, gros bois, autre. Un référentiel par source, sans référentiel unique imposé ;
- **âge** : statut KNOWN / ESTIMATED / RANGE / UNKNOWN, valeur ou intervalle, `age_source`, `age_method` ;
- hétérogénéité, trouées ;
- notes brutes ;
- provenance.

## M. Métriques

`stand_metric` : **EXTEND_EXISTING**. C'est une couche métier unifiée (vue ou API future) au-dessus de trois sources, **sans dupliquer le stockage** :

- `computation_result` (calculé) ;
- `historical_value` (historique) ;
- `declared_stand_value` (déclaré).

Codes : N_PER_HA, G_M2_HA, DG_CM, HDOM_M, VOLUME_M3_HA, TOTAL_VOLUME_M3, MEAN_DIAMETER, REGEN_DENSITY, DEADWOOD_VOLUME. Ils correspondent à `ref.metric` existant : `n_ha`, `g_ha`, `dg`, `hdom`, `v_ha`, `dm`, `share_n`, `share_g`…

Chaque valeur répond à six questions :

| Question | Où |
|---|---|
| Nature (source) | `value_source` |
| Unité | `ref.unit` explicite |
| État du calcul | COMPUTED / NOT_COMPUTABLE + raison |
| Méthode | `method_code` + version moteur, convention, Hdom, tarif |
| Entrées | `input_provenance`, empreinte `inputs_hash` (tiges, surfaces, placettes) |
| Confiance | incertitude (`standard_error`, intervalle) ou niveau HIGH / MEDIUM / LOW |

Exemple : « G = 24,6 m²/ha ». On saura s'il est calculé ou déclaré, à partir de quels comptages, sur quelle surface déclarée, avec quelle convention de classes, quel moteur et quelle version, à quelle date.

## N. Calculs

- Le moteur est **versionné et indépendant** (4C) : `computation_run` (version moteur, empreinte canonique des entrées, conventions, Hdom, tarifs).
- Les formules du classeur sont **HISTORICAL_CALCULATION** (`inv.historical_value.formula`, drapeaux) : **jamais** la méthode officielle future (par exemple le rayon augmenté du % de pente, relevé en 4B).

**Unités** : toute valeur porte une unité `ref.unit` ; aucune unité implicite ; une conversion est un calcul.

| Grandeur | Unité canonique |
|---|---|
| diamètre | cm |
| hauteur, rayon | m |
| surface | m², ha |
| volume | m³ (stère jamais converti sans source) |
| surface terrière / ha | m²/ha |
| volume / ha | m³/ha |
| densité | tiges/ha |
| effectif | count |
| proportion | pct / ratio |
| classes | schéma + convention |

## O. Qualité

`stand_quality_observation` : **NEW_CONCEPT_REQUIRED**.

- Portée : arbre, placette ou peuplement ; qualité telle qu'écrite ; échelle et source (classes A/B/C non définies par les guides, DA-13) ; défauts ; hauteur élaguée ; confiance.
- **Qualité ≠ sanitaire** : une tige saine peut être de mauvaise qualité.

## P. Sanitaire

`stand_health_observation` : **NEW_CONCEPT_REQUIRED**.

- Symptôme tel qu'écrit, agent (**nul s'il est inconnu, jamais inventé**), gravité, proportion, mortalité, vigueur, confiance, photo (`attachment_link`), source.
- Le diagnostic sanitaire est un `stand_diagnosis`.

## Q. Stabilité

**MERGE** dans une observation de peuplement typée (`kind = STABILITY`) : élancement (calculé H/D), exposition, chablis, déracinement, courbure, stabilité racinaire, autre.

STABLE / INSTABLE reste un diagnostic séparé.

## R. Régénération

`stand_regeneration_observation` : **NEW_CONCEPT_REQUIRED**.

- Essence telle qu'écrite ; origine (semis, rejet, plantation, inconnue) ; hauteur ou classe ; densité, unité et méthode ; répartition ; qualité ; dégâts (abroutissement) ; recouvrement estimé ; confiance.
- La référence CNPF « un semis au m² » exige une densité de semis (5D-ARCH § 6.2).

## S. Sous-étage

**MERGE** dans une observation de peuplement typée (`kind = UNDERSTOREY`). Le sous-étage du peuplement (structure) **≠** le relevé floristique B1 (cortège) : pas de fusion.

## T. Bois mort

`stand_deadwood_observation` : **NEW_CONCEPT_REQUIRED**, extensible.

- Sur pied ou au sol ; diamètre ou classe ; volume (CALCULÉ, avec méthode) ; nombre ; stade de décomposition et son échelle ; méthode.
- Seules la méthode et la position sont obligatoires.

## U. Arbres d'avenir

`crop_tree_observation` : **NEW_CONCEPT_REQUIRED**, en ajout seulement (append-only).

- Statuts : IDENTIFIED, CANDIDATE, SELECTED, REMOVED, HISTORICAL.
- Champs : date d'effet, motif, auteur, marquage.
- L'historique n'est jamais écrasé.

## V. Diagnostic

`stand_diagnosis` : **NEW_CONCEPT_REQUIRED**.

- Sujet : version d'UG, strate ou placette.
- Type, liste **provisoire et extensible** : OVERSTOCKED, UNDERSTOCKED, UNSTABLE, REGEN_INSUFFICIENT, REGEN_SUFFICIENT, POOR_QUALITY, SANITARY_ALERT, MATURE, UNBALANCED_STRUCTURE, OTHER.
- Preuves : métriques et observations avec leurs versions.
- Référence citée (5D-A), méthode et version.
- Statut : CANDIDATE / CONFIRMED / REJECTED / SUPERSEDED / NON_EVALUABLE.
- Confiance, auteur, date, `human_validation`.

**Diagnostic ≠ recommandation** (`C-DIAGNOSIS-NOT-RECOMMENDATION`) : D2 n'écrit ni THINNING_DESIRABLE ni THINNING_PLANNED. La logique de diagnostic, avec ses seuils sourcés, relève de **5D-D3** (5D-ARCH § 16).

## W. Temporalité

- `stand_state`, campagne, placette, mesure, métrique et diagnostic sont tous rattachés à une version d'UG (et à une révision de visite si besoin).
- Plusieurs visites et inventaires par version.
- Un nouvel inventaire ne modifie pas l'ancien ; un nouveau diagnostic supersède l'ancien sans le supprimer.
- L'accroissement est un calcul **inter-campagnes**, jamais tiré d'une seule campagne.

## X. Successions d'UG

- Après une subdivision, une fusion, une rectification ou une recomposition, les anciens inventaires **restent attachés à l'ancienne version** (`purpose = observed_location`).
- Une projection sur les nouvelles UG est un **rattachement distinct** (`purpose = analytic_projection`), décidé par un humain. Il n'est jamais automatique et ne réécrit jamais l'original (`C-NO-AUTO-REDISTRIBUTION`).

## Y. Pièces jointes

On réutilise `core.attachment` / `attachment_link`, à étendre plus tard aux nouveaux objets avec contrôle d'organisation. Aucune table photo.

## Z. Import historique

Stratégie future en couches, sans import maintenant :

1. **raw import** : cellule, empreinte du fichier, `import_batch` ;
2. **parsed measurement** : `tally` / `tree_measurement` ;
3. **calculated metric** : `computation_run` versionné ;
4. **historical declared value** : `historical_value`, `declared_stand_value` ;
5. **diagnosis** : `stand_diagnosis` ;
6. **PSG use** : citation.

Les remarques qualitatives restent en **texte brut source** (`remark_as_written`) ; une interprétation structurée s'ajoute **à côté**.

**Conservation des données historiques** :

- **2 702 tiges : OUI**. Ce sont des comptages par classe (753 cellules `tally`, 53 placettes), déjà représentables et importés en base de développement en 4B avec concordance 23/23. Ce ne sont pas des mesures individuelles.
- **1 989 valeurs historiques : OUI** (`inv.historical_value`, avec formules et drapeaux).

## AA. NON_COMPUTABLE

- Jamais 0 : `status = NOT_COMPUTABLE` + `reason_code` obligatoire (contrainte déjà en base).
- Raisons : MISSING_PLOT_AREA, MISSING_HEIGHT, MISSING_DIAMETER, UNKNOWN_METHOD, INSUFFICIENT_SAMPLE, AMBIGUOUS_SOURCE, plus celles du moteur (NO_ACTIVE_TARIFF, PLOT_AREA_UNDETERMINED, NO_CONFIRMED_SPECIES_INTERPRETATION, NO_USABLE_PLOT…).
- Cas Combes : Hdom et volume NOT_COMPUTABLE (aucune hauteur, aucun tarif) ; G et N calculables sous réserve de la convention de classes.

## AB. Provenance

Chaque valeur porte :

- nature, méthode et version ;
- source (cellule / page / visite) ;
- opérateur, date ;
- campagne, placette ou révision ;
- version d'UG ;
- confiance ;
- et pour un calcul : entrées et empreinte.

Les remarques gardent leur texte source ; les interprétations citent leur source.

## AC. Compatibilité C / B1 / E

- **5D-C** : jonction seulement par version d'UG, visite et contexte spatial. L'éclairement au sol et le couvert sont une observation partagée.
- **B1** : aucun lien direct flore ↔ arbre ; le sous-étage ≠ le relevé B1.
- **5D-E** : D2 expose densité, structure, composition, stade, capital, qualité, sanitaire, stabilité et régénération. D2 ne choisit aucun itinéraire.

## AD. Modèle conceptuel

```
inventory_campaign ─ field_session ─ stratum
        │
     plot ─ plot_revision (paramètres DÉCLARÉS, position) ──► assignment_group/target ──► management_unit_version (D1b)
        │                                                     (observed_location | analytic_projection humain)
  tally (classes) │ tree_measurement (arbre) ── crop_tree_observation (append-only)
        └────────────┬───────────┘
     computation_run / computation_result (COMPUTED | NOT_COMPUTABLE + raison, unité, entrées)
                     │                       historical_value (IMPORTED_HISTORICAL) · declared_stand_value (DECLARED)
                     └─────────────── stand_metric (vue métier unifiée) ──┐
 stand_state (version d'UG, date) ─ stand_composition_entry[]              │
 observations : régénération · sanitaire · qualité · stabilité · sous-étage · bois mort
                                   │                                      │
                              stand_diagnosis (preuves, référence, statut, humain) — s'arrête ici
```

| Objet | Décision |
|---|---|
| inventory_campaign | REUSE_EXISTING |
| inventory_method | REUSE_EXISTING (+ extensions) |
| inventory_sample_unit | MERGE (→ plot) |
| inventory_plot | REUSE_EXISTING |
| inventory_tree_measurement | EXTEND_EXISTING |
| inventory_count_class | REUSE_EXISTING |
| stand_state | NEW_CONCEPT_REQUIRED |
| stand_composition_entry | NEW_CONCEPT_REQUIRED |
| stand_metric | EXTEND_EXISTING (vue unifiée) |
| stand_regeneration_observation | NEW_CONCEPT_REQUIRED |
| stand_health_observation | NEW_CONCEPT_REQUIRED |
| stand_quality_observation | NEW_CONCEPT_REQUIRED |
| stand_deadwood_observation | NEW_CONCEPT_REQUIRED |
| crop_tree_observation | NEW_CONCEPT_REQUIRED |
| stand_diagnosis | NEW_CONCEPT_REQUIRED |
| stabilité, sous-étage | MERGE (observation de peuplement typée) |

**Contrôles** :

- `C-METRIC-SOURCE`, `C-CALC-INPUTS`, `C-ZERO-NOT-UNKNOWN`, `C-NON-COMPUTABLE-REASON` ;
- `C-INDIVIDUAL-PRESERVE`, `C-HISTORY-NO-OVERWRITE`, `C-MU-VERSION`, `C-NO-AUTO-REDISTRIBUTION` ;
- et en plus : `C-UNIT-EXPLICIT`, `C-DIAGNOSIS-NOT-RECOMMENDATION`, `C-SPECIES-LABEL-PRESERVED`, `C-PROPORTION-BASIS`, `C-NO-SIMULATED-HUMAN`.

**Scénarios conceptuels** (synthétiques) : **8/8 conformes**.

| Scénario | Résultat |
|---|---|
| D1 arbre par arbre | G calculé depuis 3 tiges et la placette |
| D2 comptage par classes | N calculé ; un zéro observé distinct de l'inconnu |
| D3 valeur historique sans méthode | IMPORTED_HISTORICAL, METHOD_UNKNOWN |
| D4 890 tiges/ha | OVERSTOCKED (CANDIDATE), sans recommandation |
| D5 UG subdivisée | rattachement d'origine conservé + projection humaine distincte |
| D6 nouvel inventaire 5 ans plus tard | nouvelles mesures, anciennes intactes |
| D7 G calculable, Hdom non calculable | NOT_COMPUTABLE / MISSING_HEIGHT |
| D8 essence source non rattachée (« BOULOT ») | libellé conservé, essence et taxon nuls |

**Tests négatifs D2 : 16/16** (sans nature, sans entrées, entrée inexistante, inconnu stocké en 0, NOT_COMPUTABLE sans raison, mesures individuelles perdues, campagne écrasante, mesure réécrite, état sans version d'UG, redistribution automatique, rattachement réécrit, unité implicite, diagnostic portant une recommandation, libellé perdu, proportion sans base, validation humaine simulée).

## AE. Décisions ouvertes

| Code | Décision |
|---|---|
| D-9 | vocabulaires de stade, structure, régime, traitement ; catégories de grosseur par source |
| D-10a à D-10f | convention de classes, hauteur de mesure du diamètre, seuil minimal, correction de pente, campagne de hauteurs et Hdom, tarif de cubage |
| D-22 | niveau cépée / souche |
| D-24 | grandeur mesurée et règle de conversion |
| DA-13 | échelle de qualité |
| D2-1 (nouvelle) | identifiant d'arbre suivi entre campagnes (placettes permanentes) |
| D2-2 (nouvelle) | forme de `stand_metric` : vue SQL ou couche applicative |
| D2-3 (nouvelle) | liste initiale des types de diagnostic et références de seuil (5D-D3) |

## AF. Sous-lots proposés

1. **5D-D2a** — observations de peuplement et d'unité : `stand_state`, composition, régénération, sanitaire, qualité, observation typée (stabilité, sous-étage), bois mort, arbres d'avenir. Premier sous-lot implémentable, puisqu'il dépend seulement de D1b et des vocabulaires « tel qu'écrit ».
2. **5D-D2b** — extensions inventaire : circonférence, seuil, relascope, identité d'arbre entre campagnes, couche `stand_metric`.
3. **5D-D3** — diagnostics de peuplement et sylvicole : après D2a, A3a et les décisions D-10.

**STOP — aucune migration, aucune implémentation SQL, ni B1 ni 5D-E.**

## AG. Suite (2026-10-11) — conception retenue pour 5D-D2b.1 « Protocole de mesure étendu »

Ajout daté ; les sections A à AF ci-dessus (conception initiale de D2) sont conservées telles quelles. Le sous-lot 2 de
§ AF a été découpé (D2b.0 cadrage, D2b.1 protocole de mesure ; D2b.2 relascope, D2b.3 pente, D2b.4 placettes permanentes,
D2b.5 `stand_metric` restent **non commencés**). Choix de conception retenus par l'autorisation d'implémentation de
François (2026-10-11) et mis en œuvre par les migrations 0034 / 0035 — détail : [`5D_D2B1_IMPLEMENTATION.md`](5D_D2B1_IMPLEMENTATION.md) :

- § I (mesures individuelles) : `inv.tree_measurement` reste **inchangée** ; la circonférence, l'instrument utilisé, le
  mode de lecture, le statut de hauteur et l'observation d'arbre limite vivent dans un **détail de mesure** complémentaire
  (`inv.tree_measurement_detail`, 0..1, immuable). Diamètre lu en cm : `dbh_cm` reste la valeur brute ; circonférence ou
  autre unité : valeur brute dans le détail, `dbh_cm` vide, marqueur de nature sans nombre dans `extra_variables` si la
  mesure n'a pas d'autre donnée (PC-06). La conversion d = c/π (π mathématique) est un **calcul** explicite, jamais une
  donnée.
- D-10b / D-10c / D-24 (§ AE) : hauteur nominale, seuil (valeur, grandeur, opérateur, population déterminable), règle
  d'arrondi et de mi-pas, grandeur mesurée, instruments prévus, règles d'arbre limite par sens, facteurs relascopiques et
  méthode de pente déclarative sont portés par un **profil de mesure** versionné, compagnon de la version de protocole
  (une version de protocole n'est jamais modifiée). Aucun défaut ; UNKNOWN réservé aux profils historiques.
- D-9 (catégories de grosseur par source) : référentiels de catégories versionnés, sourcés, à inclusivité par borne et
  statut de droits ; aucune catégorie universelle ; la catégorie est un résultat calculé, jamais saisie.
- Constats d'observation : table dédiée liée au détail (PC-10), `inv.import_finding` n'est pas réutilisée.
- Les décisions D-10a (convention de classes), D-10d (correction de pente appliquée), D-10e, D-10f, D-22, D2-1, D2-2 et
  D2-3 restent **ouvertes**. Statut : implémentation locale de D2b.1 terminée, **validation Docker non effectuée** ; le
  statut de référence reste `STATUS.md`, non modifié avant validation.

## AH. Suite (2026-10-12) — 5D-D2c « Inventaire au compas et cubage »

Ajout daté ; les sections précédentes sont conservées. Lot distinct de D2b (dont la numérotation est inchangée : D2b.2
relascope, D2b.3 pente, D2b.4 campagnes, D2b.5 métriques) : exploitation des relevés au compas (plein et placettes fixes)
et module de cubage indépendant, à catalogue versionné et choix explicite (décision D-10f toujours ouverte : aucun tarif
choisi ni chargé). Statut : implémentation locale, **non validé sous Docker**. Détail : [`5D_D2C_COMPAS_CUBAGE.md`](5D_D2C_COMPAS_CUBAGE.md).
