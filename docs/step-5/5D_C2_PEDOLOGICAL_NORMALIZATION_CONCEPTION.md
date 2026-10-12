# 5D-C2 — Normalisations et interprétations pédologiques : conception

Date : 2026-10-07. Phase : **audit et conception uniquement**. Aucune migration, aucun SQL, aucun changement de schéma, aucun test de base modifié.

## A. Statut

**5D-C2 — CONCEPTION DES NORMALISATIONS ET INTERPRÉTATIONS PÉDOLOGIQUES STABILISÉE SOUS CONDITIONS, NON VALIDÉE PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

- L'**architecture** est stable : séparation brut / normalisé / calculé / interprété, méthodes versionnées, provenance, NON_EVALUABLE, preuves, historique.
- Les **choix scientifiques** ne sont pas faits. Ce sont les conditions d'entrée en implémentation, et ils reviennent à l'utilisateur (§ AS, § AX) : D-6, D-19, D-33, hydromorphie, méthode RU, profondeur exploitable, vocabulaire topographique.
- Rien n'est implémenté.

## B. Objectif

Concevoir la couche qui transformera, progressivement et de façon traçable, les données C1 :
- **observées, mesurées, estimées, déclarées ou documentaires** ;
- en données **normalisées, calculées ou interprétées**.

Cette couche ne produit ni candidat ni diagnostic stationnel, ni recommandation d'essence, ni décision sylvicole.

Chaîne :

```
observation brute (C1, immuable)
  → normalisation éventuelle (vocabulaire versionné)
  → calcul éventuel (méthode versionnée, entrées figées)
  → interprétation pédologique (méthode ou jugement humain tracé)
  → preuves / critères, alternatives, critères manquants
  → résultat avec statut et confiance
  → (C3) diagnostic stationnel
```

## C. Périmètre

**Inclus (conception)** :
- normalisation des horizons, textures, structures, humus, topographie, géomorphologie, éclairement ;
- calculs : texture depuis granulométrie, conversion de pente, terre fine, réserve utile par horizon et par profil, profondeur exploitable ;
- interprétations : hydromorphie, drainage, carbonates, rattachement pédologique candidat, matériau parental ;
- stratégie CRS des anciennes fiches ;
- méthodes, versions et droits.

**Exclu** :
- toute implémentation ;
- C3 (catalogues, unités stationnelles, `station_candidate`, `station_diagnosis`) ;
- B1 (flore), D2b, 5D-E ;
- scores globaux ;
- recommandations d'essence.

## D. Dépendances

- 5D-C1 : validé pour le périmètre technique testé sous Docker, non validé pédologiquement ni juridiquement. Migrations `0022` / `0022s` **gelées**.
- 5D-D1b et 5D-D2a : gelés.
- Conception 5D-C : `5D_C_STATION_SOL.md`.
- Registre maître : `5D_ARCHITECTURE_METIER_FORESTIERE.md`.
- Décisions : **D-19 = triangle textural** ; **D-33 = référentiel humus**.
  - D-33 n'est pas encore dans le registre maître. Il est à y ajouter lors de sa prochaine révision.
  - Le registre maître n'est pas modifié par ce lot.

## E. État C1

C1 conserve :
- `core.soil_observation` : type, profondeur atteinte et motif d'arrêt, nappe, litière, humus et classification tels qu'écrits, représentativité déclarée, position, X/Y avec statut CRS ;
- `core.soil_horizon` : ordre, profondeurs, codes, couleur et Munsell, texture et méthode, structure, éléments grossiers avec nature et méthode, racines, compacité, humidité, activité biologique, carbonates avec preuve ;
- `core.soil_feature_observation` : indices bruts d'hydromorphie ;
- `core.soil_measurement` : MEASURED seulement — pH, granulométrie, matière organique, CaCO₃, densité apparente, profondeur de nappe, pénétrométrie ;
- `core.site_topography_observation` et `core.site_geomorphology_observation` : variables de la fiche stationnelle.

Les champs `*_normalized_code` + `*_vocabulary` de C1 n'acceptent qu'un format `code@version`, sans vocabulaire réel. **C2 ne les utilise pas pour écrire des normalisations** (§ AN).

## F. Principes brut / normalisé / calculé / interprété

| Nature | Définition | Exemple | Où |
|---|---|---|---|
| OBSERVED | constat de terrain tel qu'écrit | « limono-argileux », « taches rouille » | C1 |
| MEASURED | valeur instrumentale (terrain ou laboratoire) | pH eau 4,6 ; argile 22 % | C1 `soil_measurement` |
| ESTIMATED | estimation déclarée (planche, visuel) | éléments grossiers 15 % (planche) | C1 |
| DECLARED | déclaration humaine | représentativité, altitude déclarée | C1 |
| DOCUMENTARY | transcrit d'un document | ancien PSG | C1 (`DOCUMENT_TRANSCRIPTION`) |
| NORMALIZED | code d'un vocabulaire versionné attribué à une valeur source | `texture_normalized_from_field_description` | C2 |
| CALCULATED | résultat d'une méthode versionnée sur des entrées figées | RU d'horizon, pente en degrés | C2 |
| INTERPRETED | jugement selon méthode ou humain, avec preuves | classe d'hydromorphie, drainage | C2 |
| DIAGNOSED | conclusion stationnelle | — | C3, hors C2 |

**Décisions d'architecture prises** (sans portée scientifique, § 73 de la demande) :

1. aucune transformation n'écrit dans une table C1 ;
2. toute donnée dérivée cite sa ou ses sources C1, sa méthode et sa version ;
3. une entrée requise absente donne NON_EVALUABLE avec la liste des critères manquants ;
4. absent ≠ 0 ;
5. normalisation ≠ correction : la correction d'une transcription reste la supersession C1 ;
6. une méthode n'est utilisable que si elle est APPROVED_FOR_PROJECT par une décision humaine tracée ;
7. le remplacement de méthode crée de nouveaux résultats, et les anciens restent cités.

## G. Audit des données C1 disponibles

Légende :
- RAW = donnée brute disponible ;
- NORM = normalisation disponible ;
- METH = méthode disponible ;
- REF = référence requise ;
- USER = décision de l'utilisateur ;
- EXT = référence externe ;
- BLK = bloqué ;
- READY = prêt.

| Sujet | RAW | NORM | METH | REF | USER | EXT | BLK | READY |
|---|---|---|---|---|---|---|---|---|
| Codes d'horizon | oui | non | non | oui (D-6) | oui | oui | oui | non |
| Texture terrain | oui | non | non | oui (D-19) | oui | oui | oui | non |
| Granulométrie → classe | oui (mesures) | non | non | oui (D-19 + fractions) | oui | oui | oui | non |
| Éléments grossiers | oui (description, estimation, mesure) | — | non | oui (base volumique) | oui | — | partiel | non |
| Profondeurs | oui (atteinte, horizons, nappe) | — | non | oui | oui | — | oui (profondeur exploitable) | non |
| Hydromorphie | oui (indices) | non | non | oui | oui | oui | oui | non |
| Drainage | indirect (multi-preuves) | non | non | oui | oui | oui | oui | non |
| Carbonates | oui (tests, mesures) | non | non | partiel | oui (classes de réaction) | — | non | partiel |
| pH | oui (mesures) | non | non | partiel (classes descriptives) | oui | — | non | partiel |
| Niveau trophique | non (multi-dimension) | non | non | oui (C3) | oui | oui | oui | non |
| Réserve utile | entrées partielles | non | non | oui | oui | oui | oui | non |
| Densité apparente | oui (mesure, unité écrite) | non | non | oui (`ref.unit`) | oui | — | non | non |
| Matière organique | oui (mesure) | non | non | oui | oui | oui | non | non |
| Compaction | oui (tactile, pénétrométrie) | non | non | oui | oui | — | non | non |
| Enracinement | oui | non | non | oui | oui | — | non | non |
| Humus | oui (tel qu'écrit, litière) | non | non | oui (D-33) | oui | oui | oui | non |
| Position topographique | oui | non | non | oui | oui | — | oui | non |
| Pente | oui (valeur, unité, méthode) | — | conversion triviale | non | non | — | non | **oui (conversion)** |
| Exposition | oui (classe, azimut) | non | non | règle de normalisation | oui | — | non | non |
| Géomorphologie | oui (forme × échelle) | non | non | oui | oui | — | non | non |
| Confinement | oui (tel qu'écrit) | non | non | méthode inconnue | oui | oui | **oui** | non |
| Circulations latérales | oui (− / 0 / +) | non | non | légende inconnue | oui | oui | **oui** | non |
| Éclairement au sol | oui (4 classes) | non | non | partiel (classes de la fiche) | oui | — | non | partiel |
| Géologie / matériau parental | oui (source distinguée) | non | non | oui | oui | oui (cartes) | non | non |
| CRS des anciennes fiches | oui (X/Y écrits) | non | non | preuve par fiche | oui | — | **oui** | non |
| Représentativité | oui (déclarée) | — | aucune règle robuste | — | oui | — | — | maintenue humaine |

## H. Audit des décisions ouvertes

| Id | Sujet | Statut |
|---|---|---|
| D-5 | catalogues / guides de stations | OPEN → C3 |
| D-6 | référentiel pédologique et méthode RU (registre maître) | OPEN |
| D-16 | CRS des X/Y des fiches | OPEN |
| D-17 | confinement ; unité / représentation de l'exposition | OPEN |
| D-18 | bilan des circulations latérales | OPEN |
| **D-19** | **triangle textural** | OPEN |
| D-20 | verrouillage des documents de terrain fournis | OPEN |
| D-21 | rubriques interprétatives de l'aide sol | partiellement traité en C1 (litière, activité biologique en observation) ; reste OPEN pour l'interprétation |
| **D-33** | **référentiel humus** (à reporter au registre maître) | OPEN |
| C-1 | table / règles hydromorphie | OPEN |
| C-2 | vocabulaire topographique | OPEN |
| C-3 | règle de représentativité | OPEN |
| — | méthode texture → RU | OPEN |
| — | profondeur exploitable (définition, méthode) | OPEN |
| — | g/cm³ dans `ref.unit` | OPEN |

## I. D-6 — référentiel pédologique

| Candidat | Organisme | Version / année | Territoire | Statut | Droits | Remarques |
|---|---|---|---|---|---|---|
| **Référentiel pédologique 2008** (D. Baize, M.-C. Girard coord.) | AFES ; éditions Quæ | 3ᵉ édition, 2008 (publié en 2009) | France | référentiel français de pédologie ; aucune édition postérieure trouvée sur la page AFES consultée | ouvrage commercial ; reproduction collective interdite sans autorisation (mention de copyright) | horizons de référence, références et qualificatifs. Il contient en Annexe 1 une typologie des formes d'humus forestières. Rattachement partiel possible (références, qualificatifs) |
| WRB (World Reference Base, IUSS / FAO) | IUSS | **version non vérifiée dans ce lot** | international | classification internationale | à vérifier | utile comme correspondance internationale, pas comme base de saisie française |

- **Recommandation** : RECOMMENDED_CANDIDATE = Référentiel pédologique 2008 pour la normalisation des horizons et un rattachement pédologique **candidat** ; WRB facultatif en correspondance.
- **USER_DECISION_REQUIRED.**
- La classification reste distincte d'un catalogue de stations. Un type « tel qu'écrit » (`classification_as_written` en C1) reste toujours conservé.
- **Droits** : le contenu de l'ouvrage n'est pas reproductible. On ne stocke que des **codes** et des libellés courts, saisis à partir d'une source licitement détenue par l'utilisateur ; jamais les définitions.

## J. D-19 — triangle textural

**D-19 = TRIANGLE TEXTURAL** (confirmé, non renommé).

| Candidat | Classes | Limites granulométriques | Usage constaté | Source |
|---|---|---|---|---|
| **Triangle de l'Aisne (Jamagne, 1967)** | **16 classes** selon Richer de Forges et al. 2008 (initialement 14, modifié) ; **15 classes** selon le guide CNPF « Texturothèque » 2025. **Écart de décompte à éclaircir** (le tableau utilisateur montre 15 classes, la classe « Alo » étant subdivisée en deux lignes) | argiles < 2 µm, limons 2–50 µm, sables 50–2000 µm | forestiers français (CNPF Grand Est) ; classes de pédotransfert de Bruand et al. 2004 ; tableau RU du document utilisateur | Richer de Forges et al., *Étude et Gestion des Sols* 15(2), 2008 ; Gaudin, *Texturothèque* v1.2, CNPF Grand Est, 2025 |
| **GEPPA (1963)** | 17 classes | limite limons / sables à 50 µm | cartographie des sols, enseignement (fiche AFES « Texture », 2023) | Richer de Forges et al. 2008 ; Montagne, fiche AFES 2023 |
| USDA / FAO | 12 classes (USDA) | limite à 50 µm (USDA) | international | non retenu comme base française ; correspondance possible |

**Constats.**
- Une classe d'un triangle peut recouper jusqu'à 5 classes d'un autre (Richer de Forges et al. 2008). **Aucune conversion de classe entre triangles** n'est donc admise. Seule la granulométrie permet de recalculer une classe dans un autre triangle.
- Ces auteurs recommandent de toujours enregistrer le triangle de référence, la méthode granulométrique et les limites de fractions.

**Conception.**
- Trois niveaux, jamais fusionnés (§ M, § N).
- Le triangle est un **vocabulaire versionné**, enregistré avec chaque normalisation ou calcul.
- Les **frontières entre classes** sont une règle de la méthode : polygone et inclusion des bords définis par version. Un point exactement sur une frontière suit la règle déclarée et le résultat le signale (`ON_CLASS_BOUNDARY`).

**Recommandation** : RECOMMENDED_CANDIDATE = **triangle de l'Aisne**. Raisons : usage forestier, cohérence avec le tableau RU candidat et avec Bruand et al. 2004. GEPPA est admis comme vocabulaire alternatif. Le décompte 15 / 16 classes est à résoudre sur une source primaire. **USER_DECISION_REQUIRED.** Le triangle Jamagne / Aisne reste **REFERENCE_CANDIDATE** tant que l'utilisateur ne l'a pas approuvé.

## K. D-33 — référentiel humus

**D-33 = RÉFÉRENTIEL HUMUS** (confirmé ; à ajouter au registre maître).

| Candidat | Auteurs / organisme | Année | Classes | Statut | Droits |
|---|---|---|---|---|---|
| **Typologie des formes d'humus forestières**, Annexe 1 du Référentiel pédologique 2008 | AFES (Baize, Girard coord. ; contribution Jabiol) ; lignée Brêthes et al. 1992 « lancée dans le cadre du Référentiel pédologique » | 2008 | mull (eumull, mésomull, oligomull, dysmull), moder (hémimoder, dysmoder), mor, amphi ; formes hydromorphes | référence française officielle (Jabiol, Feller, Grève, *EGS* 12(2), 2005) | ouvrage commercial |
| **Humusica** (Zanella, Ponge, Jabiol et al.) | *Applied Soil Ecology*, 2018 (« Humusica 1, article 5 ») | 2018 | 5 systèmes d'humus terrestres (dont Mull, Moder, Mor, Amphi, Tangel), 3 à 4 formes par système, clé dichotomique | publication scientifique européenne | accès ouvert (version éditeur) |
| Proposition européenne (Jabiol, Zanella et al., Eurosoil 2004) | — | 2004 | précurseur | historique | — |
| Simplification de terrain mull / moder / mor (CNPF, Girot 2019) | CNPF | 2019 | 3 classes | support de formation | — |

**Recommandation.**
- RECOMMENDED_CANDIDATE = **typologie du Référentiel pédologique 2008**, la référence française.
- Un **niveau simplifié** (mull / moder / mor / amphi) est déclaré comme regroupement versionné de la typologie détaillée, et non comme référentiel concurrent.
- Humusica sert de correspondance européenne facultative.
- **USER_DECISION_REQUIRED.**

**Interdit** : réutiliser les préférences d'humus des espèces de la Flore forestière (B0c `humus_form@1`) comme référentiel d'observation.

**Compatibilité C1** : `humus_as_written` et `litter_as_written` existent. Les horizons OL / OF / OH sont décrits en texte. Une normalisation fine (épaisseurs OF / OH) n'est possible que si la source les donne. Sinon le résultat est NON_EVALUABLE au niveau détaillé, et seul le niveau simplifié est éventuellement possible.

## L. Horizons

Normalisation proposée (`soil_normalization`) :
- `source_value_as_written` (copie figée du code C1) ;
- `normalized_code`, `vocabulary_id` + `vocabulary_version` (D-6), `normalization_method` (HUMAN_ASSIGNMENT ou RULE_TABLE@version) ;
- `confidence`, auteur et date posés par la base.

La notation source n'est jamais supprimée. Un code non reconnu donne NON_EVALUABLE, sans « meilleur effort » silencieux.

## M. Texture terrain

Trois niveaux, jamais fusionnés :

- **A. `texture_as_written`** (C1).
- **B. `texture_normalized_from_field_description`** : classe du triangle D-19 attribuée à une texture **tactile**. Elle exige `texture_method = FIELD_TACTILE` et l'identifiant / version du triangle. Sa confiance est en général MEDIUM ou LOW (taux de réussite des experts de 50 à 60 % sur la classe exacte, d'après la Texturothèque CNPF).
- **C. `texture_calculated_from_granulometry`** (§ N).

Une divergence entre B et C n'est **pas** une erreur. Les deux sont conservées et l'écart est exposé (scénario C2-S03).

## N. Granulométrie

- Fractions françaises usuelles : argiles < 2 µm ; limons fins 2–20 µm ; limons grossiers 20–50 µm ; sables fins 50–200 µm ; sables grossiers 200–2000 µm.
- Le triangle n'utilise que les trois fractions argile / limon / sable.
- Base : **terre fine** (< 2 mm). Décarbonatation et destruction de la matière organique dépendent du protocole de laboratoire.

**Règles de calcul.**
- La somme argile + limon + sable doit valoir 100 % à une **tolérance** près. La tolérance est un paramètre de méthode ; 2 % est proposé, sous réserve de décision de l'utilisateur.
- Hors tolérance : NON_EVALUABLE (`GRANULO_SUM_OUT_OF_TOLERANCE`). Pas de renormalisation silencieuse.
- Un pourcentage d'argile n'est interprétable que si **la définition des fractions est connue**.

**C1_EXTENSION_CANDIDATE.** `soil_measurement` ne porte pas la définition des fractions, seulement `method_as_written`. C2 la portera dans une **déclaration de protocole granulométrique** attachée à la mesure (table C2), sans modifier C1.

## O. Éléments grossiers

| Nature | Origine C1 |
|---|---|
| OBSERVED_DESCRIPTION | `coarse_fragments_as_written` |
| VISUAL_ESTIMATE_PERCENT | `coarse_fragments_nature = ESTIMATED` (planche ou visuel) |
| MEASURED_PERCENT | `MEASURED` (tamisage) |
| LAB_RESULT | `LABORATORY` |
| CALCULATED_CORRECTION | C2 : fraction de terre fine = 1 − EG |

**Points méthodologiques à décider.**
- La planche « Charts for estimating proportions » donne un % de **surface** (`VISUAL_AREA`). L'assimiler à un % **volumique** est une **hypothèse** à déclarer dans la méthode RU ; elle n'est pas automatique.
- Rôle des éléments grossiers : volume de terre fine, RU, profondeur exploitable, enracinement. Aucune formule n'est active avant le choix de méthode.
- Les éléments grossiers absents rendent la RU NON_EVALUABLE (pas 0 %), sauf si la méthode en fait explicitement une entrée facultative.

## P. Profondeur

Profondeurs distinctes, jamais confondues :

| Notion | Nature | Source |
|---|---|---|
| `observed_depth` | OBSERVED | C1 `observed_depth_value` |
| `auger_reached_depth` | OBSERVED | idem si AUGER ; avec `stopping_reason` |
| `rooting_depth` | OBSERVED (horizon le plus profond avec racines) | horizons C1 |
| `usable_soil_depth` / `effective_depth` | INTERPRETED, méthode exigée | C2 |
| `bedrock_depth` | OBSERVED seulement si la roche est constatée et écrite | C1 (`ROCK` + texte) |
| `water_table_depth` | OBSERVED / MEASURED | C1 |
| `restriction_depth` | INTERPRETED (compaction, hydromorphie, roche…) | C2 |

- Une profondeur atteinte à la tarière **n'est pas** la profondeur exploitable.
- `effective_depth` est INTERPRETED et exige une méthode et sa version. Avec un arrêt sur STONE, TOOL_LIMIT ou UNKNOWN, le résultat est NON_EVALUABLE ou « ≥ X cm » (borne inférieure, `LOWER_BOUND`), jamais une valeur exacte.

## Q. Hydromorphie

**Candidats (C-1)** :
- **Classes d'hydromorphie du GEPPA (1981)**, reprises par l'**arrêté du 24 juin 2008** modifié le 1ᵉʳ octobre 2009 (délimitation des zones humides, France métropolitaine et Corse). Elles sont fondées sur la profondeur d'apparition des traits rédoxiques (avant 25 cm, avant 50 cm, se prolongeant ou s'intensifiant en profondeur) et réductiques (entre 80 et 120 cm, ou avant 50 cm), plus les histosols (classes H, VI c/d, V a–d, IV d).
- **Horizons g / G / H et références Rédoxisols / Réductisols** du Référentiel pédologique 2008.
- Description des traits (abondance, contraste) dans le *Guide pour la description des sols* (Baize, Jabiol, Quæ 2011, commercial).

**Analyse.**
- Les classes GEPPA ont des **seuils de profondeur sourcés**. Elles sont officielles par l'arrêté, mais leur finalité est **réglementaire** (zones humides) et non sylvicole.
- Elles exigent une observation jusqu'à 80–120 cm pour certaines classes.
- Un sondage arrêté avant donne NON_EVALUABLE ou une classe minimale (« au moins IV »), selon la règle de la version.

**Conception.**
- Entrées : indices C1 (type, présence, %, profondeur d'apparition), horizons, nappe, profondeur atteinte.
- Sortie : classe du vocabulaire choisi, avec preuves et critères manquants.
- **Aucune échelle faible / moyenne / forte** sans source.

**Recommandation** : RECOMMENDED_CANDIDATE = classes GEPPA 1981, telles que fixées par l'arrêté de 2008, en **interprétation** ; les horizons du Référentiel pédologique 2008 en normalisation. **USER_DECISION_REQUIRED**, en indiquant explicitement la finalité réglementaire d'origine.

## R. Drainage

- `drainage_as_written` est une donnée source. C1 n'a pas de colonne dédiée : on utilise le texte des remarques. C'est un **C1_EXTENSION_CANDIDATE** non bloquant.
- `drainage_interpreted` (interprétation multi-preuves) s'appuie sur la topographie, l'hydromorphie interprétée, la nappe, la texture, la profondeur, la géologie et les circulations latérales.
- Jamais déduit d'une seule variable sans méthode sourcée.
- Vocabulaire candidat de la conception 5D-C : EXCESSIVE … VERY_POOR, NON_EVALUABLE. Il est **à sourcer** ; aucune source vérifiée dans ce lot.
- Statut : OPEN, USER_DECISION_REQUIRED.

## S. Carbonates

- Normalisation de la réaction au test HCl (`carbonate_reaction_as_written` vers des classes) **seulement** avec un vocabulaire sourcé. Les classes NONE / WEAK / STRONG / GENERALIZED de la conception 5D-C sont **à sourcer** (par exemple dans le guide de description).
- Interprétation : profondeur d'apparition des carbonates (horizon positif le moins profond), avec NON_EVALUABLE si un horizon n'est pas testé (NOT_TESTED) au-dessus.
- Jamais déduit de la flore.

## T. pH

- Le pH mesuré reste une mesure C1.
- C2 peut normaliser le milieu et la méthode, et attribuer une **classe descriptive** (acide, neutre…) selon un vocabulaire sourcé et versionné. C'est une assertion séparée.
- Le pH eau n'est pas comparable au pH KCl : une classe se rapporte à un seul milieu.
- **pH ≠ niveau trophique.**

## U. Fertilité / niveau trophique

- Aucune valeur fertile / pauvre / riche n'est déduite du pH seul.
- Le niveau trophique combine plusieurs dimensions (pH, humus, carbonates, flore B1, catalogue). Il relève de **C3**.
- C2 fournit seulement les variables propres : pH normalisé, humus normalisé, carbonates interprétés.
- Statut : FUTURE_C3.

## V. Réserve utile

**Natures distinctes** : RU_MEASURED (rare : mesures de rétention), RU_CALCULATED (méthode versionnée), RU_ESTIMATED_FROM_REFERENCE (valeur tirée d'une table de référence), RU_DECLARED (document, PSG), UNKNOWN.

**Méthodes candidates (aucune activée)** :

| Méthode | Entrées | Unités | Domaine | Source | Droits |
|---|---|---|---|---|---|
| **Tableau Jamagne / Baize** (document utilisateur FallbackPDF) | classe de texture (triangle de l'Aisne) → u (mm/cm) ; Da tabulée | mm/cm | Aisne (moyennes départementales) ; CC mesurée à pF 2,5 | « d'après Jamagne et al. 1977, cité et corrigé par D. Baize 1988 » ; pied de page FIF-ENGREF, B. Jabiol 1990 | **UNKNOWN** ; REFERENCE_METHOD_CANDIDATE_FOR_C2 |
| **Classes de pédotransfert** (Bruand, Duval, Cousin 2004) | type d'horizon (A ; E, B, C), classe de texture (triangle de l'Aisne), densité apparente | θ en cm³/cm³ ; RU en mm/cm | France (base SOLHYDRO, sols non ou peu calcaires) | *Étude et Gestion des Sols* 11(3) : 323–332 | article scientifique ; reproduction des tables à vérifier |
| Al Majou et al. (pédotransfert, *EGS*) | — | — | — | identifié, **non étudié dans ce lot** | — |
| Formule simplifiée CNPF (support de formation) | épaisseur × coefficient u × (1 − %cailloux/100) | mm | pédagogique | Girot, CNPF 2019 | — |

**Formule conceptuelle (non implémentée)** :

```
RU_h (mm)    = e_h (cm) × u(classe_h, [Da_h], [type_h]) (mm/cm) × (1 − EG_h / 100)
RU_profil    = Σ RU_h sur les horizons compris dans effective_depth (horizon tronqué à effective_depth)
```

**Conditions** :
- e_h exige les deux profondeurs de l'horizon ;
- u exige une classe de texture du triangle **de la méthode** (D-19) ;
- EG_h exige une valeur, avec une hypothèse surface → volume déclarée ;
- effective_depth exige une méthode (§ P) ;
- toute entrée manquante → RU NON_EVALUABLE avec la liste des manques, ou RU « ≥ X » si seule la profondeur est une borne inférieure et que la méthode le permet.

**Prise en compte de la matière organique** : seulement si la méthode retenue l'exige (§ X).

**Recommandation** : RU = **USER_DECISION_REQUIRED**. Deux candidats sérieux et compatibles avec le triangle de l'Aisne : Bruand et al. 2004, plus général (France), et le tableau Jamagne / Baize, départemental. Le tableau utilisateur **reste candidat**, avec droits inconnus et non distribuable.

## W. Densité apparente

- MEASURED_BULK_DENSITY : C1 `soil_measurement`, BULK_DENSITY, unité `g/cm3` écrite.
- REFERENCE_BULK_DENSITY : valeur de table (Da du tableau Jamagne / Baize, sans unité imprimée, numériquement en g/cm³).
- ESTIMATED_BULK_DENSITY : par une fonction de pédotransfert, en calcul C2.
- Une valeur de table **n'est jamais** une mesure.

**`ref.unit` et g/cm³.**
- État : 21 unités, sans masse volumique. Le contrôle R56 attend exactement 21 unités.
- Conséquence d'une extension : R56 passerait à 22. C'est un changement **intentionnel** de la référence, à justifier et non à faire passer en silence.
- Compatibilité : les FK vers `ref.unit` restent valides.
- **Recommandation** : ajouter une unité de masse volumique (code par exemple `g_cm3`, nature `density`) dans la migration d'implémentation C2, avec mise à jour documentée de R56. Alternative : conserver `unit_as_written`.
- **USER_DECISION_REQUIRED**, non bloquante pour une méthode RU par classe de texture (u intègre déjà Da).

## X. Matière organique

- Elle intervient dans certaines fonctions de pédotransfert et dans les horizons A.
- Aucune relation n'est créée sans méthode sourcée.
- C2 lit la mesure ORGANIC_MATTER uniquement si la méthode retenue la déclare en entrée.

## Y. Compaction

`compaction_as_written` (tactile) ≠ MEASURED_PENETRATION_RESISTANCE (C1) ≠ INTERPRETED_COMPACTION (C2, méthode et seuils sourcés requis, aucun pour l'instant). Statut : OPEN.

## Z. Enracinement

- Normalisation éventuelle de la présence, de l'abondance (vocabulaire sourcé), de la profondeur d'enracinement observée, de la limitation et de l'obstacle (lié à `stopping_reason`), de la distribution.
- **Aucune conversion** en stabilité du peuplement (FUTURE_5D_E).

## AA. Topographie

- **Pente** : % ↔ degrés par conversion **calculée** `pct = 100 × tan(deg)` ; gon → degrés par × 0,9.
  - On conserve `source_value`, `source_unit`, `calculated_value` et `formula@version`.
  - Méthode triviale et non scientifiquement ambiguë : **prête**, sous réserve de l'architecture.
- **Position sur le versant** : la fiche (rupture de pente sup., 1/3 sup, 1/3 sup à 1/3 inf., 1/3 inf., rupture de pente inf.) fournit un **vocabulaire source**. Le vocabulaire cible (PLATEAU, UPPER_SLOPE, MID_SLOPE, LOWER_SLOPE, FOOTSLOPE, BOTTOM, TERRACE, RIDGE, DEPRESSION…) est **non figé** (C-2).
- **Profil en long et position le long des courbes de niveau** : vocabulaires sources de la fiche. Une normalisation n'est admise que via un vocabulaire versionné ; on conserve la classe source.
- **Recommandation C-2** : RECOMMENDED_CANDIDATE = un vocabulaire source « fiche relevé des variables stationnelles » version 1 (classes de la fiche, sans interprétation), plus un vocabulaire cible à décider avec C3 (compatibilité des guides). **USER_DECISION_REQUIRED.**

## AB. Géomorphologie

- Vocabulaire source : formes de la fiche (plateau, plaine, montagne, collines, zone plane, versant, vallée, dépression / cuvette, fond de vallon avec cours d'eau ou sec, dôme ou croupe, replat sur versant, autre, indéterminé).
- Échelles : dam, hm, km.
- Normalisation forme × échelle par vocabulaire versionné. Plusieurs formes par relevé sont conservées.

## AC. Exposition

- `aspect_as_written` (C1), `aspect_azimuth_measured` (C1 si relevé à la boussole), `aspect_azimuth_normalized` (C2).
- La normalisation classe → azimut (par exemple centre du secteur, SE vers 135°) n'est faite **que** par une règle versionnée qui conserve la classe et l'amplitude du secteur. Une classe à 8 secteurs n'a pas la précision d'un azimut mesuré.
- Unité et représentation (degrés ou grades, classes 8 ou 16 secteurs) : D-17, **USER_DECISION_REQUIRED**.

## AD. Confinement

- **Recherche effectuée** : la fiche n'indique ni auteur, ni organisme, ni légende. Les sources consultées (cours ENGREF d'autécologie, documents IFN et IGN, guide CNPF de diagnostic) **ne définissent pas** ce champ.
- Statut : **OPEN / NON_EVALUABLE**. On conserve `confinement_as_written` et aucune valeur dérivée.
- Il faudra identifier la méthode d'origine de la fiche (D-17, D-20).

## AE. Circulations latérales

- Les symboles − / 0 / + n'ont **pas de légende établie**, et la recherche n'a pas identifié la méthode d'origine.
- On conserve `lateral_flow_as_written` ; la normalisation reste **OPEN** (D-18).
- Lecture intuitive non adoptée : « + » = apport et « − » = départ, par exemple.

## AF. Géologie / matériau parental

On distingue :
- `geology_as_written` (C1, avec sa source : terrain, carte, document, géodonnée) ;
- `normalized_geological_unit` (unité d'une carte géologique citée, version et échelle) ;
- `parent_material_interpretation` (C2, interprétation multi-preuves : observation en fosse, carte, altération).

Une carte n'est pas une observation. La mention du PSG Combes (substrat granitique) reste DÉCLARÉE et documentaire.

## AG. CRS des anciennes fiches

Stratégie (aucune conversion par supposition) :

1. Enregistrer une **résolution de CRS** par fiche ou lot de fiches : CRS identifié (EPSG), **preuve** (mention sur la fiche, carte citée, cohérence vérifiée par un humain), auteur et date posés par la base.
2. La conversion se fait par un transformateur déclaré : bibliothèque, version, pipeline (par exemple chaîne PROJ) et grille éventuelle.
3. On conserve X/Y tels qu'écrits et le résultat en EPSG:2154 dans une table C2 de position dérivée. **C1 n'est pas réécrit.**
4. Contrôle de plausibilité : le point converti tombe-t-il dans la propriété ? Sinon, signalement sans rejet automatique.
5. Statut : D-16 OPEN ; NON_EVALUABLE par défaut.

Le champ « Carte » de la fiche peut aider à identifier le CRS. Ce n'est pas une preuve à lui seul.

## AH. Représentativité

- Aucune règle scientifique robuste n'a été identifiée pour passer automatiquement de POINT_ONLY à REPRESENTATIVE_OF_MU.
- La **déclaration humaine** (C1) reste la seule source.
- Une **analyse spatiale future** (nombre de sondages, dispersion, cohérence des classes) serait une assertion C2 séparée (`REPRESENTATIVENESS_SUPPORT`), jamais substituée à la déclaration.
- C-3 reste OPEN.

## AI. Incertitude

- Confiance qualitative : HIGH / MEDIUM / LOW / UNKNOWN.
- Statut du résultat : NORMALIZED, COMPUTED, INTERPRETED, NON_EVALUABLE ; pour les interprétations, POSSIBLE / PROBABLE / AMBIGUOUS / DETERMINED.
- Une méthode peut déclarer sa propre expression d'incertitude, par exemple les bornes haute et basse de Bruand et al. 2004.
- **Aucun score numérique universel**, aucune note globale.

## AJ. NON_EVALUABLE

- Toute dimension requise absente → `NON_EVALUABLE` + `missing_criteria[]` + `reason_code`. Jamais de valeur par défaut.
- Codes candidats : MISSING_INPUT, METHOD_NOT_APPROVED, OUT_OF_DOMAIN (par exemple sol calcaire hors base SOLHYDRO), SOURCE_NOT_NORMALIZABLE, INCONSISTENT_INPUTS (somme granulométrique), DEPTH_LOWER_BOUND_ONLY, CRS_UNKNOWN.

## AK. Versionnement des méthodes

`pedo_method` + `pedo_method_version` :
- identité et nature : `method_id`, `method_version`, `kind` (NORMALIZATION, CALCULATION, INTERPRETATION) ;
- contenu : `specification` (entrées requises et facultatives, unités, formule ou règle, paramètres, tolérances), `effective_from` ;
- source et domaine : `source_reference` (document, page), `territory_domain` ;
- droits : `rights_basis`, `license`, `distribution_status`, `corroboration_status`, `source_status` ;
- cycle de vie : `status` (CANDIDATE, REVIEWED, APPROVED_FOR_PROJECT, DEPRECATED, REPLACED, UNKNOWN) et `replaced_by`.

Pas de statut VALIDATED. APPROVED_FOR_PROJECT résulte d'une **décision humaine tracée** : auteur posé par la base, motif, comme dans D1b et D2a.

## AL. Provenance des résultats

Chaque résultat C2 conserve :
- les références C1 (observation **et lignée**, horizon, mesure, trait, topographie) ;
- une **copie figée des valeurs d'entrée** et leur empreinte ;
- la méthode et sa version, les paramètres ;
- la date, le moteur et sa version ;
- les hypothèses (par exemple surface → volume pour les éléments grossiers) ;
- les résultats intermédiaires (u, e, EG par horizon) ;
- l'auteur, si le jugement est humain.

Patron analogue à `inv.computation_run` / `computation_result` (4C), réutilisé conceptuellement.

## AM. Evidence / assertions

| Option | Avantage | Risque |
|---|---|---|
| Table générique `pedological_assertion` (sujet, attribut, valeur libre) | souplesse | **EAV incontrôlé** : types, unités et vocabulaires non vérifiables |
| Tables entièrement typées par sujet (une table par interprétation) | contrôles forts | multiplication des tables, preuves dupliquées |
| **Hybride recommandé** | contrôle et souplesse | — |

Composition de l'hybride :
- `pedological_interpretation` avec un `subject` fermé (CHECK) et une valeur qui est **un code de vocabulaire versionné** (FK), jamais du texte libre ;
- `pedological_evidence` typé (entité source dans une liste fermée, rôle SUPPORTS / CONTRADICTS / CONTEXT / MISSING, critère).

## AN. Architecture conceptuelle C2

```
ref.pedo_vocabulary ── ref.pedo_vocabulary_term            (référentiels : codes + libellés courts, versionnés, droits)
ref.pedo_method ── ref.pedo_method_version                   (spécification, statut, droits)
core.pedo_method_adoption                                    (décision humaine APPROVED_FOR_PROJECT par organisation)
                │
C1 (gelé) ──► core.soil_normalization                        (valeur source figée → code de vocabulaire)
          ──► core.soil_calculation_run ── core.soil_calculated_value   (COMPUTED / NON_EVALUABLE, entrées figées)
          ──► core.pedological_interpretation ── core.pedological_evidence
          ──► core.granulometry_protocol_declaration         (définition des fractions d'une mesure)
          ──► core.coordinate_crs_resolution ── core.derived_position   (D-16)
                │
            (C3) variables propres pour les catalogues / clés, sans unité stationnelle
```

**Règles** :
- tables dérivées dans `core` avec un préfixe dédié (`pedo_`, `soil_*` dérivées), pour bénéficier des contrôles transversaux R59 / R60 / SR04 ;
- référentiels sans organisation dans `ref`, lisibles par tous, non modifiables par l'application ;
- **aucune FK de C1 vers C2**, et aucune colonne C1 écrite par C2. Les champs `*_normalized_code` de C1 restent pour une normalisation saisie à la source par un humain. C2 ne les remplit pas, pour éviter deux vérités.

## AO. Tables candidates

| Table | Rôle | Clés et liens | Temporalité | Provenance | Versionnement | RLS | Correction | Exemple |
|---|---|---|---|---|---|---|---|---|
| `ref.pedo_vocabulary` | référentiel (triangle, humus, horizons, topographie…) | `code@version` unique | `effective_from` | source, page | version | lecture publique | nouvelle version | `aisne_texture@?` (CANDIDATE) |
| `ref.pedo_vocabulary_term` | codes et libellés courts | (vocabulaire, code) | — | — | via vocabulaire | publique | nouvelle version | `LmS` |
| `ref.pedo_method` / `_version` | méthode | `method_id@version` | `effective_from`, `replaced_by` | source, droits | oui | publique | nouvelle version | `ru_by_texture@1` |
| `core.pedo_method_adoption` | adoption pour le projet | (org, method_version) | date de décision | auteur posé par la base | supersession | organisation | supersession | adoption de Bruand 2004 |
| `core.soil_normalization` | valeur source → code | (entité C1 dans une liste fermée, id, attribut dans une liste fermée), vocabulaire | recorded_at | copie source, méthode, auteur | méthode / vocabulaire | org + propriété | supersession | horizon `A1 (tel qu'écrit)` → `A` |
| `core.soil_calculation_run` | exécution | method_version, moteur | run_at | entrées figées, empreinte | méthode | organisation | nouvelle exécution | RU du profil X |
| `core.soil_calculated_value` | valeur ou NON_EVALUABLE | run, entité C1, quantité (liste fermée) | — | intermédiaires, manques | — | organisation | nouvelle exécution | RU_h = 18,2 mm |
| `core.pedological_interpretation` | interprétation | sujet (liste fermée), code de vocabulaire, statut, confiance ; lignée C1 ; version d'UG | recorded_at | méthode ou jugement humain | méthode | organisation | supersession | hydromorphie GEPPA « IV » PROBABLE |
| `core.pedological_evidence` | preuves et manques | interprétation, entité C1, rôle, critère | — | — | — | organisation | avec l'interprétation | trait MOTTLES à 30 cm (SUPPORTS) |
| `core.granulometry_protocol_declaration` | définition des fractions | mesure C1 | — | laboratoire, document | — | organisation | supersession | « < 2 / 2–50 / 50–2000 µm, décarbonaté » |
| `core.coordinate_crs_resolution` + `core.derived_position` | CRS et position dérivée | fiche / observation, EPSG, preuve, transformateur | date | auteur posé par la base | transformateur et version | organisation | supersession | Lambert II étendu prouvé → L93 |

Pas de `station_*`, de `species_*` ni de score.

## AP. Compatibilité C1

Toutes les propositions fonctionnent avec C1 tel quel, en lecture seule. Extensions **souhaitables mais non réalisées** (`C1_EXTENSION_CANDIDATE`, aucune bloquante) :
1. définition des fractions granulométriques sur `soil_measurement` → couverte par une table C2 ;
2. `drainage_as_written` → texte des remarques en attendant ;
3. épaisseurs OL / OF / OH chiffrées pour l'humus détaillé → texte de `humus_as_written` en attendant ;
4. type d'horizon (A ; E, B, C) pour Bruand et al. 2004 → déductible du code normalisé (D-6).

## AQ. Compatibilité C3

Variables C2 nécessaires pour C3 :
- `normalized_texture` (terrain et laboratoire séparés) ;
- `interpreted_hydromorphy` ;
- `effective_depth` ;
- `humus_class` (détaillée et simplifiée) ;
- `normalized_topographic_position` ;
- `RU_calculated` ;
- `drainage_interpretation` ;
- `carbonate_depth` ;
- pH normalisé ;
- `pedological_candidate` ;
- `parent_material_interpretation`.

Aucune n'est une unité stationnelle.

**C3** :
- **5D-C3a** — inventaire / corpus **national** des guides et catalogues de stations forestières, visant à terme **la France entière** : CNPF, CRPF historiques, IGN, organismes régionaux, catalogues, guides simplifiés, guides de choix des essences, documents remplacés, versions régionales et locales, territoires de validité. **Recensement non fait maintenant.**
- **5D-C3b** — unités stationnelles et clés de détermination.

Les vocabulaires cibles C2 (topographie, humus simplifié, trophie) devront rester **projetables** vers les variables des guides. C'est l'une des raisons de garder le vocabulaire cible topographique ouvert. **Aucun guide n'a été importé.**

## AR. Matrice des référentiels

| decision_id | subject | candidate_reference | organization | version | year | territory | scientific_status | official_status | source_available | license_or_rights | variables_supported | compat_C1 | compat_C3 | advantages | limitations | missing_information | recommendation | decision_status |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| D-6 | référentiel pédologique | Référentiel pédologique | AFES / Quæ | 3ᵉ éd. | 2008 | France | référence scientifique nationale | usage officiel français | ouvrage (achat) | commercial, © | horizons, références, qualificatifs, humus (annexe) | oui (codes, as_written) | oui | référence française, horizons | commercial ; aucune édition plus récente trouvée | vérifier l'absence de révision | RECOMMENDED_CANDIDATE | USER_DECISION_REQUIRED |
| D-6 | correspondance internationale | WRB | IUSS / FAO | à vérifier | — | monde | international | — | à vérifier | à vérifier | groupes de sols | partielle | faible | comparabilité | non vérifié dans ce lot | version, droits | OPTIONAL | USER_DECISION_REQUIRED |
| D-19 | triangle textural | triangle de l'Aisne (Jamagne) | INRA (historique) ; usage CNPF | 1967 (modifié) | 1967 | France (forestiers) | scientifique | usage de fait | publications | publication ; reproduction du diagramme à vérifier | 15 ou 16 classes, A / L / S | oui | oui | usage forestier, Bruand 2004, tableau RU | décompte de classes à éclaircir | source primaire du diagramme | RECOMMENDED_CANDIDATE | USER_DECISION_REQUIRED |
| D-19 | triangle textural | GEPPA | GEPPA | 1963 | 1963 | France | scientifique | usage cartographie | publications | à vérifier | 17 classes | oui | partielle | cartographie des sols | moins usité en forêt | — | ALTERNATIVE | USER_DECISION_REQUIRED |
| D-33 | humus | typologie du RP 2008 (annexe 1) | AFES | 2008 | 2008 | France | scientifique | officielle française | ouvrage | commercial | mull / moder / mor / amphi et sous-formes | oui (as_written ; détail si épaisseurs) | oui | référence française | détail exigeant | épaisseurs OL / OF / OH | RECOMMENDED_CANDIDATE | USER_DECISION_REQUIRED |
| D-33 | humus | Humusica | Zanella et al., *Applied Soil Ecology* | article 5 | 2018 | Europe | scientifique | non officielle en France | accès ouvert | accès ouvert (licence exacte à vérifier) | systèmes et formes, clé | partielle | partielle | ouvert, clé dichotomique | plus complexe ; Tangel | correspondance avec le RP 2008 | CROSSWALK | USER_DECISION_REQUIRED |
| C-1 | hydromorphie | classes GEPPA via l'arrêté du 24 juin 2008 | GEPPA / ministère | 1981 / 2008-2009 | 2008 | France métropolitaine et Corse | scientifique | **réglementaire (zones humides)** | arrêté public | texte réglementaire | profondeurs d'apparition, classes IV d à VI, H | oui (traits, profondeurs) | oui | seuils sourcés, officiels | finalité zones humides ; profondeur jusqu'à 120 cm | règle pour les sondages courts | RECOMMENDED_CANDIDATE | USER_DECISION_REQUIRED |
| C-1 | hydromorphie | horizons g / G / H, Rédoxisols / Réductisols | AFES (RP 2008) | 2008 | 2008 | France | scientifique | officielle | ouvrage | commercial | horizons | oui | oui | cohérent avec D-6 | qualitatif | — | NORMALIZATION | USER_DECISION_REQUIRED |
| C-2 | topographie | vocabulaire source de la fiche | inconnu (fiche) | — | — | — | — | — | fiche utilisateur | UNKNOWN | situation, profil, courbes, géomorphologie × échelle | oui | à confronter aux guides | fidèle à la saisie | origine inconnue | auteur de la fiche | RECOMMENDED_CANDIDATE (source) | USER_DECISION_REQUIRED (cible) |
| RU | réserve utile | Bruand, Duval, Cousin | INRA, *EGS* 11(3) | — | 2004 | France (SOLHYDRO, peu calcaire) | scientifique | — | article | à vérifier | type d'horizon, classe (Aisne), Da | partielle (type d'horizon via D-6) | oui | national, bornes | sols calcaires exclus | droits des tables | RECOMMENDED_CANDIDATE | USER_DECISION_REQUIRED |
| RU | réserve utile | tableau Jamagne / Baize | doc. utilisateur (FIF-ENGREF 1990) | — | 1977 / 1988 / 1990 | Aisne | scientifique (moyennes) | — | photo utilisateur | **UNKNOWN** | classe → u (mm/cm), Da | oui | oui | simple, forestier | départemental | droits ; validité hors Aisne | REFERENCE_METHOD_CANDIDATE_FOR_C2 | USER_DECISION_REQUIRED |
| Da | densité apparente | mesure C1 / table / pédotransfert | — | — | — | — | — | — | — | — | — | oui | — | — | g/cm³ absent de `ref.unit` | — | ajout d'unité recommandé | USER_DECISION_REQUIRED |
| prof. | profondeur exploitable | aucune méthode sourcée retenue | — | — | — | — | — | — | — | — | — | oui (entrées) | oui | — | dépend de l'arrêt de tarière | méthode à identifier | OPEN | USER_DECISION_REQUIRED |
| drain. | drainage | vocabulaire 5D-C (non sourcé) | — | — | — | — | — | — | — | — | — | indirect | oui | — | **non sourcé** | source à identifier | OPEN | USER_DECISION_REQUIRED |
| géol. | matériau parental | cartes géologiques (BRGM) | BRGM | à vérifier | — | France | — | officielle | à vérifier | à vérifier | unités cartographiques | oui (source distinguée) | oui | — | carte ≠ terrain | non étudié dans ce lot | OPEN | USER_DECISION_REQUIRED |

## AS. Décisions utilisateur requises

| # | Décision | Bloquante pour |
|---|---|---|
| 1 | **D-6** : référentiel pédologique (recommandé : RP 2008) | horizons, candidat pédologique, Bruand (type d'horizon) |
| 2 | **D-19** : triangle (recommandé : Aisne) et décompte 15 / 16 classes | texture, granulométrie, RU |
| 3 | **D-33** : référentiel humus (recommandé : RP 2008 annexe 1 + niveau simplifié) | humus |
| 4 | **C-1** : hydromorphie (recommandé : classes GEPPA / arrêté 2008, en interprétation) | hydromorphie, drainage |
| 5 | **Méthode RU** (Bruand 2004 ou tableau Jamagne / Baize) et hypothèse surface → volume pour les éléments grossiers | RU |
| 6 | **Profondeur exploitable** : définition et règle pour les arrêts de tarière | RU, C3 |
| 7 | **C-2** : vocabulaire topographique cible | topographie normalisée |
| 8 | Tolérance granulométrique (proposé : 2 %) | texture calculée |
| 9 | `ref.unit` : ajout de g/cm³ (+ R56 → 22) | non bloquant |
| 10 | D-16, D-17, D-18 : CRS, confinement et exposition, circulations latérales | non bloquants, restent OPEN |
| 11 | D-20 : verrouillage des documents utilisateur ; droits du tableau RU | condition d'usage du tableau |

## AT. Droits / licences

Pour chaque référence, on sépare `rights_basis`, `license`, `distribution_status`, `corroboration_status` et `source_status`.

- **RP 2008** et **guide de description** : ouvrages commerciaux. On stocke des codes et des libellés courts, sans définitions, sans reproduction et sans reconstruction de l'ouvrage.
- **Humusica** : accès ouvert ; la licence exacte est à vérifier avant toute redistribution.
- **Arrêté de 2008** : texte réglementaire public.
- **Documents utilisateur** : USER_SUPPLIED_REFERENCE, droits **UNKNOWN**, non distribuables. Le tableau Jamagne / Baize ne peut entrer dans le dépôt qu'avec une base de droits ; sinon, chargement local hors git avec `rights_basis` = USER_SUPPLIED.
- Aucune licence n'est transférée d'une distribution à une autre.

## AU. Risques scientifiques

- Confusion entre triangles (une classe peut recouper 5 classes d'un autre triangle).
- Assimilation de la planche (surface) à un volume.
- Usage de seuils réglementaires (zones humides) comme diagnostic sylvicole.
- Extrapolation d'une table départementale (Aisne) à d'autres régions.
- Profondeur de tarière prise pour la profondeur du sol.
- pH pris pour la trophie.
- Humus détaillé attribué sans épaisseurs.
- Fausse précision d'un azimut tiré d'une classe.

## AV. Risques techniques

- Deux vérités : les champs `*_normalized_code` de C1 et les normalisations C2 → règle § AN.
- Recalcul silencieux après changement de méthode → remplacement par version.
- EAV incontrôlé → hybride typé.
- Dérive de `ref.unit` (R56).
- Lignées C1 corrigées après un calcul : un résultat cite l'enregistrement C1 utilisé et sa lignée, et C2 signale le résultat comme **périmé** (`STALE_SOURCE`) si la lignée a changé.
- Redistribution involontaire de contenus protégés.

## AW. Limites

- Recherche web limitée aux sources accessibles. Plusieurs références sont **identifiées mais non lues en détail** : WRB, Al Majou et al., Humusica (texte intégral), Jabiol et al. 2007, cartes BRGM.
- Aucune source de la fiche stationnelle (confinement, circulations latérales) n'a été trouvée.
- Les scénarios sont **conceptuels**. Les 14 contrôles d'inférences interdites vérifient la cohérence de la liste déclarée, ce n'est pas un test indépendant.
- Aucune validation pédologique ni juridique.

## AX. Critères d'entrée en implémentation

**BLOCKING** :
- D-6 ;
- D-19 (et décompte des classes) ;
- D-33 ;
- C-1 hydromorphie ;
- méthode RU et hypothèse sur les éléments grossiers ;
- définition de la profondeur exploitable ;
- statut de droits du tableau RU s'il est retenu.

**NON_BLOCKING** (peuvent rester OPEN à l'implémentation, avec NON_EVALUABLE) :
- C-2 vocabulaire topographique cible ;
- D-16 CRS ;
- D-17 ;
- D-18 ;
- `ref.unit` g/cm³ ;
- drainage (sourcing) ;
- géologie normalisée ;
- représentativité (C-3) ;
- tolérance granulométrique (défaut proposé 2 %).

**Implémentable sans décision scientifique** : le socle d'architecture — méthodes, vocabulaires, adoption, normalisation, calculs, interprétations, preuves, NON_EVALUABLE — et la conversion de pente.

## AY. Prochain lot recommandé

1. **Décisions de l'utilisateur** sur la liste BLOCKING (§ AS).
2. **5D-C2-impl a** : socle C2 sans contenu scientifique (tables § AO, statuts, provenance, NON_EVALUABLE, conversion de pente), avec méthodes de test uniquement.
3. **5D-C2-impl b** : chargement des référentiels retenus (codes seulement) et des méthodes adoptées.

C3, B1, D2b et 5D-E ne sont pas commencés.

## Annexe — Documents utilisateur (USER_SUPPLIED_REFERENCE, non promus)

| Document | Usage C2 |
|---|---|
| `Aide_releve_pedologique.pdf` | classement des notions (tableau ci-dessous) ; aucune conséquence de gestion ne devient une règle |
| `CHARTS FOR ESTIMATING PROPORTIONS.pdf` | FIELD_ESTIMATION_METHOD (éléments grossiers, taches) ; ESTIMATED ≠ MEASURED ; base surface |
| `FallbackPDF.pdf` (tableau Jamagne / Baize) | REFERENCE_METHOD_CANDIDATE_FOR_C2 ; **aucune formule activée** |
| `RELEVE DES VARIABLES STATIONNELLES.pdf` | vocabulaire source topographique et géomorphologique ; partie floristique = FUTURE_B1 |

Classement des notions du document *Aide au relevé pédologique* :

| Notion | Classement |
|---|---|
| Profondeur | NORMALIZATION_C2 (types de profondeur) ; INTERPRETATION_C2 (profondeur exploitable) |
| Texture | NORMALIZATION_C2 (classe terrain) ; CALCULATION_C2 (granulométrie) |
| Éléments grossiers | CALCULATION_C2 (terre fine) |
| Structure | NORMALIZATION_C2 |
| Compacité | NORMALIZATION_C2 ; INTERPRETATION_C2 (avec mesure) |
| Calcaire | NORMALIZATION_C2 (réaction) ; INTERPRETATION_C2 (profondeur d'apparition) |
| Hydromorphie | INTERPRETATION_C2 |
| Racines | NORMALIZATION_C2 |
| pH | NORMALIZATION_C2 (classe par milieu) |
| Réserve utile | CALCULATION_C2 |
| Drainage | INTERPRETATION_C2 |
| Fertilité | FUTURE_C3 |
| Enracinement (profondeur) | INTERPRETATION_C2 ; (stabilité) FUTURE_5D_E |
| Portance | FUTURE_5D_E |
| Stabilité | FUTURE_5D_E |
| Sécheresse | FUTURE_5D_E (C2 fournit la RU) |
| Choix des essences, période d'exploitation, état sanitaire, travail du sol | FUTURE_5D_E |
| Conclusion | FUTURE_C3 |

## Annexe — Scénarios conceptuels (vérification en mémoire, méthodes fictives de test)

Script hors dépôt : `data/conception/5D_C2_conceptual_checks.py`. Résultat : **15/15 PASS**, et 14/14 inférences interdites refusées.

| Id | Entrées | Normalisation admise | Calcul admis | Interprétation admise | Inférence interdite | Statut attendu |
|---|---|---|---|---|---|---|
| C2-S01 | texture tactile seule | classe terrain (D-19) | — | — | texture → granulométrie | NORMALIZED ; texture calculée NON_EVALUABLE |
| C2-S02 | argile / limon / sable + fractions | — | classe depuis granulométrie (somme ± tolérance) | — | — | COMPUTED |
| C2-S03 | tactile + laboratoire divergents | classe terrain | classe laboratoire | écart exposé | fusion des deux | deux résultats distincts |
| C2-S04 | pH sans texture | classe de pH par milieu | — | — | pH → trophie | RU NON_EVALUABLE |
| C2-S05 | traits sans nappe | — | — | classe d'hydromorphie (méthode) | humidité → hydromorphie | INTERPRETED ; nappe non inventée |
| C2-S06 | nappe sans trait | — | — | — | nappe → classe d'hydromorphie | NON_EVALUABLE |
| C2-S07 | tarière arrêtée par une pierre | — | — | profondeur exploitable ≥ X | profondeur tarière = profondeur du sol | RU NON_EVALUABLE (profondeur) |
| C2-S08 | éléments grossiers à la planche | — | terre fine (hypothèse déclarée) | — | planche → mesure | ESTIMATED conservé |
| C2-S09 | éléments grossiers absents | — | — | — | EG absents = 0 | RU NON_EVALUABLE, valeur nulle |
| C2-S10 | entrées complètes, méthode adoptée | — | RU | — | méthode CANDIDATE utilisée | COMPUTED ; CANDIDATE → NOT_RUN |
| C2-S11 | humus non normalisable | — | — | — | humus deviné | NON_EVALUABLE ; as_written conservé |
| C2-S12 | X / Y à CRS inconnu | — | — | — | conversion par supposition | NON_EVALUABLE |
| C2-S13 | classe topographique hors vocabulaire | — | — | — | rapprochement silencieux | NON_EVALUABLE |
| C2-S14 | deux rattachements possibles | — | — | candidats POSSIBLE | certitude | AMBIGUOUS + alternatives |
| C2-S15 | méthode remplacée (v1 → v2) | — | v2 | — | recalcul silencieux de v1 | anciens résultats inchangés ; v1 NOT_RUN |

## Sources consultées (2026-10-07)

- AFES, page « Référentiel pédologique 2008 » : https://www.afes.fr/?p=6134
- Richer de Forges A. et al., « Les triangles des textures », *Étude et Gestion des Sols* 15(2), 2008 : https://afes.fr/wp-content/uploads/2023/04/EGS_15_2_richerdeforges.pdf
- Montagne D., fiche « Texture » (carte n° 10), avril 2023 : https://www.afes.fr/wp-content/uploads/2023/04/10Vf.-Texture.docx.pdf
- Gaudin S., *Texturothèque* v1.2, CNPF Grand Est, déc. 2025 : https://www.afes.fr/wp-content/uploads/2025/10/Texturotheque-1.2-XII-2025.pdf
- Bruand A., Duval O., Cousin I., « Estimation des propriétés de rétention en eau des sols à partir de la base de données SOLHYDRO », *EGS* 11(3) : 323–332, 2004 : https://afes.fr/wp-content/uploads/2024/10/EGS_2004_11_3_bruand.pdf
- Jabiol B., Feller C., Grève M. H., *EGS* 12(2) : 123–134, 2005 : https://horizon.documentation.ird.fr/exl-doc/pleins_textes/divers15-07/010035451.pdf
- Zanella A. et al., « Humusica 1, article 5 », *Applied Soil Ecology*, 2018, doi:10.1016/j.apsoil.2017.06.012 : https://research.unipd.it/handle/11577/3252690
- Jabiol B. et al., « Towards an European classification of terrestrial humus forms », Eurosoil 2004 : https://agris.fao.org/search/fr/records/64738ce968b4c299a3f85213
- Arrêté du 24 juin 2008 modifié (zones humides, classes GEPPA) : https://www.artois-picardie.eaufrance.fr/IMG/pdf/arrete_du_24_juin_2008_consolide_apres_1er_oct_2009.pdf
- Chenu et al., INRA InfoSol, sols de zones humides (GEPPA 1981 cité) : https://gissol.hub.inrae.fr/content/download/416/3879?version=1
- Baize D., Jabiol B., *Guide pour la description des sols*, Quæ 2011 (commercial) : https://www.quae.com/product/1059/9782759216277/guide-pour-la-description-des-sols
- Gis Sol, « Les sols dans l'Inventaire forestier national » : https://gissol.hub.inrae.fr/programmes/les-sols-dans-l-inventaire-forestier-national
- Girot K., CNPF, « Diagnostiquer les stations forestières », 2019 (support de formation) : https://eforown.ctfc.cat/pdf/11_Diagnostiquer_les_stations_forestiere.pdf
- Lebourgeois F., cours ENGREF d'autécologie (aucune définition du confinement) : https://silva.nancy.hub.inrae.fr/content/download/606/5297?version=1

Sources non retenues comme principales : pages commerciales de libraires, résultats de moteurs non attribués, documents d'études de bureaux d'études (zones humides) ; et la page HAL de Humusica, non lisible (accès refusé), remplacée par le dépôt de l'université de Padoue.
