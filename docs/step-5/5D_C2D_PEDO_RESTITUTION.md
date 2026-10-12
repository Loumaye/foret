# 5D-C2d — Restitution métier pédologique (lecture seule)

Date : 2026-10-08. Aucune migration : le lot lit le schéma de 0022, 0023 et 0026 tel quel (37 migrations inchangées).

## 0. Statut

**5D-C2d : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Historique : statut initial « EN COURS — VALIDATION LOCALE À ÉTABLIR, VALIDATION DOCKER EN ATTENTE ». Cette mention
était inexacte sur un point : la validation locale avait déjà été exécutée et rapportée PASS (§ E : 267/267 tests
unitaires, 21/21 bout en bout, 12/12 mutations). Statut remplacé le 2026-10-08 après lecture des journaux Docker (§ F).

- Deux niveaux de preuve distincts :
  - **local** (§ E, environnement de l'assistant, PostgreSQL 16.15 sans PostGIS) : tsc 0 erreur, unitaires 267/267,
    bout en bout 5D-C2d 21/21, mutations 12/12, base 1259/1259, Combes 26/26 ;
  - **Docker** (§ F, poste de l'utilisateur, PostgreSQL 16 + PostGIS, journaux archivés) : base 1350/1350,
    5D-C2d 21/21, mutations de la restitution 12/12 (témoin `# pass 12 # fail 0`), 5D-C2c 20/20, moteur 14/14,
    Combes 26/26, harnais 4/4, et run-5b, run-5c, run-5da PASS. Le total 267/267 des tests unitaires **n'est pas
    visible** dans le journal Docker.
- Aucune validation pédologique, scientifique ou juridique. La restitution affiche des données existantes ; elle ne
  produit ni diagnostic, ni interprétation de station, ni recommandation d'essence ou de sylviculture.
- Statuts acquis inchangés : 5D-C2c, 5D-C2b2b-T1 et 5D-D1-16 validés pour leur périmètre technique sous Docker ;
  5D-C2b2b reste EN COURS ; D-19, Bruand 2004 et RP 2008 restent bloqués ; aucune méthode n'est devenue exécutable.

## A. Audit du dépôt (avant développement)

| Élément | Constat |
|---|---|
| Interface graphique, API | **Absentes.** `apps/` ne contient qu'un `README.md` (Next.js, Fastify et worker prévus en phase B). Seuls les contrats d'accès existent : `packages/db/src/ports.ts` (`TenantTransactionRunner` : transaction, `app.set_context_for_subject`, rôle `foret_app`). |
| Architecture réelle | Paquets purs `@foret/*` (contrôlés par `tooling/check-purity.ts`) + outils `tooling/**` qui lisent et écrivent par `psql` en `foret_app` avec le contexte de l'utilisateur (patron 4C et 5D-C2c : `export-*.sql` → moteur pur → sortie). |
| Observations 5D-C1 (0022) | `core.site_topography_observation` (pente brute `slope_value numeric(6,1)`, `slope_unit`, `slope_method`, provenance, visite, lignée, `supersedes_id`, `superseded_at`), `core.soil_observation`, `core.soil_horizon` ; vues `*_current` en `security_invoker`. Ajout seul pour l'application ; corrections par nouvelle version. |
| Méthodes et résultats 5D-C2a (0023) | `ref.pedo_method_version` (contenu immuable, cycle de vie, `replaced_by_id`), `core.pedo_method_adoption`, `core.pedo_calculation_run` (immuable), `core.pedo_calculated_value` (statut, motif, critères manquants, entrées figées, `inputs_hash`, intermédiaires, corrections), `core.pedo_assessment`. |
| 5D-C2b2a (0024) | Référentiels sûrs et extensions ; aucune donnée utile à la restitution de pente. |
| 5D-C2b2b-T1 (0026) | Paramètres déclarés, `calculation_context` et `calculation_fingerprint` sur chaque valeur. |
| 5D-C2c | Moteur pur `@foret/pedo-engine` (`c2c.1`) et orchestrateur `run-slope-conversion.ts` : seuls producteurs des valeurs `SLOPE_DEGREE` / `SLOPE_PERCENT`. |
| Droits | RLS forcée sur toutes les tables : `organization_id = app.current_org_id() AND app.can_access_property(property_id)` ; `core.property` filtrée de même ; `core.app_user` visible seulement pour les membres de l'organisation courante ; `ref.*` lisible par tous. |
| Tests | `node:test` via `@foret/testing` (`check` journalisé), parcours `bash` sur base jetable, auto-contrôles par mutations sur copies jetables, lancés par `docker/runner/run-db-tests.sh`. |

## B. Intégration retenue

Aucune interface métier n'existe : le lot construit **une couche de consultation typée et testée**, sur le patron
existant de 5D-C2c, sans nouveau framework ni application parallèle.

1. **`tooling/pedo/export-restitution.sql`** : lecture par le chemin applicatif — rôle `foret_app`,
   `app.set_context_for_subject`, RLS et habilitation par propriété. Transaction terminée par **`ROLLBACK`** : rien
   n'est conservé, pas même la trace de contexte de session. Aucune instruction d'écriture, aucune vue, fonction ou
   `SECURITY DEFINER` ajoutés. Les nombres sont lus en texte (`::text`), sans arrondi.
2. **`@foret/pedo-restitution`** (`packages/pedo-restitution`, paquet pur, sans dépendance externe) :
   - `types.ts` : types de l'export et de la vue de restitution ;
   - `restitution.ts` : `buildRestitution` regroupe par point de relevé (lignée), ordonne les versions par la chaîne
     de corrections, sépare résultats actifs et historiques, et qualifie l'état du calcul sans rien recalculer ;
   - `labels.ts` : libellés métier en français ; un code inconnu reste affiché tel quel (« libellé non défini ») ;
   - `render-text.ts` : rendu texte pour un gestionnaire forestier.
3. **`tooling/pedo/show-pedo-restitution.ts`** : commande de consultation (texte ou JSON).

Pourquoi un paquet séparé plutôt qu'un ajout dans `@foret/pedo-engine` : le moteur 5D-C2c est validé sous Docker ;
le laisser octet pour octet inchangé préserve cette validation et sépare clairement **calcul** et **restitution**.
Coût : une entrée d'espace de travail dans `package.json` et `pnpm-lock.yaml` (aucune dépendance externe).

```bash
node tooling/pedo/show-pedo-restitution.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>] \
  --property <uuid> [--format text|json] [--out <dossier>]
```

| Code | Signification |
|---|---|
| 0 | restitution produite |
| 2 | `PROPERTY_NOT_ACCESSIBLE` : message unique, que la propriété n'existe pas ou soit hors des droits de l'utilisateur |
| 1 | erreur (lecture refusée par la base, par exemple identité inconnue) |

## C. Données présentées

| Bloc | Contenu |
|---|---|
| A. Observation d'origine | Propriété ; point de relevé (lignée) et chacune de ses versions ; visite (identifiant, révision, date, observateur tel qu'écrit) ; unité de gestion ; source (nature, référence, pièce jointe liée oui / non) ; dates observée et telle qu'écrite ; auteur tel qu'écrit ; saisie (date, nom affiché de l'auteur) ; confiance. **Pente brute** : valeur telle qu'enregistrée, unité d'origine, méthode de mesure. Autres données brutes du relevé : altitude, exposition, azimut, position, géologie, remarques. Observation de sol liée et ses horizons : type, repère, profondeur, arrêt, nappe, litière, humus et dénomination **tels qu'écrits** (« non validée »), horizons (profondeurs, code, couleur, texture, éléments grossiers, racines, carbonates, notes). |
| B. Résultats de conversion | Pente en degrés et en pourcentage ; valeur en texte exact (`numeric(14,4)`) et affichage français (`7,1250°`, `57,7350 %`) ; unité ; précision (nombre de décimales enregistrées) ; statut technique exact et libellé ; méthode `slope_unit_conversion`, version, cycle de vie ; moteur et version ; exécution (identifiant, date) ; paramètres explicites ; contexte figé ; empreintes ; donnée source (relevé, version, valeur, unité et méthode figées) ; nature de la conversion. |
| C. Non évaluable | `NON_EVALUABLE` affiché en clair avec le **motif enregistré** (`SLOPE_NOT_OBSERVED`, `SLOPE_ANGLE_OUT_OF_DOMAIN`…) et les critères manquants ; valeur absente (`null`), jamais 0. Relevé sans résultat : « calcul non lancé » (`NOT_CALCULATED`), sans valeur. |
| D. Historique | Versions du relevé (EN VIGUEUR / HISTORIQUE, motif de correction) ; résultats actifs et résultats historiques clos (date de clôture, motif, résultat remplacé) ; méthode et version d'origine conservées, avec « remplacée par … » si la méthode a été remplacée depuis. |

États du calcul par point de relevé (déduits des données, sans recalcul) : `UP_TO_DATE`,
`SOURCE_CORRECTED_NOT_RECALCULATED` (relevé corrigé, recalcul non lancé), `NOT_CALCULATED`, `NO_ACTIVE_VERSION`.

## D. Règles de lecture et contrôles de sécurité

1. Lecture seule : `ROLLBACK` final ; aucun appel au moteur ni à l'orchestrateur ; aucune adoption de méthode.
2. Aucun contournement : la lecture passe par `foret_app` et la RLS existante. Aucun `SECURITY DEFINER`, aucune vue
   ou fonction ajoutés. Aucune migration.
3. Refus sans fuite : une propriété invisible donne le même message qu'une propriété inexistante. La couche pure
   refuse aussi si l'export la marque invisible (défense en profondeur).
4. Données d'identité minimales : seul le nom affiché de l'auteur de la saisie est lu (`core.app_user`, visible
   pour les membres de l'organisation courante) ; ni courriel ni identifiant d'authentification.
5. Aucune interprétation : textes « tels qu'écrits » restitués sans normalisation. Aucune clé ni ligne de diagnostic,
   station, recommandation, essence ou aptitude. Avertissements explicites en tête de restitution.
6. Distinction des natures : observation mesurée (versions du relevé), valeur calculée (résultats, avec méthode et
   exécution), décision humaine (adoption, hors restitution). Aucun diagnostic n'existe dans le périmètre.

## E. Tests et résultats locaux

Preuves : `docs/step-5/evidence/local-5d-c2d-2026-10-08/`. Exécution locale (PostgreSQL 16.15 sans PostGIS, Node 22,
TypeScript 6.0.3), effectuée et PASS ; ces résultats sont **locaux**, distincts des résultats Docker du § F.

- **Unitaires**, `packages/pedo-restitution/test/restitution.test.ts` : 12 tests, contrôles C2DU-01 à C2DU-12
  (15 contrôles journalisés).
- **Bout en bout**, `tooling/pedo/restitution-e2e.sh` : 21 contrôles PR01 à PR21 sur base jetable
  (`foret_pedo_restit_e2e`), migrations réelles 0001 → 0026, données synthétiques (`fixture-slope.sql` de 5D-C2c
  inchangé, `fixture-restitution.sql`), calculs écrits par l'orchestrateur réel de 5D-C2c, consultations par la
  commande réelle.
- **Mutations**, `tooling/pedo/selftest-pedo-restitution-mutations.sh` : 12 mutations sur copies jetables du paquet.

| Exigence | Contrôles |
|---|---|
| 1. Consultation d'une observation et de ses résultats | C2DU-01, C2DU-10 ; PR01, PR02, PR06 |
| 2. Restitution fidèle des valeurs et unités | C2DU-02 ; PR03 (comparaison champ à champ avec la base), PR04 |
| 3. `NON_EVALUABLE` et motif réel | C2DU-03 ; PR05 |
| 4. Actifs et historiques | C2DU-04, C2DU-05, C2DU-12 ; PR07, PR08 |
| 5. Aucune écriture lors d'une consultation | PR01, PR10 (empreinte du contenu de toutes les tables avant / après), PR16 ; contre-épreuve 09 |
| 6. Isolation et refus d'accès | C2DU-06 ; PR11 (autre organisation), PR12 (même organisation sans habilitation), PR13 (lecture seule autorisée), PR14 |
| 7. Aucune fuite par jointure ou métadonnées | PR11, PR12 et PR15 (exports bruts vides) |
| 8. Méthodes bloquées inchangées | PR19 ; méthode remplacée : C2DU-07, PR18 |
| 9. Aucun diagnostic ni recommandation | C2DU-08 ; PR20 |
| 10. Non-régression 5D-C2c | PR21 ; bout en bout 5D-C2c 20/20 ; mutations du moteur 14/14 |

| Chaîne | Résultat local |
|---|---|
| Vérification de types (`tsc`, dépôt entier) | 0 erreur |
| Pureté (`check-purity`) | aucune violation (50 fichiers du cœur pur) |
| Ordre des migrations | OK (37 fichiers, aucune nouvelle) |
| `test-db.sh` | base **1259/1259** (sans PostGIS), inchangée |
| Tests unitaires | **267/267** (255 + 12 ; 21 fichiers) ; C2DU 15/15 contrôles PASS |
| Bout en bout 5D-C2d | **21/21 PASS** |
| Auto-contrôle @foret/pedo-restitution | **PASS, 12/12 mutations détectées** |
| Non-régression 5D-C2c | bout en bout 20/20 ; mutations du moteur 14/14 |
| Combes | 26/26 |
| Contre-épreuve (copie jetable) : `ROLLBACK` remplacé par `COMMIT` | PR01, PR10, PR16 en échec : l'écriture est détectée |

## F. Validation Docker (exécutée par l'utilisateur le 2026-10-08)

Preuves : `docs/step-5/evidence/docker-5d-c2d-2026-10-08/` (`MANIFEST.md`, `SHA256SUMS.txt`, quatre journaux non
modifiés). Exécution sur le poste Windows de l'utilisateur ; résultats relus directement dans les journaux.

| Chaîne | Résultat lu dans le journal | Code |
|---|---|---|
| `run-4d` | 37 migrations, aucune nouvelle ; base **1350/1350** ; spatial 21/21, search_path 18/18, positions 7/7, D1b 26/26, C1 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b 16/16 ; 5D-C2c 20/20 ; moteur 14/14 ; **Contrôles 5D-C2d : 21/21 PASS** ; **@foret/pedo-restitution : 12/12 mutations détectées** (témoin `# pass 12 # fail 0`) ; Combes 26/26 ; harnais 4/4 | `exit=0` |
| `run-5b` | 290/290 PASS ; BLOCKED 2 (B16, B34, historiques) ; INFO 20 ; auto-contrôle 13/13 | `exit=0` |
| `run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 ; C51 PASS | `exit=0` |
| `run-5da` | lint 0 erreur ; inventaire 12/12 (632 entrées) ; 23/23 altérations détectées ; 5D-A1 10/10 ; empreintes figées 12/12 ; non-régression 5C PASS | `exit=0` |

Empreintes SHA-256 des journaux :

| Journal | SHA-256 |
|---|---|
| `run-4d.log` | `a7cff9e914b961464fb02b9564160beb191f7283c83c0bc2a5f75900f28296d2` |
| `run-5b.log` | `5d231ef63e4898a4be2ff6eeb240e781e142b02ce29680ca6d6efd14c1a69f6e` |
| `run-5c.log` | `b192e03eac5cb747ce410c3ce7d1a199a3324d4fdae348c552330718e0d77546` |
| `run-5da.log` | `65b37dab1de215642d9e5d619cb31d65ed8c48398a314186b19c20e0aa3a08c9` |

Ce que le journal Docker ne montre pas : le total des tests unitaires (267/267 en local), car `run-combes-e2e.sh`
n'affiche que les 4 dernières lignes du lanceur. Les tests C2DU y sont visibles par le témoin de l'auto-contrôle.

Forme, sans effet sur les résultats : journaux UTF-16 LE / CRLF, accents mal décodés, bloc `NativeCommandError` de
PowerShell au lancement de Docker.

## G. Limites et décisions

1. Pas d'interface graphique ni d'API : la restitution est une commande et une vue typée, prêtes à être branchées
   sur la future API (`TenantTransactionRunner`) sans changer le module pur.
2. Seuls les résultats dont la source est un relevé topographique sont restitués : ce sont les seuls produits
   aujourd'hui (5D-C2c). Les autres quantités prévues par 0023 n'ont ni méthode exécutable ni valeur.
3. Pas de journal d'accès (`gov.access_log`) : l'écrire serait une écriture, exclue par la consigne ; à décider avec
   la future API.
4. L'état `SOURCE_CORRECTED_NOT_RECALCULATED` signale un recalcul possible ; il ne le déclenche jamais.
5. Les libellés métier sont des traductions d'intitulés techniques, pas des interprétations ; un code sans libellé
   reste affiché tel quel.
6. Horodatages restitués tels que PostgreSQL les rend (fuseau de la session) ; aucun reformatage.
7. Validation technique seulement : aucune validation pédologique, scientifique, juridique ou humaine n'est simulée.
   D-19, Bruand 2004 et RP 2008 restent bloqués ; 5D-C2b2b reste EN COURS.
8. Le total des tests unitaires n'est pas visible dans le journal Docker (§ F) ; il reste un résultat local.
