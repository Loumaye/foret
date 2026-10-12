# 5D-C2c — Premier moteur de calcul pédologique : conversion de pente de bout en bout

Date : 2026-10-08. Aucune migration : le lot utilise le schéma de 0022, 0023, 0024 et 0026 tel quel.

## 0. Statut

**5D-C2c : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Historique : statut précédent « PARTIEL : VALIDÉ LOCALEMENT (PostgreSQL 16.15 sans PostGIS) ; VALIDATION DOCKER EN
ATTENTE », remplacé le 2026-10-08 après lecture des journaux Docker (§ F).

- Le moteur de conversion de pente est validé **techniquement** (sous Docker). La conversion de pente est une
  opération mathématique ; elle n'est ni un diagnostic pédologique ni une recommandation sylvicole.
- 5D-C2b2b-T1 reste clos et validé. Le chantier global 5D-C2b2b reste EN COURS : D-19, Bruand 2004 et RP 2008 restent
  bloqués et non exécutables. Aucune autre méthode n'est devenue exécutable.
- Aucune validation pédologique ou juridique n'est simulée.

## A. Fonctionnalité disponible

Pour une propriété, l'application convertit chaque relevé topographique actif (`core.site_topography_observation`) en
deux valeurs calculées (`core.pedo_calculated_value`) : `SLOPE_DEGREE` (en `deg`) et `SLOPE_PERCENT` (en `slope_pct`).

- La méthode est `slope_unit_conversion` version `1`, déjà déclarée par 0023. Le moteur ne fonctionne que si :
  - la méthode est exécutable (SPECIFICATION_LOADED), non remplacée, et adoptée par l'organisation ;
  - sa formule et ses unités déclarées sont identiques à celles qu'il implémente ;
  - elle ne déclare aucun paramètre.
- **Données absentes ou hors domaine** : la valeur est `NON_EVALUABLE`, avec un motif et un critère manquant. Jamais
  de valeur inventée.
- **Écriture** : une exécution (`core.pedo_calculation_run`, paramètres explicites `{}`) et ses valeurs, en une
  transaction, par le chemin applicatif (rôle `foret_app`, RLS). La base pose la lignée, `inputs_hash`, le contexte et
  l'empreinte du calcul (0026). Le moteur recalcule les mêmes empreintes, et la transaction est annulée si elles
  diffèrent.
- **Idempotence** : un second passage identique n'écrit rien.
- **Relevé corrigé** : le recalcul remplace les anciennes valeurs (correction motivée, même lignée). Les anciennes
  restent conservées et closes.
- **Hors périmètre** : aucun diagnostic, aucune interprétation, aucune station, aucune recommandation.

Commande :

```bash
node tooling/pedo/run-slope-conversion.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>] \
  --property <uuid> --out <dossier> [--dry-run]
```

Codes de sortie :

| Code | Signification |
|---|---|
| 0 | `WRITTEN`, `UP_TO_DATE` ou `DRY_RUN` |
| 2 | `REFUSED`, avec le motif ; aucune écriture |
| 1 | erreur ou refus par la base, transaction annulée |

## B. Existant réutilisé (aucune invention de nom)

| Élément | Source | Utilisation |
|---|---|---|
| Méthode `slope_unit_conversion` v1, CALCULATION, TECHNICAL_CONVERSION, SPECIFICATION_LOADED, `produces = {SLOPE_DEGREE, SLOPE_PERCENT}` | 0023 | méthode exécutée ; formule et unités relues et comparées |
| Formule `pct = 100 * tan(radians(deg)); deg = degrees(atan(pct / 100)); deg = gon * 0.9` ; unités `in` : slope_pct, deg, gon ; `out` : deg, slope_pct | 0023 `specification` | implémentée à l'identique |
| `core.site_topography_observation` : `slope_value numeric(6,1) ≥ 0`, `slope_unit ∈ {slope_pct, deg, gon}`, `slope_method`, lignée, `superseded_at` | 0022 | entrées (relevés actifs seulement) |
| Unités `deg` (angle), `slope_pct` (slope) | `ref.unit` | `unit_code` des résultats |
| `core.pedo_method_is_adopted`, adoption tracée | 0023 | contrôle avant exécution |
| `core.pedo_calculation_run`, `core.pedo_calculated_value` (sources `site_topography_observation`, NON_EVALUABLE motivé, immuabilité, correction) | 0023 | écriture |
| Paramètres déclarés, contexte et empreinte du calcul | 0026 | paramètres `{}` ; empreintes recalculées par le moteur |
| `@foret/canonical` (`normalizeDecimal`, `sha256Hex`, `utf8Bytes`) ; patron moteur pur / orchestrateur `psql` du moteur 4C | dépôt | même architecture |

## C. Architecture

1. **`@foret/pedo-engine`** (`packages/pedo-engine`, paquet pur, contrôlé par `check-purity`) :
   - `slope.ts` : conversion (`convertSlope`) à partir de la valeur telle qu'enregistrée (texte décimal) et de l'unité.
     - Domaine mathématique contrôlé : angle dans [0 ; 90[°, valeur ≥ 0.
     - Arrondi technique à 4 décimales, l'échelle de la colonne.
     - Nature de la conversion tracée (IDENTITY, PCT_TO_DEG, GON_TO_DEG, DEG_TO_PCT, GON_TO_DEG_TO_PCT).
   - `plan.ts` : contrôle de la méthode (`checkSlopeMethod`), contexte et empreinte 0026, plan (`buildSlopePlan`) avec
     idempotence et corrections.
   - `pg-json.ts` : reproduction exacte de `jsonb::text` de PostgreSQL, vérifiée contre PostgreSQL 16, pour
     recalculer `inputs_hash` et `calculation_fingerprint`.
2. **Orchestrateur** `tooling/pedo/run-slope-conversion.ts` + `export-slope.sql` :
   - lecture par `foret_app` avec le contexte de l'utilisateur ;
   - refus si la propriété n'est pas accessible ;
   - écriture en une transaction avec garde des empreintes.
3. **Distinction des natures** :
   - l'observation brute n'est jamais modifiée (test PS10) ;
   - la valeur calculée est stockée avec sa provenance : relevé, lignée, valeur telle qu'enregistrée, unité, méthode
     de mesure ;
   - l'interprétation et le diagnostic sont hors lot (PS19).

| Motif NON_EVALUABLE | Cas | Critère manquant |
|---|---|---|
| `SLOPE_NOT_OBSERVED` | pente non relevée | `slope_value` |
| `SLOPE_UNIT_MISSING` | unité absente (impossible en base : contrainte 0022 ; géré par le moteur) | `slope_unit` |
| `SLOPE_UNIT_NOT_SUPPORTED` | unité hors méthode (par exemple `rad`) : aucune conversion silencieuse | `slope_unit:<unité>` |
| `SLOPE_VALUE_INVALID` | valeur négative ou illisible | `slope_value` |
| `SLOPE_ANGLE_OUT_OF_DOMAIN` | angle ≥ 90° (tangente non définie) | `slope_angle_below_90_degrees` |

## D. Tests

- **Unitaires**, `packages/pedo-engine/test/slope.test.ts` : 10 tests, contrôles C2CU-01 à C2CU-10 (identifiants distincts des PE01… existants d’un autre paquet).
  - Conversions connues ; valeurs de référence calculées par PostgreSQL.
  - Bornes ; données absentes ou invalides ; unités inconnues ; domaine ; déterminisme.
  - `jsonb::text` et SHA-256.
  - Contexte et empreinte 0026.
  - Refus : non adoptée, METADATA_ONLY, remplacée, abandonnée, formule, unités, paramètres, Bruand et D-19.
  - Plan, provenance, idempotence, corrections, hors organisation.
- **Bout en bout**, `tooling/pedo/slope-e2e.sh` : **20 contrôles** PS01 à PS20, sur une base jetable avec les
  migrations réelles 0001 → 0026 et l'orchestrateur réel.
  - Refus sans adoption ; simulation ; écriture ; valeurs ; formule PostgreSQL ; exécution et paramètres.
  - Contexte ; empreintes ; provenance ; brut inchangé ; idempotence.
  - Isolation entre organisations et RLS ; lecture seule refusée par la base ; immuabilité.
  - Correction d'un relevé ; Bruand et D-19 intacts ; aucune interprétation.
  - Méthode remplacée refusée par le moteur et par la base.
- **Mutations**, `tooling/pedo/selftest-pedo-engine-mutations.sh` : **14 mutations** du moteur, sur des copies
  jetables du paquet.
  - Tangente remplacée par le sinus ; facteur des grades ; borne 90° incluse.
  - Unité inconnue lue comme des degrés ; pente absente remplacée par 0 ; valeur négative acceptée.
  - Adoption, formule, méthode METADATA_ONLY ou remplacée non contrôlées.
  - Idempotence ; arrondi ; ordre des clés jsonb ; empreinte sans contexte.
- **Intégration** :
  - `run-unit-tests.ts` découvre le nouveau test, lancé aussi par `run-combes-e2e.sh`, donc par `run-4d` ;
  - `docker/runner/run-db-tests.sh` lance le bout en bout et l'auto-contrôle (deux lignes ajoutées) ;
  - `package.json` racine et `pnpm-lock.yaml` déclarent le nouveau paquet de l'espace de travail (aucune dépendance
    externe).

## E. Résultats locaux

Preuves : `docs/step-5/evidence/local-5d-c2c-2026-10-08/`. Exécution locale, **pas une validation Docker**.

| Chaîne | Résultat |
|---|---|
| Vérification de types (`tsc`, dépôt entier) | 0 erreur (TypeScript 6.0.3 de l'environnement local) |
| Pureté (`check-purity`) | aucune violation (45 fichiers du cœur pur) |
| Ordre des migrations | OK (37 fichiers, aucune nouvelle) |
| `test-db.sh` | base **1259/1259**, inchangée (aucun objet SQL ajouté) |
| Tests unitaires | **255/255** (245 + 10 ; 23 contrôles C2CU tous PASS) |
| Bout en bout 5D-C2c | **20/20 PASS** |
| Auto-contrôle @foret/pedo-engine | **PASS, 14/14 mutations détectées** |
| Non-régression | auto-contrôles C2b2b 16/16, D1-16 22/22, C2a 24/24 ; Combes 26/26 |

## F. Validation Docker (exécutée par l'utilisateur le 2026-10-08)

Preuves : `docs/step-5/evidence/docker-5d-c2c-2026-10-08/` (`MANIFEST.md`, `SHA256SUMS.txt`, quatre journaux non
modifiés). Exécution sur le poste Windows de l'utilisateur ; résultats relus directement dans les journaux.

| Chaîne | Résultat lu | Code |
|---|---|---|
| `run-4d` | 37 migrations, aucune nouvelle ; base **1350/1350** ; spatial 21/21, search_path 18/18, positions 7/7, D1b 26/26, C1 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b-T1 16/16 ; **5D-C2c 20/20 PASS** ; **@foret/pedo-engine 14/14 mutations détectées** (témoin `# pass 10 # fail 0`) ; Combes 26/26 ; harnais 4/4 | `exit=0` |
| `run-5b` | 290/290 PASS ; BLOCKED 2 (B16, B34, historiques) ; INFO 20 ; auto-contrôle 13/13 | `exit=0` |
| `run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes 12/12 ; C51 PASS | `exit=0` |
| `run-5da` | lint 0 erreur (2 lots CNPF) ; inventaire 12/12 (632 entrées) ; 23/23 ; 5D-A1 10/10 ; empreintes 12/12 ; non-régression 5C PASS | `exit=0` |

Empreintes SHA-256 des journaux :

| Journal | SHA-256 |
|---|---|
| `run-4d.log` | `e5e166d6e138e7ce5721fc2f7fdee0729f1d158f6a4025520f42e57d410d9b54` |
| `run-5b.log` | `41b8b2a0b96d731b838611094df21d7aee61ef00b281f555e26a42573e644d82` |
| `run-5c.log` | `5b5d625772b9b84f671110515347801a578e266b1f2ee020892ef6477b6a5427` |
| `run-5da.log` | `a83855a51781f01f7985f926ff04a59be8330552c39cca4f993fedb696af338c` |

Écart avec les attendus annoncés : le total des tests unitaires (255/255 en local) **n'apparaît pas** dans `run-4d.log`,
car `run-combes-e2e.sh` n'en affiche que les 4 dernières lignes (`# cancelled 0`, `# skipped 0`, `# todo 0`,
`# duration_ms`). Ce chiffre n'est donc pas confirmé sous Docker par ce journal.

Forme, sans effet sur les résultats : journaux UTF-16 LE / CRLF, accents mal décodés, bloc `NativeCommandError` de
PowerShell au lancement de Docker.

## G. Limites et décisions

1. Seule la conversion de pente est implémentée. Aucune autre méthode, et le moteur n'est pas un moteur scientifique
   général.
2. Arrondi technique à 4 décimales (échelle de la colonne) ; aucune incertitude calculée. La précision de la mesure
   d'origine reste lisible dans les entrées figées.
3. `slope_method` (clinomètre, estimation visuelle, déclaration…) est conservé mais n'influence pas le calcul. La
   pondération de la qualité de la mesure reste à décider, le cas échéant.
4. La commande s'exécute à la demande ; aucun déclenchement automatique à la saisie d'un relevé. C'est une décision
   d'interface future.
5. L'adoption de la méthode par chaque organisation reste un acte humain préalable. Le moteur ne l'effectue jamais.
