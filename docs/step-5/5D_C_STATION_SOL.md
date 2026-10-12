# 5D-C — Sol, pédologie et diagnostic stationnel (conception)

Date : 2026-10-07. Lot d'**audit et de conception** uniquement : aucune migration, table, colonne, trigger ou seed ; `packages/db` et Docker inchangés ; aucun moteur stationnel.

Modèle machine-lisible : `docs/step-5/conception/5D_C_station_soil_model.json`.

Tests conceptuels : `data/conception/5D_CD2_conceptual_checks.py` (hors git, enregistrements synthétiques en mémoire).

## A. Statut

> **Statut : 5D-C — B — CONCEPTION STABLE SOUS CONDITIONS.**
>
> Ce qui est acquis :
>
> - la séparation observation / interprétation / indice / candidat / diagnostic ;
> - l'ancrage sur D1b ;
> - `NON_EVALUABLE` et le contrôle du territoire du catalogue ;
> - la flore utilisée comme simple faisceau d'indices.
>
> Ce qui retient en B : des choix de référentiels encore ouverts (pédologique, humus, triangle de texture), aucun catalogue de stations obtenu, et un vocabulaire de fiche à décider (D-5, D-6, D-16 à D-19, D-21).

## B. Objectifs

Représenter, sans les confondre :

1. les **observations** de sol et de site ;
2. les **interprétations** pédologiques ;
3. les **indices** stationnels ;
4. les **candidats** station ;
5. le **diagnostic** stationnel.

Préparer le croisement 5D-E sans le faire. Le lot reprend et précise 5D-ARCH § 7 (sol) et § 9 (station), qui restent la matrice des variables de la fiche « RELEVÉ DES VARIABLES STATIONNELLES » et de l'aide au relevé pédologique.

## C. Principes

- Les niveaux restent séparés : OBSERVÉ, MESURÉ, ESTIMÉ, CALCULÉ, INTERPRÉTÉ, DIAGNOSTIQUÉ, DÉCLARÉ, DOCUMENTAIRE, GÉODONNÉE EXTERNE, IMPORTÉ. Aucune couche n'en écrase une autre.
- On réutilise les patrons du projet :
  - **P1** : brut immuable et révisions ;
  - **P2** : hypothèse à statut ;
  - **P3** : calcul versionné ;
  - **P4** : provenance documentaire ;
  - **P8** : fiche de relevé versionnée.
- Une correction crée une nouvelle révision. Un nouveau diagnostic supersède l'ancien sans le supprimer.
- Terrain ≠ carte pédologique ≠ ancienne description PSG : les trois coexistent avec leur nature.

## D. Rattachement D1b

- **Version d'UG obligatoire** (`management_unit_version_id`). C'est la version en vigueur à la date d'observation, lue par la lecture temporelle D1b (MATCH / NO_VERSION / NOT_EVALUABLE / CONFLICT). Aucune temporalité concurrente.
- **Donnée de terrain** : `core.field_visit` et `core.field_visit_revision`. On y trouve date, heure, observateur, n° de relevé, fiche, lieu et coordonnées telles qu'écrites, et le point L93 (`0020s`). Une observation de sol appartient à une révision de visite.
- **Donnée documentaire** : provenance B0e / 5B (`source_document`, `citation`), sans visite.
- **Rattachement incertain** d'un point à une UG : `inv.assignment_group` / `assignment_target`. Le sujet est `field_visit`, la cible `management_unit_version`, avec `purpose` `observed_location`. On ne crée pas de second système.
- **Photos et croquis** : `core.attachment_link`, déjà contrôlé pour `field_visit_revision`. Il faudra l'étendre aux nouveaux objets.

## E. Observations terrain

`soil_observation` (REQUIRED), enveloppe d'un point d'observation :

- type (fosse, sondage tarière, coupe, affleurement, autre), méthode, date, opérateur ;
- position (point de la visite ou point propre) et coordonnées telles qu'écrites ;
- profondeur totale observée, **motif d'arrêt** ;
- qualité de l'observation, confiance, représentativité ;
- notes, pièces jointes.

`site_topography_observation` (REQUIRED) : voir N.

## F. Profils de sol

`soil_profile` : **MERGE_WITH_OTHER** dans `soil_observation`. Le profil est la description verticale d'une observation ; un objet distinct dupliquerait l'enveloppe.

## G. Horizons

`soil_horizon` (REQUIRED), un par horizon **observé**. Champs :

- ordre ; code tel qu'écrit ; code normalisé avec son référentiel ;
- profondeur haut ; profondeur bas (nulle si non atteinte) ; épaisseur (calculée) ;
- couleur telle qu'écrite et système (Munsell si utilisé) ;
- texture observée et normalisée (H) ;
- structure ;
- éléments grossiers en % **estimé**, avec la planche citée ;
- humidité observée ;
- traits rédoxiques (% de taches estimé, profondeur d'apparition) ;
- enracinement, compacité ;
- test carbonates (M) ; pH seulement mesuré (L) ;
- notes, provenance.

**Aucun horizon n'est inventé** (contrôle `C-HORIZON-NOT-INVENTED`).

**Texture** :

- `texture_as_observed` ≠ `texture_normalized`. La classe normalisée n'a de sens qu'avec son triangle et sa version (D-19).
- `texture_method` : TACTILE / LABORATORY / DOCUMENTARY / OTHER.
- Aucune conversion automatique d'une appréciation tactile en granulométrie numérique.

**Profondeur** — cinq notions distinctes :

- profondeur observée ;
- profondeur limitante (avec la nature de la limite) ;
- profondeur exploitable par les racines (INTERPRÉTÉE) ;
- profondeur estimée (méthode) ;
- profondeur inconnue.

Un arrêt de tarière est un `stop_reason` (OBSTACLE_UNKNOWN, STONE, ROCK_CONFIRMED, WATER, TOOL_LIMIT, OTHER), **jamais** « roche-mère » sans confirmation.

## H. Mesures

`soil_measurement` (REQUIRED) : variable, valeur, unité, **méthode**, appareil ou laboratoire, milieu, date, précision, horizon ou observation de rattachement, provenance.

Une mesure sans méthode est refusée. La réserve utile est un **calcul** sourcé et versionné : la table par texture a une portée départementale (5D-ARCH § 7.2, D-6). Elle relève de `pedological_interpretation`.

## I. Hydromorphie

- **Éléments bruts** (saisis) : % de taches estimé, profondeur d'apparition, matrice réduite observée, concrétions, nappe observée et sa profondeur.
- **Classes synthétiques** (INTERPRÉTATION) : ABSENT_OBSERVED, TRACES_WEAK, TRACES_MODERATE, TRACES_STRONG, TEMPORARY_WATERLOGGING, PERSISTENT_WATERLOGGING, WATER_TABLE_OBSERVED, UNKNOWN.
- Elles ne sont produites **qu'avec une table de correspondance déclarée et versionnée**. Sans table, on ne saisit que les éléments bruts.

## J. Drainage

`drainage_status` est une **interprétation** (`pedological_interpretation`, kind DRAINAGE) :

- valeurs : EXCESSIVE, GOOD, MODERATE, IMPERFECT, POOR, VERY_POOR, NON_EVALUABLE ;
- elle exige méthode, critères utilisés (références aux observations) et confiance ;
- elle n'est jamais confondue avec l'hydromorphie observée.

Le « bilan des circulations latérales » (− / 0 / +) reste une **appréciation de terrain**, preuve possible du drainage (D-18).

## K. Humus

- `humus_as_observed` (horizons OL / OF / OH / A tels qu'observés, texte) ≠ `humus_normalized` (référentiel et version, D-6).
- La forme d'humus observée **n'est pas** la préférence d'une plante : le vocabulaire B0c `humus_form@1` décrit des préférences ; il n'est pas réutilisé comme observation de sol.

## L. pH

Seulement **MESURÉ** : valeur, méthode, appareil ou laboratoire, milieu (eau / KCl / CaCl₂ si connu), date, échelle, précision.

Jamais déduit d'une plante, d'une couleur ou d'une texture (`C-SOIL-PH-MEASURED`).

## M. Carbonates

- Positif seulement après **test** (HCl : réaction NONE / WEAK / STRONG / GENERALIZED) ou sur source fiable citée.
- `NOT_TESTED` est une valeur valide.
- Jamais déduit d'un taxon calcicole (`C-CARBONATE-EVIDENCE`).

## N. Topographie

`site_topography_observation` porte :

- altitude et méthode (GPS, carte, MNT, altimètre) ;
- pente en % et méthode. La pente au point est **distincte** de la pente de placette d'inventaire (`plot_revision.slope_pct_entered`) ;
- exposition (valeur en deg/gon, ou classe telle qu'écrite ; unité à décider, D-17) ;
- position topographique, vocabulaire **extensible** : PLATEAU, UPPER_SLOPE, MID_SLOPE, LOWER_SLOPE, VALLEY_BOTTOM, TERRACE, DEPRESSION, OTHER, UNKNOWN, et le terme de la fiche conservé ;
- géomorphologie × échelle (km / hm / dam, 5D-ARCH § 9.1) ;
- situation sur le versant, profil en long, position le long des courbes de niveau, confinement ;
- source et méthode.

Une valeur issue d'un MNT est une GÉODONNÉE EXTERNE, autre nature qu'une valeur de terrain.

## O. Géologie

Donnée distincte, issue du terrain, d'une carte géologique, d'un document ou d'une géodonnée.

Elle porte la valeur telle qu'écrite, la source, l'échelle et la confiance. La mention du PSG Combes (substratum granitique) reste DÉCLARÉE.

## P. Climat

**Lien conceptuel seulement** : variables futures (température, précipitations, déficit hydrique, gel, continentalité), en GÉODONNÉE EXTERNE sourcée et datée. Aucun moteur climatique.

## Q. Flore indicatrice

La flore est un **faisceau d'indices**, jamais un déterminant seul :

- relevés B1 futurs (taxons observés, abondance, recouvrement, strates) ;
- profils écologiques B0d avec leurs sources et territoires ;
- groupes écologiques.

Règle **une plante seule ≠ station** (`C-NO-SINGLE-PLANT-STATION`). Un diagnostic DETERMINED ou PROBABLE fondé uniquement sur la flore, avec un seul taxon, est refusé.

Une préférence de taxon (B0c / B0d) n'est jamais une observation pédologique : aucune inférence stationnelle n'est faite dans ce lot.

## R. Catalogues de stations

`station_catalog` : **MERGE_WITH_OTHER**.

- Le catalogue est une source versionnée : `source_work` B0e (`source_type = STATION_CATALOG`), et côté base `corpus.source_document` (`document_type = catalogue_stations`) avec `corpus.document_territory` pour son territoire d'application, sa méthode et ses droits.
- `station_catalog_unit` (REQUIRED) porte l'unité stationnelle sourcée. Il peut s'appuyer sur `corpus.term` (`term_kind = station`, qui exige déjà un catalogue) ; il faudra l'étendre pour des critères structurés.
- Aucun catalogue n'est obtenu (SRGS BFC annexe 7, catalogues 2004 et 2021 hors corpus : D-5) : **BLOCKED_SOURCE** pour le contenu, pas pour la conception.

## S. Candidats station

`station_candidate` (REQUIRED) porte :

- catalogue et version ;
- `territory_check` (IN_TERRITORY / OUT_OF_TERRITORY_WARNING / UNKNOWN) ;
- unité de station, libellé ;
- score facultatif, avec méthode déclarée ;
- confiance ;
- `criteria_met[]`, `criteria_not_met[]`, `criteria_missing[]`, `conflicts[]` ;
- `evidence_ids[]`, provenance.

Un candidat n'est pas un diagnostic.

`station_evidence` (REQUIRED) est un lien typé vers une observation, une mesure, la topographie, un relevé floristique, un profil B0d, le climat ou la géologie. Rôle : SUPPORTS / CONTRADICTS / NEUTRAL ; critère visé ; poids **déclaré** facultatif, jamais implicite.

## T. Diagnostic stationnel

`station_diagnosis` (REQUIRED) porte :

- version d'UG ; révision de visite si terrain ;
- catalogue ou méthode et version ;
- candidat retenu (facultatif) ; alternatives ;
- statut, confiance, raison ;
- preuves ;
- `decided_by`, `decided_at`, `human_validation` ;
- provenance, portée de représentativité.

`station_diagnosis_revision` : **MERGE_WITH_OTHER**, par le patron « supersede » (nouvel enregistrement, `superseded_at`).

Statuts : **DETERMINED**, **PROBABLE**, **AMBIGUOUS**, **NON_EVALUABLE**, **NOT_ASSESSED**. Un diagnostic DETERMINED en présence d'une preuve contradictoire est refusé. Aucune validation humaine n'est simulée.

## U. Confiance et évaluabilité

- La confiance (HIGH / MEDIUM / LOW) est portée par chaque objet ; aucune moyenne.
- **NON_EVALUABLE est un résultat normal** : il exige une raison (données insuffisantes, catalogue absent, hors territoire…).
- NOT_ASSESSED signifie « pas encore examiné ».

## V. Représentativité

`representativeness_status` : POINT_ONLY, LOCAL_PATCH, REPRESENTATIVE_OF_SUBUNIT, REPRESENTATIVE_OF_MU, UNKNOWN.

- Le statut est **déclaré et justifié** (auteur, motif), jamais déduit. Défaut : UNKNOWN ou POINT_ONLY.
- Un profil ne devient jamais automatiquement représentatif de l'UG.

## W. Subdivisions

- Des différences de station, de sol, d'hydromorphie ou de topographie peuvent produire un **SUBDIVISION_CANDIDATE**, qui est une recommandation.
- **Jamais de subdivision automatique** (`C-NO-AUTO-SUBDIVISION`). La subdivision est une succession D1b (`core.management_unit_succession`), décidée par un humain avec un motif (D-8).

## X. Provenance

Chaque objet porte :

- nature et méthode ;
- source (terrain, document, géodonnée) ;
- opérateur, date, confiance ;
- position ;
- visite et révision ;
- version d'UG ;
- fiche et version de fiche (P8) ;
- et pour une interprétation : critères, méthode et version.

## Y. Droits

On reprend les quatre dimensions B0e : `rights_basis`, `distribution_status`, `corroboration_status`, `source_exclusive`.

- Un catalogue de stations a ses propres droits par distribution.
- Les observations du propriétaire sont `PROJECT_ORIGINAL`.
- Aucune donnée personnelle identifiante du propriétaire n'est intégrée.

## Z. Compatibilité B1 / D2 / E

- **B1** : le relevé botanique est un objet distinct, rattaché à la même visite, et devient une preuve `FLORA_RELEVE`. B1 n'est pas créé.
- **D2** : éclairement au sol et couvert sont **une** observation partagée (5D-ARCH § 4). Pas d'autre lien direct.
- **5D-E** : la station fournit des faits sourcés ; l'aptitude essence × station reste hors lot.

## AA. Audit du schéma existant (lecture seule)

| Structure | Constat | Recommandation |
|---|---|---|
| `core.management_unit_version`, `management_unit_succession*` (0020) | versions datées, corrections, successions, immuabilité, RLS, audit | **REUSE** (ancrage obligatoire, subdivision) |
| `core.field_visit`, `field_visit_revision` (0020 / 0020s) | visite commune, révisions immuables, observateur, position L93 | **REUSE** (enveloppe des observations terrain) |
| `inv.assignment_group` / `assignment_target` (0011 + 0020) | sujet `field_visit`, cible `management_unit_version`, `purpose` observed_location / analytic_projection | **REUSE** ; ne pas créer d'autre affectation |
| `core.attachment` / `attachment_link` | contrôle d'organisation, déjà étendu à `field_visit_revision` | **REUSE**, EXTEND_LATER aux nouveaux objets |
| `corpus.source_document` (`catalogue_stations`), `document_territory`, `term` (station) | catalogue = document ; station = terme lié à un catalogue | **REUSE** conceptuel ; EXTEND_LATER (critères structurés) |
| `ref.territory` | administratif + SER ; GRECO absent | REUSE / EXTEND_LATER (B0e) |
| `ref.unit` | mm, cm, m, pct, slope_pct, deg, gon… | **REUSE** |
| sol, horizon, mesure de sol, topographie, station | **absents** | **NEW** (conception ici) |
| `ref.species` | essences | **DO_NOT_REUSE** pour un taxon de flore |
| B0c `humus_form@1` | préférence des plantes | **DO_NOT_REUSE** comme humus observé |

Risques :

- dupliquer la visite ou l'affectation ;
- confondre la pente de placette et la pente au point ;
- créer une hiérarchie territoriale unique.

Les contraintes RLS (organisation / propriété), l'audit (`audit.capture`) et l'immuabilité (`core.forbid_mutation`) doivent être appliqués aux futurs objets selon les patrons existants.

## AB. Modèle conceptuel proposé

```
field_visit ─ field_visit_revision (date, observateur, point) ──► management_unit_version (D1b, à la date)
                    │
       ┌────────────┼──────────────────────────┐
 soil_observation  site_topography_observation  (B1 relevé botanique — futur, même visite)
   ├─ soil_horizon[]        │
   └─ soil_measurement[]    │
          └──────┬──────────┘
        pedological_interpretation (hydromorphie, drainage, humus normalisé, profondeur exploitable, RU calculée)
                 │
           station_evidence[] ◄── profils B0d, climat, géologie (sources externes)
                 │
         station_candidate[] (catalogue = source_work STATION_CATALOG + station_catalog_unit)
                 │
         station_diagnosis (statut, alternatives, preuves, humain) ──► SUBDIVISION_CANDIDATE (jamais automatique)
```

Décisions par objet :

| Objet | Décision |
|---|---|
| soil_observation | REQUIRED |
| soil_profile | MERGE_WITH_OTHER (→ soil_observation) |
| soil_horizon | REQUIRED |
| soil_measurement | REQUIRED |
| site_topography_observation | REQUIRED |
| pedological_interpretation | REQUIRED |
| station_catalog | MERGE_WITH_OTHER (→ source_work / source_document) |
| station_catalog_unit | REQUIRED |
| station_candidate | REQUIRED |
| station_diagnosis | REQUIRED |
| station_diagnosis_revision | MERGE_WITH_OTHER (patron supersede) |
| station_evidence | REQUIRED |

Contrôles proposés (définis et testés conceptuellement) :

- `C-SOIL-PH-MEASURED`, `C-CARBONATE-EVIDENCE`, `C-STATION-TERRITORY`, `C-NO-SINGLE-PLANT-STATION` ;
- `C-DIAGNOSIS-EVIDENCE`, `C-NON-EVALUABLE`, `C-MU-VERSION`, `C-VISIT-REVISION` ;
- et en plus : `C-HORIZON-NOT-INVENTED`, `C-REPRESENTATIVENESS-DECLARED`, `C-NO-AUTO-SUBDIVISION`, `C-NO-SIMULATED-HUMAN`.

**Scénarios conceptuels** (synthétiques, en mémoire) : **5/5 conformes**.

| Scénario | Résultat |
|---|---|
| C1 profil complet | DETERMINED avec preuves sol, topographie et flore |
| C2 sol partiel (arrêt tarière OBSTACLE_UNKNOWN) + flore forte (5 taxons) | PROBABLE |
| C3 sol contradictoire avec la flore | AMBIGUOUS avec deux alternatives |
| C4 catalogue hors territoire | PROBABLE avec OUT_OF_TERRITORY_WARNING, confiance LOW |
| C5 données insuffisantes | NON_EVALUABLE avec raison |

Tests négatifs 5D-C : **16/16** (pH sans méthode ou déduit, carbonate sans test ou déduit d'une plante, hors territoire non signalé, plante seule, diagnostic sans preuve, DETERMINED contradictoire, NON_EVALUABLE sans raison, statut inconnu, sans version d'UG, sans révision de visite, horizon inventé, représentativité non justifiée, subdivision automatique, validation humaine simulée).

## AC. Décisions ouvertes

| Code | Décision |
|---|---|
| D-5 | catalogue(s) de stations de référence |
| D-6 | référentiel pédologique, d'humus et méthode de réserve utile |
| D-16 | système de coordonnées des « x= », « y= » de la fiche |
| D-17 | vocabulaire du confinement, unité de l'exposition |
| D-18 | nature du bilan des circulations latérales |
| D-19 | triangle de texture et version |
| D-20 | verrouillage des documents de terrain |
| D-21 | rubriques interprétatives de l'aide sol |
| C-1 (nouvelle) | table de correspondance des classes d'hydromorphie |
| C-2 (nouvelle) | vocabulaire de la position topographique (fiche ou référentiel) |
| C-3 (nouvelle) | règle de déclaration de la représentativité (qui, sur quel motif) |

## AD. Sous-lots recommandés

Alignés sur la roadmap 5D-ARCH § 16 :

1. **5D-C1** — observation du sol (observation, horizons, mesures, interprétations) : premier sous-lot implémentable. Il dépend de D1b (fait) et de D-6 / D-19 (référentiels, qui peuvent démarrer « tel qu'écrit »).
2. **5D-C2** — variables stationnelles et topographie de la fiche (P8), géodonnées externes avec provenance : D-16 à D-18.
3. **5D-C3** — catalogue, candidats et diagnostic stationnel : après C1, C2 et un catalogue (D-5). La flore B1 est une preuve **facultative**.

**STOP — aucune migration, aucune implémentation SQL, ni B1 ni 5D-E.**
