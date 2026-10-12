# 5D-D2b.1 — Protocole de mesure étendu : implémentation

Date : 2026-10-11. Autorisation : « APPLI PSG — AUTORISATION D'IMPLÉMENTATION 5D-D2b.1 » (François). Contrat :
« Spécification 5D-D2b.1 » (§ 1 à § 22, hors dépôt) corrigée par l'autorisation (PC-06, PC-10, PC-17, PC-22, PC-23,
observation `FIXED_RADIUS_BOUNDARY`, `OTHER` + texte, droits). Conception amont : [`5D_D2_PEUPLEMENT_INVENTAIRE.md`](5D_D2_PEUPLEMENT_INVENTAIRE.md)
(§ AG ajouté), [`5D_D2A_IMPLEMENTATION.md`](5D_D2A_IMPLEMENTATION.md).

**Statut factuel : implémentation locale terminée ; validation Docker NON effectuée.** Ce document ne modifie aucun statut
de [`STATUS.md`](STATUS.md) (non modifié avant la validation Docker par François). Les vocabulaires du § 9 sont validés
**techniquement** par l'autorisation ; aucune validation scientifique, botanique, juridique ou réglementaire n'est
supposée. Les vérifications humaines V-01 à V-19 (§ 22 de la spécification) restent **ouvertes** ; elles ne bloquent pas
le moteur générique éprouvé sur données synthétiques, mais aucun profil sourcé ne peut être activé avant elles.

## A. Livrables

| Élément | Fichier |
|---|---|
| Migration référentiels (règles) | `packages/db/migrations/0034_inventory_measurement_reference.sql` |
| Migration terrain et calculs | `packages/db/migrations/0035_inventory_measurement_field.sql` |
| Types additifs (PC-19) | `packages/inventory-protocol/src/measurement.ts` (+ une ligne d'export dans `src/index.ts`) |
| Moteur pur (nouveau paquet) | `packages/measurement-engine/` (`@foret/measurement-engine` : `decimal.ts`, `engine.ts`, `fingerprint.ts`) |
| Exécution explicite | `tooling/inventory/run-measurement-calculation.ts` + `tooling/inventory/export-measurement.sql` |
| Tests SQL | `packages/db/test/step5d_d2b1_measurement_profile.test.sql` (177 contrôles `D2B1-*`, lancé par `test-db.sh`) |
| Tests unitaires TS | `packages/measurement-engine/test/engine.test.ts` (19 tests, contrôles `D2B1U-*`) |
| Bout en bout | `tooling/inventory/measurement-e2e.sh` + `tooling/inventory/fixture-measurement.sql` (12 contrôles `ME-*`) |
| Auto-contrôles par mutations | `packages/db/scripts/selftest-d2b1-mutations.sh` (préalable CA-24 + 32 mutations SQL) ; `tooling/inventory/selftest-measurement-engine-mutations.sh` (18 mutations TS) |
| Chaîne Docker | trois lignes ajoutées à la fin de `docker/runner/run-db-tests.sh` (non exécutée) |
| Dépendances | `package.json` (racine : `@foret/measurement-engine` en devDependency, à la suite des autres) ; `pnpm-lock.yaml` (régénéré hors ligne, ajouts seulement) |
| Compte de migrations (seule retouche d'un contrôle existant) | `tooling/pedo/slope-entry-e2e.sh`, contrôle PE21 : attendu « 44 migrations » → « 46 migrations (… ; 0034 → 0035 : lot 5D-D2b.1) ». Le contrôle compte les fichiers de `packages/db/migrations` ; il a échoué au premier passage local (journal conservé) uniquement parce que deux migrations s'ajoutent ; ses autres volets (aucune fonction SECURITY DEFINER ajoutée, saisie sans UPDATE / DELETE) sont inchangés. Même pratique que le lot 5D-S1 (0030 → 0033) |

Aucun autre fichier du dépôt n'est modifié : migrations 0001 → 0033, `inv.tree_measurement`, `inv.plot`, moteur 4C,
`CalcProtocol`, export 4C, Combes, corpus 5C, dendro, tests historiques, `STATUS.md`, `CLAUDE.md`, `REPRISE_CHATGPT.md`.

## B. Modèle (trois niveaux, jamais substitués)

1. **Règle** — `ref.inventory_measurement_profile` (compagnon versionné d'une version de protocole existante, PC-01) et ses
   enfants : `ref.measurement_profile_threshold`, `ref.measurement_profile_instrument`, `ref.measurement_profile_borderline_rule`,
   `ref.measurement_profile_baf` (PC-17). Référentiel de catégories : `ref.size_category_referential` + `ref.size_category_definition`.
   Gouvernance : `ref.measurement_threshold_inference` (S4), `ref.measurement_profile_finding`.
   Global : `ref.inventory_vocabulary` + `ref.inventory_vocabulary_term` (§ 9), `ref.measurement_method_version`.
2. **Observation** — `inv.tree_measurement` (inchangée) + `inv.tree_measurement_detail` (0..1, immuable) +
   `inv.tree_measurement_reading` (deux diamètres perpendiculaires) + `inv.tree_measurement_finding` (PC-10).
3. **Calcul** — `inv.measurement_calculation_run` + `inv.measurement_calculated_value` (COMPUTED / NON_EVALUABLE + motif).

Les 17 tables ont la RLS activée et forcée, une politique pour `foret_app`, l'audit `audit.capture()` ; aucune fonction
SECURITY DEFINER n'est créée (les 20 fonctions nouvelles sont SECURITY INVOKER avec `search_path = pg_catalog, pg_temp`).
Les vocabulaires et méthodes sont globaux (écrits par `foret_owner` seulement, lus par l'application) ; profils et
référentiels suivent le patron versionné de 0010 (plateforme ou organisation) ; les tables `inv.*` suivent
`inv.setup_property_table` (organisation + propriété) plus une garde de portée INVOKER (`<table>_a_write_scope`).

## C. Choix appliqués (autorisation du 2026-10-11 et § 21.2)

| Point | Choix implémenté |
|---|---|
| PC-01 / PC-02 | Profil compagnon ; un seul profil non-DRAFT par version de protocole, à vie (index unique partiel) ; archiver ne libère pas la place |
| PC-03 | Deux branches AJOUTÉES à `ref.content_hash` (profil, référentiel) entre les marqueurs `-- D2b.1 début / fin` ; branches existantes identiques octet pour octet (contrôle D2B1-00e : md5 du corps hors bloc = md5 de 0010) ; droits et `source_ref` hors empreinte ; versions des vocabulaires figées dans le profil (`vocabulary_versions`, posé par la base) |
| PC-04 / PC-14 / PC-20 | Vocabulaires globaux versionnés, ajout seul, scellés (`CODES_LOADING` → `CODES_LOADED`), `validation_scope = TECHNICAL_ONLY` ; chargés par 0034 (version 1) |
| PC-05 | `ref.dbh_class_convention(_value)` inchangées ; référentiel de catégories distinct |
| **PC-06** (corrigé) | Diamètre lu en cm : `dbh_cm` reste la valeur brute, le détail n'a pas de `raw_value` (doublon refusé). Circonférence, grandeur inconnue ou autre unité : valeur brute et unité dans le détail, `dbh_cm` NULL (sinon refus RV-17). Deux lectures : valeurs dans `inv.tree_measurement_reading`, ni `raw_value` ni `dbh_cm`. Pour satisfaire la contrainte 0011 « au moins une donnée », une mesure sans autre donnée porte un **marqueur de nature sans nombre** : `extra_variables = {"measurement_detail": "D2B1_DETAIL", "measured_quantity": "<grandeur>"}` ; le marqueur doit être exact, cohérent avec la grandeur du détail, et `extra_variables` ne contient alors **aucun nombre** (jamais une seconde source numérique). Aucun blocage de représentation n'a été constaté |
| PC-07 / PC-08 | Lectures en table enfant ; moyenne = valeur calculée ; hauteur réelle = `dbh_measure_height_m` existant |
| PC-09 / PC-11 | Détail inséré seulement dans le lot ouvert de la révision (patron 4B), immuable ; calculs par exécution explicite, jamais par déclencheur |
| **PC-10** (corrigé) | Constats d'observation dans `inv.tree_measurement_finding` (lié au détail et à la mesure) ; `inv.import_finding` n'est pas réutilisée |
| PC-12 | Référentiel activable tel que sourcé ; seul un chevauchement d'intervalles ouverts est refusé ; borne partagée INCLUSIVE ×2 → NE-14, EXCLUSIVE ×2 ou lacune → NE-15 |
| PC-13 | `category_basis` obligatoire sans défaut (`MEASURED_QUANTITY_ONLY` / `CONVERTED_VALUE_ALLOWED`) |
| PC-15 + droits (corrigé) | Contenu chargé (référentiel `DEFINITIONS_LOADED`) et activation d'un profil (règles détaillées) seulement avec `RIGHTS_COMPATIBLE` ou `CREATED_FOR_APPLICATION` ; `METADATA_ONLY` ne permet pas d'activer un profil qui sélectionne ce référentiel |
| PC-16 | Pente déclarative au profil ; colonne `slope_correction` et types TS inchangés ; cohérence avec la colonne existante (si elle n'est pas `unknown`) vérifiée à l'activation |
| **PC-17** (corrigé) | Plusieurs facteurs relascopiques (`ref.measurement_profile_baf` : valeur, unité `m2_ha`, dispositif, instrument facultatif) ; au moins un exigé en `relascope` ; interdits sans instrument de comptage angulaire et hors `relascope` / `custom` ; aucun calcul relascopique en D2b.1 |
| PC-18 | Aucun profil Combes créé |
| PC-19 | Types additifs dans `@foret/inventory-protocol` ; fonctions pures dans le nouveau paquet `@foret/measurement-engine` ; dendro et 4C intacts |
| PC-21 (corrigé) | Hauteur de référence UNKNOWN d'un référentiel → NON_EVALUABLE (`REFERENCE_HEIGHT_UNKNOWN`) |
| **PC-22** (corrigé) | Population déterminable : `SPECIES_LIST` exige une liste structurée de codes `ref.species` ; `PLOT_COMPARTMENT` un code de compartiment ; `OTHER` un texte et ne donne jamais de résultat de seuil valide. Appartenance d'un arbre : seulement par des faits CONFIRMÉS (interprétation humaine de l'essence ou de l'état, 0011) ; sinon `THRESHOLD_POPULATION_UNRESOLVED` (nouveau motif) |
| **PC-23** (corrigé) | Règle de mi-pas `UP` / `DOWN` / `UNSPECIFIED` exigée pour `NEAREST` (UNKNOWN refusé) ; NON_EVALUABLE `ROUNDING_TIE_RULE_UNSPECIFIED` quand le mi-pas est décisif (voir § D) |
| Observation d'arbre limite | `NONE`, `RELASCOPE_TANGENT`, `PROTOCOL_LIMIT_TREE`, `FIXED_RADIUS_BOUNDARY` (ajouté), `NOT_RECORDED` ; aucun booléen |
| `OTHER` + texte | Partout (instrument prévu et utilisé, mode de lecture, mesure non standard, méthode de pente « autre », règle d'arbre limite, population) |

Motifs NON_EVALUABLE ajoutés au § 11.3 : `THRESHOLD_POPULATION_UNRESOLVED` (PC-22, demandé) et
`ROUNDING_TIE_RULE_UNSPECIFIED` (PC-23 : le prompt exige un NON_EVALUABLE ; le code est un choix d'implémentation, à
confirmer). NOT_COMPUTABLE reste le contrat de 4C (refusé par la contrainte de motif, contrôle D2B1-11k).

## D. Sémantique des calculs (moteur pur, `@foret/measurement-engine@5d-d2b1.1`)

- **Conversion** (`circumference_to_diameter_pi@1`) : d = c/π avec `Math.PI` (double IEEE-754, identique à `pi()` de
  PostgreSQL), dans l'unité de la circonférence, sans arrondi de stockage ; hypothèses portées : section supposée
  circulaire, biais de forme non supprimé. La base vérifie `value::float8 = raw::float8 / pi()` (c/3,14 est refusé).
- **Moyenne** (`reading_arithmetic_mean@1`) : (r1 + r2)/2 en décimal exact, unités alignées par facteurs exacts ; la base
  revérifie l'égalité exacte.
- **Valeur comparée** : la valeur RELEVÉE (brute, `dbh_cm` pour un diamètre en cm, ou moyenne exacte), comparée en
  décimal exact après conversion d'unité (123 mm = 12,3 cm exactement).
- **Seuil** (`threshold_test@1`) : seuil explicite prioritaire (INV-10) ; sinon inférence VALIDATED ; population
  déterminable (PC-22) ; `GTE` / `GT` ; `UNKNOWN` (profil historique) → NE-07 à l'égalité seulement ; seuil en libellé
  de classe → NE-09 ; grandeur différente → NE-08 (aucune conversion implicite pour un seuil).
- **Classement** (`size_category_assignment@1`) : inclusivité par borne ; UNKNOWN sur la borne atteinte → NE-12 ;
  hauteur effective (réelle ou nominale) comparée exactement à la hauteur de référence (NE-16 / NE-17 / NE-18) ; grandeur
  différente → NE-13 sauf `CONVERTED_VALUE_ALLOWED` (bornes transposées par π, conversion active exigée).
- **Arrondi** : `CLASS` → NE-21 (jamais une mesure exacte, INV-30 ; appliqué aussi au seuil et à la moyenne) ;
  `UNKNOWN` → NE-10 si la résolution est inconnue ou si un seuil / une borne est dans [v − r/2 ; v + r] ; `NEAREST` avec
  mi-pas `UNSPECIFIED` → NE `ROUNDING_TIE_RULE_UNSPECIFIED` si un seuil / une borne est exactement à r/2 de la lecture
  **et** qu'un arbre situé exactement sur ce critère serait classé autrement que la lecture (ex. seuil 7,5 cm, graduation
  1 cm, lecture 7 cm, `GTE`) ; `UP` / `DOWN` déclarés : la lecture est comparée telle quelle.
- **Empreintes** : la base recalcule l'instantané d'entrée (`inv.measurement_calc_input(détail, nature)`, sous la RLS de
  l'appelant) et refuse tout instantané différent ; elle pose `inputs_hash`, le contexte (méthode, moteur, paramètres),
  `calculation_fingerprint`, les empreintes du profil et du référentiel ; l'outil compare ces empreintes à celles du moteur
  avant validation (annulation sinon). Même entrée ⇒ même empreinte (D2B1-11u, ME-07).

## E. Constats (jamais de correction, INV-08)

Posés par la base : à l'activation d'un profil (seuil explicite ≠ première borne d'une convention ACTIVE validée du
schéma de la version de protocole ; hauteur nominale ≠ hauteur de cette convention) ; à la création d'une inférence (seuil
explicite de même population ≠ inférence) ; à la saisie d'un détail (instrument non prévu, grandeur ≠ profil, hauteur
réelle ≠ nominale). Par l'outil d'exécution : arbre sous le seuil (`MEASURED_BELOW_DECLARED_THRESHOLD`, lié au test de
seuil calculé). `RAW_VALUE_INCONSISTENT_WITH_TREE_MEASUREMENT` reste au vocabulaire mais n'est jamais produit : en D2b.1
l'incohérence est **refusée** à la saisie (RV-17). Clôture : humaine seulement, auteur et date posés par la base.

## F. Exécution explicite

```
node tooling/inventory/run-measurement-calculation.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
  --property <uuid> [--detail <uuid>] [--kinds auto|DIAMETER_FROM_CIRCUMFERENCE,READING_MEAN,THRESHOLD_STATUS,SIZE_CATEGORY]
  --out <dossier> [--dry-run]
```

Chemin applicatif (`foret_app`, contexte, RLS) ; une exécution par méthode ; valeurs append-only ; rien n'est réécrit si
l'empreinte est inchangée (`UP_TO_DATE`) ; propriété inaccessible ou méthode absente → `REFUSED` (code 2).

## G. Résultats locaux (environnement de l'assistant, PostgreSQL 16.15 + PostGIS 3.4.2 ; Node 22.22.0) — PAS une validation Docker

Journaux : [`evidence/local-5d-d2b1-2026-10-11/`](evidence/local-5d-d2b1-2026-10-11/) (exécutions locales, `README.md`,
`SHA256SUMS.txt`).

| Vérification | Résultat local |
|---|---|
| Ordre des migrations | OK (46 fichiers) |
| Vérification de types | OK (tsc 6.0.3, `@types/node` 26.1.2 hors dépôt ; premier passage en échec conservé) |
| Pureté du cœur | 57 fichiers, aucune violation |
| Tests unitaires | 296/296 PASS (dont 19 tests D2B1U) |
| `test-db.sh` avec PostGIS | 1730/1730 PASS (1553 historiques + 177 D2B1) ; seconde passe des migrations idempotente |
| `test-db.sh` sans PostGIS | 1639/1639 PASS (1462 historiques + 177 D2B1) |
| Auto-contrôles SQL existants (13) | tous PASS, comptes inchangés |
| Auto-contrôle D2b.1 | préalable CA-24 PASS (8 versions non-DRAFT créées avant 0034, empreintes identiques après) ; 32/32 mutations détectées |
| Moteur pur : mutations | 18/18 détectées |
| Bout en bout D2b.1 | 12/12 PASS |
| 5D-C2c / C2d / C2e | PASS (PE21 : compte de migrations mis à jour, voir § A) |
| Combes (exécution locale de `combes-e2e.sh`) | 26/26 PASS ; `inputs_hash` = golden |
| Garde du périmètre figé 5C | aucune violation |
| `run-4d`, `run-5b`, `run-5c`, `run-5da`, Docker | NON_EXECUTED (interdits par l'autorisation) |

## H. Limites et points ouverts

1. **Validation Docker non effectuée** (commande fournie à François, non exécutée).
2. V-01 à V-19 ouvertes ; aucun profil sourcé (IGN, AFI, PSDRF…) ni référentiel réel chargé ; aucun profil Combes.
3. `PLOT_COMPARTMENT` : aucune attribution d'arbre à un compartiment n'existe en D2b.1 → toujours
   `THRESHOLD_POPULATION_UNRESOLVED` (attribution à cadrer avec D2b.2 / D2b.4).
4. Population `LIVE_STEMS` / `DEAD_STANDING_STEMS` / `SPECIES_LIST` : déterminée seulement par une interprétation
   CONFIRMÉE du libellé (0011) ; sans elle, non résolue.
5. Seuil exprimé en libellé de classe : toujours NE-09 (aucune résolution automatique par convention).
6. Le code `ROUNDING_TIE_RULE_UNSPECIFIED` et la sémantique « valeur relevée » du § D sont des choix d'implémentation à
   confirmer par François ; le classement d'une valeur convertie (π) compare des doubles (aucune égalité exacte possible).
7. Fenêtre R-03 : une version de protocole ACTIVE sans profil refuse tout détail (RV-11) ; l'activation du profil dans la
   même transaction que la version reste recommandée, non imposée.
8. `pnpm typecheck` exige `@types/node` dans `node_modules` : localement, la vérification de types a été faite avec
   `tsc` 6.0.3 et `@types/node` 26.1.2 installés hors dépôt (configuration équivalente, aucun fichier du dépôt modifié).

## I. Validation Docker et clôture technique (ajout du 2026-10-12)

Le point H.1 « Validation Docker non effectuée » est **levé** : campagne exécutée par l'utilisateur, journaux originaux
déposés dans `evidence/docker-5d-d2b1-2026-10-11/` et vérifiés sans relance (manifeste `SHA256SUMS.txt` sur les quatre
journaux, `README.md`). Les sections A → H ci-dessus sont conservées telles qu'écrites lors de l'implémentation.

| Commande | Résultat lu dans le journal |
|---|---|
| `run-4d` | 46 migrations (0034, 0035 APPLIED ; seconde passe idempotente) ; base 1730/1730 ; CA-24 PASS ; D2b.1 32/32 ; moteur 18/18 ; bout en bout 12/12 ; auto-contrôles historiques PASS ; Combes 26/26 ; harnais 4/4 |
| `run-5b` | 290/290 PASS ; B16, B34 BLOCKED (historiques) ; INFO 20 ; 13/13 |
| `run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 (178/178) ; empreintes figées 12/12 |
| `run-5da` | 5D-A1 10/10 ; inventaire 12/12 (632) ; 23/23 ; empreintes figées 12/12 |

Codes de sortie `0` : rapportés par l'utilisateur (absents des journaux). Date d'exécution non établie par les journaux.
Points H.2 → H.8 inchangés. Clôture : `5D_D2B1_CLOTURE.md`.
