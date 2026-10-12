# 5D-B0d — Corpus écologique multi-sources

Date : 2026-10-07. Lot de méthode et de pilote. Aucun SQL, aucune migration, aucune table, aucune extraction massive, aucun rattachement TAXREF supplémentaire.

Modèle machine-lisible : `docs/step-5/flore/5D_B0D_multisource_model.json`.

## A. Statut

> **Statut : 5D-B0d — MODÈLE MULTI-SOURCES STABILISÉ POUR L'ALIMENTATION PROGRESSIVE DU CORPUS FLORE SOUS CONDITIONS (décision B), avec `PILOT_SOURCE_ACCESS_LIMITED` ; NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT.**

- La méthode est complète et testée : 29/29 tests, dont 12 tests négatifs B0d.
- Le pilote réel n'a trouvé **aucune seconde source indépendante comparable** : 0 confirmation, 0 conflit. C'est un résultat, pas un échec.

## B. Objectifs

- Faire coexister plusieurs sources pour un même taxon et une même variable, sans fusion ni écrasement.
- Calculer la corroboration au-dessus des assertions, de façon reproductible.
- Ne produire aucune valeur gagnante.
- Principe : SOURCE ≠ NORMALISATION ≠ CORROBORATION ≠ DIAGNOSTIC ≠ RÈGLE DE GESTION.
- TAXREF sert **uniquement à l'identité** : il n'est jamais une source écologique (contrôle `C-TAXREF-NOT-ECOLOGICAL`).

## C. Unité d'assertion

Unité de comparaison : **CanonicalTaxon + variable + territoire + source**.

Une `ecological_assertion` appartient à **une seule source primaire** (`source_id`, chaîne unique, identique à `provenance.source_id`).

Elle porte :

- le rattachement taxonomique repris de B0b (`canonical_taxon_ref` : version TAXREF, CD_NOM, CD_REF, `match_status`, `match_id`) ;
- le nom tel qu'écrit dans la source ;
- la variable et sa valeur (avec `value_status` : `EVALUATED` / `NON_EVALUABLE` / `NOT_STATED`) ;
- le type de donnée (`TAXON_PREFERENCE`, `HABITAT_ASSOCIATION`, `DISTRIBUTION`, `MANAGEMENT_STATEMENT`…) ;
- la méthode, l'échelle, le territoire ;
- la provenance, la normalisation, les droits, la confiance et l'état de revue.

La corroboration et `source_exclusive` sont des champs **calculés**. Deux sources ne sont jamais fusionnées physiquement.

## D. Indépendance des sources

Deux assertions sont indépendantes si toutes les conditions suivantes sont réunies :

1. leurs sources sont distinctes ;
2. une relation `INDEPENDENT` est **enregistrée** entre elles (globale ou pour la variable) ;
3. aucune relation `DERIVED_FROM`, `CITES` ou `SAME_DATASET` n'existe pour cette variable.

`SAME_PUBLISHER_UNKNOWN_DEPENDENCE` et `UNKNOWN` ne sont **jamais** traités comme indépendants. L'absence de relation vaut `UNKNOWN`.

## E. Relations entre sources

Objet `source_relationship` : `source_a`, `source_b`, `relationship_type`, `evidence`, `confidence`, et `variable` en option.

| Type | Sens |
|---|---|
| `INDEPENDENT` | indépendance documentée |
| `DERIVED_FROM` | l'une reprend l'autre |
| `CITES` | citation directe pour la donnée |
| `SAME_DATASET` | même base sous-jacente |
| `SAME_PUBLISHER_UNKNOWN_DEPENDENCE` | même organisme, dépendance non établie |
| `UNKNOWN` | non documenté (défaut) |

Pilote : la Flore forestière (IDF, service R&D du CNPF), le SRGS BFC (CNPF BFC) et les guides CNPF sont en `SAME_PUBLISHER_UNKNOWN_DEPENDENCE`. Ils ne peuvent donc pas se confirmer mutuellement.

## F. Équivalence sémantique

L'objet `comparison_record` porte :

- exactement 2 assertions ;
- `equivalence_status` ;
- `scope_check` sur 7 dimensions (territoire, méthode, version, saison, niveau taxonomique, type de donnée, échelle), chacune notée `SAME`, `DIFFERENT`, `NOT_RELEVANT` ou `UNKNOWN` ;
- `decision_method`, `decided_by`, `decided_at` ;
- `human_validation = false` tant qu'aucun humain n'a statué.

Niveaux : `EXACT_EQUIVALENT`, `COMPATIBLE`, `PARTIALLY_OVERLAPPING`, `CONFLICTING`, `NOT_COMPARABLE`, `UNKNOWN`. Deux formulations proches ne sont pas équivalentes d'office. Exemple : « acidiphile » et « optimum AA/A » donnent au mieux `COMPATIBLE`, voire `PARTIALLY_OVERLAPPING`.

## G. Corroboration

| Statut | Règle |
|---|---|
| `MULTI_SOURCE_CONFIRMED` | ≥ 2 sources distinctes et **indépendantes** ; même variable ; `EXACT_EQUIVALENT` ou `COMPATIBLE` ; pas de `DIFFERENT` sur la méthode, le type de donnée ou le niveau taxonomique ; territoire `SAME` (ou emboîtement explicitement documenté) |
| `MULTI_SOURCE_CONFLICT` | `CONFLICTING` entre sources distinctes **et** portée pertinente (7 dimensions `SAME` ou `NOT_RELEVANT`) |
| `SINGLE_SOURCE` | aucune assertion indépendante comparable |
| `NOT_CHECKED` | une autre source a une assertion de même taxon et variable, sans comparaison faite |
| `NOT_APPLICABLE` | valeur non évaluable ou variable non écologique |

Chaque calcul produit un `corroboration_record` (`assertion_ids`, `comparison_ids`, méthode, auteur, date, `human_validation`). Aucune assertion n'est modifiée par ce calcul.

## H. Conflits

Avant tout conflit, on vérifie les sept dimensions. Si l'une est `DIFFERENT` (par exemple national contre régional, ou préférence contre habitat), il n'y a **pas** de conflit : l'écart est documenté (`PARTIALLY_OVERLAPPING` ou `NOT_COMPARABLE`).

Un conflit avéré ne peut pas être masqué (test N09). Les assertions responsables restent toutes présentes.

## I. Territoires

- Une donnée régionale ne remplace jamais la nationale ; les deux coexistent.
- Une donnée locale ne devient jamais nationale : la portée de l'assertion ne peut dépasser celle de sa source (`C-TERRITORY-SCOPE`).
- Le détail du modèle territorial est dans 5D-B0e.

## J. source_exclusive

Valeur **calculée**, avec `computed_at` et `basis_comparison_ids`. Algorithme v1 :

1. valeur non évaluable → `null` ;
2. on examine les comparaisons avec une assertion de même variable, d'une autre source **indépendante** ;
3. s'il en existe une `EXACT_EQUIVALENT` ou `COMPATIBLE` avec une portée pertinente → `false` ;
4. sinon → `true`.

`PARTIALLY_OVERLAPPING` ne confirme jamais. Une source dépendante ou d'indépendance inconnue ne fait pas passer la valeur à `false`. On recalcule à chaque ajout ; l'historique des provenances est conservé.

## K. Confiance

La confiance reste celle de chaque assertion : aucune agrégation n'est calculée maintenant. Pour l'avenir (documenté, non implémenté) :

- pas de moyenne des niveaux ;
- plusieurs sources faibles ne font pas HIGH ;
- une confiance affichée exposera le nombre de sources indépendantes concordantes, la meilleure confiance individuelle, les conflits, la portée et la revue humaine ;
- un conflit plafonne la confiance et reste visible.

## L. Pilote

`data/flore/pilote-multisource/` (hors git), construit par `5D_B0DE_pilot_build.py`. Sortie déterministe.

7 taxons, tous parmi les 21 fiches B0a :

- bryophyte 81, synonyme dans TAXREF ;
- hépatique 89 ;
- prêle 277 ;
- fougère 309 ;
- gymnosperme 403 ;
- ligneux 725 ;
- ligneux 691, capture dégradée.

| Élément | Nombre |
|---|---|
| Sources décrites | 6 (Flore forestière T1, TAXREF 18.0, SRGS BFC 2023, guide CNPF chênes 2020, guide CNPF Douglas 2020, publication IGN SER 2011) |
| Distributions | 8 (dont 3 pour TAXREF) |
| Relations entre sources | 4 |
| Assertions | 16 : 14 issues de la Flore (optimum hydrique et trophique dérivés B0c) + 2 issues du SRGS (association d'habitat, Bourbonnais, p. 20, folio 19) |
| Comparaisons | 2, toutes deux `PARTIALLY_OVERLAPPING` (309 et 725 : optimum trophique acide contre présence en chênaies acidiphiles régionales) |
| Recherches sans assertion comparable | 3 (guide Douglas, SRGS pour le Douglas, guide chênes) |
| Corroboration | 14 `SINGLE_SOURCE`, 2 `NOT_APPLICABLE` (folio 691, non évaluable) ; **0 confirmation, 0 conflit** |
| source_exclusive | 14 `true`, 2 `null` |

Variable effectivement comparée : l'optimum trophique, contre l'association d'habitat, pour 2 taxons.

Limite : aucune base écologique institutionnelle indépendante n'est accessible et comparable pour l'instant.

- EcoPlant (AgroParisTech / INRAE) : accès restreint, `SOURCE_CANDIDATE`.
- Baseflor : non institutionnelle, candidate secondaire seulement.
- Catalogues de stations CNPF : non chargés.
- Les sources CNPF déjà présentes donnent des itinéraires sylvicoles ou des descriptions de peuplements, pas des préférences du taxon.

D'où **`PILOT_SOURCE_ACCESS_LIMITED`**.

## M. AppPlantProfile futur (non créé)

Il devra afficher :

- le taxon canonique (CD_NOM, CD_REF, version, statut du rattachement) ;
- les valeurs par variable ;
- une source principale visible (choix d'affichage, jamais suppression des autres) et les autres sources ;
- les conflits, les territoires et la portée ;
- la confiance par assertion ;
- les droits ;
- `source_exclusive` et le nombre de corroborations indépendantes.

Toute valeur synthétique offrira « voir les sources » et dira pourquoi elle est affichée.

## N. Contrôles

`data/flore/validation/5D_B0DE_checks.py` → `5D_B0DE_checks_result.json` : **PASS, 29/29**.

- Contrôles : `C-MULTISOURCE-SOURCE`, `C-INDEPENDENCE`, `C-EQUIVALENCE`, `C-CONFLICT`, `C-TERRITORY-SCOPE`, `C-NO-WINNER`, `C-SOURCE-EXCLUSIVE`, `C-TAXREF-NOT-ECOLOGICAL`, et `C-NO-SIMULATED-HUMAN`.
- Tests positifs 3/3 : pilote ; deux sources fictives indépendantes → CONFIRMED ; national contre régional → pas de conflit.
- Tests négatifs B0d **12/12** :
  - même source comptée deux fois ;
  - source dérivée comptée indépendante ;
  - donnée régionale présentée comme nationale ;
  - valeurs incompatibles marquées CONFIRMED ;
  - assertion sans source ;
  - `source_exclusive` faux sans seconde source, puis vrai avec une seconde source équivalente ;
  - valeur gagnante ;
  - conflit masqué ;
  - TAXREF utilisé comme source écologique ;
  - même éditeur traité comme indépendant ;
  - recouvrement partiel compté comme confirmation.

Les sources de test sont fictives (`src:test-…`) et ne sont jamais écrites sur disque.

## O. Décisions ouvertes

1. Choisir une base écologique institutionnelle indépendante (EcoPlant sur demande d'accès, catalogues de stations CNPF régionaux, autre) pour une vraie corroboration.
2. Décider si un emboîtement territorial documenté (national ⊃ régional) peut confirmer.
3. Valider humainement les deux comparaisons `PARTIALLY_OVERLAPPING`.
4. Faire le rattachement taxonomique formel des noms vernaculaires du SRGS (« fougère aigle », « chêne sessile »), aujourd'hui repris par la fiche correspondante.

## P. Statut final

**B — OUI SOUS CONDITIONS.** Le modèle est assez stable pour alimenter progressivement le corpus.

Conditions :

- seconde source écologique indépendante à acquérir (`PILOT_SOURCE_ACCESS_LIMITED`) ;
- revue humaine des comparaisons ;
- vocabulaires B0c encore PROVISIONAL ;
- pilote herbacé réel (10 à 20 fiches) avant toute extraction de masse.

Aucune valeur gagnante n'est définie.

**STOP — 5D-C, 5D-D2, B1 et 5D-E ne sont pas commencés.**
