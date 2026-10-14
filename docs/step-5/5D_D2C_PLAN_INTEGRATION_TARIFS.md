# 5D-D2c — Plan d'intégration des tarifs de cubage réels

Première rédaction : 2026-10-12. **Révision du 2026-10-13 : plan aligné sur les 19 arbitrages validés** de
`5D_D2C_DECISIONS_METIER.md` (§ 1 et § 2). Nature : **conception, aucune implémentation.** Aucun moteur, migration,
interface ou donnée n'est modifié par ce document ; aucune formule réelle n'est activée. Le plan **réutilise**
`@foret/cubage`, `@foret/caliper-inventory`, la migration 0036 et les référentiels 0010 / 0034 / 0035 ; il ne crée pas
d'architecture parallèle. Références : `5D_D2C_AUDIT_TARIFS_REELS.md`, `5D_D2C_CATALOGUE_SOURCES.md`.

Une décision validée **n'est pas** une fonctionnalité développée. Les points encore ouverts (R-01 à R-11) sont listés dans
`5D_D2C_DECISIONS_METIER.md` § 4 ; un lot qui en dépend ne démarre pas avant leur arbitrage.

## 1. Statut des éléments

| Élément | Statut |
|---|---|
| Architecture `@foret/cubage` + 0036 (choix explicite, barrières, définition du volume, contrôles rejoués) | **validé** (Docker 4/4 dans le périmètre testé, `1f8964d`) |
| 19 arbitrages D2C-D1 à D13, Q-T1 à Q-T6 | **décidés**, non développés |
| Schaeffer rapide et lent (formules, classe A) | décidés pour intégration en **BROUILLON** ; activation **en attente de sources** (nature du volume, R-08) |
| Cubage à DMM fixe (principe CRPF 2013) | **en attente** : entrées Q-T3 (lot D) et confirmation de l'anomalie A-05 |
| Schaeffer intermédiaire | **décidé : catalogue documentaire, jamais activé** tant que A-01 est ouverte (Q-T2) |
| Schaeffer très lent, deux entrées ; ONF 1980 ; annexes d'aménagement ; Lapasse ; EMERGE ; IGN ; Vallet ; Longuetaud | **en attente de sources** |
| Chaudé, Dagnelie, Algan (tables), Lapasse | **restreint juridiquement** — bibliothèque personnelle seulement, sous droits établis (Q-T6) |
| Formules géométriques de grume | **pas avant arbitrage** ; aucune donnée de grume (`LOG_DATA_NOT_AVAILABLE`) |
| Correction de pente, calage du numéro par arbres échantillons, correction de hauteur de mesure par décroissance | **reportés** à des phases scientifiques dédiées (D2C-D2, D2C-D11, D2C-D12) |

## 2. Effets des décisions sur l'architecture

| Composant | Effet attendu | Lot |
|---|---|---|
| `@foret/dendro` / `@foret/volume-tariff` | inchangés (résultats historiques et Combes) ; voie volume déclarée dépréciée ; garde interdisant `computeVolume` / `selectTariff` hors tests et chemins historiques listés | B |
| Catalogue 0010 `ref.volume_tariff_version` | conservé tel quel ; son devenir (gel ou non pour les tarifs réels) **n'est pas arbitré** (R-11) ; gardes 4C inchangées | après R-11 (hors lot B) |
| `@foret/cubage` (types, catalogue, moteur) | statuts fonctionnels BROUILLON / EXPÉRIMENTAL / VALIDÉ dérivés des statuts techniques ; 5 exigences D2C-D6 à l'activation VALIDÉ ; compatibilité méthode ↔ profil d'écorce ; portée « Reste des arbres » ; affectation de référence vs calcul comparatif ; total partiel libellé ; nouvelles entrées (Q-T3) ; règle d'arrondi de méthode | C, D, G |
| Migration 0036 | **non modifiée** ; extensions par une ou plusieurs migrations nouvelles (0037 et suivantes), compatibles avec les données existantes | C, D, F, H |
| `@foret/caliper-inventory` | seuil avec opérateur et grandeur ; exceptions de hauteur de mesure par règle de protocole ; règle de protocole pour classe traversée ; arbre limite retenu / exclu ; base de surface | C, D, F |
| Campagnes (`inv.inventory_campaign`) | seuil obligatoire pour les nouvelles campagnes (critère R-07) ; profil d'écorce choisi une fois | C |
| Profils et protocoles (0010, 0034) | règles d'exception de hauteur ; règle de classe traversée ; inclusion des bornes de classe explicite | C |
| Arbres et placettes (0011, 0035) | décision retenu / exclu d'arbre limite ; hauteur marchande, DMM, provenance ; nature de surface et surface horizontale validée | D, F |
| Agrégations | essence (existe) ; placette, peuplement, UG, propriété (D2c.4) sans double comptage | F |
| Restitutions et exports PSG | 3 décimales exactes pour tout volume ; unités m³ / stère distinctes ; résultats partiels libellés ; méthode et version citées | G |
| Sources et droits | identité du vérificateur, auto-vérification visible, preuve d'autorisation, intégré vs bibliothèque personnelle | C, H |

## 3. Tableau des correspondances base → moteur (première version, D2C-D11)

Relevé sur le schéma de `1f8964d` (migrations 0006, 0010, 0011, 0020, 0021, 0034, 0035, 0036). Il doit être revérifié et
complété avant le lot F ; **aucune relation absente n'est supposée**.

| Grandeur du moteur | Source en base | Relation réelle | État |
|---|---|---|---|
| Propriété | `core.property` | — | existe |
| Parcelle forestière | `core.forest_parcel` (→ propriété) | — | existe |
| Unité de gestion | `core.management_unit` (→ parcelle, propriété) ; versions `core.management_unit_version` | — | existe |
| Peuplement | `inv.stand_state` (→ version d'UG, campagne facultative) | état de peuplement décrit par observation, pas d'entité « peuplement » distincte | partiel |
| Campagne | `inv.inventory_campaign` (→ propriété ; protocole principal **facultatif**) | aucune relation vers UG ou parcelle | existe |
| Strate | `inv.stratum` (→ campagne ; **libellé** tel qu'écrit, protocole) | aucune relation vers UG | existe (libellé) |
| Placette | `inv.plot` (→ campagne) ; `inv.plot_revision` (→ strate, protocole, `area_entered_ha`, `radius_m_entered`, `slope_pct_entered`, `area_fraction_entered`) | **aucune relation placette → UG / peuplement / parcelle** (R-05) | partiel |
| Décision d'inclure / exclure une placette | `inv.plot_calculation_decision` | — | existe |
| Plan d'échantillonnage | `ref.inventory_protocol_version.sampling_method` (`full_census`, `fixed_area_plot`, `concentric_plot`, `relascope`…) , `measurement_mode` | — | existe |
| Surface horizontale | `area_entered_ha` (nature **non enregistrée**) ; `slope_pct_entered` ; `slope_correction` du protocole | nature et surface horizontale validée absentes | absent |
| Seuil de précomptage | `ref.measurement_profile_threshold` (valeur, unité, grandeur, opérateur, périmètre, source) | profil → version de protocole → campagne / révision de placette | existe |
| Hauteur nominale | `ref.inventory_measurement_profile.nominal_height_*` ; `ref.dbh_class_convention.dbh_measure_height_m` | — | existe |
| Arbre | `inv.tree_measurement` (→ révision de placette, libellé d'essence, `dbh_cm`, `dbh_measure_height_m`, `total_height_m`) | — | existe |
| Essence | `inv.species_label` → `inv.species_label_interpretation` (confirmée) → `ref.species` (`species_group` conifer / broadleaf) | — | existe |
| Détail de mesure | `inv.tree_measurement_detail` (grandeur, valeur brute, unité, hauteur NOMINAL / ACTUAL, motif, arbre limite observé) | — | existe |
| Classes | `ref.dbh_class_scheme`, `ref.dbh_class`, `ref.dbh_class_convention(_value)` (`min_cm`, `max_cm`, diamètre représentatif) ; `inv.tally` | inclusion des bornes implicite | existe |
| Choix de tarif, volumes saisis, exécutions, valeurs | 0036 (→ campagne, `tree_measurement`) | aucune relation vers placette, UG, propriété autre que par la campagne | existe |

## 4. Changements de schéma et de moteurs nécessaires (à programmer par lots)

**Schéma (migrations nouvelles, aucune modification des anciennes) :**

1. Campagne : profil d'écorce (référence à un profil : habituel, IGN, personnalisé) ; seuil obligatoire pour une nouvelle
   campagne (contrainte selon R-07) ; marque « campagne historique, seuil inconnu ».
2. Référentiel des profils d'écorce : profil → règle par catégorie (`conifer` / `broadleaf`) ou par essence → `OVER_BARK` /
   `UNDER_BARK` ; version, auteur, date.
3. Profils de mesure : règles d'exception de hauteur de mesure (motif admis, calculs compatibles) ; règle de classe traversée
   par le seuil ; inclusion des bornes de classe explicite.
4. Arbre : décision d'arbre limite retenu / exclu, justification, protocole ; hauteur marchande (ou de découpe), DMM, et
   provenance de chaque mesure (`FIELD_MEASURED`, `ESTIMATED`, `CALCULATED`, `IMPORTED`), unité, méthode.
5. Placette : nature de la surface saisie, surface horizontale validée, provenance et méthode de correction.
6. Lien placette (ou strate) → UG / peuplement par décision humaine (forme selon R-05).
7. Catalogue de méthodes : marque « expérimental » (R-06) ; identité du vérificateur et date ; auto-vérification visible ;
   conditions de calage ; règle d'arrondi de méthode (R-09) ; preuve d'autorisation (pièce jointe) ; plage de numéros par
   fiche (déjà possible par borne d'entrée).
8. Choix de tarif : portée « Reste des arbres » ; distinction affectation de référence / calcul comparatif.
9. Conversion stère : coefficient, source, contexte, conservés avec le résultat (R-10 pour l'unité).

**Moteurs (nouvelles versions de spécification `CUBAGE_INPUT_SPEC`, `METHOD_CONTENT_SPEC` ; empreintes historiques
inchangées) :** `@foret/cubage` (statuts, compatibilité d'écorce, reste des arbres, total partiel, entrées Q-T3, arrondi de
méthode, conversion stère facultative) ; `@foret/caliper-inventory` (opérateur `UNKNOWN` bloquant, exceptions de hauteur,
règle de classe traversée, arbres limites, base de surface) ; nouveau formateur d'affichage à 3 décimales ; orchestrateur
D2c.4. `@foret/dendro` : **aucune modification** (garde externe).

## 5. Lots de développement, dans l'ordre des dépendances

| Ordre | Lot | Contenu | Dépend de | Justification de l'ordre |
|---|---|---|---|---|
| 1 | **A — Inscription des décisions** | 19 arbitrages, écarts avec le code, points ouverts (fait dans ce document et dans `5D_D2C_DECISIONS_METIER.md`) | — | base de tous les lots |
| 2 | **B — Protection de l'ancien moteur** | test de garde statique : aucun import de `computeVolume`, `selectTariff`, `computeInventoryUnit` (avec `input.volume`) hors liste blanche (tests de `dendro`, test de comparaison de `caliper-inventory`, chemins historiques nommés) ; dépréciation documentée ; **indépendant de R-11** (le devenir du catalogue 0010 n'est pas traité par ce lot) | A | sans schéma, risque minimal ; exigé **avant** D2c.4 (Q-T5) |
| 3 | **C — Catalogue scientifique et conventions** | statuts BROUILLON / EXPÉRIMENTAL / VALIDÉ (R-06) ; 5 exigences D2C-D6 ; vérificateur ; profils d'écorce de campagne ; seuil obligatoire (R-07) ; règles de protocole (exceptions de hauteur, classe traversée, bornes) ; arrondi de méthode (R-09) ; preuve d'autorisation | A, B ; R-06, R-07, R-09 | prérequis de toute fiche réelle et du contrôle d'écorce |
| 4 | **D — Mesures supplémentaires** | hauteur marchande, DMM, provenance des mesures ; arbre limite retenu / exclu ; entrées correspondantes du moteur ; champs facultatifs, obligatoires seulement si la méthode les exige | C | les fiches qui en ont besoin (DMM, deux entrées) viennent après |
| 5 | **G1 — Restitution (moteur)** | total partiel libellé (effectifs, motifs, limites ; R-04) ; formateur 3 décimales ; unités m³ / stère distinctes ; conversion stère facultative (R-10) ; règles de comparaison (R-01) | C | doit précéder D2c.4, qui agrège |
| 6 | **E — Premières fiches vérifiées** | Schaeffer rapide et lent en **BROUILLON**, contenu FORMULA, contrôles tirés de Massenet pp. 19 et 21 ; Schaeffer intermédiaire en fiche documentaire `NOT_LOADED` (A-01) ; plages de numéros selon la source ; **aucune activation** sans les 5 exigences et R-08 | C (et D pour DMM fixe) | indépendant de D2c.4 ; utilise les statuts du lot C |
| 7 | **F — D2c.4, liaison base → moteur** | tableau des correspondances validé (§ 3) ; lien placette → UG (R-05) ; surface horizontale ; plein vs échantillonnage ; agrégats placette, peuplement, UG, propriété sans double comptage | B, C, D, G1 ; R-05 | le plus gros lot ; ne démarre qu'après la garde du lot B |
| 8 | **H — Bibliothèque de barèmes personnels** | saisie de tables et formules du gestionnaire, provenance, droits, vérificateur, contrôles ; tiers protégés seulement sous droits établis | C, D | réutilise C ; indépendant de F |
| 9 | **G2 — Restitution PSG** | écrans, tableaux, rapports, exports PSG avec méthode, version, définition du volume, limites | F | dépend des agrégats |

## 6. Tests et critères d'acceptation

Correspondance avec les 19 vérifications demandées :

| # | Vérification | Lot | Critère d'acceptation |
|---|---|---|---|
| 1 | Classes et bornes exactes | C | d = 7,5 → classe 10 ; d = 12,5 → classe 15 ; d = 12,4999 → classe 10 ; convention du gestionnaire jamais écrasée par une autre |
| 2 | Seuils de précomptage | C | nouvelle campagne sans seuil refusée ; historique sans seuil conservée, extrapolation bloquée ; opérateur `UNKNOWN` bloquant |
| 3 | Hauteur de mesure exceptionnelle | C, D | hauteur ≠ nominale sans règle → motif affiché, calcul bloqué ; avec règle de protocole compatible → accepté et tracé ; aucune conversion vers 1,30 m |
| 4 | Arbres limites | D | statut, décision, justification, protocole conservés ; aucun arbre ajouté ou retiré par le cubage |
| 5 | Cubage par diamètre individuel | E | valeurs de contrôle de la source rejouées (tolérance = arrondi imprimé) |
| 6 | Cubage par classes | C, E | refusé sans convention ACTIVE ou sans acceptation explicite ; marqué estimation |
| 7 | Numéro Schaeffer explicite | E | absent → `SELECTION_PARAMETER_MISSING` ; hors plage de la fiche → refus ; numéro cité dans l'exécution |
| 8 | Sélection par essence et « Reste des arbres » | C | le reste couvre exactement les arbres non couverts par une affectation de référence |
| 9 | Chevauchements | C | deux affectations de référence sur un arbre → `SELECTION_AMBIGUOUS` |
| 10 | Absence de double comptage | C, F | somme des volumes par arbre = total ; un arbre dans une seule placette, une seule UG |
| 11 | Compatibilité d'écorce | C | méthode sur écorce pour un résineux au profil habituel → refus motivé |
| 12 | Conversions non justifiées refusées | C, G1 | aucune conversion écorce ; stère seulement avec coefficient sourcé et conservé |
| 13 | Volumes partiels et non évaluables | G1 | effectifs inventoriés / cubés / non cubés et motifs ; inconnu ≠ 0 ; aucune extrapolation |
| 14 | 3 décimales | G1 | 1,847 ; 1 254,320 ; 185,475 m³/ha ; total calculé avant arrondi |
| 15 | Arrondis prescrits par une source | C, G1 | appliqués seulement si déclarés dans la fiche, au moment déclaré |
| 16 | Provenance et droits des barèmes | C, H | VALIDÉ refusé sans les 5 exigences ; droits `UNKNOWN` inactifs ; auto-vérification visible |
| 17 | Aucune sélection automatique par `dendro` | B | test de garde rouge si un nouveau chemin appelle `computeVolume` / `selectTariff` |
| 18 | Reproductibilité | tous | même entrée → même empreinte ; méthode et version citées |
| 19 | Tests historiques conservés | tous | Combes 26/26 à empreintes identiques ; 5C, D2b.1, D2c inchangés |

Chaque lot qui touche le code : tests unitaires, tests de mutation sur les nouvelles barrières, non-régression locale, puis les
**quatre validations Docker** déjà utilisées (`run-4d`, `run-5b`, `run-5c`, `run-5da`), complétées par la suite D2c (tests
SQL D2C et auto-contrôle des mutations) pour tout lot qui modifie 0036 par une migration nouvelle ou `@foret/cubage`. Les
exécutions locales ne valent pas validation Docker. **La réussite des tests ne vaut pas validité scientifique d'un tarif.**

Données de test : deux catégories jamais mélangées — **fictives** (`SYNTHETIC_TEST_ONLY`, jamais au niveau plateforme, marquées
dans chaque exécution) et **authentifiées** (valeurs relevées dans la source, avec document, page et tolérance d'arrondi).

## 7. Barèmes personnels (Q-T4, Q-T6)

Voie existante réutilisée : `LOCAL_TARIFF` ou `VOLUME_TABLE`, portée organisation, diffusion `NOT_DIFFUSIBLE` par défaut. À
ajouter (lots C, H) : document source, auteur, date, version, droits d'utilisation et de diffusion distincts, preuve
d'autorisation, définition du volume, paramètres, au moins trois valeurs de contrôle indépendantes lorsque la méthode s'y
prête, personne ayant saisi, personne ayant vérifié (signalement si identique), historique par versions. Un barème vérifié par
le gestionnaire n'est pas VALIDÉ sans les 5 exigences D2C-D6. L'achat d'un ouvrage n'est pas une autorisation de reproduction.
Les tables protégées ne sont jamais livrées avec l'application.

## 8. Protection de l'application PSG

Le cubage n'est qu'une partie du logiciel. Chaîne à conserver intégralement :

Propriété / foncier → parcelles forestières → unités de gestion → subdivisions justifiées → campagnes d'inventaire →
diagnostic des peuplements → diagnostic stationnel → pédologie → flore indicatrice → contraintes → objectifs → prescriptions
sylvicoles → calendrier des coupes et travaux → restitution PSG.

Modules de la feuille de route : foncier et cadastre ; cartographie et SIG ; peuplements et inventaires ; stations
forestières ; sols et pédologie ; flore indicatrice ; référentiels SRGS ; diagnostics sylvicoles ; planification des coupes et
travaux ; génération des PSG.

**Le module flore est encore très incomplet : l'intégration du très grand nombre d'espèces végétales manquantes reste un
chantier majeur non terminé.** Il conditionne la qualité du diagnostic de station et du PSG, pas le calcul de cubage. Aucun lot
de ce plan ne touche aux stations, à la pédologie, à la flore ni au SRGS. L'application n'est pas achevée.
