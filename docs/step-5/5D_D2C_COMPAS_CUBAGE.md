# 5D-D2c — Inventaire au compas forestier et module de cubage indépendant

**Statut : IMPLÉMENTÉ LOCALEMENT (moteurs purs + migration 0036) — NON VALIDÉ SOUS DOCKER.** Branche
`feat/inventaire-compas-cubage` (depuis `main` @ `27718dd`, tag `baseline-5d-d2b1-2026-10-12`) ; aucun commit, aucune
fusion, aucun tag. Aucune méthode de cubage réelle n'est chargée ; tous les tests utilisent des données et des méthodes
**synthétiques**, jamais présentées comme des tarifs applicables. Aucune validation scientifique, juridique ni humaine n'est
simulée.

## A. Lot, périmètre, place dans la feuille de route

| Élément | Décision |
|---|---|
| Identifiant | **5D-D2c** (« inventaire au compas et cubage ») ; la numérotation D2b est conservée : D2b.2 relascope, D2b.3 pente, D2b.4 campagnes, D2b.5 métriques génériques (`stand_metric`) |
| Sous-lots | D2c.1 moteur compas ; D2c.2 catalogue de cubage ; D2c.3 choix, calcul, comparaison ; **D2c.4 orchestrateur base → compas → cubage → enregistrement : NON COMMENCÉ** (correspondance arbitrée par D2C-D11 le 2026-10-13, non développée ; points R-05 et suivants ouverts — § I) |
| Insertion | après D2b.1 (profil de mesure, conversion c/π, seuil) dont il réutilise les notions ; indépendant de D2b.2–D2b.5 (le relascope reste D2b.2 ; la correction de pente reste D2b.3 et la surface non horizontale est ici NON_EVALUABLE) ; **avant** 5D-D3 (diagnostics), qui aura besoin de volumes traçables |
| Hors périmètre | relascope, placettes concentriques, pente, placettes permanentes, Hdom (déjà dans `@foret/dendro`), classement en produits, cubage de grumes réelles, station, sol, flore, diagnostics, PSG, interface et API |

Chaîne métier respectée : observation brute (`inv.tree_measurement`, détails D2b.1) → calcul (moteurs purs, exécutions
immuables) → choix humain (méthode, motif) → résultat tracé. Les autres modules ne sont pas considérés comme terminés.

## B. Audit des fonctionnalités existantes (2026-10-12)

| Fonctionnalité | Où | État |
|---|---|---|
| Inventaire en plein, placettes fixes, concentriques, relascope, personnalisées ; facteur d'expansion | `@foret/dendro` (`expansion.ts`) | **existant et testé** (D-*) ; non branché à la base |
| N/ha, G/ha, Dm, Dg, composition, classes de diamètre, Hdom | `@foret/dendro` | **existant et testé** ; exige un diamètre numérique pour chaque arbre (une lecture de classe rend tout le calcul invalide) ; aucun total dans le périmètre inventorié ; surface absente → calcul invalide |
| Volume à l'hectare | `@foret/dendro` + `@foret/volume-tariff` | **existant mais incomplet** : sélection **automatique** d'un tarif ACTIVE (`selectTariff`), formule seule, aucune table, aucun auteur / édition / droits / statut scientifique / écorce / découpe, aucun total, aucune comparaison |
| Comptages par classe (fiches), estimateurs rapport et moyenne, couverture, empreinte | `@foret/inventory-engine` (4C) | **existant et testé** ; mesures individuelles refusées (`TREE_MEASUREMENTS_NOT_SUPPORTED`) ; volume toujours `NO_ACTIVE_TARIFF` |
| Circonférence → diamètre (c/π), moyenne de deux lectures, test de seuil, catégorie | `@foret/measurement-engine` (D2b.1) | **existant et testé** ; lecture de classe ≠ mesure (`CLASS_READING_NOT_A_MEASURE`) |
| Stockage des relevés individuels | `inv.tree_measurement` (0011), `inv.tree_measurement_detail` (0035) | **existant** (diamètre, hauteur de mesure, hauteur totale, essence telle qu'écrite) |
| Tarifs en base | `ref.volume_tariff_version` (0010) | **incomplet** (formule seule, métadonnées absentes) ; aucun tarif ACTIVE |
| Totaux dans le périmètre, effectifs par essence × classe, distribution | — | **absent** → D2c.1 |
| Catalogue complet des méthodes, choix motivé, volumes saisis, simulations, comparaison | — | **absent** → D2c.2 / D2c.3 / 0036 |
| Référentiels et paramètres manquants | — | aucun tarif / table / équation sourcé et sous droits ; aucune convention de diamètre représentatif ACTIVE ; seuils et hauteurs nominales des protocoles réels non déclarés ; classement en produits et règles de découpe absents |
| Décisions métier | arbitrées le 2026-10-13 (non développées) | § I et `5D_D2C_DECISIONS_METIER.md` |

## C. Conception

- **Séparation** : `@foret/caliper-inventory` ne contient aucun cubage ; `@foret/cubage` consomme son résultat sans le
  modifier. Un inventaire existe sans cubage ; changer de méthode = nouveau calcul sur la même empreinte d'inventaire.
- **Réutilisation** (aucune duplication) : surface terrière individuelle de `@foret/dendro` (π d²/4) ; estimateurs de 4C
  (`estimate` : rapport Σy/Σa ou moyenne des y/a, erreur-type de Cochran) ; validation des estimateurs de
  `@foret/inventory-protocol` ; expressions de `@foret/expression` ; unités de `@foret/units` ; empreinte canonique de
  `@foret/canonical`. Cohérence vérifiée : mêmes arbres → mêmes N/ha et G/ha que `@foret/dendro` (CAL-42).
- **Traçabilité** : empreinte des entrées d'inventaire (ordre de saisie indifférent) ; empreinte de cubage (inventaire,
  empreintes de contenu des méthodes, choix, paramètres, volumes saisis, territoire ; auteurs, dates et motifs hors
  empreinte comme en 4C) ; chaque volume porte méthode, version, empreinte de contenu, origine (méthode ou saisie),
  définition du volume, marques « approximation » et « synthétique ».
- **Unités** : diamètre cm, hauteur m, G m², G/ha m²/ha, volume m³ (dm³ converti), V/ha m³/ha ; le **stère n'existe pas**
  dans le catalogue d'unités et n'est jamais converti.
- **Aucune valeur par défaut** : hauteur nominale, seuil, schéma de classes, convention, surfaces, estimateur, méthode,
  paramètres et territoire viennent de l'appelant ; leur absence produit `NON_EVALUABLE` motivé.

## D. Inventaire au compas — `@foret/caliper-inventory` (D2c.1)

Entrées : arbres (essence, diamètre MEASURED, CONVERTED_FROM_CIRCUMFERENCE avec référence au calcul D2b.1, CLASS_READING
ou NONE ; hauteur de mesure NOMINAL / ACTUAL / UNKNOWN ; hauteur totale si mesurée ; placette), plan (`full_census` avec
surface et base de surface, `fixed_area_plot` avec placettes, surfaces, base et estimateur explicite ; tout autre plan :
`SAMPLING_DESIGN_NOT_IMPLEMENTED`), seuil de précomptage (déclaré avec opérateur et source, ou non déclaré), hauteur
nominale, schéma de classes, convention de diamètre représentatif.

Règles :
1. Un diamètre n'est utilisable (G, classe, seuil, cubage) qu'à la hauteur de référence déclarée : hauteur nominale non
   déclarée → `REFERENCE_HEIGHT_UNDECLARED` ; hauteur réelle différente → `MEASUREMENT_HEIGHT_MISMATCH` ; inconnue →
   `MEASUREMENT_HEIGHT_UNKNOWN`.
2. **Une classe n'est jamais une mesure** : elle compte dans les effectifs et dans sa classe ; G et statistiques de
   diamètre restent `NON_EVALUABLE` (`CLASS_READING_NOT_A_MEASURE`) ; un diamètre représentatif n'est appliqué qu'avec une
   convention ACTIVE explicite, et le résultat est marqué **approximation** (méthode `…_with_class_representative`) ; les
   statistiques de diamètre de l'échantillon le refusent toujours.
3. Seuil : une lecture de classe ne tranche que si la classe est entièrement d'un côté du seuil ; sinon population
   `UNRESOLVED` → effectifs de population et extrapolation `NON_EVALUABLE` ; un arbre sous le seuil est conservé et compté
   dans les relevés, hors population.
4. Essence absente ou hors référentiel : comptée à part (`__SPECIES_MISSING__`, `__SPECIES_UNKNOWN__:<code>`), jamais
   rattachée.
5. Résultats dans le périmètre : effectifs relevés (total, essence), effectifs de population (total, essence, classe,
   essence × classe), G (somme sur arbres à G disponible, sinon `BASAL_AREA_NOT_AVAILABLE`), Dm / Dg / min / max de
   l'échantillon (non pondérés, signalés comme tels).
6. À l'hectare (N/ha, G/ha, Dg à partir de G/ha et N/ha) seulement si : seuil déclaré, population résolue, surface connue
   et horizontale, estimateur explicite compatible (`area_weighted` ou `mean_per_plot`, placettes vides = 0) ; sinon
   `THRESHOLD_UNDECLARED`, `INVENTORIED_AREA_MISSING`, `PLOT_AREA_MISSING`, `AREA_NOT_HORIZONTAL`, `ESTIMATOR_MISSING`,
   `ESTIMATOR_OPTION_INCONSISTENT`, `ESTIMATOR_OPTION_NOT_IMPLEMENTED`. Erreur-type de 4C pour les placettes ;
   `not_applicable` pour le plein.

## E. Catalogue de cubage — `@foret/cubage` et migration 0036 (D2c.2)

Une **version de méthode** porte : identifiant stable (`code`) et version, nom, famille (`ONE_ENTRY_TARIFF`,
`TWO_ENTRY_TARIFF`, `MULTI_ENTRY_TARIFF`, `VOLUME_TABLE`, `VOLUME_EQUATION`, `LOG_SCALING`, `LOCAL_TARIFF`,
`MANUAL_VOLUME`), auteur ou organisme, document source, édition, date telle qu'écrite, droits (`UNKNOWN`, `NOT_GRANTED`,
`INTERNAL_USE_GRANTED`, `REDISTRIBUTION_GRANTED`, `OPEN_LICENCE`, `OWN_DATA`) et diffusion, statut scientifique
(`NOT_ASSESSED`, `TRANSCRIBED_UNVERIFIED`, `SOURCE_VERIFIED`, `HUMAN_VALIDATED`, `PROVIDED_BY_MANAGER`,
`SYNTHETIC_TEST_ONLY`), essences, portée territoriale justifiée, limites de station (texte), grandeurs d'entrée et unités
(diamètre, hauteur totale, paramètre de choix tel qu'un numéro de tarif), domaine de validité (bornes incluses),
**définition exacte du volume** (nature `BOIS_FORT_TIGE` / `BOIS_FORT_TOTAL` / `TOTAL_AERIAL` / `MERCHANTABLE_STEM` /
`LOG` / `OTHER`, libellé de la source, écorce, découpe, unité), contenu (`NOT_LOADED` motivé, `FORMULA`, `TABLE` à cellules
sans interpolation) et valeurs de contrôle de la source.

Utilisable dans un calcul seulement si : ACTIVE (acte humain), structure valide, source, droits d'usage, statut
`SOURCE_VERIFIED` / `HUMAN_VALIDATED` (ou `PROVIDED_BY_MANAGER` pour un tarif local `OWN_DATA`, ou `SYNTHETIC_TEST_ONLY`
signalé), contenu chargé, valeurs de contrôle fournies et **rejouées avec succès à chaque calcul**. `LOG_SCALING` :
`LOG_DATA_NOT_AVAILABLE` (aucune donnée de grume dans un inventaire sur pied) ; `MANUAL_VOLUME` n'est pas une méthode.

Migration **0036_volume_method_catalogue.sql** (nouvelle ; aucune migration existante modifiée ; `ref.content_hash`
inchangée ; ne dépend que de 0001 → 0011) :

| Table | Rôle |
|---|---|
| `ref.volume_method_version` | catalogue versionné (colonnes communes 0010 : portée plateforme / organisation, DRAFT → ACTIVE → ARCHIVED, source obligatoire, empreinte posée par la base, RLS, audit) ; garde : unité de sortie volumique, essences du référentiel, entrées typées, domaine par entrée ; activation : droits, statut scientifique, contenu chargé, cohérence famille / contenu, valeurs de contrôle ; méthode synthétique jamais au niveau plateforme ; volume saisi jamais activable |
| `inv.volume_method_assignment` | choix explicite (tous les arbres, essences, groupe d'arbres de la campagne) d'une méthode ACTIVE, motif obligatoire, auteur et date posés par la base, paramètres déclarés par la méthode seulement ; immuable ; remplacement par une nouvelle ligne (`supersedes_id`, une seule fois) ; vue `volume_method_assignment_current` |
| `inv.volume_manual_entry` | volume saisi par arbre, unité volumique, définition du volume, note, auteur ; immuable ; correction = nouvelle ligne sur le même arbre |
| `inv.volume_calculation_run` | simulation : entrées canoniques, empreinte recalculée par la base, empreinte d'inventaire, choix en vigueur cités (identiques à ceux des entrées), volumes saisis en vigueur, méthodes ACTIVE ; empreintes de contenu et marque synthétique posées par la base ; immuable — **l'historique des simulations est la liste des exécutions** |
| `inv.volume_calculated_value` | volume d'arbre ou d'agrégat (total, essence, classe, produit) COMPUTED avec définition, NON_EVALUABLE motivé, ou hors population ; origine tracée (choix cité et méthode du choix, ou saisie citée) ; volume par produit toujours NON_EVALUABLE ; immuable |

Sécurité : RLS forcée et audit sur les 5 tables ; garde de portée en écriture `inv.guard_volume_write_scope()` (SECURITY
INVOKER) avant tout contrôle ; **aucune fonction SECURITY DEFINER** ; une méthode d'une autre organisation donne la même
réponse qu'une méthode inexistante (23503). La base **ne recalcule pas les volumes** (elle n'évalue pas les formules) : leur
exactitude repose sur le moteur pur, ses tests et l'empreinte vérifiée.

## F. Choix, calcul et comparaison — `@foret/cubage` (D2c.3)

- Volume d'un arbre : seulement par **le** choix qui le couvre ; aucun choix → `NO_METHOD_SELECTED` (même si une seule
  méthode existe) ; deux choix applicables → `SELECTION_AMBIGUOUS` (aucune préséance implicite) ; volume saisi + choix →
  `MANUAL_AND_METHOD_CONFLICT`.
- Contrôles de compatibilité : essence absente ou hors référentiel, essence non couverte (`SPECIES_NOT_COVERED_BY_METHOD`),
  territoire inconnu ou non couvert, diamètre indisponible (motif de l'inventaire), diamètre représentatif non accepté
  explicitement (`CLASS_REPRESENTATIVE_NOT_ACCEPTED`), hauteur requise non mesurée (`HEIGHT_REQUIRED_NOT_MEASURED`, jamais
  estimée), paramètre de choix absent, hors domaine (`OUT_OF_VALIDITY_DOMAIN`, aucune extrapolation), cellule de table
  absente (`TABLE_CELL_MISSING`, aucune interpolation), droits, statut, contenu, tests.
- Agrégats (total, essence, classe ; à l'hectare avec le contexte et l'estimateur de l'inventaire) : calculés seulement si
  **tous** les arbres du groupe ont un volume et **une même définition** ; sinon `TREE_VOLUMES_NON_EVALUABLE` (liste par
  motif) ou `VOLUME_DEFINITIONS_HETEROGENEOUS` ; aucun total partiel. Volume par produit : `PRODUCT_RULES_NOT_DEFINED`.
- Comparaison de deux simulations du **même** inventaire (`DIFFERENT_INVENTORY_INPUTS` sinon) : écart absolu et relatif
  seulement entre volumes de même définition (nature, écorce, découpe) ; sinon `VOLUME_DEFINITIONS_DIFFER`, valeurs
  restituées côte à côte sans écart ; avertissements (écorce non précisée, approximation de classe, volumes saisis, méthode
  synthétique, incertitudes non combinées). Aucune valeur arrondie par le moteur.
- Démonstration synthétique de bout en bout en mémoire : `node tooling/inventory/demo-compas-cubage.ts` (affichage à
  3 chiffres significatifs).

## G. Méthodes de cubage connues : état (aucune chargée)

Audit documentaire **sans recherche Internet** (règle de `CLAUDE.md`) : rien n'est présumé disponible, libre de droits ni
adapté ; toute méthode entrera au catalogue en `DRAFT`, `NOT_ASSESSED`, droits `UNKNOWN`, contenu `NOT_LOADED` motivé,
jusqu'à acquisition et vérification de la source et des droits.

| Référence | Nature probable (à vérifier sur la source) | Ce qu'il faut acquérir avant tout calcul | État |
|---|---|---|---|
| Tarifs Schaeffer | tarifs à une entrée indexés par un numéro de tarif (choix du numéro par le gestionnaire) | document source et édition, définition du volume (nature, écorce, découpe), domaine, droits, valeurs de contrôle ; méthode de choix du numéro (calage sur hauteurs) | NON CHARGÉ |
| Tarifs Algan | tarifs à une entrée anciens, apparentés | idem | NON CHARGÉ |
| Tables Chaudé | référence citée par l'utilisateur ; nature exacte (table ou tarif, entrées, volume) non établie | idem | NON CHARGÉ |
| Tarifs et équations de l'inventaire forestier national (IGN) | tarifs ou équations par essence ou groupe, à une ou deux entrées | publication, version, droits de réutilisation, définition du volume | NON CHARGÉ |
| Équations de volume publiées (littérature scientifique) | équations à plusieurs entrées, volume total ou bois fort | article, coefficients, domaine, licence | NON CHARGÉ |
| Tarifs locaux (ONF, coopératives, gestionnaire) | tarif local à une ou deux entrées | fourniture par le gestionnaire (`OWN_DATA`, `PROVIDED_BY_MANAGER`) avec définition du volume et contrôles | NON CHARGÉ |
| Cubage des grumes (formules géométriques et conventions commerciales) | volume d'une grume à partir de longueur et diamètre(s) | données de grumes (absentes de l'inventaire sur pied), convention commerciale et écorce | famille déclarée ; `LOG_DATA_NOT_AVAILABLE` |

Aucun coefficient, barème ni table n'est inventé ou recopié ; les droits des sources ne sont pas présumés.

> **Complément du 2026-10-12 (recherche documentaire, branche `research/d2c-tarifs-reels`)** : ce tableau, rédigé sans recherche Internet, est complété par `5D_D2C_AUDIT_TARIFS_REELS.md` (contrôle scientifique, calculs de contrôle, registre des anomalies, classification A/B/C/D), `5D_D2C_CATALOGUE_SOURCES.md`, `5D_D2C_DECISIONS_METIER.md` et `5D_D2C_PLAN_INTEGRATION_TARIFS.md`. L'état « NON CHARGÉ » de chaque ligne reste inchangé.

## H. Tests locaux (environnement de l'assistant) — PAS une validation Docker

Voir `evidence/local-5d-d2c-2026-10-12/` (`README.md`, `SHA256SUMS.txt`). Résumé :

| Contrôle | Résultat |
|---|---|
| Ordre des migrations | OK (47 fichiers) |
| Vérification de types, pureté | OK ; 64 fichiers du cœur pur, aucune violation |
| Tests unitaires | **353/353 PASS** (296 antérieurs + **28 CAL** + **29 CUB**) |
| Base avec PostGIS / sans PostGIS | **1821/1821** / **1730/1730** PASS (+ **91 D2C** dans chaque cas) |
| Auto-contrôle SQL D2c (0036) | préalable PASS (empreintes existantes inchangées), témoin 91/91, **20/20 mutations détectées** |
| Auto-contrôle moteurs purs compas + cubage | témoins 28/28 et 29/29, **29/29 mutations détectées** |
| Non-régression | 14 auto-contrôles SQL existants PASS (dont D2b.1 : CA-24, 32/32) ; 5D-C2c, C2d, C2e PASS (PE21 : 47 migrations) ; D2b.1 bout en bout 12/12, moteur 18/18 ; Combes 26/26 avec empreintes identiques à la référence ; garde 5C sans violation |
| FAIL / BLOCKED / SKIPPED | 0 / 0 / 0 ; Docker : NON_EXECUTED |

## I. Décisions métier : arbitrées le 2026-10-13 (tableau ci-dessous = historique du 2026-10-12)

> **Renvoi (2026-10-13).** Les 19 décisions D2C — D2C-D1 à D2C-D13 et les questions techniques Q-T1 à Q-T6 — ont été **arbitrées par François**. Leur texte validé, les écarts avec le code de `1f8964d` et les points encore ouverts se trouvent dans `docs/step-5/5D_D2C_DECISIONS_METIER.md` (§ 1 à § 4) ; le plan de réalisation correspondant (lots A à H, tests, critères d'acceptation) est `docs/step-5/5D_D2C_PLAN_INTEGRATION_TARIFS.md`. **Une décision arbitrée n'est pas une fonctionnalité développée** : le code décrit dans ce document reste celui de `1f8964d`. Les questions techniques **R-01 à R-11** (comparaison de définitions différentes, résineux sous écorce, seuil strict sur une borne, restitution à l'hectare des arbres cubés, liens placette → UG, correspondance des statuts, nouvelle campagne, volume Schaeffer, arrondis de méthode, stère, ancien catalogue 0010) **restent ouvertes** (pour R-09 et R-10, le principe est tranché par D2C-D9 et D2C-D10 ; seule la modalité technique reste ouverte). Le tableau suivant n'est conservé que comme historique : sa dernière colonne décrit le comportement du code à `1f8964d`, pas les décisions retenues.

| Code | Question (2026-10-12) | Comportement du code à `1f8964d` (proposition provisoire de l'époque, remplacée par l'arbitrage) |
|---|---|---|
| D2C-D1 | Seuil de précomptage non déclaré | totaux des arbres relevés seulement, aucune extrapolation à l'hectare |
| D2C-D2 | Diamètre mesuré à une hauteur réelle différente de la hauteur nominale | inutilisable pour G, classes, seuil et cubage (aucune correction de hauteur) |
| D2C-D3 | Lecture de classe à cheval sur le seuil | population non résolue → effectifs et extrapolation NON_EVALUABLE ; alternative : règle explicite du protocole |
| D2C-D4 | Diamètre représentatif de classe | seulement convention ACTIVE (déjà en 4C) + acceptation explicite par simulation ; résultat marqué approximation |
| D2C-D5 | Préséance entre choix (essence vs tous les arbres, groupe vs essence) | aucune : chevauchement = SELECTION_AMBIGUOUS ; alternative à décider : « le plus spécifique l'emporte », déclaré |
| D2C-D6 | Statut scientifique minimal | SOURCE_VERIFIED ou HUMAN_VALIDATED ; tarif local PROVIDED_BY_MANAGER signalé ; à confirmer |
| D2C-D7 | Comparabilité des volumes | même nature, même écorce, même découpe ; écorce UNSPECIFIED : comparée avec avertissement — à confirmer ou à interdire |
| D2C-D8 | Agrégat incomplet | aucun total partiel ; alternative : total « sur arbres cubés » explicitement libellé |
| D2C-D9 | Précision de restitution | moteur sans arrondi ; démonstration à 3 chiffres significatifs ; règle d'affichage à fixer (par grandeur, selon la précision de mesure) |
| D2C-D10 | Stère | jamais converti ; unité de restitution d'un taillis à décider avec une source |
| D2C-D11 | Correspondance base → moteur (D2c.4) | essence = interprétation confirmée du libellé ; seuil et hauteur nominale = profil de mesure D2b.1 ACTIVE ; hauteur de mesure = détail D2b.1 ; surface de placette : `area_entered_ha` est-elle horizontale ? ; classes = schéma + convention ; à valider avant tout orchestrateur |
| D2C-D12 | Numéro de tarif (tarifs à une entrée indexés) | paramètre fourni par l'utilisateur dans le choix ; son calage sur des hauteurs mesurées serait une méthode distincte, non implémentée |
| D2C-D13 | Arbres limites au compas | les arbres fournis sont ceux retenus sur le terrain ; règles d'arbre limite : D2b.x |

## J. Limites

Aucun orchestrateur base → moteurs (D2c.4) : les exécutions et valeurs de 0036 sont éprouvées par les tests SQL, pas
encore produites depuis les relevés stockés ; aucune interface ni API ; aucun tarif réel ; pas de placettes concentriques,
relascope, pente ; pas de produits ni de découpe ; pas de recommandation de tarif ; incertitudes de volume non propagées
(erreur-type de placettes seulement) ; la base ne réévalue pas les formules.

## K. Fichiers

Ajoutés : `packages/caliper-inventory/` (package.json, src/types.ts, src/engine.ts, src/index.ts, test/caliper.test.ts),
`packages/cubage/` (package.json, src/types.ts, src/catalogue.ts, src/engine.ts, src/index.ts, test/cubage.test.ts),
`packages/db/migrations/0036_volume_method_catalogue.sql`, `packages/db/test/step5d_d2c_volume_catalogue.test.sql`,
`packages/db/scripts/selftest-d2c-mutations.sh`, `tooling/inventory/selftest-caliper-cubage-mutations.sh`,
`tooling/inventory/demo-compas-cubage.ts`, ce document, `evidence/local-5d-d2c-2026-10-12/`.

Modifiés : `package.json` et `pnpm-lock.yaml` (liens d'espace de travail des deux paquets) ;
`docker/runner/run-db-tests.sh` (deux lignes ajoutées en fin : auto-contrôles D2c) ; `tooling/pedo/slope-entry-e2e.sh`
(PE21 : nombre de migrations 46 → 47, comme en D2b.1) ; `docs/step-5/STATUS.md` (section ajoutée) ;
`docs/step-5/5D_D2_PEUPLEMENT_INVENTAIRE.md` (§ AH ajouté).

## L. Validation Docker à effectuer (par François, une commande à la fois)

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

Attendu pour `run-4d` : 47 migrations, base **1821/1821** (1730 + 91 D2C), auto-contrôle D2c **20/20**, auto-contrôle
compas + cubage **29/29**, non-régression de tous les auto-contrôles existants, PE21 PASS (47), Combes 26/26.

## M. Validation Docker et clôture (ajout du 2026-10-12)

Le statut « NON VALIDÉ SOUS DOCKER » ci-dessus est historique. Campagne exécutée par François : **4/4 PASS sur le
périmètre testé** (run-4d base 1821/1821, D2c 20/20, compas + cubage 29/29, Combes 26/26 ; run-5b 290/290 ; run-5c
38/44/44/52, empreintes 12/12 ; run-5da 10/10, 12/12, 23/23, empreintes 12/12). Preuves :
`evidence/docker-5d-d2c-2026-10-12/` ; clôture : [`5D_D2C_CLOTURE.md`](5D_D2C_CLOTURE.md). Sections A → L inchangées.
