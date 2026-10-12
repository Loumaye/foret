# 5D-B0c — Méthodes écologiques, écogrammes, groupes indicateurs et vocabulaires flore

## A. Statut et objectifs

> **Statut : 5D-B0c — MÉTHODES ÉCOLOGIQUES FLORE STABILISÉES POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS (décision B), NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT.** Statut final acté par l'utilisateur à la clôture du 2026-10-06 (section AF).
> Aucune migration, table, seed, import, extraction massive, rattachement TAXREF, diagnostic stationnel ou moteur n'a été créé.
> Les lectures de grilles sont des **AI_FIRST_PASS + AI_SECOND_PASS**. Aucune n'est une HUMAN_PASS.

Objectif : stabiliser les **méthodes écologiques** du module flore, en restant dans le format 5D-B0a/1 (schéma inchangé).

Ce lot couvre :

- la Fig. 3, les gradients hydrique et trophique, la matrice 8 × 6 ;
- les teintes et la règle de lecture v1 ;
- les dérivés et l'amplitude ;
- la Fig. 4 et ses 15 groupes ;
- les premiers vocabulaires ;
- la provenance, les incertitudes et l'extensibilité.

**Livrables**

| Fichier | Dans git ? | Contenu |
|---|---|---|
| `docs/step-5/5D_B0C_METHODES_ECOLOGIQUES.md` | oui | ce document |
| `docs/step-5/flore/5D_B0C_ecological_methods.json` | oui | structure de la méthode Fig. 3 (codes, ordres, dimensions), règle `grid-reading-rule:v1`, algorithmes de dérivation, contrôles. Codes et règles projet seulement, aucun libellé source substantiel. |
| `docs/step-5/flore/5D_B0C_ecological_vocabularies.json` | oui | 8 vocabulaires projet versionnés (codes, libellés et définitions projet, termes sources d'un ou deux mots avec leurs folios) |
| `data/flore/reference/fff-t1/fig3_method_source.json` | **non** (hors git) | libellés tels qu'imprimés (Fig. 3, tableau du folio 27), concepts de méthode paraphrasés, résultat de la recherche de légende |
| `data/flore/reference/fff-t1/fig4_indicator_groups.json` | **non** | les 15 groupes de la Fig. 4 : libellé, position, provenance, droits, écogramme de 48 cellules |
| `data/flore/reference/fff-t1/fig4_indicator_groups.b0a.jsonl` | **non** | les 15 groupes en enregistrements `indicator_group` du schéma 5D-B0a/1 |
| `data/flore/validation/5D_B0C_checks.py`, `5D_B0C_negative_tests.py` (+ résultats `.json`) | **non** | contrôles complémentaires et tests négatifs (lecture seule). Exécutés dans la session (`jsonschema` 4.x) **et** sur le poste de l'utilisateur (`jsonschema` 3.x) : mêmes résultats. |

---

## B. Prérequis B0 / B0a

- **5D-B0** : *AUDIT DU CORPUS FLORE VALIDÉ POUR LA CONCEPTION TECHNIQUE, NON VALIDÉ JURIDIQUEMENT* (inchangé).
- **5D-B0a** : *FORMAT SOURCE FLORE VALIDÉ POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT* (clôturé dans ce lot, `5D_B0A_FORMAT_SOURCE_FLORE.md` section AF).
- Schéma `5D-B0a/1` : **non modifié**. Les faiblesses relevées sont documentées en section AC.2, avec des propositions compatibles qui ne sont pas appliquées.
- Pilote 5D-B0a : **non modifié** (empreintes identiques avant et après, section AB).

---

## C. Corpus incomplet et futures herbacées

Les ≈ 290 fiches photographiées forment un **CORPUS PILOTE INCOMPLET** : bryophytes, hépatiques, ptéridophytes, prêles, gymnospermes et ligneux. **La plus grosse partie manque, en particulier les ESPÈCES HERBACÉES**, dont l'intercalaire est visible après le folio 895.

- Corpus actuel ≠ corpus final.
- Aucun total n'est supposé.
- Aucun choix de ce lot ne ferme l'extension : nouvelles valeurs de vocabulaire, nouvelles variables, nouvelles méthodes d'écogramme, nouveaux groupes régionaux.

---

## D. Méthode Fig. 3

| Élément | Valeur |
|---|---|
| Identifiant | `gridmethod:fff-t1-fig3` (conservé) |
| Source | *Flore forestière française*, tome 1 (2018), folio imprimé **26**, « Fig. 3 – Écogramme combinant les gradients trophique et hydrique de répartition des espèces » |
| Fichier | D08 (SHA-256 `603ddfff…a1`), page 2 |
| Nature | méthode **source** : deux gradients croisés (hydrique vertical, acidité / trophie horizontal) |
| Concept de méthode (folio 27, paraphrasé) | l'écogramme d'une espèce délimite **un ou plusieurs rectangles** représentant son comportement « moyen » selon les deux gradients |
| Contrainte 8 × 6 | **propre à cette méthode**, jamais universelle |

---

## E. Gradient hydrique

Le tableau « Gradient hydrique » du folio 27 a été relu directement sur le PDF. Colonnes imprimées : « Symboles / Espèces / État hydrique optimal du milieu ».

| `hydric_order` | `hydric_code_source` | Classe d'espèces (source) | État hydrique optimal (source) |
|---|---|---|---|
| 1 | XX | xérophiles | très sec en permanence |
| 2 | X | mésoxérophiles | sec, notamment l'été |
| 3 | m | mésophiles | **deux libellés** : « bien drainé (ex. pentes) » / « drainage moyen » |
| 4 | f | mésohygroclines | frais |
| 5 | h | hygroclines | assez humide |
| 6 | hh | mésohygrophiles | humide en permanence |
| 7 | H | hygrophiles | inondé en permanence |

Une accolade relie f et h : « assèchement estival possible (sols hydromorphes) ».

**Observation nouvelle** : le tableau donne **deux états** en regard de m. La matrice a, elle, deux lignes physiques m (m_haut / m_bas). **Le lien m_haut ↔ « bien drainé » et m_bas ↔ « drainage moyen » n'est PAS établi.** C'est une hypothèse plausible mais non documentée, donc non retenue. m_haut et m_bas restent des positions physiques, ramenées à m par projection seulement.

Normalisation projet : vocabulaire `hydric_class@1` (section P). Les libellés sources restent dans `fig3_method_source.json`. **Aucune grandeur physique n'est associée** : ni pF, ni millimètres, ni teneur en eau, ni potentiel.

---

## F. Gradient trophique / acidité

| Ordre | Code | Libellé de colonne imprimé (Fig. 3) | Libellé projet |
|---|---|---|---|
| 1 | AA | très acides | très acide |
| 2 | A | acides | acide |
| 3 | aa | assez acides | assez acide |
| 4 | a | faiblement acides | faiblement acide |
| 5 | n | neutres | neutre |
| 6 | b | calcaires | calcaire |

- L'axe est intitulé « **ACIDITÉ** » sur la figure. Le titre de la figure parle de gradient « trophique ».
- La correspondance projet reprend le sens des libellés imprimés. Elle est stockée comme **normalisation projet**, le libellé source étant conservé à part.
- **Table « Gradient trophique » (folio 25)** : **non photographiée.** Elle n'est visible que **par transparence inversée** au verso du folio 26. Le titre et des fragments des colonnes « Espèces » et « Formes d'humus les plus fréquentes » se lisent, mais **la colonne « Symboles » est illisible**. On n'en tire **aucune correspondance** code ↔ classe ↔ humus. Elle est à capturer (AC-3).
- **Aucune valeur de pH** n'est associée aux codes.
- **Acidité ≠ trophie** : une classe de la Fig. 3 reste un **code de méthode source**. Le système devra distinguer plus tard l'acidité, la richesse en bases, la trophie, l'azote, le calcium, les carbonates et l'humus (variables distinctes du registre).

---

## G. Matrice 8 × 6

| | AA | A | aa | a | n | b |
|---|---|---|---|---|---|---|
| **XX** | · | · | · | · | · | · |
| **X** | · | · | · | · | · | · |
| **m_haut** | · | · | · | · | · | · |
| **m_bas** | · | · | · | · | · | · |
| **f** | · | · | · | · | · | · |
| **h** | · | · | · | · | · | · |
| **hh** | · | · | · | · | · | · |
| **H** | · | · | · | · | · | · |

Soit **8 lignes physiques × 6 colonnes = 48 cellules**.

- La matrice est la **donnée principale**. Elle n'est jamais remplacée par un minimum, un maximum, une plage, un rectangle ou deux projections.
- Une enveloppe peut être en L (folio 377), discontinue (folio 309), irrégulière, trouée ou faite de plusieurs îlots. **Le raisonnement futur porte sur des ensembles de cellules.**
- **Interdit** : reconstruire [min hydrique, max hydrique] × [min trophique, max trophique]. Cela crée de fausses combinaisons (au folio 377, par exemple, f × a n'est pas optimal).

---

## H. Teintes

| `shade_source` | `shade_normalized` | Signification fonctionnelle |
|---|---|---|
| DARK | OPTIMAL | conditions les plus favorables / optimum représenté pour le taxon |
| LIGHT | TOLERATED | conditions acceptées, moins favorables que l'optimum |
| WHITE | OUTSIDE_RANGE | combinaison non représentée comme optimale ou tolérée |
| UNCERTAIN | NON_EVALUABLE | ambiguïté de lecture (règle v1) ou passes en désaccord |
| UNREADABLE | NON_EVALUABLE | cellule illisible |

- **WHITE ne signifie pas** : mort, impossibilité biologique absolue, plantation interdite, essence impossible ou incompatibilité réglementaire.
- Provenance de la signification : **USER_PROVIDED_INFORMATION**.
- Corroboration documentaire : **PENDING**.
- **Recherche de la légende (limitée, comme demandé)** : seuls les folios 26, 27 et 28–29 existent dans la plage 20–30, plus le folio 25 visible par transparence. Résultat : **aucune légende des teintes**. Le folio 27 ne parle que de « rectangle(s) » de comportement moyen. Recherche arrêtée ; statut PENDING, non bloquant. **DOCUMENT_CONFIRMED n'est pas utilisé.**

---

## I. Règle de lecture v1

Enregistrée dans `5D_B0C_ecological_methods.json` :

| Champ | Valeur |
|---|---|
| `rule_id` | **`grid-reading-rule:v1`** |
| `version` | 1 |
| `status` | **PROVISIONAL_ACCEPTED** (décision projet de l'utilisateur, 2026-10-06) |
| `provenance` | PROJECT_METHOD |
| `shaded_if_coverage_gte` | 0,70 |
| `white_if_coverage_lte` | 0,20 (quand aucune autre teinte significative ne domine) |
| `otherwise` | UNCERTAIN |
| mélange DARK / LIGHT sans teinte ≥ 0,70 | UNCERTAIN |
| `passes_disagree` | UNCERTAIN + `divergence = true` + conservation des passes |
| `aliases` | `coverage-0.7-0.2` (identifiant utilisé par le pilote 5D-B0a ; même règle) |
| `created_at`, `notes` | renseignés |

- **0,70 / 0,20 est une règle technique de transcription du projet.** Ce n'est ni une règle de l'ouvrage, ni une règle botanique, ni une norme CNPF, ni une vérité scientifique.
- Toute évolution crée v2, v3…, et **ne réécrit jamais** une matrice déjà transcrite.
- **Alias plutôt que réécriture** : le pilote 5D-B0a garde `reading_rule_id = coverage-0.7-0.2`. Le contrôle C-READING-RULE résout l'alias vers `grid-reading-rule:v1`. Les nouvelles transcriptions utiliseront directement `grid-reading-rule:v1`.

---

## J. Incertitudes et divergences

- Par cellule : `coverage_estimate` (facultatif), `passes[]` (AI_FIRST_PASS, AI_SECOND_PASS, HUMAN_PASS futur), `divergence`, `confidence`.
- **Une passe nouvelle s'ajoute ; elle ne supprime jamais les anciennes.**
- Une HUMAN_PASS future pourra lever une incertitude. Le résultat sera alors une **nouvelle révision** de la fiche, l'ancienne valeur restant traçable.
- Aucune AI_SECOND_PASS n'est requalifiée en HUMAN_PASS.
- **Folios sous surveillance** (inchangés, non forcés) :
  - **283** : grille du verso vue par transparence ;
  - **311** : une seule teinte ;
  - **691** : grille partiellement inexploitable ;
  - **309, 555, 769** : divergences entre passes ;
  - **377** : zone optimale en L ;
  - **81** : bande claire possiblement artefactuelle ;
  - **folios à grisé décalé** : bordures UNCERTAIN.

---

## K. Valeurs dérivées

Algorithme `fff-fig3-envelopes` v1, nature DERIVED, recalculable :

- `optimal_envelope`, `tolerance_envelope`, `outside_range`, `non_evaluable_cells` ;
- `hydric_optimal_classes`, `hydric_tolerated_classes`, `trophic_optimal_classes`, `trophic_tolerated_classes`.

L'empreinte de la matrice d'entrée (`input_sha256`) rend tout dérivé **périmé** dès que la matrice change (C-DERIVED-STALE). Les cellules NON_EVALUABLE sont **exclues** de toute enveloppe. Les projections par axe perdent la structure conjointe : elles ne servent jamais à reconstruire une enveloppe.

---

## L. Amplitude écologique

Algorithme `fff-fig3-amplitude` v1, statut **PROVISIONAL**. Grandeurs **calculées uniquement** :

| Grandeur | Définition |
|---|---|
| `n_optimal` | nombre de cellules OPTIMAL |
| `n_tolerance` | nombre de cellules OPTIMAL ∪ TOLERATED |
| `n_non_evaluable` | nombre de cellules NON_EVALUABLE |
| `optimal_fraction` | n_optimal / 48 |
| `tolerance_fraction` | n_tolerance / 48 (borne basse si n_non_evaluable > 0) |
| `tolerance_fraction_upper_bound` | (n_tolerance + n_non_evaluable) / 48 |
| `n_hydric_classes_tolerated` / `n_trophic_classes_tolerated` | nombre de classes (7 / 6 max) |

Exemples calculés sur le pilote :

| Folio | n_optimal | n_tolerance | n_non_evaluable | tolerance_fraction | borne haute | classes hydriques / trophiques tolérées |
|---|---|---|---|---|---|---|
| 377 | 21 | 21 | 8 | 0,438 | 0,604 | 5 / 4 |
| 579 | 12 | 24 | 0 | 0,500 | 0,500 | 3 / 6 |
| 309 | 18 | 20 | 7 | 0,417 | 0,562 | 6 / 4 |
| 691 | 0 | 0 | 24 | 0 | 0,500 | 0 / 0 (non évaluable) |

**Interdit** : transformer ces nombres en catégories (« très plastique », « exigeante », « rustique »…) sans méthode définie et sourcée. Les qualificatifs « à large amplitude » des fiches restent des **traits sources** (section V), pas des catégories calculées.

---

## M. Fig. 4

| Élément | Valeur |
|---|---|
| Titre | « Fig. 4 – Position des différents groupes d'espèces indicatrices par rapport à l'acidité et à l'humidité » |
| Folios | **28–29** (double page photographiée ensemble ; D08 page 4) |
| Nombre de groupes | **15** (4 + 4 + 4 + 3, recompté sur le PDF original). **Valeur définitive ; jamais 14.** |
| Numéros imprimés | **aucun** : `source_number = null`, `source_number_status = NOT_PRINTED`. Un `reading_order` projet (1–15, gauche → droite, haut → bas) est attribué. |
| Concept (folio 27, paraphrasé) | les écogrammes de groupes sont une **synthèse théorique** de ceux des espèces : **position et amplitude moyennes** |
| Portée (folio 27) | utilisable sur un vaste territoire pour un premier diagnostic sans catalogue. Dans une région couverte par un catalogue de stations, **les groupes écosociologiques régionaux priment.** |
| Grilles | même méthode (`gridmethod:fff-t1-fig3`) ; m également sur deux lignes physiques |
| Résolution | image native de 1 691 × 2 130 px pour la double page (≈ 50 px par cellule). Seconde passe sur un rendu à 200 dpi avec contraste différent : **pas de gain de résolution réel** (limite de l'image source). |

---

## N. Les 15 groupes indicateurs

Type `GENERAL_SOURCE_GROUP`. Version `fff-t1-2018`. Territoire non précisé (`UNKNOWN`, non rattaché). Droits : `PROPRIETARY_PUBLICATION` / `RIGHTS_REVIEW_REQUIRED` / `SINGLE_SOURCE`, `source_exclusive = true`. Revue : `UNREVIEWED`. Provenance : D08 p.4, folio 28 ou 29, lecture visuelle.

| `group_id` | Folio | Position (bande, rang) | Libellé (lecture) | Écogramme : DARK / LIGHT / UNCERTAIN / divergences | Anomalies |
|---|---|---|---|---|---|
| `igroup:fff-t1-fig4-01` | 28 | 1,1 | lu, confiance haute | 4 / 4 / 4 / 0 | 2 teintes ; bloc décalé |
| `igroup:fff-t1-fig4-02` | 28 | 1,2 | lu, haute | 1 / 0 / 3 / 1 | bloc décalé |
| `igroup:fff-t1-fig4-03` | 28 | 1,3 | lu, haute | 4 / 0 / 4 / 4 | bloc décalé |
| `igroup:fff-t1-fig4-04` | 28 | 1,4 | lu, haute | 4 / 0 / 8 / 8 | bloc décalé ; perspective |
| `igroup:fff-t1-fig4-05` | 28 | 2,1 | lu, haute | 8 / 0 / 4 / 0 | bloc décalé |
| `igroup:fff-t1-fig4-06` | 28 | 2,2 | lu, haute | **0** / 0 / 10 / 0 | **bloc à cheval sur deux colonnes (a / n)** |
| `igroup:fff-t1-fig4-07` | 28 | 2,3 | lu, haute | 12 / 0 / 8 / 0 | bloc décalé |
| `igroup:fff-t1-fig4-08` | 28 | 2,4 | lu, haute | 15 / 0 / 9 / 0 | bloc décalé |
| `igroup:fff-t1-fig4-09` | 29 | 3,1 | lu, haute | 2 / 1 / 9 / 1 | 2 teintes ; cellules mêlées |
| `igroup:fff-t1-fig4-10` | 29 | 3,2 | lu, haute | **0** / 0 / 8 / 0 | 2 teintes ; **bloc à cheval (aa / a)** |
| `igroup:fff-t1-fig4-11` | 29 | 3,3 | lu, haute | **0** / 0 / 10 / 5 | 2 teintes ; perspective ; décalage |
| `igroup:fff-t1-fig4-12` | 29 | 3,4 | lu, haute | 10 / 0 / 5 / 5 | perspective |
| `igroup:fff-t1-fig4-13` | 29 | 4,1 | lu, haute | **0** / 0 / 12 / 0 | 2 teintes en **demi-cellules** (AA / A) |
| `igroup:fff-t1-fig4-14` | 29 | 4,2 | lu, haute | 6 / 0 / 0 / 0 | — |
| `igroup:fff-t1-fig4-15` | 29 | 4,3 | lu, haute (coquille « ((hh) » conservée) | 10 / 5 / 3 / 0 | 2 teintes |

Total : 720 cellules (WHITE 537, DARK 76, LIGHT 10, UNCERTAIN 97), dont **24 en divergence**.

Les libellés exacts sont dans `data/flore/reference/fff-t1/fig4_indicator_groups.json` (hors git). En résumé : deux groupes xérophiles / mésoxérophiles, calcaricoles, neutrocalcicoles, calciclines, neutrophiles, neutroclines et espèces à (très) large amplitude, neutronitroclines, acidiclines de mésomull, trois groupes acidiphiles selon l'humus, et méso-hygrophiles / hygrophiles.

**Constat de méthode important** : pour 4 groupes (06, 10, 11, 13), la règle v1 ne retient **aucune cellule OPTIMAL**. Le bloc est dessiné **à cheval sur deux colonnes** ou en **demi-cellules**. C'est cohérent avec le concept source de « position moyenne », qui n'est pas aligné sur la grille. La matrice conserve honnêtement l'incertitude (UNCERTAIN), mais **perd la position fine**. Voir la proposition AC.2-S3.

**Membres des groupes : 0 `indicator_group_membership` créé.** L'annexe 1 (espèces par groupe) n'est pas dans le corpus. **Aucune appartenance n'est déduite** d'une ressemblance d'écogramme.

---

## O. Groupes régionaux et catalogues

Trois concepts restent distincts :

- `GENERAL_SOURCE_GROUP` (Fig. 4) ;
- `REGIONAL_ECOSOCIOLOGICAL_GROUP` ;
- `STATION_CATALOG_GROUP`.

**Aucun groupe régional n'est créé.** Un groupe général ne remplace jamais un groupe régional. Le futur diagnostic stationnel utilisera **la méthode applicable au territoire** : celle du catalogue quand il existe, et le folio 27 le dit lui-même. Les groupes régionaux viendront avec leur propre source, leur territoire, leur version et, si besoin, leur propre `grid_method`.

---

## P. Vocabulaire hydrique — `hydric_class@1` (PROVISIONAL)

Codes XX, X, m, f, h, hh, H (ordre 1–7). Libellés projet : très sec, sec, mésique (drainage bon à moyen), frais, assez humide, humide, mouillé à inondé.

- Chaque code renvoie à la classe d'espèces correspondante du vocabulaire `indicator_trait`.
- m porte `physical_rows = [m_haut, m_bas]` : les deux positions physiques restent distinctes dans la matrice.

## Q. Vocabulaire trophique / acidité — `trophic_acidity_class@1` (PROVISIONAL)

Codes AA, A, aa, a, n, b (ordre 1–6). Libellés projet : très acide, acide, assez acide, faiblement acide, neutre, calcaire. Aucun pH.

## R. Humus — `humus_form@1` (PROVISIONAL)

16 termes **observés**, avec leur graphie source :

| Groupe | Termes |
|---|---|
| Série ordonnée de la Fig. 3 (ordre 1–8), vérifiée sur la figure | mor, dysmoder, moder, oligomull, mésomull, eumull, mull calcique, mull carbonaté |
| Fig. 4 | hémimoder, dysmull |
| Fiches pilotes | hydromull, hydromoder, hydromor, tourbe |
| Transparence du folio 25 (confiance faible) | mull-moder, anmoor |

- **Aucune traduction** vers un référentiel pédologique moderne. Une correspondance future serait une normalisation séparée et versionnée.
- « X à Y » est normalisé en intervalle seulement sur la série ordonnée. Sinon, on garde l'ensemble {X, Y} et le texte source.

## S. Lumière — `light_affinity@1` (PROVISIONAL)

Trois codes **observés** : SCIAPHILE < PHOTOPHILE < HÉLIOPHILE.

- Termes sources : « sciaphile », « photophile », « de demi-ombre », « héliophile ».
- Le rattachement « de demi-ombre » → PHOTOPHILE s'appuie sur la **transparence du folio 25** (« espèces de demi-ombre (photophiles) »). Confiance faible, **à confirmer**.
- Les formulations en intervalle (« photophile à sciaphile ») donnent un **ensemble** de codes.
- « hygrosciaphile » est un trait composé, pas une valeur de lumière.

## T. Hydromorphie — `hydromorphy_affinity@1` (PROVISIONAL)

Préférence ou tolérance **du taxon**, jamais une observation de sol :

| Code | Base dans le corpus |
|---|---|
| TOLERATES_HYDROMORPHY | « supportant l'hydromorphie », folio 723 |
| WATERLOGGED_AFFINITY | « sols mouillés à longuement inondés », folio 97 |
| PEAT_AFFINITY | « tourbières », « turficole » |
| NOT_STATED | valeur projet |

- **Taxon hygrophile ≠ sol observé hydromorphe.** Le rapprochement se fera en 5D-C / 5D-E.
- Pas de code « évite l'hydromorphie » : ce n'est pas observé.

## U. Formes biologiques — `biological_form@1` (PROVISIONAL)

- Formes **observées** : BRYOCHAMÉPHYTE, CHAMÉPHYTE, GÉOPHYTE, MICROPHANÉROPHYTE, MÉSOPHANÉROPHYTE, MACROPHANÉROPHYTE.
- Qualificatifs de port des bryophytes : cespiteuse, rampante.
- Les formes attendues chez les herbacées (thérophyte, hémicryptophyte…) ne sont **pas pré-déclarées**. Elles s'ajouteront (version 2 du vocabulaire) quand une fiche réelle les portera.
- Le modèle sert pour les bryophytes, les hépatiques, les fougères, les prêles, les gymnospermes, les ligneux et les futures herbacées.

## V. Traits indicateurs — `indicator_trait@1` (PROVISIONAL)

28 traits normalisés, répartis en dimensions :

| Dimension | Traits |
|---|---|
| WATER | XÉROPHILE → HYGROPHILE (7 classes, issues du folio 27) |
| ACIDITY | 13 classes observées, de HYPERACIDIPHILE à CALCARICOLE |
| NITROGEN | NITROCLINE, NITROPHILE |
| LIGHT | SCIAPHILE_TRAIT |
| SUBSTRATE | SILICICOLE, TURFICOLE, SAPROLIGNICOLE |
| AMPLITUDE | LARGE_AMPLITUDE, VERY_LARGE_AMPLITUDE |

**SOURCE TERM ≠ trait normalisé.** Une formulation peut donner plusieurs traits. Par exemple, « hygroacidiphile turficole » donne WATER:HYGROPHILE + ACIDITY:ACIDIPHILE + SUBSTRATE:TURFICOLE. Cette décomposition est une **normalisation explicite** :

- `normalization.method`, `by`, `at` ;
- `vocabulary_version = "indicator_trait@1"` ;
- `normalized_value` = liste de codes ;
- la chaîne source reste intacte.

**Un trait n'est jamais un diagnostic de station** : même un taxon très indicateur ne produit pas « station = X ».

---

## W. Provenance (et arborescence du corpus de travail)

- Chaque groupe, grille, cellule, valeur de vocabulaire et normalisation porte sa provenance : source, fichier, folio, méthode, agent, date, confiance. Les vocabulaires citent leurs folios d'observation (`source_basis`).
- **Source locale ≠ corroboration externe** : une source externe (INPN / PatriNat, MNHN, OFB, CNPF officiel) s'enregistre comme provenance **supplémentaire**, jamais en remplacement. **Aucune source externe n'a été utilisée dans ce lot.**
- **Emplacement du corpus de travail : `data/flore/`, hors git.** Arborescence cible, documentée et non appliquée (aucun déplacement) :

| Dossier | Rôle |
|---|---|
| `data/flore/reference/` | ouvrages, fichiers, méthodes sources, groupes, libellés sources (créé dans ce lot : `fff-t1/`) |
| `data/flore/sources/` | fiches sources, un fichier JSON par fiche |
| `data/flore/pilote/` | pilote 5D-B0a (existant, inchangé) |
| `data/flore/derived/` | dérivations (`grid_derivation`) |
| `data/flore/matches/` | rattachements `canonical_match` par référentiel et version |
| `data/flore/batches/` | exports JSONL par lot |
| `data/flore/validation/` | outils et résultats de contrôle (créé dans ce lot) |

---

## X. Droits

- Données issues exclusivement de la *Flore forestière française* : `PROPRIETARY_PUBLICATION` / `RIGHTS_REVIEW_REQUIRED` / `SINGLE_SOURCE` / `source_exclusive = true`.
- **Dans git** : seulement les codes, la structure, les règles projet et les vocabulaires projet, avec des termes sources d'un ou deux mots (vocabulaire botanique courant) et des folios.
- **Hors git** : les libellés tels qu'imprimés, les groupes de la Fig. 4 et leurs matrices.
- Aucun paragraphe, aucune page, aucune illustration, aucune carte. Les concepts de méthode du folio 27 sont **paraphrasés** et réduits au nécessaire.
- **Aucune validation juridique.**

---

## Y. Extensibilité herbacées

Pour chaque besoin d'une future fiche herbacée, voici le mécanisme utilisé et s'il demande un changement de schéma :

| Besoin herbacé | Mécanisme | Schéma modifié ? |
|---|---|---|
| plusieurs traits indicateurs | `indicator_trait` (liste de codes) + `variable_definition` | non |
| forme biologique nouvelle (thérophyte…) | nouvelle valeur `biological_form` (v2) | non |
| phénologie | variable `phenology` au registre + vocabulaire futur | non |
| nitrophilie | `indicator_trait` dimension NITROGEN | non |
| humidité, acidité | même méthode Fig. 3 ; vocabulaires P / Q | non |
| biotopes, phytosociologie | `kind` BIOTOPE / PHYTOSOCIOLOGY (5D-B0a) | non |
| groupes régionaux | `indicator_group` (REGIONAL_ECOSOCIOLOGICAL_GROUP) | non |
| autre écogramme | nouveau `grid_method` (axes, taille, règle) | non |
| plusieurs territoires ou sources | assertions multiples (5D-B0a) | non |

**À confirmer sur 10 à 20 premières fiches herbacées réelles**, sans en inventer aucune :

- une variable nouvelle n'est pas une refonte ;
- un `grid_method` nouveau n'est pas une refonte ;
- seule une rubrique fondamentale impossible à représenter en serait une.

---

## Z. Compatibilité B1 / C / D2 / E

- **B1 (relevés)** :
  - les méthodes et vocabulaires sont indépendants de la propriété, de l'UG, de la visite et de la strate ;
  - la future observation pointera vers les taxons, puis vers les profils dérivés ;
  - les herbacées pourront former l'essentiel du cortège.
- **5D-C (sol / station)** :
  - les vocabulaires flore expriment des **préférences du taxon** ;
  - le module sol garde **ses propres observations** (pH mesuré, hydromorphie observée, humus observé) ;
  - taxon acidiphile ≠ pH mesuré ; taxon hygrophile ≠ hydromorphie observée ;
  - les codes de la Fig. 3 et le vocabulaire humus sont **comparables** sans être confondus.
- **5D-D2 (peuplement)** : aucun lien dendrométrique. La flore et le peuplement se relient seulement par `management_unit_version` et la visite / observation.
- **5D-E (compatibilité)** :
  - DARK n'est pas une recommandation, WHITE n'est pas une interdiction ;
  - la chaîne reste station × sol × flore × peuplement × essence × références × règles → compatibilité → scénarios → **décision du gestionnaire** ;
  - **taxon botanique ≠ essence sylvicole** : un lien explicite futur `CanonicalTaxon ↔ ref.species` portera le rôle d'essence ;
  - une herbacée n'est jamais une essence de production.
- **`AppPlantProfile`** (non créé) : les méthodes permettront d'y exposer la matrice, les enveloppes, les traits, les groupes, la lumière, l'hydromorphie, l'humus, l'altitude, la provenance, les incertitudes et les conflits multi-sources.

---

## AA. Contrôles qualité

### AA.1 Contrôles formalisés

Les contrôles sont formalisés dans `5D_B0C_ecological_methods.json` et outillés hors git :

| ID | Niveau | Règle |
|---|---|---|
| C-GRID-48 | schéma + complémentaire | Fig. 3 ⇒ exactement 48 cellules |
| C-GRID-ROWS | schéma | XX, X, m_haut, m_bas, f, h, hh, H |
| C-GRID-COLS | schéma | AA, A, aa, a, n, b |
| C-GRID-COMPLETE | complémentaire | chaque couple (ligne, colonne) présent une fois |
| C-SHADE-MAP | schéma | DARK→OPTIMAL, LIGHT→TOLERATED, WHITE→OUTSIDE_RANGE, UNCERTAIN / UNREADABLE→NON_EVALUABLE |
| C-READING-RULE | complémentaire | règle de lecture déclarée et versionnée (identifiant ou alias) |
| C-DIVERGENCE | schéma + complémentaire | divergence ⇒ ≥ 2 passes **et** valeur finale UNCERTAIN |
| C-DERIVED-STALE | complémentaire | empreinte du dérivé = empreinte de la matrice (fiches et groupes) |
| C-GROUP-FIG4 | complémentaire | 15 groupes GENERAL_SOURCE_GROUP, ordre 1–15, provenance avec folio |
| C-VOCAB-DECLARED | complémentaire | toute valeur normalisée codée cite `vocabulaire@version` déclarés, avec des codes existants |
| C-NO-STATION-INFERENCE | complémentaire | aucune clé de diagnostic stationnel dans le corpus flore (fiches et groupes) |

### AA.2 Faiblesses du schéma 5D-B0a/1 (aucune modification faite)

| ID | Problème | Exemple | Impact | Proposition | Compatibilité |
|---|---|---|---|---|---|
| S1 | `grid_method.reading_rule` n'a ni `version`, ni `status`, ni `provenance`, ni `created_at`, ni `notes` | règle v1 | faible : registre externe dans `5D_B0C_ecological_methods.json` + alias | champs optionnels | ascendante |
| S2 | `indicator_group` n'a ni `source_number`, ni position, ni `review_status`, ni écogramme | les 15 groupes de la Fig. 4 | moyen : fichier compagnon hors git + enregistrements B0a minimaux | champs optionnels + `grids[]` (`grid_observation`) | ascendante |
| S3 | La cellule ne porte qu'un `coverage_estimate` : aucune position géométrique ni couverture par teinte | groupes 06, 10, 11, 13 (blocs à cheval sur deux colonnes ou en demi-cellules) | **moyen à important** pour les groupes et les grisés décalés : la position fine est perdue, même si l'incertitude est conservée | `tone_coverage {DARK, LIGHT}` optionnel par cellule ; `shapes_observed[]` optionnel par grille (rectangles en unités de grille fractionnaires, teinte, confiance) comme **observation source** à côté des cellules | ascendante |
| S4 | `grid_observation.shade_meaning_provenance` est une valeur unique : un ajout de DOCUMENT_CONFIRMED écraserait USER_PROVIDED_INFORMATION | future légende retrouvée | faible : l'historique est au niveau de la méthode (liste) | accepter une liste | ascendante |
| S5 | le `$id` du schéma est une URN : `jsonschema` 3.x (installé sur le poste) ne résout pas les `$ref` internes et échoue | exécution des contrôles sur le poste | faible : contourné dans l'outil de contrôle (copie locale du schéma sans `$id`), schéma non modifié | `$id` en URL `https://…` ou documentation de la version minimale de l'outil | ascendante |

Ces propositions (S1–S5) forment un éventuel **5D-B0a/1.1**, rétrocompatible : tous les enregistrements existants resteraient valides. **Rien n'est appliqué.** C'est une décision ouverte (AC-1).

> **Mise à jour 2026-10-06 :** S1–S4 sont appliqués dans le schéma 5D-B0a/1.1 (`tone_coverage` → `shade_coverage`, `shapes_observed` → `source_shapes`) ; S5 est résolu dans l'outillage, `$id` conservé. Voir section AF et `5D_B0A_FORMAT_SOURCE_FLORE.md`, section « 5D-B0a/1.1 — EXTENSIONS RÉTROCOMPATIBLES ».

---

## AB. Tests pilote

### AB.1 Validation du pilote après B0c

Le pilote 5D-B0a a été relu tel quel (empreintes identiques à 5D-B0a) :

| Élément | Avant B0c | Après B0c |
|---|---|---|
| `plant_source_sheet` | 21 | 21 |
| `grid_derivation` | 21 | 21 |
| cellules | 1 008 | 1 008 |
| WHITE | 640 | 640 |
| DARK | 193 | 193 |
| LIGHT | 68 | 68 |
| UNCERTAIN | 107 | 107 |
| divergences | 12 | 12 |
| erreurs de schéma | 0 | 0 |
| violations des contrôles complémentaires | 0 | 0 |

**Aucune différence.** La règle de lecture du pilote est rattachée à v1 par alias, sans réécriture. S'y ajoutent les 15 enregistrements `indicator_group` (B0a/1 valides, 0 erreur) et les 15 grilles de la Fig. 4 (`grid_observation` valides, 0 erreur ; 0 violation).

### AB.2 Tests négatifs

Les mutations sont faites en mémoire, aucun fichier n'est modifié. **22 / 22 conformes** :

| Test | Résultat | Contrôle(s) |
|---|---|---|
| Fig. 3 à 47 cellules | détecté | SCHÉMA, C-GRID-48, C-GRID-COMPLETE |
| Fig. 3 à 49 cellules | détecté | SCHÉMA, C-GRID-48, C-GRID-COMPLETE |
| code de ligne invalide | détecté | SCHÉMA, C-GRID-COMPLETE |
| code de colonne invalide | détecté | SCHÉMA, C-GRID-COMPLETE |
| DARK → TOLERATED | détecté | SCHÉMA |
| LIGHT → OPTIMAL | détecté | SCHÉMA |
| WHITE → OPTIMAL | détecté | SCHÉMA |
| divergence, valeur finale DARK | détecté | C-DIVERGENCE |
| divergence, valeur finale LIGHT | détecté | C-DIVERGENCE |
| règle de lecture inconnue (grille) | détecté | C-READING-RULE |
| règle de lecture inconnue (méthode) | détecté | C-READING-RULE |
| groupe Fig. 4 manquant | détecté | C-GROUP-FIG4 |
| 14 groupes au lieu de 15 | détecté | C-GROUP-FIG4 |
| groupe sans provenance | détecté | C-GROUP-FIG4 |
| valeur normalisée sans version de vocabulaire | détecté | C-VOCAB-DECLARED |
| valeur normalisée avec code inconnu | détecté | C-VOCAB-DECLARED |
| valeur normalisée déclarée correctement | **accepté** (voulu) | — |
| dérivé calculé sur l'ancienne matrice (fiche) | détecté | C-DERIVED-STALE |
| dérivé de groupe périmé | détecté | C-DERIVED-STALE |
| inférence taxon → station | détecté | C-NO-STATION-INFERENCE, SCHÉMA |
| inférence groupe → station | détecté | C-NO-STATION-INFERENCE |
| pilote intact, dont 12 cellules UNCERTAIN en divergence | **accepté** (voulu) | — |

Nombre d'UNCERTAIN : il n'est pas exigé qu'il diminue. **UNCERTAIN est un résultat correct.**

---

## AC. Décisions ouvertes

1. **AC-1 — Extension 5D-B0a/1.1** (S1–S5, rétrocompatible), en particulier **S3** (géométrie et couverture par teinte) pour les blocs décalés ou à cheval. À accepter ou refuser avant l'extraction progressive des grilles.
2. **AC-2 — Contrôle humain** d'un échantillon de grilles : pilote 309, 555, 769 et groupes 06, 10, 11, 13. Le résultat serait une HUMAN_PASS, ajoutée sans effacer les passes IA.
3. **AC-3 — Captures complémentaires** : folio 25 (table « Gradient trophique », définitions lumière / humus), annexe 1 (espèces par groupe), éventuelle page de légende des teintes.
4. Vocabulaires : passage de PROVISIONAL à STABLE après observation des herbacées.
5. Lien m_haut / m_bas ↔ « bien drainé » / « drainage moyen » : à confirmer par une source, sinon il reste non établi.

**Non bloquant pour B0c** : version TAXREF (B0b), droits définitifs, pages manquantes, légende documentaire, totalité des herbacées.

---

## AD. Statut final

**Question : la méthode écologique du corpus flore est-elle assez stable pour permettre l'extraction progressive future ?**

**Réponse : B — OUI SOUS CONDITIONS.**

Critères de A atteints :

- Fig. 3 formalisée ;
- règle v1 définie et versionnée ;
- matrices reproductibles (empreintes) ;
- 15 groupes représentables ;
- vocabulaires minimum définis ;
- incertitudes conservées ;
- pilote valide et inchangé.

Ce qui retient en B :

- vocabulaires encore PROVISIONAL ;
- corroboration des teintes PENDING ;
- cellules pilotes UNCERTAIN ;
- groupes régionaux à venir ;
- test herbacé à faire ;
- **perte de position fine** pour les blocs à cheval (S3) : sans refonte, mais avec une extension recommandée (AC-1).

Pourquoi pas C : rien n'empêche de représenter les écogrammes, de conserver l'incertitude, d'étendre le format ou d'assurer la provenance. **Aucune refonte du schéma n'est nécessaire.**

**Statut final (clôture 2026-10-06, section AF) : 5D-B0c — MÉTHODES ÉCOLOGIQUES FLORE STABILISÉES POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT.**

L'extraction massive **reste interdite** jusqu'à la validation de B0c, la stabilisation de B0b et le test des premières herbacées.

---

## AE. Lot suivant

**5D-B0b — Référentiel taxonomique / TAXREF.** Il peut être lancé **sans remettre en cause B0c** :

- B0c ne dépend d'aucun rattachement taxonomique ;
- les groupes et vocabulaires référencent des fiches et des noms sources, pas des taxons canoniques ;
- `canonical_match` (5D-B0a) est prêt ;
- le nom source reste prioritaire.

En parallèle, et sans attendre les herbacées, le projet peut avancer ensuite sur **5D-C** (sol / station) et **5D-D2** (peuplement / inventaire). La flore est un module de l'architecture, pas l'application entière.

**STOP — aucun autre lot commencé.**

## AF. Clôture (2026-10-06)

**Statut final : 5D-B0c — MÉTHODES ÉCOLOGIQUES FLORE STABILISÉES POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT.** Décision B maintenue.

| Point | Suite donnée |
|---|---|
| AC-1 — extension 1.1 | acceptée et appliquée : schéma `5D_B0A_flora_source_record.v1_1.schema.json` (le schéma v1 reste gelé) |
| règle de lecture | `grid-reading-rule:v1` reste la règle technique provisoire ; enregistrée comme `grid_reading_rule` 1.1 (`data/flore/reference/fff-t1/grid_reading_rules.jsonl`), alias `coverage-0.7-0.2` |
| Fig. 4 | 15 groupes réécrits **en complément** au format 1.1 (`fig4_indicator_groups.v1_1.jsonl`) : ordre projet 1–15 (pas un numéro de l'ouvrage), `NOT_PRINTED`, cellules identiques à B0c |
| groupes 06, 10, 11, 13 | formes source rectangulaires (`GRID_RECTIFIED`) et `shade_coverage` dérivé ; les cellules restent UNCERTAIN là où elles l'étaient (ex. groupe 11, `m_haut × A` : couverture sombre ≈ 0,76 mais passes divergentes) |
| S5 | résolu par `flora_schema_loader.py` ; `5D_B0C_checks.py` n'enlève plus le `$id` |
| cas ambigus | folios 309, 555, 769 et groupes ambigus : UNCERTAIN, sans attente de revue humaine pour ouvrir B0b |
| validation humaine | aucune ; lectures AI_FIRST_PASS + AI_SECOND_PASS |

Contrôles après clôture : contrôles B0c 0 erreur, tests négatifs 22/22, tests 1.1 20/20 ; pilote inchangé (21 fiches, 21 dérivés, 1 008 cellules).

**STOP — aucun autre lot commencé.**
