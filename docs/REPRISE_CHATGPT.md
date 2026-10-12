# Appli PSG — Dossier de reprise de contexte

Date : **10 octobre 2026**. Document de transmission autonome, destiné à une nouvelle conversation (ChatGPT ou
Claude Code) qui ne connaît pas les échanges précédents. Il résume ; il ne remplace pas les sources. En cas de doute,
la référence des statuts est [`step-5/STATUS.md`](step-5/STATUS.md) et la référence des résultats est le dossier de
preuves concerné dans [`step-5/evidence/`](step-5/evidence/).

---

## A. Identité et finalité du projet

- **Application française d'aide à l'élaboration d'un Plan Simple de Gestion forestier (PSG)** pour la forêt privée.
  Dépôt `foret` (monorepo TypeScript + PostgreSQL). Usage actuel personnel ; commercialisation professionnelle future
  éventuelle, non décidée.
- **But** : un outil métier **traçable**, fondé sur des observations, des données sourcées, des calculs explicites, des
  diagnostics et des **décisions humaines**.
- **Chaîne métier visée** : propriété / cadastre → parcelles → unités de gestion → inventaires / dendrométrie →
  diagnostic des peuplements → sol / station / flore indicatrice → contraintes environnementales et réglementaires →
  objectifs du propriétaire → SRGS / CNPF → adéquation essences / stations / peuplements → scénarios et itinéraires →
  choix du gestionnaire → coupes / travaux / calendrier → PSG → suivi.
- **Distinctions strictes** : observation ≠ mesure ≠ calcul ≠ diagnostic ≠ recommandation ≠ règle réglementaire ≠
  décision humaine. Donnée brute conservée ; calculé, interprété et décidé stockés séparément.
- **Donnée obligatoire absente → `NON_EVALUABLE`** (ou `not_computable` / `NOT_COMPUTABLE` selon le module), avec un
  motif ; jamais une valeur inventée, jamais 0 pour « inconnu ».
- **Aucune validation humaine, scientifique, pédologique, botanique, juridique ou réglementaire n'est simulée.** Les
  règles du corpus restent DRAFT / candidate tant qu'un humain habilité ne les a pas relues.

## B. Organisation technique

Chemins vérifiés dans le dépôt le 2026-10-10 (racine `foret/`) :

| Chemin | Rôle |
|---|---|
| `packages/` | paquets du workspace pnpm : cœur pur (`core-types`, `units`, `expression`, `inventory-protocol`, `dendro`, `volume-tariff`, `geo-import`, `canonical`), moteurs et modules (`inventory-engine`, `rule-corpus`, `pedo-engine`, `pedo-restitution`, `slope-entry`), `testing`, et `db` |
| `packages/db/migrations/` | migrations SQL : **44 fichiers, de `0001` à `0033`**, dont 9 variantes spatiales `NNNNs_*` (`0001s`, `0004s`, `0005s`, `0006s`, `0007s`, `0008s`, `0011s`, `0020s`, `0022s`), appliquées seulement si PostGIS est présent (sinon `NOT_EXECUTED_MISSING_POSTGIS`) |
| `packages/db/test/`, `packages/db/scripts/` | tests SQL (harnais `th.*`, RLS, lots), `test-db.sh`, `migrate.sh`, auto-contrôles par mutations (`selftest-*.sh`) |
| `tooling/` | outillage : `corpus/` (chaînes 5B, 5C, 5D-A ; `rules_5c.py`, `frozen_5c.py`), `pedo/` (pente : calcul, saisie, restitution), `e2e/` (bout en bout Combes), `inventory/`, `reconstruction/`, contrôles (`check-purity.ts`, `check-migration-order.ts`, `run-unit-tests.ts`) |
| `docker-compose.yml`, `docker/runner/` | PostgreSQL 16 + PostGIS 3.4 (`postgis/postgis:16-3.4`) et conteneur `runner` ; commandes `run-4d`, `run-5b`, `run-5c`, `run-5da` |
| `sources/corpus/` | manifestes des lots documentaires, verrou `sources.lock.json` |
| `data/` | données de travail (corpus, flore, Combes…) — **hors git** (`.gitignore`) |
| `docs/step-5/` | documents des lots de l'étape 5 ; [`STATUS.md`](step-5/STATUS.md) = **référence des statuts** |
| `docs/step-5/evidence/` | **preuves** : dossiers `local-*` (exécutions locales de l'assistant) et `docker-*` (exécutions Docker de l'utilisateur, avec `MANIFEST.md` et `SHA256SUMS.txt` pour les plus récentes) |
| `apps/` | contient seulement un `README.md` : **aucune interface ni API** n'existe |

Commandes existantes (`package.json`) : `pnpm typecheck`, `pnpm check:purity`, `pnpm test:unit`, `pnpm test:db`,
`pnpm report`, `pnpm ci:phase-a`, `pnpm gen:seed`. Validation Docker, depuis PowerShell à la racine du dépôt :
`docker compose run --rm runner run-4d` (base, migrations, auto-contrôles, bout en bout), puis `run-5b`, `run-5c`,
`run-5da`. Mode opératoire des preuves : [`step-5/DOCKER_PREUVES.md`](step-5/DOCKER_PREUVES.md).

**Tests locaux ≠ validations Docker.** Les exécutions locales de l'assistant (PostgreSQL 16.15, parfois sans PostGIS)
ne valent jamais validation Docker ; seules les exécutions de l'utilisateur sur son poste, archivées dans
`docs/step-5/evidence/docker-*`, en tiennent lieu.

## C. Historique synthétique des lots

Statuts recopiés de [`step-5/STATUS.md`](step-5/STATUS.md) au 2026-10-10 (abrégés, sans rien ajouter).

| Lot | Objet | Statut exact (STATUS.md) | Preuve principale | Limite restante |
|---|---|---|---|---|
| 5A | schéma `corpus`, territoires, règles, circuit de relecture | VALIDÉE (Docker 2026-10-04) | `evidence/docker-postgis-5a-2026-10-04/` | — |
| 5B | premier lot documentaire réel : SRGS Bourgogne-Franche-Comté, 21 documents, citations | VALIDÉE (Docker) pour le périmètre testé ; dernier passage : **290/290 PASS, BLOCKED 2 (B16, B34), INFO 20**, auto-contrôle 13/13 | `evidence/docker-5d-c2e-2026-10-08/run-5b.log` | **B16 / B34 : correspondance officielle SER ↔ communes non établie** (couche géographique officielle non obtenue) ; empreintes OBSERVED, aucune VALIDATED |
| 5C | règles SRGS T1, T2a, T2b, T2c (41 règles `regulatory`) ; clôture documentaire 2026-10-05 | lots VALIDÉS (périmètre technique, Docker) ; **DRAFT / candidate, aucune ACTIVE, non validées juridiquement** ; **empreintes figées 12/12** | `5C_CLOTURE.md` ; `evidence/docker-5d-c2e-2026-10-08/run-5c.log` | 142 candidats non transcrits classés ; R0141 (PPR) différée ; aucune relecture humaine |
| 5D-A1 / A2 | documents techniques CNPF (Douglas, Chênes blancs) ; inventaire de références | VALIDÉ (périmètre technique, Docker 2026-10-05) ; non validé juridiquement ; dernier passage : inventaire 12/12, **632 entrées**, 23/23, 5D-A1 10/10 | `5D_A_CLOTURE.md` ; `evidence/docker-5d-c2e-2026-10-08/run-5da.log` | 25 ambiguïtés non résolues ; aucune référence validée humainement ; aucune règle technique créée ; 5D-A3 non commencé |
| 5D-ARCH | architecture métier forestière (rév. 1 à 3) | DOCUMENTÉE ; rév. 3 VALIDÉ POUR L'ARCHITECTURE MÉTIER | `5D_ARCHITECTURE_METIER_FORESTIERE.md` | feuille de route PROPOSÉE |
| 5D-D1b | versions d'UG, successions, visites terrain, rattachements (0020, 0020s) | VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT | `evidence/docker-5d-d1b-2026-10-06/` | pas de version initiale automatique pour les UG existantes |
| 5D-D2a | observations de peuplement (0021) | VALIDÉ … SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT | `evidence/docker-5d-d2a-2026-10-07/` | D2b, D3 non commencés |
| 5D-C1 | observations brutes de sol et topographie (0022, 0022s) | VALIDÉ … SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT | `evidence/docker-5d-c1-2026-10-07/` | structure de saisie seulement : aucun référentiel ni diagnostic validé |
| 5D-C2 | conception des normalisations pédologiques | CONCEPTION STABILISÉE SOUS CONDITIONS, NON VALIDÉE PÉDOLOGIQUEMENT NI JURIDIQUEMENT | `5D_C2_PEDOLOGICAL_NORMALIZATION_CONCEPTION.md` | — |
| 5D-C2a | socle des méthodes et interprétations (0023) | VALIDÉ … SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT | `evidence/docker-5d-c2a-2026-10-07/` | méthode exécutable introduite : `slope_unit_conversion@1` (conversion d'unités, pas une interprétation) |
| 5D-C2b1 | audit des référentiels pédologiques réels | AUDIT PARTIEL, RÉFÉRENTIELS OU DROITS BLOQUANTS ENCORE OUVERTS | `5D_C2B1_PEDO_REFERENCE_AUDIT.md` | — |
| 5D-C2b2a | référentiels sûrs (0024) | VALIDÉ … SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT | `evidence/docker-5d-c2b2a-2026-10-07/` | ajoute la seconde méthode exécutable, `wetland_soil_criterion_arrete_2008` (critère sol de l'arrêté de 2008 ; hydromorphie observée ≠ qualification juridique d'une zone humide) |
| 5D-C2b2b | levée des verrous scientifiques, documentaires et de droits | **EN COURS** ; aucune nouvelle méthode exécutable | `5D_C2B2B_PEDO_BLOCKERS_RESOLUTION.md` | **D-19, Bruand 2004, RP 2008 bloqués** ; 4 courriels de demande de droits **non envoyés** |
| 5D-C2b2b-T1 | paramètres explicites des calculs (0026), sans donnée scientifique | VALIDÉ … SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT | `evidence/docker-5d-c2b2b-t1-2026-10-08/` | aucun paramètre Bruand déclaré |
| 5D-D1-16 | durcissement des références vers `core.attachment` (0025) | VALIDÉ … SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT | `evidence/docker-5d-d1-16-2026-10-08/` | purge des exports à décider |
| 5D-C2c | calcul manuel de pente, historisé (moteur `pedo-engine`) | VALIDÉ … SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT | `evidence/docker-5d-c2c-2026-10-08/` | lancement explicite seulement |
| 5D-C2d | restitution pédologique typée, lecture seule | VALIDÉ … SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT | `evidence/docker-5d-c2d-2026-10-08/` | ni diagnostic ni recommandation |
| **5D-C2e** | saisie et correction historisées des observations brutes de pente (+ correctifs 0027, 0028, 0029) | **VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT (clôture technique 2026-10-10)** | [`5D_C2E_SLOPE_OBSERVATION_ENTRY.md`](step-5/5D_C2E_SLOPE_OBSERVATION_ENTRY.md) § L ; `evidence/docker-5d-c2e-2026-10-08/` | voir § F |
| **5D-S1** | sécurisation transversale ciblée des accès inter-organisations (0030 → 0033) | **VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER — NE VAUT NI AUDIT DE SÉCURITÉ COMPLET, NI VALIDATION JURIDIQUE OU RÉGLEMENTAIRE (clôture technique 2026-10-10)** | [`5D_S1_SECURITE_TRANSVERSALE.md`](step-5/5D_S1_SECURITE_TRANSVERSALE.md) § L ; `evidence/docker-5d-c2e-2026-10-08/` | voir § F |
| Flore 5D-B0 (B0, B0a à B0e) | corpus flore : audit, format source, TAXREF, méthodes écologiques, multi-sources, droits | conception / extraction progressive **sous conditions**, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT | `5D_B0_CORPUS_FLORE.md` et suivants | corpus pilote **incomplet** (≈ 290 fiches, tome 1) ; **flore herbacée à fournir** ; licences TAXREF local et CNPF à confirmer ; GRECO / SER vectoriels BLOCKED_GEODATA ; lectures IA seulement, aucune validation humaine ; **B1 non commencé** |

Non commencés (STATUS.md) : C3, B1, D2b, D3, 5D-A3, 5D-E, 5D-F.

## D. Dernière campagne Docker (9 et 10 octobre 2026)

Dossier commun aux lots 5D-C2e et 5D-S1 : [`step-5/evidence/docker-5d-c2e-2026-10-08/`](step-5/evidence/docker-5d-c2e-2026-10-08/),
avec [`MANIFEST.md`](step-5/evidence/docker-5d-c2e-2026-10-08/MANIFEST.md) et
[`SHA256SUMS.txt`](step-5/evidence/docker-5d-c2e-2026-10-08/SHA256SUMS.txt). Serveur : PostgreSQL 16.4 + PostGIS.

| Journal | Résultat lu dans le journal |
|---|---|
| `run-4d.log` | **1er essai, FAIL, conservé** : base 1552/1553, seul échec S1-S02 (décompte global des fonctions SECURITY DEFINER incluant la fonction spatiale applicative de `0020s`) ; corrigé dans le contrôle seulement, sans migration (`5D_S1_SECURITE_TRANSVERSALE.md` § K) |
| `run-4d-2.log` | **PASS** : 44 migrations ; base **1553/1553** ; 5D-S1 mutations **25/25**, concurrence **5/5** ; références 0033 mutations **14/14** ; 5D-C2e **24/24** et mutations **14/14** ; correctifs 0027 8/8, 0028 12/12 et 6/6, 0029 10/10 et 3/3 ; Combes 26/26 ; harnais 4/4 |
| `run-5b.log` | **290/290 PASS**, BLOCKED 2 (B16, B34), INFO 20, auto-contrôle 13/13 |
| `run-5c.log` | **PASS** : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; **empreintes figées 12/12** ; auto-contrôle T2c 30/30 |
| `run-5da.log` | **PASS** : inventaire 12/12, **632 entrées**, auto-contrôle **23/23**, 5D-A1 10/10 |

- Les **codes de sortie 0** ont été observés dans PowerShell par l'utilisateur ; ils **ne sont pas inscrits** dans ces
  journaux (seul le code 1 du premier essai y figure).
- Les **277 tests unitaires** sont un résultat **local** : `run-4d` ne l'affiche pas (seul le témoin des tests C2EU,
  `# pass 10 # fail 0`, y est visible).

## E. Garde-fous et décisions à ne pas perdre

1. **Les 12 empreintes historiques de 5C sont figées** (`tooling/corpus/frozen_5c.py`) ; aucune modification.
2. **Garde-fou du périmètre 5C** (`tooling/corpus/rules_5c.py`) : toute migration postérieure à 0019 qui touche le
   corpus est refusée. **Seule exception : `0030_corpus_access_scope.sql`, épinglée par son SHA-256**
   (`eb88c4b2…`), invalide si le fichier change ou si son contenu apparaît sous un autre nom. Ce n'est **pas** une
   permission générale de modifier le corpus ; le garde-fou n'est jamais désactivé globalement.
3. **Migrations existantes immuables** : `migrate.sh` refuse une migration appliquée dont le contenu a changé ; ne
   jamais réécrire silencieusement une migration ; corriger par une migration nouvelle, documentée et testée.
4. **Méthodes Bruand non exécutables** sans paramètres numériques sourcés, versionnés et droits clarifiés ; D-19 et
   RP 2008 bloqués ; aucune méthode pédologique nouvelle exécutable.
5. **Hydromorphie observée ≠ qualification juridique d'une zone humide.**
6. Ne pas automatiser un calcul ou une recommandation quand les données ou validations nécessaires manquent ;
   les calculs se lancent explicitement.
7. **Pas d'interface ni d'API prématurées** avant stabilisation du socle métier.
8. **Aucune recherche approfondie ni prise de contact externe** sans demande explicite de l'utilisateur (les courriels
   de demande de droits de 5D-C2b2b restent non envoyés).
9. `data/` reste hors git ; ne pas modifier corpus ou règles SRGS pour contourner un problème de droits d'accès.

## F. Limites et travaux reportés (connus, non traités)

- **B16 / B34** : correspondance officielle SER ↔ communes non établie (BLOCKED).
- **Corpus et règles** : droits, relectures et validations humaines non acquis ; règles 5C DRAFT / candidate.
- **Pédologie** : méthodes non exécutables (D-19, Bruand 2004, RP 2008) ; paramètres Bruand manquants ; 5D-C2b2b EN COURS.
- **Flore** : couverture incomplète (flore herbacée manquante), droits et sources à clarifier.
- **5D-C2e** : création **non idempotente** (relancer `create` enregistre une seconde observation) ; **aucune interface
  ni API** (commande en ligne) ; **aucun recalcul automatique** après une correction.
- **5D-S1** : identifiant (UUID) d'une pièce jointe confidentielle visible dans les lignes lisibles qui la référencent ;
  intégrité des liens `property` / `management_unit` **reportée** (test UV57j inchangé) ; `app.can_access_property`
  répond vrai pour un gestionnaire quelle que soit la propriété (refermé par la contrainte d'organisation et les clés
  composites) ; oracles généraux et `corpus.open_conflict` non revus ; **périmètre de sécurité non exhaustif**.
- Aucune affirmation de sécurité complète, de mise en production ni de conformité réglementaire.

Ces limites sont documentées ; elles ne deviennent pas des chantiers sans décision de l'utilisateur.

## G. Méthode de travail avec l'utilisateur

- L'utilisateur échange avec **ChatGPT** pour cadrer les travaux et préparer des prompts destinés à **Claude Code**.
- **Claude Code** examine et modifie le dépôt local, exécute les vérifications locales et produit un rapport.
- L'utilisateur lance **lui-même** les commandes Docker depuis **PowerShell, à la racine du dépôt**, en enregistrant
  la sortie avec `Tee-Object` dans `docs/step-5/evidence/docker-…/`.
- **Une seule commande Docker à la fois** ; attendre le résultat avant la suivante.
- **Ne jamais déclarer un test Docker PASS sur la seule base d'un test local.**
- **Préserver les journaux d'échec** ; ne jamais écraser une preuve (nouveau nom de fichier pour une relance).
- Ne pas demander à l'utilisateur de modifier le code à la main.
- Privilégier la progression **métier** ; éviter les audits de sécurité sans fin.
- Réponses et prompts **en français**, clairs, directement exploitables.

## H. Point exact de reprise

- **5D-C2e** : clôturé techniquement sur le périmètre testé.
- **5D-S1** : clôturé techniquement sur le périmètre testé.
- Les quatre validations Docker (`run-4d`, `run-5b`, `run-5c`, `run-5da`) sont terminées et archivées.
- **Le prochain lot métier n'est pas décidé.**
- Prochaine décision : choisir et cadrer **un lot métier limité** (dépendances, critères d'acceptation, preuves
  attendues), **sans implémentation avant l'accord de l'utilisateur**.

Deux suites **possibles à examiner** (propositions, pas des décisions), cohérentes avec les dépendances notées dans
STATUS.md et `5D_ARCHITECTURE_METIER_FORESTIERE.md` :

1. **5D-D2b — extensions d'inventaire** (circonférence, seuil, relascope, identité d'arbre entre campagnes, couche
   `stand_metric`) : s'appuie sur D2a, D1b et le moteur 4C, tous validés ; STATUS le dit possible « sous réserve des
   décisions métier / protocole » (vocabulaires D-9, décisions 4C D-10a à D-10f).
2. **5D-A3a — schéma des références techniques documentaires** (référence, citation, itinéraire, phase) à partir des
   632 relevés de 5D-A2 : sans dépendance aux lots flore, sol ou peuplement selon l'architecture ; préalable cité par
   5D-D3 et 5D-E.

## I. Instructions pour une nouvelle conversation ChatGPT

ChatGPT n'a **pas** accès au dépôt local : joindre ou coller ce fichier (et, au besoin, `docs/step-5/STATUS.md`).
Message de reprise prêt à copier :

```text
Je reprends le projet « Appli PSG » (application française d'aide à l'élaboration d'un Plan Simple de Gestion
forestier). Je te joins docs/REPRISE_CHATGPT.md, daté du 10 octobre 2026 : lis-le entièrement et considère-le
comme le contexte de référence (statuts, preuves, garde-fous, limites, méthode de travail). Tu n'as pas accès à mon
dépôt : si un détail manque, demande-moi le fichier concerné plutôt que de le supposer.
Rappels : 5D-C2e et 5D-S1 sont clôturés techniquement ; le prochain lot métier n'est pas décidé. Aide-moi d'abord à
choisir et cadrer un lot limité (dépendances, critères d'acceptation, preuves), puis à rédiger le prompt pour
Claude Code. Pas d'implémentation avant mon accord ; une seule commande Docker à la fois ; aucun test local présenté
comme une validation Docker. Réponds en français.
```
