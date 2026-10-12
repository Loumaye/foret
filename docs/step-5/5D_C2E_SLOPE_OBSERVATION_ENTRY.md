# 5D-C2e — Saisie et correction contrôlées des observations brutes de pente

Date : 2026-10-08. Le lot écrit dans `core.site_topography_observation` (0022). Trois migrations ajoutées ensuite comme correctifs de
sécurité : **0027** (§ H), **0028** (§ J) et **0029** (§ K) ; 0001 → 0026 inchangées (40 migrations). 5D-C2c et 5D-C2d ne sont pas modifiés.

## 0. Statut

**5D-C2e : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT (clôture technique 2026-10-10, § L).**

Statut antérieur (2026-10-08 → 2026-10-10) : EN COURS — VALIDATION DOCKER EN ATTENTE.

- Validation locale exécutée et PASS (§ E, puis § H.4 après 0027, § J.5 après 0028 et § K.5 après 0029), dans l'environnement de l'assistant :
  ce n'est **pas** une validation Docker. Les quatre validations Docker ont ensuite été exécutées par l'utilisateur et archivées (§ L).
- Aucune validation pédologique, scientifique, juridique ou humaine. Le lot enregistre des **observations brutes** ;
  il ne calcule, n'interprète ni ne recommande rien.
- Statuts acquis inchangés : 5D-C2c, 5D-C2d, 5D-C2b2b-T1 et 5D-D1-16 validés pour leur périmètre technique sous
  Docker ; 5D-C2b2b reste EN COURS ; D-19, Bruand 2004 et RP 2008 restent bloqués et non exécutables.

## A. Existant examiné (avant développement)

| Question | Réponse dans le modèle existant |
|---|---|
| Créer une observation de pente | `INSERT` dans `core.site_topography_observation` par `foret_app` (droit `SELECT, INSERT` seulement). RLS : `organization_id = app.current_org_id() AND app.can_access_property(property_id, 'write')` (membre `manager`, `collaborator` ou administrateur, et habilitation en écriture sur la propriété, ou gestionnaire). |
| Rattachements | Clés composites : `(property_id, organization_id)` → propriété ; `(management_unit_version_id, property_id)` → version d'UG ; `(field_visit_id, property_id)` → visite ; `(field_visit_revision_id, field_visit_id)` → révision ; `(soil_observation_id, property_id)` → observation de sol ; pièce jointe de la même organisation (0025 et trigger). Un rattachement inter-organisations est impossible en base. |
| Valeur, unité, méthode | `slope_value numeric(6,1) ≥ 0`, `slope_unit ∈ {slope_pct, deg, gon}` (`ref.unit`), `slope_method ∈ {CLINOMETER, DEM, MAP, VISUAL_ESTIMATE, DECLARED, OTHER}` ; une valeur exige unité et méthode (`site_topography_slope`). Pente absente : les trois à `NULL`. |
| Source et date | `source_kind` ; terrain (`FIELD_OBSERVATION`, `FIELD_MEASUREMENT`) ⇒ révision de visite ; `DOCUMENT_TRANSCRIPTION` ⇒ ni visite ni révision ; hors terrain ⇒ référence (`source_locator`) ou pièce jointe ; datée par `observed_on`, `date_as_written` ou la révision ; `confidence` obligatoire. |
| Auteur | `recorded_by` et `recorded_at` posés par la base pour `foret_app` (`core.stamp_recorded`) ; `author_as_written` = auteur tel qu'écrit dans la source. |
| Correction | Nouvelle ligne avec `supersedes_id` et `supersede_reason` ; le trigger existant `core.before_soil_record` (0022) vérifie le motif, la même propriété, que la version visée est en vigueur, hérite la lignée et clôt l'ancienne (`superseded_at`) ; `core.guard_soil_record` interdit toute autre modification et toute suppression ; audit `audit.capture`. |
| Reconnaissance par C2c et C2d | C2c lit les relevés en vigueur (`superseded_at IS NULL`) et remplace ses valeurs quand la lignée a une nouvelle version ; C2d regroupe par lignée, ordonne par `supersedes_id` et signale `SOURCE_CORRECTED_NOT_RECALCULATED`. |
| Interface existante | Aucune interface graphique ni API (`apps/` : README de phase B) ; patron des lots précédents : module pur + commande `psql` en `foret_app`. |

**Conclusion : le modèle suffit ; aucune structure concurrente.** Le contrôle de correction existant présentait toutefois
une fuite d'information, corrigée par la migration 0027 (§ H).

## B. Architecture retenue

1. **`@foret/slope-entry`** (`packages/slope-entry`, paquet pur, sans dépendance externe) : `planCreate`,
   `planCorrection`, `checkSlope`. Il reçoit la saisie et le contexte lu en base, et rend un refus d'accès, des erreurs
   de saisie ou la ligne à insérer. Il ne lit ni n'écrit la base, ne convertit rien, ne fournit aucune valeur par
   défaut, ni lignée, ni auteur, ni date d'enregistrement.
2. **`tooling/pedo/slope-entry-context.sql`** : lecture en `foret_app` (contexte de l'utilisateur, RLS) des seuls
   éléments visibles et rattachés à la propriété : propriété (visible, inscriptible via `app.can_access_property`),
   version d'UG, révision (en vigueur ou non, via `core.field_visit_active_revision`), pièce jointe, observation de
   sol, ligne complète de l'observation à corriger (nombres en texte). Transaction terminée par `ROLLBACK`.
3. **`tooling/pedo/slope-entry-insert.sql`** : une insertion en `foret_app` dans une transaction ; colonnes issues de la
   liste fermée `INSERTABLE_COLUMNS`, valeurs passées en un objet JSON (`jsonb_populate_record`).
4. **`tooling/pedo/enter-slope-observation.ts`** : commande `create` / `correct`, `--dry-run`.

Choix et justifications :

- **Paquet séparé** : 5D-C2c et 5D-C2d, validés sous Docker, restent inchangés octet pour octet.
- **Visite déduite de la révision** : la saisie cite la révision ; la visite est celle de la révision, jamais saisie à
  part (aucune incohérence possible).
- **Révision et version d'UG en vigueur exigées** à la création ; une version d'UG close (période terminée) est
  acceptée avec un avertissement.
- **Correction = reprise intégrale** de toutes les colonnes saisissables de la version visée ; seules la pente (les trois
  éléments redonnés explicitement) et la confiance peuvent changer ; motif obligatoire ; « aucun changement » refusé.
- **Refus à message fixe** et **aucun texte d'erreur de la base relayé** (code SQLSTATE seulement).
- **Aucun déclenchement de calcul** : la commande ne charge ni le moteur ni l'orchestrateur ; elle rappelle seulement
  qu'un calcul se relance explicitement.

```bash
node tooling/pedo/enter-slope-observation.ts create --db <base> --org <uuid> --subject <sujet> [--issuer <iss>] \
  --property <uuid> --mu-version <uuid> --source-kind <nature> [--visit-revision <uuid>] [--source-locator <texte>] \
  [--source-attachment <uuid>] [--soil-observation <uuid>] [--observed-on AAAA-MM-JJ] [--date-as-written <texte>] \
  [--author-as-written <texte>] [--record-number <texte>] [--location <texte>] \
  (--slope-value <nombre> --slope-unit slope_pct|deg|gon --slope-method <méthode> | --slope-not-observed) \
  --confidence HIGH|MEDIUM|LOW [--remarks <texte>] [--dry-run]

node tooling/pedo/enter-slope-observation.ts correct --db … --org … --subject … --property <uuid> \
  --observation <uuid> --reason <texte> [(--slope-value … --slope-unit … --slope-method … | --slope-not-observed)] \
  [--confidence …] [--dry-run]
```

| Code | Sortie JSON |
|---|---|
| 0 | `WRITTEN` (identifiant, lignée, version remplacée, auteur posé par la base) ou `DRY_RUN` (ligne prévue) |
| 2 | `REFUSED` : `PROPERTY_NOT_ACCESSIBLE`, `WRITE_NOT_AUTHORIZED`, `OBSERVATION_NOT_ACCESSIBLE` (messages fixes) |
| 3 | `INVALID` : erreurs de saisie (code, champ, message) et avertissements |
| 1 | `DATABASE_REFUSED` (SQLSTATE seulement, aucune donnée enregistrée) ou erreur |

## C. Règles de saisie

| Situation | Traitement |
|---|---|
| Valeur absente | Refusée (`MISSING_REQUIRED`), sauf déclaration explicite `--slope-not-observed` : valeur, unité et méthode `NULL`. Jamais 0. |
| Valeur invalide | Négative (`VALUE_NEGATIVE`), illisible (`VALUE_NOT_A_NUMBER`), plus d'une décimale significative (`VALUE_PRECISION_EXCEEDED`, aucun arrondi), plus de 5 chiffres (`VALUE_TOO_LARGE`). « 12,5 » est lu « 12.5 » (séparateur seulement). |
| Hors domaine de calcul | Angle ≥ 90° (≥ 100 gon) : **enregistré tel quel**, avertissement `OUT_OF_CALCULATION_DOMAIN` ; C2c le rendra `NON_EVALUABLE`. |
| Unité, méthode | Uniquement celles du modèle ; aucune unité devinée (`pct`, `%`, `rad` refusés), aucune méthode par défaut. |
| Aucune conversion | La valeur et l'unité saisies sont enregistrées telles quelles ; la conversion reste le rôle de C2c, lancé explicitement. |
| Provenance | Nature de source et confiance obligatoires ; terrain ⇒ révision en vigueur ; document ⇒ référence, sans visite ; datation exigée ; auteur de saisie posé par la base. |
| Correction | Version en vigueur seulement (`OBSERVATION_ALREADY_CORRECTED` sinon, avec la version en vigueur) ; motif exigé ; ancienne version conservée intégralement et close par la base. |

## D. Sécurité et historique

- Lecture et écriture en `foret_app` avec le contexte de l'utilisateur ; RLS et habilitations existantes ; aucun
  `SECURITY DEFINER`, aucune vue ni droit ajoutés (0027 ajoute une seule fonction de garde, SECURITY INVOKER, § H).
- Contrôles applicatifs **et** base : une écriture qui contourne la commande est refusée par la RLS (42501), les clés
  composites (23503) ou le trigger de correction (23514) (PE17).
- Aucune modification ni suppression d'une observation : application sans droit `UPDATE`/`DELETE`, propriétaire
  bloqué par la garde (PE18). `superseded_at` n'est jamais fourni par la saisie.
- Corrections concurrentes : une seule aboutit (verrou et contrôle du trigger existant), l'autre est refusée (PE24).
- Traçabilité : chaque saisie et correction est journalisée par l'audit existant avec son auteur ; la clôture de
  l'ancienne version est journalisée comme seule modification de `superseded_at`, avec le motif (PE23).
- Aucune interprétation : ni diagnostic, ni station, ni recommandation ; aucune méthode ajoutée ni débloquée.

## E. Tests et résultats locaux

Preuves : `docs/step-5/evidence/local-5d-c2e-2026-10-08/` (première exécution, avant 0027 ; résultats après 0027 : § H.4).
Exécution locale (PostgreSQL 16.15 sans PostGIS, Node 22, TypeScript 6.0.3), **pas une validation Docker**.

- **Unitaires**, `packages/slope-entry/test/entry.test.ts` : 10 tests, contrôles C2EU-01 à C2EU-10 (12 journalisés).
- **Bout en bout**, `tooling/pedo/slope-entry-e2e.sh` : 24 contrôles PE01 à PE24, base jetable
  `foret_pedo_entry_e2e`, migrations réelles 0001 → 0026, **structure seulement** (`fixture-entry-structure.sql` :
  organisations, utilisateurs, habilitations, propriétés, UG, visite et révisions ; aucune observation). Toutes les
  observations sont saisies par la commande réelle ; C2c lancé explicitement ; consultations par C2d.
- **Mutations**, `tooling/pedo/selftest-slope-entry-mutations.sh` : 14 mutations sur copies jetables du paquet.

| Exigence | Contrôles |
|---|---|
| Création nominale | C2EU-01 ; PE03 |
| Valeur absente | C2EU-02 ; PE02, PE04 |
| Unités, méthodes, valeurs | C2EU-03, C2EU-04 ; PE05 |
| Provenance | C2EU-05 ; PE03, PE06, PE23 |
| Correction et motif | C2EU-07, C2EU-08 ; PE09, PE10, PE12 |
| Historique conservé | PE10, PE13, PE18, PE23 |
| Lecture seule | C2EU-06 ; PE14 |
| Inter-organisation | C2EU-06 ; PE15, PE17 |
| Propriété non autorisée | PE14 (Carol), PE15 |
| Messages sans fuite | C2EU-06 ; PE15, PE16 |
| Aucun recalcul automatique | PE07, PE11 ; PE21 |
| Compatibilité C2c / C2d (parcours 1 → 8, idempotence, brut inchangé par le moteur) | PE07, PE08, PE11, PE13, PE19, PE20 |
| Aucun diagnostic ni recommandation | C2EU-09 ; PE22 |
| Simulation sans écriture | PE01, PE09 ; contre-épreuve 11 |

| Chaîne | Résultat local |
|---|---|
| Vérification de types (`tsc`, dépôt entier) | 0 erreur |
| Pureté (`check-purity`) | aucune violation (52 fichiers du cœur pur) |
| Ordre des migrations | OK (37 fichiers, aucune nouvelle) |
| `test-db.sh` | base **1259/1259** (sans PostGIS), inchangée |
| Tests unitaires | **277/277** (267 + 10 ; 22 fichiers) ; C2EU 12/12 contrôles PASS |
| Bout en bout 5D-C2e | **24/24 PASS** |
| Auto-contrôle @foret/slope-entry | **PASS, 14/14 mutations détectées** |
| Non-régression 5D-C2d | bout en bout 21/21 ; mutations 12/12 |
| Non-régression 5D-C2c | bout en bout 20/20 ; mutations 14/14 |
| Combes | 26/26 |
| Contre-épreuve (copie jetable) : `ROLLBACK` du contexte remplacé par `COMMIT` | PE01 en échec : une écriture lors d'une simulation est détectée |

## F. Validation Docker (poste Windows, une commande à la fois)

**Exécutée par l'utilisateur (2026-10-09 / 2026-10-10) : résultats au § L.** Le texte ci-dessous est conservé tel
qu'écrit avant l'exécution (attendus). Dossier de preuves : `docs/step-5/evidence/docker-5d-c2e-2026-10-08/`.

Commande 1 :

```powershell
docker compose run --rm runner run-4d 2>&1 | Tee-Object -FilePath "docs/step-5/evidence/docker-5d-c2e-2026-10-08/run-4d.log"
```

**Mise à jour 5D-S1 (2026-10-09)** : `run-4d` inclut désormais le lot distinct 5D-S1 (migrations 0030 → 0032) ; ses
attendus complets sont dans `5D_S1_SECURITE_TRANSVERSALE.md` § G (**43 migrations**, base **1464/1464**, dernière ligne
« AUTO-CONTRÔLE 5D-S1 … 21/21 … concurrence 5/5 »). Les attendus propres à 5D-C2e ci-dessous restent valables.

Attendus de `run-4d` avant 5D-S1 (à confirmer, aucun n'est acquis) : **40 migrations** (0027, 0028 et 0029 nouvelles) ; base **1422/1422**
(1350 + 19 contrôles C2ES + 25 contrôles C2EP + 28 contrôles C2EA) ; auto-contrôles inchangés ; **AUTO-CONTRÔLE C2e (0027) : PASS (8/8)** ;
**Concurrence 0028 : 6/6 PASS** puis **AUTO-CONTRÔLE C2e (0028) : PASS (12/12 ; concurrence 6/6)** ;
**Concurrence 0029 : 3/3 PASS** puis **AUTO-CONTRÔLE C2e (0029) : PASS (10/10 ; concurrence 3/3)** (dernière ligne de `run-4d`) ; 5D-C2c 20/20 et moteur 14/14 ; 5D-C2d 21/21 et restitution 12/12 ; **Contrôles 5D-C2e : 24/24 PASS** ;
**AUTO-CONTRÔLE @foret/slope-entry : PASS (témoin `# pass 10 # fail 0`, 14/14 mutations détectées)** ; Combes 26/26 ;
harnais 4/4. Le total des tests unitaires n'est pas affiché par `run-4d` (constat des clôtures précédentes) : les tests
C2EU y sont visibles par le témoin de l'auto-contrôle.

Les commandes suivantes (`run-5b`, `run-5c`, `run-5da`) seront données une par une après lecture du résultat.

## G. Limites et décisions

1. Commande en ligne seulement (aucune interface graphique ni API) ; le module pur est prêt pour la future API.
2. Seule la pente est saisissable ; les autres colonnes du relevé sont reprises à l'identique lors d'une correction,
   jamais modifiées par ce lot.
3. La création n'est pas idempotente : relancer une commande `create` enregistre une seconde observation (c'est une
   nouvelle observation). La simulation (`--dry-run`) permet de vérifier avant d'écrire.
4. Une correction qui reprend une observation de sol liée depuis corrigée est refusée par la base (trigger existant) :
   rattacher d'abord la version en vigueur est hors de ce lot.
5. Fuites d'existence des triggers d'insertion : `core.before_soil_record` (0022) **corrigée par 0027** (§ H) ;
   `core.before_pedo_record` (0023), `core.before_soil_organic_horizon` et `core.before_wetland_soil_criterion` (0024)
   et la fonction `core.pedo_method_is_adopted` (0023) **corrigées par 0028** (§ J). Liens de pièces jointes
   (`core.check_attachment_link_org`, § J.6) **corrigés par 0029** (§ K). Constats de même famille relevés par
   l'inventaire de § K.6, **non traités, décision à prendre**.
6. Pas de validation humaine simulée : l'auteur est l'utilisateur identifié ; aucune approbation n'est enregistrée.
7. Création non idempotente : voir § I.

## H. Correctif de sécurité 0027 — aucune divulgation d'existence par le contrôle de correction

### H.1 Cause exacte

`core.before_soil_record` (0022), déclencheur `b_before` des six tables C1 (dont `core.site_topography_observation`),
est `SECURITY DEFINER` : ses lectures ne sont **pas soumises à la RLS**. Il lisait, sans filtre d'organisation ni de
propriété :

- la version citée par `supersedes_id` (avec `FOR UPDATE`), puis répondait : identifiant inexistant → 23503
  « enregistrement remplacé <id> absent » ; existant ailleurs et en vigueur → 23514 « une correction reste dans la même
  propriété… » ; existant ailleurs et clos → 23514 « l'enregistrement <id> est déjà remplacé » ;
- l'observation de sol liée (`soil_observation_id`) et l'enregistrement parent (horizon, élément, mesure,
  géomorphologie) : message du déclencheur si l'identifiant n'existe pas, message de clé étrangère s'il existe ailleurs.

De plus, la RLS (`tenant_insert`) n'est évaluée **qu'après** les déclencheurs BEFORE : sur une propriété non autorisée,
le déclencheur verrouillait et clôturait la version visée avant que la RLS refuse la ligne (42501, effet annulé). Un
utilisateur pouvait donc, par des insertions directes en `foret_app`, établir l'existence et l'état de correction
d'observations d'une autre organisation ou d'une propriété non autorisée de sa propre organisation. Reproduction :
`evidence/local-5d-c2e-0027-2026-10-08/00-reproduction-before-0027.txt` (contrôles R01 à R07 et L05 en échec sur une
base sans 0027). La commande `enter-slope-observation.ts` n'y était pas exposée.

### H.2 Correction (migration `0027_soil_record_scope_hardening.sql`)

1. **Garde de portée** `core.guard_soil_write_scope()` (SECURITY INVOKER), déclencheur `<table>_a_scope` sur les six
   tables C1, exécuté avant `b_before` : pour `foret_app`, la ligne doit appartenir à l'organisation du contexte et à une
   propriété accessible en écriture — la condition exacte de `tenant_insert`, vérifiée plus tôt. Refus 42501, message
   fixe, sans aucune lecture.
2. **`core.before_soil_record` remplacée à l'identique**, sauf ses lectures, limitées à l'organisation **et** à la
   propriété de la ligne insérée ; messages fixes sans identifiant. Un identifiant d'ailleurs est traité exactement comme
   un identifiant inexistant (même code, même message, aucun verrou posé).

Préservés et vérifiés : RLS, droits (`SELECT, INSERT`), clés composites, motif obligatoire, chaîne linéaire, verrou des
corrections concurrentes, clôture par la base, garde d'immuabilité, audit, lecture seule. Aucune nouvelle fonction
`SECURITY DEFINER` ; 0001 → 0026 inchangées ; aucune donnée modifiée ; C2c, C2d et la commande de saisie inchangés (seule
l'attente du contrôle e2e PE17 passe de 23514 à 23503 pour une correction citant un identifiant d'une autre organisation,
et PE21 de 37 à 38 migrations).

### H.3 Tests

- `packages/db/test/step5d_c2e_soil_record_scope.test.sql` (lancé par `test-db.sh`) : **19 contrôles C2ES**, chemin
  applicatif réel (foret_app + contexte + RLS), comparaison du **code et du message** :
  - R01 inexistant refusé ; R02 B citant un relevé actif / clos de A depuis sa propriété → identiques à l'inexistant ;
    R03 B écrivant chez A → 42501 identique ; R04 observation de sol liée ; R05 parent d'horizon ; R06 et R07 même
    organisation, propriété non autorisée ; R08 RLS de lecture inchangée ; R09 aucune version verrouillée, close ni
    modifiée par les sondes ;
  - L01 lecture seule ; L02 motif, version déjà corrigée, inexistant ; L03 correction légitime (lignée, clôture, auteur) ;
    L04 historique intact, modification et suppression refusées ; L05 propriétaire ; L06 verrou des corrections
    concurrentes conservé ; S01 à S03 structure ; C2ES-99 sans résidu.
- `packages/db/scripts/selftest-c2e-scope-mutations.sh` : **8 mutations** sur bases jetables, dont **X01 =
  réintroduction exacte de la fonction de 0022** ; X02 garde supprimée ; X03 à X05 lectures non filtrées (correction,
  observation liée, parent) ; X06 garde en SECURITY DEFINER ; X07 garde sans contrôle de propriété ; X08 message
  révélant l'identifiant. Toutes détectées.
- Corrections concurrentes : PE24 (deux corrections simultanées par la commande réelle) répété 5 fois, PASS.

### H.4 Résultats locaux (après 0027 ; pas une validation Docker)

Preuves : `docs/step-5/evidence/local-5d-c2e-0027-2026-10-08/`.

| Chaîne | Résultat |
|---|---|
| Reproduction sans 0027 | R01 à R07 et L05 en échec (fuite démontrée) |
| tsc ; pureté | 0 erreur ; aucune violation |
| Ordre des migrations | OK (**38** fichiers) |
| `test-db.sh` | base **1278/1278** (1259 + 19 C2ES, sans PostGIS) |
| Tests unitaires | 277/277 |
| Auto-contrôle C2e (0027) | **PASS, 8/8 mutations détectées** |
| Bout en bout 5D-C2e | 24/24 ; PE24 répété 5 fois : 5/5 |
| Mutations @foret/slope-entry | 14/14 |
| Non-régression 5D-C2d | 21/21 ; 12/12 |
| Non-régression 5D-C2c | 20/20 ; 14/14 |
| Auto-contrôles D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b | 10/10, 12/12, 15/15, 24/24, 19/19, 22/22, 16/16 |
| Combes | 26/26 |

## I. Limite connue : création non idempotente

Relancer `enter-slope-observation.ts create` avec les mêmes arguments enregistre une **seconde observation** (nouvel
identifiant, nouvelle lignée). C'est le comportement voulu à ce stade : deux relevés identiques au même point peuvent être
deux observations réelles, et rien dans le modèle ne permet de les distinguer d'une double saisie sans critère métier.
Parades actuelles : `--dry-run` avant l'écriture ; la sortie `WRITTEN` donne l'identifiant créé ; une double saisie se
traite par une correction motivée de l'une des deux. Une idempotence (par exemple une clé de requête fournie par le
client) supposerait une décision et probablement une colonne nouvelle : **non engagée**, à discuter.

## J. Correctif de sécurité complémentaire 0028 — triggers pédologiques de 0023 et 0024

Décision de l'utilisateur (2026-10-09) : traiter avant la validation Docker les failles analogues constatées au § G.5.
Preuves : `docs/step-5/evidence/local-5d-c2e-0028-2026-10-09/`.

### J.1 Reproduction (avant 0028, chemin applicatif réel)

`packages/db/test/step5d_c2e_pedo_scope.test.sql` exécuté sur une base 0001 → 0027 (fichier `00-reproduction-before-0028.txt`) :

| Mécanisme | Cas | Réponses obtenues sans 0028 |
|---|---|---|
| `before_pedo_record` : version remplacée d'une valeur calculée (P01, P06) | inexistante / active ailleurs / close ailleurs | 23503 « absent » / 23514 « même organisation et même source » / 23514 « déjà remplacé » |
| `before_pedo_record` : exécution de calcul citée (P02) | inexistante / de A | 23503 « exécution de calcul absente » / 23503 « exécution d'une autre propriété » |
| `before_pedo_record` : exécution écrite dans l'organisation A par B (P03) | méthode adoptée par A / non adoptée | 42501 (RLS) / 23514 « méthode non adoptée » : **adoptions de A révélées** |
| `core.pedo_method_is_adopted` appelée par B (P04) | adoption de A | `true` : **adoptions de A révélées** |
| `before_pedo_record` : correction d'adoption (P05) | inexistante / adoption de A | 23503 / 23514 |
| `before_pedo_record` : propriété non autorisée de la même organisation (P07) | inexistante / active / close | 23503 / 23503 « exécution… non lisible » / 23514 |
| `before_soil_organic_horizon` : version remplacée (O01, O04) | inexistante / active ailleurs / close ailleurs | 23503 / 23514 « même organisation et même sondage » / 23514 |
| `before_soil_organic_horizon` : parent (O02) | inexistant / actif de A / clos de A | **déjà identiques** (contrôle combiné) |
| `before_soil_organic_horizon` : écriture dans une propriété non autorisée (O03) | parent inexistant / actif / clos | 23503 / 42501 (RLS) / 23514 |
| `before_wetland_soil_criterion` : version remplacée (W01, W03) | inexistante / active ailleurs / close ailleurs | 23503 / 23514 / 23514 |
| `before_wetland_soil_criterion` : écriture dans l'organisation A par B (W02) | observation inexistante / active / close | 23503 / 42501 (RLS) / 23514 |

Lectures, verrous et modifications avant le contrôle des droits : oui. Les trois fonctions sont `SECURITY DEFINER` et
s'exécutent avant la RLS ; sur une ligne hors des droits, elles lisaient les enregistrements cités, posaient `FOR UPDATE`
et clôturaient la version visée avant que la RLS refuse la ligne. Le contrôle à deux sessions (`00b-…`) montre que ce
verrou et cette clôture étaient **transitoires** (annulés par l'échec de l'instruction) : aucun blocage durable d'une
correction légitime, mais une réponse différente selon l'existence.

### J.2 Cause technique

Même cause que 0027 : fonctions `SECURITY DEFINER` (RLS non appliquée à leurs lectures) qui lisaient par identifiant seul
la version remplacée, l'exécution citée, l'interprétation citée par une preuve et le protocole granulométrique, et qui
s'exécutent avant la politique `tenant_insert`. En plus, `core.pedo_method_is_adopted` (`SECURITY DEFINER`, accordée à
`foret_app`) répondait pour n'importe quelle organisation. Les lectures « source / parent / preuves C1 » utilisaient déjà
une condition combinée « absent ou hors de la propriété » : indiscernables, elles sont laissées telles quelles.

### J.3 Correction (`0028_pedo_record_scope_hardening.sql`)

1. Garde de portée `core.guard_pedo_write_scope()` (SECURITY INVOKER), déclencheur `<table>_a_scope` sur les neuf tables
   `pedo_method_adoption`, `pedo_granulometry_protocol`, `pedo_normalization`, `pedo_calculation_run`,
   `pedo_calculated_value`, `pedo_assessment`, `pedo_evidence`, `soil_organic_horizon`,
   `wetland_soil_criterion_assessment` : organisation du contexte et, si la table porte une propriété, propriété
   accessible en écriture ; refus 42501, message fixe, aucune lecture.
2. `core.before_pedo_record`, `core.before_soil_organic_horizon`, `core.before_wetland_soil_criterion` remplacées à
   l'identique, sauf : version remplacée, exécution citée, interprétation citée et protocole granulométrique cherchés dans
   la même organisation et la même propriété ; messages fixes sans identifiant. Verrous `FOR UPDATE` conservés.
3. `core.pedo_method_is_adopted` passe en `SECURITY INVOKER` : l'application ne voit que les adoptions de sa propre
   organisation (RLS) ; les triggers (propriétaire) gardent leur comportement ; C2c (`export-slope.sql`, propre
   organisation) inchangé. Fonctions `SECURITY DEFINER` : 59 → 58.

Inchangés : 0001 → 0027, RLS, droits, clés, motifs, chaînes, clôture par la base, gardes d'immuabilité, audit, contrôles de
méthode ; aucune méthode rendue exécutable (exécutables : `slope_unit_conversion`, `wetland_soil_criterion_arrete_2008` ;
Bruand, D-19 et RP 2008 METADATA_ONLY). Les motifs des auto-contrôles historiques C2a et C2b2a ont été conservés
(ils s'appliquent et détectent toujours leurs mutations).

### J.4 Tests et mutations

- `step5d_c2e_pedo_scope.test.sql` (lancé par `test-db.sh`) : **25 contrôles C2EP** — S01, S02 structure ; P01 à P07,
  O01 à O04, W01 à W03 équivalence des refus (code ET message) ; N01 aucune donnée modifiée, close ou ajoutée par les
  tentatives refusées ; L01 lecture seule ; L02 motif et version déjà remplacée ; L03, L04 corrections légitimes, chaînes,
  lignées, auteur ; L05, L06 immuabilité (application, propriétaire) ; L07 non-régression 0027 ; C2EP-99 sans résidu.
- `step5d_c2e_pedo_concurrency.sh` (deux sessions réelles) : K1 une tentative refusée ne pose aucun verrou ; K2 deux
  corrections légitimes simultanées → une seule aboutit, l'autre refusée (23514), sur les trois tables.
- `selftest-c2e-pedo-scope-mutations.sh` : **12 mutations**, dont la réintroduction exacte des trois fonctions
  historiques (Y01 à Y03), garde supprimée / en SECURITY DEFINER / sans propriété (Y04 à Y06), oracle d'adoption rétabli
  (Y07), lectures non filtrées (Y08 à Y11), message révélant l'identifiant (Y12) ; puis le contrôle de concurrence.

### J.5 Résultats locaux (après 0028 ; pas une validation Docker)

| Chaîne | Résultat |
|---|---|
| Reproduction sans 0028 | 13 contrôles de portée en échec (fuites démontrées) ; O02 déjà indiscernable |
| tsc ; pureté | 0 erreur ; aucune violation |
| Ordre des migrations | OK (**39** fichiers) |
| `test-db.sh` | base **1303/1303** (sans PostGIS) : 1259 + 19 C2ES + 25 C2EP |
| Tests unitaires | 277/277 |
| Auto-contrôle C2e (0028) | **PASS, 12/12 mutations détectées ; concurrence 6/6** |
| Auto-contrôle C2e (0027) | 8/8 |
| Bout en bout 5D-C2e ; mutations saisie | 24/24 ; 14/14 |
| Non-régression 5D-C2d | 21/21 ; 12/12 |
| Non-régression 5D-C2c | 20/20 ; 14/14 |
| Auto-contrôles D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b | 10/10, 12/12, 15/15, 24/24, 19/19, 22/22, 16/16 |
| Combes | 26/26 |

### J.6 Constat lié, non traité (décision à prendre)

`core.check_attachment_link_org` (`SECURITY DEFINER`, dernière version en 0024, domaine D1-16) vérifie l'existence de
la pièce jointe et de l'objet lié « dans l'organisation » indiquée par la ligne, avant la RLS de `core.attachment_link`.
Sonde (`16-attachment-link-probe.txt`) : B déclarant l'organisation A obtient, pour une pièce jointe existante de A, le
refus de la RLS (42501, message de RLS) et, pour une pièce inexistante, 42501 « Pièce jointe … hors de l'organisation » :
même famille de fuite d'existence, sur les liens de pièces jointes (toutes entités).
Impact : connaissance de l'existence d'identifiants d'une autre organisation, aucune lecture de contenu ni écriture.
Non traité : hors des triggers pédologiques demandés et dans le domaine D1-16 validé ; la même garde de portée
(organisation du contexte) suffirait.

## K. Correctif de sécurité 0029 — liens de pièces jointes (`core.attachment_link`)

Preuves : `docs/step-5/evidence/local-5d-c2e-0029-2026-10-09/`. Exécution locale (PostgreSQL 16.15 sans PostGIS),
**pas une validation Docker**.

### K.1 Reproduction (avant 0029, chemin applicatif réel : `foret_app`, contexte, RLS)

Fichier `00-reproduction-before-0029.txt` (base jetable 0001 → 0028, même fichier de test) : 13 contrôles en échec,
dont 10 de fuite. Identifiants fournis par l'appelant neutralisés (`<uuid>`) avant comparaison.

| Cas (appelant) | inexistant | autre organisation | même organisation, inaccessible | accessible |
|---|---|---|---|---|
| Pièce jointe (Carol, collaboratrice) | 42501 « Pièce jointe … hors de l'organisation … » | idem | **accepté** (pièce confidentielle invisible) | accepté |
| Objet lié, 3 familles (Carol) | 23503 « objet … introuvable dans l'organisation … » | idem | **accepté** (propriété non autorisée) | accepté |
| Lecture seule (Dave) | 42501 « Pièce jointe … hors … » | — | 42501 « new row violates row-level security policy… » | idem RLS |
| Organisation déclarée étrangère (Bob → A) | 42501 « Pièce jointe … hors … » | — | 42501 message de RLS | — |
| Gestionnaire (Alice), Bob dans B | réponses identiques (aucune fuite) | | | |

Verrou : `00b-concurrency-before-0029.txt` — le lien accepté de Carol vers la pièce confidentielle pose le verrou
FOR KEY SHARE de la clé étrangère de 0025 ; un verrouillage concurrent de cette pièce attend puis expire (55P03).

### K.2 Cause

`core.check_attachment_link_org()` (`SECURITY DEFINER`, version 0024) s'exécute avant la clause WITH CHECK de
`tenant_write` et lit la pièce et l'objet **hors RLS**, par organisation seulement : ni la confidentialité de la pièce,
ni l'accès à la propriété de l'objet, ni le droit d'écriture de l'appelant ne sont vérifiés à ce stade. La RLS de
`attachment_link` (organisation et `can_write`) ne répond qu'ensuite, avec un autre message.

### K.3 Correction (`0029_attachment_link_scope_hardening.sql`)

Garde `core.guard_attachment_link_scope()` (`SECURITY INVOKER`), déclencheur `attachment_link_a_scope` BEFORE INSERT OR
UPDATE (avant `attachment_link_org`), active pour `foret_app` seulement :
1. organisation déclarée ≠ contexte, ou pas de droit d'écriture → 42501 « écriture refusée (organisation hors des
   droits de l'utilisateur) », sans aucune lecture ;
2. appelant non gestionnaire : pièce non visible sous sa RLS → 42501 « pièce jointe introuvable ou hors des droits de
   l'utilisateur » ; pour les 23 types vérifiés par `check_attachment_link_org`, objet non visible sous sa RLS → 23503
   « objet lié introuvable ou hors des droits de l'utilisateur » ;
3. gestionnaire : la RLS de lecture se réduit alors à « même organisation », déjà vérifiée par
   `check_attachment_link_org` ; la garde laisse ce contrôle répondre (messages historiques, mutation D2a M09 toujours
   détectable).

Inchangés : `check_attachment_link_org` (corps de 0024, contrôlé par empreinte), clés de 0025, RLS, droits, audit,
codes SQLSTATE des refus antérieurs ; aucune fonction `SECURITY DEFINER` ajoutée (58) ; aucune migration historique
modifiée. Les types d'objets non vérifiés depuis 0005 (`property`, `management_unit`…) restent non vérifiés.

### K.4 Tests et mutations

- `step5d_c2e_attachment_scope.test.sql` (lancé par `test-db.sh`) : **28 contrôles C2EA** — S01, S02 structure ;
  P01, P02, P02b pièce ; E01 à E05 objet (core, version d'UG, inv ; types non vérifiés inchangés) ; U01 à U03b mise à
  jour ; X01 les 23 types couverts ; L01, L02b lecture seule ; O01 à O03 autre organisation ; M01, M02 gestionnaire ;
  N01 aucune modification ni audit hors écritures légitimes ; R01 gardes 0027 et 0028 toujours actives ; 99.
- `step5d_c2e_attachment_concurrency.sh` : K1 tentative refusée sans verrou ; K2 témoin (lien légitime → verrou) ;
  K3 aucun résidu.
- `selftest-c2e-attachment-scope-mutations.sh` (ajouté à `run-db-tests.sh`) : **10 mutations** — garde supprimée,
  en SECURITY DEFINER, après le contrôle historique, INSERT seul, sans contrôle d'organisation, de pièce, d'objet, du
  schéma inv, liste de types désynchronisée, garde levée pour tout rédacteur ; puis le contrôle de concurrence.

Ajustement ultérieur (lot 5D-S1, migration 0032 : lecture des liens alignée sur la visibilité de la pièce et de l'objet) :
C2EA-L02b attend désormais « invisible » (Dave, lecture sur PA2, ne voit plus le lien d'un objet de PA1) ; l'absence de
modification reste prouvée par C2EA-N01. Les constats du § K.6 sont traités par 5D-S1 (`5D_S1_SECURITE_TRANSVERSALE.md`).

### K.5 Résultats locaux (après 0029 ; pas une validation Docker)

| Chaîne | Résultat |
|---|---|
| Reproduction sans 0029 | 13 contrôles en échec (10 de fuite) ; concurrence K1 en échec (55P03) |
| tsc ; pureté | 0 erreur ; aucune violation |
| Ordre des migrations | OK (**40** fichiers) |
| `test-db.sh` | base **1331/1331** (sans PostGIS) : 1303 + 28 C2EA |
| Tests unitaires | 277/277 |
| Auto-contrôle C2e (0029) | **PASS, 10/10 mutations détectées ; concurrence 3/3** |
| Auto-contrôles C2e (0028) ; (0027) | 12/12 et concurrence 6/6 ; 8/8 |
| Bout en bout 5D-C2e ; mutations saisie | 24/24 ; 14/14 |
| Non-régression 5D-C2d ; 5D-C2c | 21/21 et 12/12 ; 20/20 et 14/14 |
| Auto-contrôles D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b | 10/10, 12/12 (M09 sur `check_attachment_link_org` toujours détectée), 15/15, 24/24, 19/19, 22/22, 16/16 |
| Combes | 26/26 |
| Méthodes ; fonctions SECURITY DEFINER | 2 exécutables inchangées, Bruand / D-19 / RP 2008 METADATA_ONLY ; 58 (inchangé) |

### K.6 Inventaire statique ciblé et constats non traités (décision à prendre)

Les 58 fonctions `SECURITY DEFINER` ont été relues. Sonde exécutée sur base jetable : `17-inventory-probe.txt`. Aucun
correctif n'a été appliqué en dehors de `core.attachment_link`.

| Fonction / déclencheur | Table(s) | Protection organisation / propriété | Risque | Test | Action |
|---|---|---|---|---|---|
| `core.check_attachment_link_org` + garde 0029 | `core.attachment_link` | garde INVOKER (RLS) | corrigé | C2EA, K1–K3, 10 mutations | aucune |
| `core.before_soil_record` (0027) | 6 tables C1 | garde 0027 ; pièce source : organisation seule | **confirmé** : pièce source confidentielle invisible acceptée, inexistante refusée (I4) | aucun | décision |
| `core.before_pedo_record`, `before_soil_organic_horizon`, `before_wetland_soil_criterion` (0028) | 9 tables pédo | garde 0028, lectures limitées | aucun nouveau constat | C2EP | aucune |
| `inv.before_stand_record` (0021) | 8 tables `inv.stand_*`, `crop_tree_event` | **aucune garde** | **confirmé** : état cité inexistant 23514 / d'ailleurs 23503 (I1) ; version remplacée inexistante 23503 / d'ailleurs 23514 avec FOR UPDATE (I2) ; pièce source confidentielle acceptée (I3) | aucun | décision |
| `core.before_mu_version` (0020) | `management_unit_version` | FK composite | réponse identique observée (I5) ; probable si la version visée est déjà remplacée (23514) ; FOR UPDATE et UPDATE hors organisation annulés par la FK | aucun | décision |
| `core.after_mu_succession` | `management_unit_succession` | FK (id, propriété) | probable, non reproduit (même motif FOR UPDATE / UPDATE avant la FK) | aucun | décision |
| `core.check_mu_succession_cardinality`, `_state` | successions et liens | FK (version, propriété) | lectures sur les lignes de la propriété du lien ; aucun constat | D1 | aucune |
| `core.close_mu_version` | `management_unit_version` | contrôle combiné, message unique | verrou transitoire avant contrôle ; réponse identique | D1 | aucune |
| `corpus.content_*`, `document_key`, `citation_key` (0015–0019) | corpus | **aucune** ; EXECUTE ouvert à `foret_app` | **confirmé : lecture du contenu d'un document d'une autre organisation** (code, émetteur, titre) (I6) | aucun | **décision prioritaire** |
| `corpus.review` | objets du corpus | contrôle après lecture FOR UPDATE | **confirmé** : 23503 « absent » / 42501 « autre organisation » (I7) | aucun | décision |
| `corpus.check_citation`, `check_term`, `check_document_link`, `check_rule_version`, `document_attachment`, `activation_check_*`, `check_exception_scope`, `platform_counterpart`, `condition_operand`, `check_condition`, `rule_territory_applies` | corpus | organisation comparée après lecture, ou aucune (fonctions appelables par `foret_app` avec l'identifiant d'une version d'une autre organisation) | probable (messages distincts « absent » / « portées différentes » ; paramètres ou territoires d'une version d'ailleurs révélés par la réponse) ; `document_attachment` copie l'empreinte d'une pièce confidentielle ; non reproduit | aucun | décision |
| `corpus.policy_for` | `review_policy` | aucune | lit la politique d'une autre organisation (valeur ; défaut 2) (I8) | aucun | décision |
| `corpus.close_rule_version`, `supersede_manager_decision`, `acknowledge_conflict`, `record_manager_decision`, `promote`, `has_capability`, `can_review_scope` | corpus | contrôle combiné ou contexte | message unique ; verrou transitoire (`close_rule_version`) | 5A–5C | aucune |
| `app.can_access_property` | — | membres du contexte | booléen identique inexistant / inaccessible | RLS | aucune |
| `app.set_context_for_subject`, `app.set_context` | contexte | identité issue du jeton | messages distincts (identité inconnue / désactivée / sans appartenance) mais entrée du serveur d'identité, pas de l'utilisateur | identité | aucune (à revoir à l'API) |
| `audit.capture`, `gov.log_access`, `corpus.open_conflict`, `close_conflicts_on_*`, `check_promotion_target`, `grant_platform_capability`, `app.current_*`, `app.clear_context` | divers | contexte ou lignes propres | aucun identifiant de l'application lu hors portée (ou plateforme) | existants | aucune |

## L. Clôture technique (2026-10-10) — résultats Docker constatés

Preuves Docker communes à 5D-C2e et 5D-S1 (`run-4d` exécute les deux lots) : `docs/step-5/evidence/docker-5d-c2e-2026-10-08/`,
`MANIFEST.md` et `SHA256SUMS.txt` (journaux non modifiés, non déplacés, non dupliqués). Seuls les résultats lus dans
les journaux sont repris ici.

| Journal | SHA-256 | Résultat constaté |
|---|---|---|
| `run-4d.log` (1er essai, conservé) | `3905ce0e…6c82` | **FAIL** (code 1) : base 1552/1553, seul échec S1-S02, contrôle du lot 5D-S1 dépendant de l'environnement (décompte global incluant la fonction spatiale applicative de 0020s) ; aucun contrôle 5D-C2e en échec ; correctif du contrôle seulement, sans migration (`5D_S1_SECURITE_TRANSVERSALE.md` § K) |
| `run-4d-2.log` (2e essai) | `ba30794a…012b` | **PASS** : 44 migrations ; base **1553/1553** ; **Contrôles 5D-C2e 24/24** (PE01 → PE24) ; **@foret/slope-entry 14/14** (témoin `# pass 10 # fail 0`) ; **0027 8/8** ; **0028 12/12, concurrence 6/6** ; **0029 10/10, concurrence 3/3** ; 5D-C2c 20/20 et moteur 14/14 ; 5D-C2d 21/21 et restitution 12/12 ; D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b PASS ; spatial 21/21, 7/7, 26/26, 15/15 ; Combes 26/26 ; harnais 4/4 |
| `run-5b.log` | `2cff817a…9248` | **PASS** : 290/290 ; BLOCKED 2 (B16, B34) ; INFO 20 ; auto-contrôle 13/13 |
| `run-5c.log` | `771cb184…b9d8` | **PASS** : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 ; auto-contrôle T2c 30/30 |
| `run-5da.log` | `b09e2be0…3e7b` | **PASS** : inventaire 12/12 (632 entrées) ; 23/23 ; 5D-A1 10/10 ; non-régression 5C ; empreintes 12/12 |

Codes de sortie 0 des quatre exécutions réussies : rapportés par l'utilisateur ; aucune ligne d'échec dans ces journaux.

### L.1 Ce qui est démontré (périmètre technique testé)

| Exigence | Preuve Docker (`run-4d-2.log`) |
|---|---|
| Saisie historisée : création par la commande réelle, valeur, unité et méthode telles que saisies, aucune valeur par défaut, aucune conversion | PE02 → PE06 ; C2EU (témoin `# pass 10`) |
| Correction historisée : nouvelle version motivée, ancienne version conservée intégralement et close par la base, corrections concurrentes (une seule aboutit) | PE09 → PE13, PE18, PE23, PE24 |
| RLS et habilitations : lecture seule, inter-organisation, propriété non autorisée, messages sans fuite, défense en profondeur en base | PE14 → PE17 ; 0027 8/8 ; 0028 12/12 et 6/6 ; 0029 10/10 et 3/3 ; 5D-S1 (`5D_S1_SECURITE_TRANSVERSALE.md` § L) |
| Conservation de la donnée brute : aucune modification ni suppression ; brut inchangé par le moteur | PE13, PE18, PE19, PE20 |
| Calcul manuel séparé : aucun recalcul automatique, 5D-C2c lancé explicitement | PE07, PE11, PE21 ; 5D-C2c 20/20 |
| Restitution en lecture seule (5D-C2d) | PE08, PE19 ; 5D-C2d 21/21 et 12/12 |
| Aucune interprétation, aucune méthode ajoutée | PE22 |
| Non-régression | 5B, 5C (empreintes 12/12), 5D-A, Combes 26/26 |

Résultats locaux correspondants (pas des validations Docker) : § E, § H.4, § J.5, § K.5 ; unitaires 277/277 (total
local, non affiché par `run-4d`).

### L.2 Limites et risques résiduels (non résolus par cette clôture)

1. Réussite technique ≠ validation scientifique, pédologique, juridique ou réglementaire ; aucune approbation humaine
   simulée.
2. **Création non idempotente** (§ I) : relancer `create` enregistre une seconde observation ; comportement conservé.
3. **Aucune interface utilisateur ni API** : commande en ligne seulement (§ G.1).
4. **Aucune relance automatique du calcul** après une correction : 5D-C2c se relance explicitement (PE11, PE21).
5. Seule la pente est saisissable (§ G.2) ; une correction qui reprend une observation de sol liée depuis corrigée est
   refusée par la base (§ G.4).
6. Aucune méthode pédologique nouvelle n'est exécutable ; paramètres Bruand non acquis ; D-19, Bruand 2004 et RP 2008
   bloqués ; 5D-C2b2b reste EN COURS.
7. Corpus SRGS 5C toujours DRAFT / candidate ; B16 et B34 (correspondance officielle SER ↔ communes) toujours BLOCKED.
8. Les constats de l'inventaire § K.6 ont été repris par le lot distinct 5D-S1 (corrigés ou classés) ; ce qui reste
   ouvert y est documenté (`5D_S1_SECURITE_TRANSVERSALE.md` § L.3). Aucun audit de sécurité complet n'est revendiqué ;
   ce lot n'est pas déclaré prêt pour la production.
