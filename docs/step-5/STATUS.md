# Étape 5 — Corpus de règles : statut

**Architecture : VALIDÉE (révision 2). 5A : VALIDÉE (Docker PostgreSQL 16 + PostGIS 3.4.3, 2026-10-04 : base
433/433, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 ;
`docs/step-5/evidence/docker-postgis-5a-2026-10-04/`). 5B (premier lot documentaire réel : SRGS applicable au
cas pilote, en Bourgogne-Franche-Comté) : VALIDÉE pour le périmètre testé (Docker PostGIS 3.4.3, 2026-10-04 : run-4d
459/459, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 ; run-5b 287/287, 2 BLOCKED
SER, 23 INFO, auto-contrôle 13/13 ; `docs/step-5/evidence/docker-postgis-5b-2026-10-04/`). 5C : première passe VALIDÉE
par l'utilisateur pour passer au pilote (2026-10-04) ; **lot pilote T1 VALIDÉ pour le périmètre testé** (Docker
PostGIS, 2026-10-04, révision 3, commit 02a1602 : run-4d base 502/502, spatial 21/21, search_path 18/18, spatial
étape 4 7/7, Combes 26/26, harnais 4/4 ; run-5b 287/287, 2 BLOCKED SER, 23 INFO, auto-contrôle 13/13 ; run-5c
inventaire 831/0, auto-contrôles 14/14 et 25/25, 19/19 VERIFIED, cas sémantiques 47/47, contrôles 5C 38/38, 0 BLOCKED,
0 INFO ; `docs/step-5/evidence/docker-postgis-5c-t1-2026-10-04/`). 9 règles DRAFT / candidate, aucune ACTIVE, aucune
validation juridique simulée. Plan T2 validé sous réserve ; **lot T2a (fiches 1.x à 3.x) VALIDÉ pour le périmètre technique testé sous Docker le
4 octobre 2026** (commit 63b494d : run-4d base 502/502, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes
26/26, harnais 4/4 ; run-5b 287/287, 2 BLOCKED SER, 23 INFO, auto-contrôle 13/13 ; run-5c inventaire 836/0/28,
auto-contrôles 14/14, 25/25, 19/19, 19/19 VERIFIED, cas sémantiques 169/169, contrôles T1 38/38 et T2a 44/44, 0 BLOCKED,
0 INFO ; sorties brutes : `docs/step-5/evidence/docker-postgis-5c-t2a-2026-10-04/`). Validation TECHNIQUE, pas juridique : 12 règles DRAFT / candidate,
aucune ACTIVE. **Lot T2b (fiches 4.x à 6.x) VALIDÉ pour le périmètre technique testé sous Docker le 4 octobre 2026**
(run-4d base 502/502, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 ; run-5b
287/287, 2 BLOCKED SER, 23 INFO, auto-contrôle 13/13 ; run-5c inventaire 853/0/28, auto-contrôles 14/14, 25/25, 19/19,
16/16, 19/19 VERIFIED, cas sémantiques 296/296, contrôles T1 38/38, T2a 44/44, T2b 44/44, 0 BLOCKED, 0 INFO ; sorties
brutes : `docs/step-5/evidence/docker-postgis-5c-t2b-2026-10-04/`, `SHA256SUMS.txt` vérifié). Validation TECHNIQUE,
pas juridique : 8 règles DRAFT / candidate, aucune migration ; `5C_RAPPORT_T2B.md`.
**Lot T2c (encadrés « Limites » de la partie II) VALIDÉ pour le périmètre technique sous Docker le 2026-10-05 ; non validé juridiquement** (12 règles DRAFT / candidate, 16 paramètres catégoriels cités, aucun numérique, aucune migration ; `5C_RAPPORT_T2C.md`). **5C : clôture documentaire faite (2026-10-05)** : 41 règles transcrites, 142 candidats classés et reportés, pas de lot T2d ; R0141 transcrivable mais différée ; rattachements AMB appliqués ; empreintes T2c figées ; `5C_CLOTURE.md`. **5C clôturé pour son périmètre technique testé** : `run-5c` après rattachements rejoué sous Docker le 2026-10-05 (enchaîné par `run-5da`) : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, 0 BLOCKED, 0 INFO, empreintes figées 12/12 ; aucune validation juridique. **5D-A1 / 5D-A2 (lots documentaires CNPF Douglas et Chênes blancs ; inventaire de 632 relevés, 18 itinéraires, 25 ambiguïtés ouvertes) VALIDÉ pour le périmètre technique testé sous Docker le 2026-10-05 ; non validé juridiquement** ; références techniques `cnpf_technical`, jamais réglementaires ; provenance officielle des PDF non établie ; 611 relevés sur 632 volontairement non évaluables sur les Combes (dimensions absentes) ; aucune migration, aucune règle (`5D_A_CLOTURE.md`). **Dernière non-régression 5B sous Docker (2026-10-05) : 290/290 PASS, 2 BLOCKED connus (B16, B34), 20 INFO, auto-contrôle 13/13.** 5D-A3 non commencé. **5D-ARCH R3 (architecture inventaire confrontée à ANALYSE_FICHE_INVENTAIRE.md) : VALIDÉ POUR L'ARCHITECTURE MÉTIER** ; aucun modèle SQL validé, aucune migration commencée, 5D-D1 non commencé ; corpus flore toujours MANQUANT / À CONSTITUER, 5D-B0 toujours obligatoire. **5D-D1a — SCHÉMA VALIDÉ POUR IMPLÉMENTATION** (validation technique de conception uniquement ; non validé juridiquement ; `5D_D1_SCHEMA_PROPOSE.md`). **5D-D1b — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT** (Docker : run-4d base 751/751, spatial 5D-D1b 26/26, auto-contrôle D1 10/10, Combes 26/26, harnais 4/4 ; run-5b 290/290, 2 BLOCKED connus, 20 INFO, 13/13 ; run-5c T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; run-5da PASS ; D1-16 ouverte ; aucune donnée Combes créée ; `5D_D1_IMPLEMENTATION.md`). 5D-B0 — AUDIT DU CORPUS FLORE VALIDÉ POUR LA CONCEPTION TECHNIQUE, NON VALIDÉ JURIDIQUEMENT (`5D_B0_CORPUS_FLORE.md`). 5D-B0a — FORMAT SOURCE FLORE VALIDÉ POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT (`5D_B0A_FORMAT_SOURCE_FLORE.md`). 5D-B0c — MÉTHODES ÉCOLOGIQUES FLORE STABILISÉES POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT — clôturé le 2026-10-06, décision B (`5D_B0C_METHODES_ECOLOGIQUES.md`). Format 5D-B0a/1.1 : extensions rétrocompatibles S1–S5 appliquées, schéma v1 gelé, pilote 1.0 inchangé et valide sous 1.0 et 1.1. 5D-B0b — RATTACHEMENT TAXONOMIQUE TAXREF STABILISÉ POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS (B), NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT — débloqué le 2026-10-07 : archive officielle TAXREF 18.0 déposée manuellement et vérifiée (licence du fichier local NEEDS_CONFIRMATION), 21 fiches pilotes : 20 candidats PENDING_REVIEW, 1 NOT_FOUND (agrégat), 0 MATCHED, tests 59/59 (`5D_B0B_TAXREF.md`). 5D-B0d — MODÈLE MULTI-SOURCES STABILISÉ SOUS CONDITIONS (B), PILOT_SOURCE_ACCESS_LIMITED, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT (`5D_B0D_MULTI_SOURCES.md`). 5D-B0e — MODÈLE PROVENANCE / TERRITOIRES / DROITS STABILISÉ SOUS CONDITIONS (B), NON VALIDÉ JURIDIQUEMENT ; GRECO / SER vectoriels BLOCKED_GEODATA (`5D_B0E_PROVENANCE_TERRITOIRES_DROITS.md`). Couche de référence flore suffisamment stabilisée pour poursuivre le développement. Corpus flore actuel = pilote incomplet (≈ 290 fiches, herbacées absentes) ; aucune extraction massive, aucune table, aucun rattachement TAXREF validé humainement. 5D-C — SOL / STATION : CONCEPTION STABLE SOUS CONDITIONS (B), aucune implémentation (`5D_C_STATION_SOL.md`). 5D-D2 — PEUPLEMENT / INVENTAIRE : CONCEPTION STABLE SOUS CONDITIONS (B), aucune implémentation (`5D_D2_PEUPLEMENT_INVENTAIRE.md`). 5D-D2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT (migration `0021_stand_observations.sql`, 8 tables `inv.stand_*` / `inv.crop_tree_event` ; Docker exécuté par l'utilisateur le 2026-10-07 : run-4d base 856/856, spatial 21/21, search_path 18/18, positions 7/7, spatial D1b 26/26, auto-contrôle D1 10/10, D2a 12/12, Combes 26/26, harnais 4/4 ; run-5b 290/290, 2 BLOCKED connus (B16, B34), 20 INFO, 13/13 ; run-5c T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; run-5da PASS ; aucun diagnostic, aucune recommandation ; `5D_D2A_IMPLEMENTATION.md`). 5D-C1 (observation du sol) peut être ouvert. 5D-C1 — OBSERVATION DU SOL : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT (migrations `0022_soil_observations.sql` / `0022s_soil_observations_spatial.sql`, 6 tables `core.soil_*` / `core.site_*` ; Docker exécuté par l'utilisateur le 2026-10-07 : run-4d base 1002/1002, spatial 21/21, search_path 18/18, positions 7/7, spatial D1b 26/26, spatial C1 15/15, auto-contrôles D1 10/10, D2a 12/12, C1 15/15, Combes 26/26, harnais 4/4 ; run-5b 290/290, 2 BLOCKED historiques (B16, B34), 20 INFO, 13/13 ; run-5c T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; run-5da PASS ; structure de saisie validée techniquement, aucun référentiel scientifique, triangle, méthode hydromorphie ou RU, catalogue ni diagnostic validé ; D-19 = triangle de texture, référentiel humus renuméroté D-33 ; `5D_C1_SOIL_OBSERVATION_IMPLEMENTATION.md`). 5D-B1 à B3, 5D-C2, 5D-C3, 5D-D2b, 5D-D3, 5D-E, 5D-F, 5E, moteur sylvicole : NOT_STARTED.**

**Mise à jour 2026-10-12 — 5D-D2b.1 (protocole de mesure étendu, migrations 0034 / 0035, 46 migrations) : IMPLÉMENTATION TECHNIQUE TERMINÉE ; CAMPAGNE DOCKER PASS (4/4) ; CLÔTURE TECHNIQUE DOCUMENTÉE ; ACTIVATION DES PROTOCOLES RÉELS SOUMISE AUX VALIDATIONS RESTANTES.** Validation technique seulement : sources de protocole non validées scientifiquement, droits non acquis, aucun audit indépendant du code, V-01 → V-19 ouvertes, aucun référentiel réel chargé. 5D-D2b.2 → 5D-D2b.5 : NOT_STARTED. La mention « 5D-D2b … NOT_STARTED » du paragraphe précédent est historique ; voir la section 5D-D2b.1 en fin de fichier et `5D_D2B1_CLOTURE.md`.

**Mise à jour 2026-10-12 — 5D-D2c (inventaire au compas et module de cubage indépendant ; branche `feat/inventaire-compas-cubage`, migration 0036, 47 migrations) : IMPLÉMENTÉ LOCALEMENT — NON VALIDÉ SOUS DOCKER.** Moteurs purs `@foret/caliper-inventory` et `@foret/cubage`, catalogue versionné des méthodes de cubage, choix explicites et motivés, volumes saisis, simulations et comparaisons ; aucune méthode de cubage réelle chargée (tests synthétiques seulement), aucun tarif activé automatiquement ; orchestrateur base → moteurs (D2c.4) non commencé ; décisions D2C-D1 → D2C-D13 ouvertes. Numérotation D2b inchangée (D2b.2 relascope, D2b.3 pente, D2b.4 campagnes, D2b.5 métriques : NOT_STARTED). Voir la section 5D-D2c en fin de fichier et `5D_D2C_COMPAS_CUBAGE.md`.

**Mise à jour 2026-10-12 (clôture préparée) — 5D-D2c.1 → D2c.3 : CAMPAGNE DOCKER PASS (4/4) SUR LE PÉRIMÈTRE TESTÉ** (exécutée par l'utilisateur : run-4d base 1821/1821, mutations D2c 20/20 et compas + cubage 29/29, Combes 26/26 ; run-5b 290/290, B16 / B34 BLOCKED préexistants, 13/13 ; run-5c T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; run-5da 10/10, 12/12, 23/23, empreintes 12/12 ; `evidence/docker-5d-d2c-2026-10-12/`, `5D_D2C_CLOTURE.md`). Le statut « NON VALIDÉ SOUS DOCKER » du paragraphe précédent est historique. Restent : aucun tarif réel, tests de cubage synthétiques, D2c.4 reporté, décisions D2C-D1 → D2C-D13 ouvertes ; module de cubage non opérationnel en production ; aucun commit.

Aucune donnée réelle : aucune règle, aucun seuil, aucun document réel n'est inséré par les migrations ni par les tests.

| Élément | Statut | Preuve |
| --- | --- | --- |
| 0014 — territoires et relations territoriales datées et sourcées (`within` / `intersects` / `equals`), inclusion transitive, diagnostic `touches` | TESTED (Docker) | QT01–QT09 |
| 0015 — schéma `corpus` ; forme canonique SQL = `@foret/canonical` ; habilitations (organisation / plateforme), politique 2 ou 3 personnes ; circuit `corpus.review()` journalisé ; documents, territoires des documents, citations (localisateurs génériques, page de fichier exigible, extrait ≤ 300 hors réglementaire), termes, groupes d'essences | TESTED (Docker) | QW01–QW21, QD01–QD09, QC01–QC13, QG01–QG04, QH06–QH07 |
| 0016 — variables, règles et versions (période d'effet, trois modes de portée, condition sans nœud numérique), éléments figés, paramètres cités, activation (prérequis), portée territoriale ET/OU, clôture de période, relations humaines | TESTED (Docker) | QA00–QA21b, QV01–QV08, QH01–QH05 |
| 0017 — décisions du gestionnaire, conflits de conformité (relation humaine uniquement), promotion organisation → plateforme (empreinte et période contrôlées séparément) | TESTED (Docker) | QM01–QM11, QP01–QP11 |
| RLS C4 et audit du corpus | TESTED (Docker) | QL01–QL08 |
| `@foret/canonical` (extraction de `@foret/inventory-engine`, compatibilité stricte) | TESTED | CN01–CN06 ; IE45 ; Combes bout en bout 26/26 (empreintes 4C identiques) |
| `@foret/rule-corpus` (grammaire des conditions, unités, contenu et empreinte des versions, NOT_EVALUABLE avec motif d'origine) | TESTED | PC01–PC14 ; empreinte identique à la base (QH05) |
| Passage Docker PostGIS de 5A | TESTED | Utilisateur, 2026-10-04 : base 433/433, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes A/B 23/23 + 33/33, bout en bout 26/26, harnais 4/4 |

Résultats locaux du 2026-10-03 : base 383/383 (259 + 124 ; les contrôles spatiaux exigent PostGIS), unitaires
229/229, tsc 0 erreur, pureté OK (40 fichiers), ordre des migrations OK (26 fichiers), Combes bout en bout 26/26,
harnais 4/4.

## 5B — VALIDÉE (Docker 2026-10-04) pour le périmètre testé

| Élément | Statut | Preuve |
| --- | --- | --- |
| PSG du Domaine des Combes | **non déposé** (fait) ; dépôt prévu en juin 2026, non réalisé (intention) ; contrôles pilote = scénario hypothétique de dépôt en juin 2026 | `5B_DOCUMENTS_REELS.md` § 1 ; `tooling/corpus/pilot-combes.json` |
| SRGS applicable au scénario : SRGS BFC, arrêté du 4/11/2023 (NOR AGRT2326580A, JORF n° 0289 du 14/12/2023, texte n° 35, JORFTEXT000048560346) ; application au 15/04/2024 (CNPF) ; fondement : art. 3 | VERIFIED (notice Légifrance vérifiée par l'utilisateur ; copie CNPF du texte publié conservée avec son SHA-256 ; pages CNPF) | `5B_SOURCES.md` |
| Acte d'approbation des annexes vertes 4 et 5 : arrêté N° DRAAF/SREAF-2026-11 du 24/07/2026 (RAA BFC-2026-127) | VERIFIED, chargé comme `approval_act` relié aux annexes | `5B_SOURCES.md` |
| Arrêtés ministériels du 16/06/2026 (annexes 3, 6, 7 : JORFTEXT000054283717, 054283693, 054283704) | VERIFIED (notices Légifrance vérifiées par l'utilisateur) ; chargés en `approval_act` / `official_notice` sans fichier ni SHA-256 ; reliés aux annexes | `5B_SOURCES.md` |
| Annexe 2 (Natura 2000) | en cours d'approbation (`draft_text`) | p. 1 de l'annexe : « du xx/xx/xxxx » |
| 0018 — liens entre documents (dont `copy_of`), statut de vérification de la source (dont `official_notice`), empreinte document-v2, recopie à la promotion, `corpus.candidate_documents` | TESTED (local) | QK01–QK19, QS01–QS07 (base 409/409) |
| Outillage générique (`corpus_lot.py` fetch / lint / prepare, verrou v2 observed / validated, `run-5b.sh`, `check_5b.py`) | TESTED (jeu synthétique) | chaîne synthétique 96/96 ; auto-contrôle SB01–SB13 13/13 |
| Chargement réel (COG 2026, SER G23, 21 documents dont 4 notices sans fichier, 15 fichiers, 21 citations dont 2 sur notice, 9 liens, DRAFT / candidate) | 1er `run-5b` Docker : FAIL à la préparation (citation `arrete-abrogation`, corrigée) ; chaîne réelle rejouée en local sur les fichiers Docker : PASS 287/287 (historique, 2026-10-04) ; Docker 2026-10-04 : 287/287 ; **Docker 2026-10-05 (état courant) : 290/290, 2 BLOCKED, 20 INFO, 13/13** | `docs/step-5/evidence/docker-postgis-5b-2026-10-04/`, `docs/step-5/evidence/docker-postgis-5da-2026-10-05/5b/` |
| Empreintes de référence (19, dont COG 2026 observé par Docker) | OBSERVED (aucune VALIDATED). 2026-10-05 : COG 2026 réellement retéléchargé par `run-5b`, identique (observation indépendante `chain_fetch`, reportée le 2026-10-05 dans le verrou canonique pour les 3 entrées COG ; statut `observed` inchangé ; pas une validation humaine) | `sources/corpus/sources.lock.json` ; `evidence/docker-postgis-5da-2026-10-05/5b/` |
| Communes ↔ SER | BLOCKED | couche géographique officielle non obtenue |
| Termes du glossaire, anciens fichiers 2006, COG historique | non chargés | — |
| Feuille de route nationale | mise à jour | `SRGS_FRANCE_ROADMAP.md` |

Cible Docker historique (2026-10-04, atteinte) : base **459** (433 + 26), spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26,
harnais 4/4 ; `run-5b` PASS (287 contrôles comptés, BLOCKED 2) et auto-contrôle 13/13. **État courant de `run-5b` (2026-10-05) : 290/290 PASS ; 2 BLOCKED (B16, B34) ; 20 INFO ; auto-contrôle 13/13.**

Documents : `5B_DOCUMENTS_REELS.md`, `5B_SOURCES.md`, `5B_RAPPORT_CONTROLES.md`, `SRGS_FRANCE_ROADMAP.md`,
`ARCHITECTURE_CORPUS_REGLES.md`, `5A_SCHEMA_PROPOSE.md` (§ 9 : liste des tests), `5A_PLAN_SQL.md`
(§ 9 : écarts entre plan et implémentation).

## 5C — première passe (2026-10-04) : analyse et plan, AUCUNE transcription en base

| Élément | Statut | Preuve |
| --- | --- | --- |
| Inventaire normatif (208 passages, extraits et valeurs vérifiés sur leur page) | TESTED (local) | `inventory_5c.py check` 830 PASS, 0 FAIL ; selftest 12/12 |
| Registre de 177 règles candidates, 171 paramètres, 30 groupes (22 BLOCKED) | WRITTEN, non chargé | `5C_REGISTRE_REGLES.md` (généré) |
| Ambiguïtés (28, ouvertes) | WRITTEN | `5C_AMBIGUITES.md` (généré) |
| Changements de schéma M1 (`breach_effect`), M4 (`exception_of`) | PROPOSÉS, non écrits | `5C_MAPPING_MODELE.md` |
| Runner `run-5c`, `check_5c.py`, `5C_RAPPORT_CONTROLES.md` | NOT_STARTED (conçus) | `5C_PLAN_TRANSCRIPTION.md` § 7 |
| Non-régression locale | TESTED | base 409/409, unitaires 229, Combes 26/26, harnais 4/4, 5B selftest 13/13 ; `run-5b` réel non rejoué (corpus 5B inchangé) |

Documents 5C : `5C_PLAN_TRANSCRIPTION.md`, `5C_INVENTAIRE_NORMATIF.md`, `5C_REGISTRE_REGLES.md`, `5C_AMBIGUITES.md`,
`5C_MAPPING_MODELE.md` ; sources : inventaire `sources/corpus/inventory/fr-bfc-srgs-2023.5c.json` (candidats) et
manifestes `sources/corpus/rules/` (transcription retenue).

## 5C — lot pilote T1 (2026-10-04) : VALIDÉ (Docker) ; 9 règles DRAFT / candidate, AUCUNE ACTIVE, non validées juridiquement

| Élément | Statut | Preuve |
| --- | --- | --- |
| Migration 0019 (M1 `breach_effect` 9 effets dont `exclusion_document_gestion` + rôle `effect` + contenu v2 ; M4 `exception_of`, revérifiée à l'activation en sortie ET en entrée) | TESTED (Docker) | base 452/452 en local ; Docker run-4d 502/502 (459 + 43) |
| Effet NULL légitime (EFFECT_NOT_ESTABLISHED), non exigé en base ni par l'outillage ; QP06 inchangé | TESTED | QP06, PE10–PE15, SEM17 |
| Empreintes 5A inchangées, vecteurs v2 figés (dont exclusion) | TESTED | PE01–PE03, PE06, QE02–QE07, QE20, QH05, QP06 |
| Noyau d'interprétation (inconnu ≠ faux, effet sourcé, exceptions) — pas le moteur 5E | TESTED | PE10–PE25 ; 47 cas sémantiques |
| R0154 règle procédurale distincte (plus d'exception) ; 1 seule `exception_of` (R0117 → R0116) ; 3 `refines` documentaires | TESTED | SEM14, SEM39–SEM44, SEM46–SEM47 ; C17, C37 |
| Applicabilité « coupe rase » explicite (R0151–R0154) | TESTED | SEM33–SEM42, SEM46–SEM47 |
| Inventaire (candidats) / manifestes (transcription) : divergences refusées sauf `transcription_decisions` justifiée ; registre « candidat » / « transcrit T1 » | TESTED | SC08, SC20–SC24 ; C38 ; `5C_REGISTRE_REGLES.md` |
| Manifeste T1, import déterministe, auto-contrôle | TESTED | `rules_5c.py` 25/25 |
| `run-5c` (sans réseau) | TESTED (Docker) : 38/38, 0 BLOCKED, 0 INFO ; cas sémantiques 47/47 | preuve déclarée : `docs/step-5/evidence/docker-postgis-5c-t1-2026-10-04/` |
| Identifiants figés (177) | TESTED | I70, ST13–ST14 |
| Non-régression locale | TESTED | unitaires 247 (238 tests node), Combes 26/26, harnais 4/4, 5B selftest 13/13, inventaire 831 / 14 |

Résultats Docker finaux (utilisateur, 2026-10-04, commit 02a1602) :

- `run-4d` : base 502/502, 0 FAIL ; spatial 21/21 ; search_path 18/18 ; spatial étape 4 7/7 ; Combes 26/26 ; harnais 4/4 ;
- `run-5b` : 287/287, 2 BLOCKED attendus (SER ↔ communes), 23 INFO, auto-contrôle 13/13 ;
- `run-5c` : inventaire 831 PASS / 0 FAIL ; auto-contrôles 14/14 et 25/25 ; 19/19 VERIFIED ; T1 9 règles, 22 paramètres,
  14 citations, 13 variables ; cas sémantiques 47/47 ; contrôles 5C 38/38, 0 BLOCKED, 0 INFO.

Fichiers bruts Docker non transmis : la preuve archivée est la déclaration de l'utilisateur (voir `MANIFEST.md`).

## 5C — lot T2a (fiches 1.x à 3.x) : VALIDÉ (périmètre technique, Docker 2026-10-04) ; 12 règles DRAFT / candidate, AUCUNE ACTIVE, non validées juridiquement

| Élément | Statut | Preuve |
| --- | --- | --- |
| Inventaire : AMB-29 « base V ou G » (D1) ; R0373 / R0374 issues de l'atomisation de R0307 / R0308 (D3), identifiants figés en fin de registre ; micro-révision : R0327 ↔ AMB-01, R0361 ↔ AMB-01, AMB-30 (R0342 / R0343), AMB-31 (R0317 / R0322) | TESTED (local) | inventaire 836 / 0 ; I70 ; `meta.revisions` |
| Manifeste T2a (12 règles, 51 paramètres, 22 citations, 17 variables ; objets T1 réutilisés) ; contrôle des exclusions motivées par une ambiguïté | TESTED (local) | `rules_5c.py` selftest T2a 19/19 |
| Lecture visuelle p. 76, 77, 81, 86 (D6 ; garde de bloc ; AMB-30) | FAIT, archivé | `evidence/visual-checks/` |
| Outillage multi-lots (T1 puis T2a), T1 strictement identique (empreintes figées) | TESTED (local) | C39–C44 ; `fr-bfc-srgs-2023.t1.hashes.json` |
| Cas sémantiques (47 T1 rejoués + 122 T2a) | TESTED | 169/169 |
| `run-5c` (T1 38/38, T2a 44/44) | TESTED (Docker, 2026-10-04) | sorties brutes `docs/step-5/evidence/docker-postgis-5c-t2a-2026-10-04/` (SHA-256 vérifiés) ; `docs/step-5/results/5c/` (copie Docker) |
| R0327 | NON transcrite (encadré NB2 hors « Règles à respecter », AMB-01) | TA15 ; `VISUAL_CHECKS.md` |
| R0342 / R0343 avant T2b : AMB-30 ouverte ; aucun découpage ni identifiant attribué | OUVERT | `5C_RAPPORT_T2A.md` § 4 |
| Non-régression locale | TESTED | base 452/452, unitaires 247, Combes 26/26, harnais 4/4, 5B 13/13 |

Résultats Docker (utilisateur, 2026-10-04, sorties brutes archivées et vérifiées) : `run-4d` 502/502, 21/21, 18/18, 7/7,
Combes 26/26, harnais 4/4 ; `run-5b` 287/287, 2 BLOCKED attendus, 23 INFO, 13/13 ; `run-5c` inventaire 836/0/28,
auto-contrôles 14/14, 25/25, 19/19, 19/19 VERIFIED, sémantique 169/169, contrôles T1 38/38 et T2a 44/44 (0 BLOCKED, 0 INFO).

## 5C — lot T2b (fiches 4.x à 6.x) : VALIDÉ (périmètre technique, Docker 2026-10-04) ; 8 règles DRAFT / candidate, AUCUNE ACTIVE, non validées juridiquement

| Élément | Statut | Preuve |
| --- | --- | --- |
| Plan T2b validé (DB-1 à DB-7) | VALIDÉ | `5C_PLAN_T2B.md` ; décisions 132–134 |
| Inventaire : AMB-32, AMB-33, AMB-34 ; P-SRGS-116 (R0318, fiche 5.3, portée T2a non élargie) ; obligations qualitatives R0377–R0380 (évaluation humaine, non transcrites) | TESTED (local) | inventaire 853 / 0 / 28 ; 34 ambiguïtés |
| Manifeste T2b : R0345, R0353, R0354, R0355, R0356, R0357 (`exception_of` R0356, fenêtre 6 ≤ x < 20 sur l'âge ET sur la rotation), R0359, R0360 | TESTED (local) | selftest T2b 16/16 |
| Empreintes T2a figées (`fr-bfc-srgs-2023.t2a.hashes.json`) ; T1 et T2a inchangés après T2b | TESTED (local) | C39–C43 du lot T2b |
| Cas sémantiques (169 rejoués + 127 T2b) | TESTED | 296/296 |
| `run-5c` (T1 38/38, T2a 44/44, T2b 44/44) | TESTED (Docker, 2026-10-04) | sorties brutes `docs/step-5/evidence/docker-postgis-5c-t2b-2026-10-04/` (`SHA256SUMS.txt` : 00-build-runner, 01-run-4d, 02-run-5b, 03-run-5c ; SHA-256 vérifiés) ; `docs/step-5/results/5c/` |
| R0342 / R0343 | REPORTÉES (AMB-30) ; aucun R0375 / R0376 | DB-1 |

Résultats Docker (utilisateur, 2026-10-04, sorties brutes archivées et vérifiées) : `run-4d` 502/502, 21/21, 18/18,
7/7, Combes 26/26, harnais 4/4 ; `run-5b` 287/287, 2 BLOCKED, 23 INFO, 13/13 ; `run-5c` inventaire 853/0/28,
auto-contrôles 14/14, 25/25, 19/19, 16/16, 19/19 VERIFIED, sémantique 296/296, contrôles T1 38/38, T2a 44/44, T2b 44/44
(0 BLOCKED, 0 INFO).

## 5C — lot T2c (encadrés « Limites », partie II) : VALIDÉ (périmètre technique, Docker 2026-10-05) ; 12 règles DRAFT / candidate, AUCUNE ACTIVE, non validées juridiquement

| Élément | Statut | Preuve |
| --- | --- | --- |
| Plan T2c révision 3 (politique « termes cités », R0121 OU, variable ACCA dédiée, extension du noyau) | VALIDÉ ; TESTED (Docker, 2026-10-05) | `5C_PLAN_T2C.md` § 00 |
| Manifeste T2c : R0101, R0103, R0104, R0105, R0111, R0112, R0113, R0114, R0121, R0122, R0131, R0142 ; 3 avis / 2 exclusion / 7 attention_conseil ; aucun drapeau `review_trigger` | TESTED (local) | selftest T2c 21/21 ; C45–C52 |
| Noyau : `REVIEW_REQUIRED` dérivé de l'effet persisté et hashé `attention_conseil` (révision 2 après revue externe ; aucun drapeau hors base) | TESTED (local) | PR01–PR07 ; C48 |
| Empreintes T2b figées (`fr-bfc-srgs-2023.t2b.hashes.json`, identiques au passage Docker T2b) ; T1, T2a, T2b inchangés après T2c | TESTED (local) | C39–C43 du lot T2c |
| Cas sémantiques (296 rejoués + 64 T2c) | TESTED (local) | 360/360 |
| `run-5c` (T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52) | TESTED (Docker, 2026-10-05) | `5C_RAPPORT_T2C.md` § 6 |

Résultats Docker finaux (utilisateur, 2026-10-05) : `run-4d` base 502/502, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 ; `run-5b` 290/290 PASS, 2 BLOCKED attendus, 20 INFO, auto-contrôle 13/13 ; `run-5c` inventaire 863/0/28, auto-contrôles 14/14, 25/25, 19/19, 16/16, 21/21, sémantique 360/360, contrôles T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, 0 BLOCKED, 0 INFO. Preuves : `docs/step-5/evidence/docker-postgis-5c-t2c-2026-10-05/` (`SHA256SUMS.txt` créé le 2026-10-05 sur les quatre journaux reçus, vérifié).

## 5C — CLÔTURE DOCUMENTAIRE (2026-10-05)

| Élément | Statut | Preuve |
| --- | --- | --- |
| 41 règles transcrites (T1 9, T2a 12, T2b 8, T2c 12), `regulatory`, DRAFT / candidate | VALIDÉ (périmètre technique, Docker) ; aucune ACTIVE ; aucune validation juridique | `5C_CLOTURE.md` § 2 |
| 142 candidats non transcrits : 59 du corps du SRGS, 83 des annexes vertes ; chacun classé avec son motif | DOCUMENTÉ | `5C_CLOTURE.md` § 4–6 |
| Lot T2d | NON (décision de l'utilisateur : pas de lot artificiel) | — |
| R0141 (risques naturels, PPR) | transcrivable, volontairement différée jusqu'à la couche de contraintes environnementales / PPR | `5C_CLOTURE.md` § 3 |
| Lecture visuelle p. 43, 96, 97, 100, 107 ; rattachements AMB-01 (R0205, R0211, R0363, R0364, R0365, R0366, R0372) et AMB-11 (R0371) | VALIDÉS par l'utilisateur et APPLIQUÉS (inventaire, rendu) ; aucune force ni aucun effet modifiés ; aucune ambiguïté créée ; Q1 élargie | `5C_CLOTURE.md` § 7 ; `evidence/visual-checks-5c-cloture/` ; `5C_QUESTIONS_CNPF_RESTANTES.md` |
| Empreintes T2c (12) : Docker = dernier passage local | FIGÉES (`fr-bfc-srgs-2023.t2c.hashes.json`, depuis le passage Docker) | `results/5c/hash-ts-t2c.jsonl` |
| Contrôle commun des empreintes figées T1 / T2a / T2b / T2c (`frozen_5c.py`, étape 5e de `run-5c`) | TESTED (local : 12/12, mutations détectées ; Docker 2026-10-05 : 12/12) | `5C_CLOTURE.md` § 2 ; `evidence/docker-postgis-5da-2026-10-05/5c/frozen-5c.txt` |
| `run-5c` après rattachements | TESTED (Docker, 2026-10-05, via `run-5da`) : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, 0 BLOCKED, 0 INFO, empreintes figées 12/12, sémantique 360/360, inventaire 863/0/28 | `5C_CLOTURE.md` § 9 ; `evidence/docker-postgis-5da-2026-10-05/` |
| Fichiers `STATUS.md.bak`, `5C_RAPPORT_T2C.md.bak` | retirés après relecture des versions finales | `5C_CLOTURE.md` § 9 |
| Inventaire, manifestes, cas, empreintes figées, sorties Docker | INCHANGÉS | `5C_CLOTURE.md` § 9 |

## 5D-A1 / 5D-A2 — lots CNPF Douglas et Chênes blancs : VALIDÉ (périmètre technique, Docker 2026-10-05) ; non validé juridiquement

| Élément | Statut | Preuve |
| --- | --- | --- |
| Découpage : un lot = une portée technique définie par le document (`fr-cnpf-douglas-2020`, `fr-cnpf-chenes-blancs-2020`) ; chêne rouge plus tard | DÉCIDÉ (utilisateur) | `5D_A1_LOTS_CNPF.md` § 1 |
| Fichiers fournis (copies retraitées PDFsam / iLovePDF), SHA-256 sur les octets reçus, verrou `observed` (observation `user_supplied`), aucune URL ni date de téléchargement | VERROUILLÉS | `sources/corpus/sources.lock.json` (2 entrées ajoutées) |
| Manifestes : `cnpf_technical`, `guide_sylvicole` (confirmé : plusieurs itinéraires par PDF), codes internes (pas des identifiants CNPF), statut juridique et vérification `unknown` avec note ; 15 citations de métadonnées sur page déclarée | TESTED (Docker, 2026-10-05) | `sources/corpus/lots/fr-cnpf-*.json` |
| `corpus_lot.py` : origine `user_supplied`, citation `file_page` ; lots 5B inchangés octet pour octet | TESTED (Docker, 2026-10-05) : `run-5b` 290/290, 2 BLOCKED connus, 20 INFO, 13/13 | `5D_A1_LOTS_CNPF.md` § 4 et § 8 |
| Inventaire 5D-A2 : 632 relevés (DG 141, CB 491), classes, dimensions (17 de l'utilisateur + 10 complémentaires), pictogrammes, formulations de force, 25 ambiguïtés non résolues | TESTED (Docker, 2026-10-05) : D01–D12 12/12, 0 BLOCKED, auto-contrôle 23/23 ; deux relectures visuelles indépendantes appliquées ; aucune référence validée humainement | `5D_A_INVENTAIRE_DOUGLAS_CHENES.md`, `5D_A_REGISTRE_REFERENCES_CNPF.md` |
| Chargement documentaire (après `run-5c`, même base) : A01–A10 | TESTED (Docker, 2026-10-05) : 10/10, chargement idempotent ; empreintes figées 12/12 après chargement | `tooling/corpus/run-5da.sh` ; `evidence/docker-postgis-5da-2026-10-05/5da/` |
| Passage Docker (`run-5da`, `run-5b`) | FAIT (utilisateur, 2026-10-05) : statut 5D-A PASS ; 5B 290/290 | `evidence/docker-postgis-5da-2026-10-05/` ; `DOCKER_PREUVES.md` |
| Évaluabilité sur les Combes | 611 / 632 relevés non évaluables (dimensions terrain et stationnelles absentes) : voulu, aucune donnée inventée | `5D_A_CLOTURE.md` § 5 |
| Clôture | FAITE (documentaire) | `5D_A_CLOTURE.md` |
| 5D-A3 (proposition de schéma) | NON COMMENCÉ | — |
| 5D-B (flore), 5D-C (pédologie, stations), 5D-D (peuplements), 5D-E (aptitude), 5D-F (terrain hors ligne) | NON COMMENCÉS | `5D_A_CLOTURE.md` § 7 |
| Moteur sylvicole décisionnel (recommandations, scénarios, comparaison, programme, PSG, suivi) | NON IMPLÉMENTÉ | — |


## 5D-ARCH — architecture métier forestière (2026-10-05) : DOCUMENTÉE, à valider

| Élément | Statut | Preuve |
| --- | --- | --- |
| Document maître (audit de l'existant, natures des données, patrons, UG et temporalité, peuplement, sol, flore, station, diagnostics, décisions, programme, saisie mobile, matrice 5D-A → objets, roadmap, décisions) | PROPOSÉ (aucun code, aucune migration) | `5D_ARCHITECTURE_METIER_FORESTIERE.md` |
| Matrice des données métier | PROPOSÉE | `5D_MATRICE_DONNEES_METIER.md` |
| Sources manquantes, dont **CORPUS FLORE FORESTIÈRE À CONSTITUER** | DOCUMENTÉ | `5D_GAPS_SOURCES.md` |
| `RELEVE DES VARIABLES STATIONNELLES.pdf`, `Aide_releve_pedologique.pdf`, `ANALYSE_FICHE_INVENTAIRE.md` | révision 1 : absents ; **révision 2 : les deux premiers fournis et étudiés** (avec la table RU et les planches) ; **révision 3 : `ANALYSE_FICHE_INVENTAIRE.md` DISPONIBLE, ÉTUDIÉ EN RÉVISION 3** (source d'analyse du classeur d'inventaire Combes) | `5D_GAPS_SOURCES.md` § 1 |
| Décisions ouvertes (TAXREF, sources de flore, valeurs écologiques, catalogue de stations, DA-02, DA-09, DA-12, DA-17, DA-20…) | OUVERTES | document maître § 17 |

## 5D-ARCH révision 2 — architecture confrontée aux documents de terrain sol / station / inventaire (2026-10-05) : DOCUMENTÉE, à valider

Ce n'est **pas** la validation d'un modèle SQL : seule l'architecture métier est confrontée aux fiches de terrain.

| Élément | Statut | Preuve |
| --- | --- | --- |
| Fiche « RELEVE DES VARIABLES STATIONNELLES » (scan sans auteur ni date) : matrice exacte des variables ; V1 corrigée (géomorphologie multi-échelle, variables topographiques séparées, « microrelief » remplacé, bilan des circulations latérales = appréciation, éclairement partagé) | DOCUMENTÉ | document maître § 9 ; matrice § 6 |
| `Aide_releve_pedologique.pdf` (aide à l'interprétation, pas une fiche de profil), planches d'estimation, table RU par texture (portée : Aisne) : correspondance SOL ; horizons et couleur non couverts ; litière ajoutée ; RU = calcul ; triangle de texture à choisir | DOCUMENTÉ | document maître § 7 ; matrice § 4 |
| Correspondance INVENTAIRE contre `inv` et le classeur Combes (structure) | DOCUMENTÉ en r2 sans `ANALYSE_FICHE_INVENTAIRE.md` ; **reprise en révision 3** avec le document (voir ci-dessous) | document maître § 6.3 |
| Statut de chaque élément V1 (CONFIRMÉ / À CORRIGER / À COMPLÉTER / NON COUVERT / À DÉCIDER) | DOCUMENTÉ ; aucune proposition supprimée | document maître § 0.4 |
| Contrôle de généralité sur 16 guides CNPF : 9 besoins hors des 27 dimensions (N1–N9), 4 précautions (C1–C4) | DOCUMENTÉ ; aucune valeur transcrite, aucun lot 5D-A, inventaire 632 inchangé | document maître § 11.4 |
| Roadmap : 5D-D1 en premier ; 5D-A3 scindé (A3a documentaire, A3b intégré à 5D-E) ; matrice de dépendances sans cycle | PROPOSÉ | document maître § 16 |
| Décisions : D-15 retirée ; D-16 à D-25 ajoutées (révélées par les sources) ; TAXREF, flore, `ref.species`, valeurs écologiques, catalogues, référentiel pédologique, méthode floristique, DA-02, DA-09, DA-12, DA-17, DA-20 **non résolus** | OUVERTES | document maître § 17 |
| **CORPUS FLORE FORESTIÈRE** | **MANQUANT / À CONSTITUER** ; 5D-B0 obligatoire | `5D_GAPS_SOURCES.md` § 2 |
| Code, migration, règle, donnée Combes, inventaire 632 | INCHANGÉS | document maître § 18 |

## 5D-ARCH révision 3 — architecture inventaire confrontée à ANALYSE_FICHE_INVENTAIRE.md (2026-10-05) : VALIDÉ POUR L'ARCHITECTURE MÉTIER

**5D-ARCH R3 = VALIDÉ POUR L'ARCHITECTURE MÉTIER** (décision de l'utilisateur, 2026-10-05). Portée de cette validation :

- **aucun modèle SQL n'est encore validé** ;
- **aucune migration n'est commencée** ;
- **5D-D1 n'est pas commencé** ;
- **corpus flore forestière toujours MANQUANT / À CONSTITUER** ;
- **5D-B0 toujours obligatoire.**

Révision ciblée sur INVENTAIRE / PEUPLEMENT. Micro-clôture documentaire : source renommée en
`docs/step-4/ANALYSE_FICHE_INVENTAIRE.md` (contenu inchangé, SHA-256 `46a3ff4a…88051b` avant et après) ; formulation
héritée de R2 corrigée dans le contrôle final du document maître (§ 18).

Fichiers touchés par R3 : **4 documents 5D-ARCH modifiés** (`5D_ARCHITECTURE_METIER_FORESTIERE.md`,
`5D_MATRICE_DONNEES_METIER.md`, `5D_GAPS_SOURCES.md`, `STATUS.md`) ; **1 document source renommé** dans `docs/step-4`
(`ANALYSE_FICHE_INVENTAIRE.md`), sans modification de son contenu.

| Élément | Statut | Preuve |
| --- | --- | --- |
| `ANALYSE_FICHE_INVENTAIRE.md` (`docs/step-4/ANALYSE_FICHE_INVENTAIRE.md`) | **DISPONIBLE ; ÉTUDIÉ EN RÉVISION 3** ; source d'analyse du classeur d'inventaire Combes, ni protocole ni méthode officielle | document maître § 0.5 ; `5D_GAPS_SOURCES.md` § 1 |
| Confrontation variable par variable (campagne, date, fiche, commune, cadastre, remarque, strate, placette, rayon, surface, fraction, pente, essence, classes, comptages, G relascopique, régénération, sanitaire, couvert, gibier) : statut et nature | DOCUMENTÉ | document maître § 6.3.2 ; matrice § 2.1 |
| Six natures séparées (mesure brute, calcul historique, valeur déclarée, hypothèse de protocole, diagnostic, correction humaine) | DOCUMENTÉ ; aucune hypothèse du document transformée en convention | document maître § 6.3.1 |
| Classes de diamètre (deux séries, convention inconnue, seuil changé), surface / pente / fraction (formule du classeur non retenue), rattachements (statuts existants), remarques (aucune extraction), libellés (libellé ≠ taxon ≠ état) | DOCUMENTÉ ; rien n'est choisi ni résolu | document maître § 6.3.3 à 6.3.7 |
| Anomalies du classeur → patron existant P9 (`inv.import_finding`, `inv.plot_calculation_decision`, drapeaux historiques, NOT_COMPUTABLE) ; aucun nouvel objet | DOCUMENTÉ | document maître § 3, § 6.3.8 |
| Corrections de R2 : document disponible ; audit de l'existant complété ; rayon et surface saisis = DÉCLARÉ ; écart sur la précision statistique rendu visible | DOCUMENTÉ | document maître § 6.3.11 |
| Impact 5D-D1 / D2 / D3 | ordre **D1 → D2 → D3 inchangé** ; contenu précisé | document maître § 16.4 |
| Décisions : D-10 détaillée (D-10a à D-10f) ; D-8, D-9, D-24 réévaluées ; nouvelles D-26 à D-32 | OUVERTES | document maître § 17 |
| **CORPUS FLORE FORESTIÈRE** | **toujours MANQUANT** ; 5D-B0 obligatoire | `5D_GAPS_SOURCES.md` § 2 |
| Code, migration, table, règle, données Combes (`data/`), 632 références 5D-A, données botaniques | INCHANGÉS ; aucun créé ; données existantes uniquement relues et documentées | document maître § 18 |

## 5D-D1a — versions d'UG, successions, lecture à date, visite terrain, rattachements : SCHÉMA VALIDÉ POUR IMPLÉMENTATION (2026-10-05)

Validation **technique de conception uniquement**, non validé juridiquement. (À la date de D1a : aucune migration écrite ; l'implémentation est décrite dans la section 5D-D1b ci-dessous.)

| Élément | Statut | Preuve |
| --- | --- | --- |
| Proposition de schéma (audit de l'existant, versions et bitemporalité, successions, visite terrain, rattachements généralisés, RLS, contraintes, lectures, plan de migration `0020` / `0020s`, plan de tests, non-régression) | PROPOSÉ, à valider | `5D_D1_SCHEMA_PROPOSE.md` |
| Révision 1 de la proposition : `validity` NULL si début non établi (jamais infini) ; `valid_to_recorded_at` ; visite = identité + révisions (6 tables nouvelles) ; succession `recomposition` ; `forest_parcel_id` par version ; supersessions par FK composites ; pas de référence de fiche invérifiable | PROPOSÉ, à valider | `5D_D1_SCHEMA_PROPOSE.md` § 3 à § 5 |
| Révision 2 (durcissement) : un état de version source / cible d'au plus une succession active (trigger différé + verrou) ; pièces exclusivement par `core.attachment_link` ; `version_no` = état métier, `record_no` / `revision_no` = correction, chaînes n → n + 1 déclaratives ; trois index uniques partiels de rattachement confirmé ; incertitude temporelle exposée par les lectures | VALIDÉ POUR IMPLÉMENTATION (conception) | `5D_D1_SCHEMA_PROPOSE.md` § 3.5, 3.7, 3.9, 4.3, 7.2, 8.1 |
| Décisions D1 : D1-4 **RÉSOLUE** ; D1-1 à D1-3, D1-5 à D1-15, D1-18 à D1-20 retenues avec le schéma ; **D1-16** (FK simples existantes vers `core.attachment`) et **D1-17** (contrôle de l'entité d'un lien de pièce, détail D1b) **ouvertes** | — | `5D_D1_SCHEMA_PROPOSE.md` § 16 |
| Migration, table, code, test SQL, donnée, backfill | AUCUN | — |
| 5D-D1b (implémentation) | VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT | section 5D-D1b ci-dessous |

## 5D-D1b — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT

Validation **technique** du périmètre testé sous Docker (PostgreSQL 16 + PostGIS) ; **non validé juridiquement**. Preuves finales
communiquées par l'utilisateur et consignées le 2026-10-06 :

| Chaîne Docker | Résultat |
| --- | --- |
| `run-4d` | ordre des migrations : 30 fichiers OK ; `0020_mu_versions_visits.sql` APPLIED ; `0020s_mu_versions_spatial.sql` APPLIED ; seconde passe idempotente ; contrôles base **751/751 PASS** ; tests spatiaux 5D-D1b **26/26 PASS** ; témoin D1 223 contrôles, FAIL 0 ; auto-contrôle D1 **10/10 mutations détectées** ; Combes de bout en bout **26/26 PASS** ; auto-contrôle du harnais **4/4 PASS** |
| `run-5b` | **290/290 PASS** ; BLOCKED 2 (B16, B34, déjà connus : couche géographique SER officielle absente) ; INFO 20 ; auto-contrôle **13/13 PASS** |
| `run-5c` | inventaire 863 PASS / 0 FAIL / 0 BLOCKED / 28 INFO ; auto-contrôle T2c **27/27** ; T1 **38/38**, T2a **44/44**, T2b **44/44**, T2c **52/52** PASS ; empreintes figées **12/12 PASS** ; **C51 PASS** avec les migrations postérieures à 0019 présentes (elles ne touchent pas le périmètre figé 5C) |
| `run-5da` | lots CNPF : lint 0 erreur ; inventaire 5D-A **12/12 PASS**, 632 entrées, BLOCKED 0 ; auto-contrôle inventaire **23/23** altérations détectées ; contrôles 5D-A1 **10/10 PASS** ; empreintes figées 5C après chargement **12/12 PASS** ; statut 5D-A **PASS** |

- **D1-17 : résolue dans D1b** (organisation de l'objet cité vérifiée ; propriété non vérifiable, `core.attachment` sans `property_id`).
- **D1-16 : reste OUVERTE**, à traiter dans un lot de durcissement sécurité séparé (10 FK simples vers `core.attachment(id)`) ; non résolue par D1b.
- **Aucune version initiale automatique** créée pour les UG existantes (D1-1).
- **Aucune donnée métier Combes** créée ni transformée automatiquement par D1b (seul `purpose = 'observed_location'` par DEFAULT, backfill technique).
- **Aucune validation juridique** n'a été effectuée : validation technique du périmètre testé uniquement.

Feuille de route (rappel, rien n'est commencé) :

- le **corpus flore forestière reste MANQUANT / À CONSTITUER** ;
- **5D-B0 est obligatoire** avant toute construction sérieuse du module botanique / flore indicatrice ;
- les données de flore manquantes ne sont **jamais fabriquées** ;
- 5D-B, 5D-C, 5D-D2, moteur de recommandation, mobile / hors ligne : NON COMMENCÉS.

Historique (avant Docker, 2026-10-05) :

Exécutions **locales** uniquement (PostgreSQL 16 sans PostGIS) ; aucune exécution Docker dans cette passe ; non validé
juridiquement. Détail : `5D_D1_IMPLEMENTATION.md`.

| Élément | Statut | Preuve |
| --- | --- | --- |
| Migrations `0020_mu_versions_visits.sql` (6 tables, extension additive des rattachements, D1-17, lectures) et `0020s_mu_versions_spatial.sql` (géométries, GiST, rapports) | ÉCRITES ; `0020` appliquée localement ; `0020s` NOT_EXECUTED_MISSING_POSTGIS en local | `5D_D1_IMPLEMENTATION.md` § 2 à § 4 |
| Tests UV (non spatiaux, 222 contrôles) + UV38 (concurrence, deux sessions) | 223/223 PASS en local ; base complète 675/675 PASS | `step5d_d1_mu_versions.test.sql`, `step5d_d1_concurrency.sh` |
| Tests UV-S (26 contrôles spatiaux ; UV-S01c et UV-S08 corrigés après le premier passage Docker) | 26/26 PASS sous Docker | `spatial_step5d_d1.test.sql` |
| Auto-contrôle par mutations (base jetable, base principale jamais modifiée) | 10/10 mutations détectées en local | `selftest-d1-mutations.sh` |
| Non-régression (Combes e2e, 5B, 5C, 5D-A) | PASS sous Docker (voir tableau ci-dessus) | `5D_D1_IMPLEMENTATION.md` § 8, § 13 |
| Garde de dépôt 5C : l'ancien garde-fou global « aucune migration > 0019 » remplacé par un garde-fou sur le périmètre figé de 5C (baseline 0001–0019 ; migrations ultérieures autorisées si elles ne touchent ni `corpus`, ni les objets créés par la baseline 5C, ni ses dépendances) ; correction d'un contrôle de dépôt, pas un assouplissement des règles 5C | MODIFIÉ (outil) ; auto-contrôle T2c 27/27 et C51 PASS sous Docker | `5D_D1_IMPLEMENTATION.md` § 9 |
| D1-17 (contrôle de l'entité d'un lien de pièce pour les nouveaux types) | RÉSOLUE (organisation vérifiée ; propriété non vérifiable) | `5D_D1_IMPLEMENTATION.md` § 6 |
| D1-16 (10 FK simples vers `core.attachment`) | OUVERTE, lot de durcissement sécurité séparé | — |
| Données Combes | aucune version, visite, succession, date, conversion, confirmation, géométrie ; seul `purpose` par DEFAULT | `5D_D1_IMPLEMENTATION.md` § 11 |
| 5D-D2, C1, B0, moteur, mobile | NON COMMENCÉS | — |

## 5D-B0 / 5D-B0a / 5D-B0c / 5D-B0b / 5D-B0d / 5D-B0e — corpus flore forestière (2026-10-06 → 2026-10-07)

Le corpus flore n'est plus « manquant » : un **corpus pilote incomplet** existe (≈ 290 fiches photographiées de la *Flore forestière française*, tome 1, 2018 ; bryophytes, ptéridophytes, gymnospermes, ligneux). **La plus grosse partie, notamment les espèces herbacées, reste à fournir.** Les mentions antérieures « corpus flore MANQUANT / À CONSTITUER » des sections datées ci-dessus restent vraies à leur date.

| Lot | Statut | Référence |
|---|---|---|
| 5D-B0 — audit du corpus flore | VALIDÉ POUR LA CONCEPTION TECHNIQUE, NON VALIDÉ JURIDIQUEMENT | `5D_B0_CORPUS_FLORE.md` |
| 5D-B0a — format source flore (schéma 5D-B0a/1, pilote 21 fiches, 1 008 cellules) | VALIDÉ POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT ; règle de lecture `grid-reading-rule:v1` (PROVISIONAL_ACCEPTED) ; corpus de travail `data/flore/` hors git | `5D_B0A_FORMAT_SOURCE_FLORE.md`, `flore/5D_B0A_flora_source_record.schema.json` |
| 5D-B0c — méthodes écologiques (Fig. 3, gradients, matrice 8 × 6, règle v1, dérivés, amplitude, Fig. 4 = 15 groupes, 8 vocabulaires PROVISIONAL, contrôles) | **MÉTHODES ÉCOLOGIQUES FLORE STABILISÉES POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT** — clôturé (décision B) ; contrôles 0 erreur ; tests négatifs 22/22 | `5D_B0C_METHODES_ECOLOGIQUES.md`, `flore/5D_B0C_ecological_methods.json`, `flore/5D_B0C_ecological_vocabularies.json` |
| 5D-B0a/1.1 — extensions rétrocompatibles (S1 règle versionnée, S2 groupes, S3 géométrie source, S4 historique de provenance, S5 résolution `$id` dans l'outillage ; extension `canonical_match`) | appliqué ; schéma v1 gelé ; v1.1 accepte 1.0 et 1.1 ; tests 1.1 20/20 ; pilote non migré | `5D_B0A_FORMAT_SOURCE_FLORE.md` (section 1.1), `flore/5D_B0A_flora_source_record.v1_1.schema.json` |
| 5D-B0b — TAXREF / taxonomie canonique | **B — RATTACHEMENT TAXONOMIQUE TAXREF STABILISÉ POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT** — phase 1 (2026-10-06) BLOCKED_SOURCE_ACCESS ; phase 2 (2026-10-07) archive officielle TAXREF 18.0 déposée manuellement, vérifiée (ZIP intègre, version et date confirmées, structure contrôlée), licence du fichier local NEEDS_CONFIRMATION ; 20 PENDING_REVIEW avec candidats, 1 NOT_FOUND, 0 MATCHED ; tests 59/59 | `5D_B0B_TAXREF.md`, `flore/5D_B0B_taxonomy_reference_manifest.json` |
| 5D-B0d — corpus écologique multi-sources (assertion = une source ; indépendance ; équivalence ; corroboration calculée ; source_exclusive ; aucune valeur gagnante) | **B — OUI SOUS CONDITIONS**, PILOT_SOURCE_ACCESS_LIMITED : pilote 7 taxons, 16 assertions, 2 comparaisons PARTIALLY_OVERLAPPING, 0 confirmation, 0 conflit ; tests 29/29 (négatifs B0d 12/12) ; NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT | `5D_B0D_MULTI_SOURCES.md`, `flore/5D_B0D_multisource_model.json` |
| 5D-B0e — provenance, territoires, droits (source / distribution / assertion ; rights_basis ≠ distribution_status ≠ corroboration ≠ source_exclusive) | **B — OUI SOUS CONDITIONS** : GRECO / SER vectoriels BLOCKED_GEODATA ; licences TAXREF local et CNPF à confirmer ; tests négatifs B0e 14/14 ; aucune table modifiée ; NON VALIDÉ JURIDIQUEMENT | `5D_B0E_PROVENANCE_TERRITOIRES_DROITS.md`, `flore/5D_B0E_provenance_rights_territory_model.json` |
| Lectures de grilles | AI_FIRST_PASS + AI_SECOND_PASS uniquement ; aucune validation humaine | — |
| Signification des teintes | USER_PROVIDED_INFORMATION ; corroboration documentaire PENDING | — |
| Extraction massive, tables, migrations, import TAXREF en base, revue humaine des rattachements, AppPlantProfile, B1–B3 | NON COMMENCÉS | — |

## 5D-C / 5D-D2 — conception sol-station et peuplement-inventaire (2026-10-07)

Lots d'audit et de conception menés en parallèle et distincts. Aucune migration, table, colonne, trigger, seed ; `packages/db` et Docker inchangés ; aucun moteur ; B1 et 5D-E non commencés.

| Lot | Statut | Référence |
|---|---|---|
| 5D-C — sol, pédologie, diagnostic stationnel (observation → interprétation → indices → candidat → diagnostic ; ancrage `management_unit_version` + `field_visit_revision` ; flore = faisceau d'indices ; NON_EVALUABLE ; catalogue avec territoire) | **B — CONCEPTION STABLE SOUS CONDITIONS** : référentiels pédologique / humus / texture, catalogue de stations et vocabulaires de fiche à décider (D-5, D-6, D-16 à D-19, D-21) ; scénarios conceptuels 5/5 ; tests négatifs 16/16 | `5D_C_STATION_SOL.md`, `conception/5D_C_station_soil_model.json` |
| 5D-D2 — peuplement et inventaire (réutilise `inv.*`, moteur 4C, D1b ; nouveaux objets d'état, composition, observations, arbres d'avenir, diagnostic ; NOT_COMPUTABLE ; 0 ≠ inconnu) | **B — CONCEPTION STABLE SOUS CONDITIONS** : vocabulaires D-9, décisions 4C D-10a à D-10f, D-22, D-24 ; scénarios conceptuels 8/8 ; tests négatifs 16/16 | `5D_D2_PEUPLEMENT_INVENTAIRE.md`, `conception/5D_D2_stand_inventory_model.json` |
| Sous-lots recommandés | 5D-C1 (sol), 5D-D2a (observations de peuplement) implémentables en premier ; puis C2, D2b ; C3 et D3 après catalogue / décisions | — |

## 5D-D2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT (2026-10-07)

Statut précédent : PARTIEL — validé localement (PostgreSQL 16.15 sans PostGIS), validation Docker en attente.

| Élément | Statut | Référence |
|---|---|---|
| Migration `0021_stand_observations.sql` (aucune partie spatiale) | APPLIED sous Docker, seconde passe idempotente ; ordre des migrations OK (31 fichiers) | `5D_D2A_IMPLEMENTATION.md` § 0, § E |
| Tables nouvelles | `inv.stand_state`, `stand_composition_entry`, `stand_regeneration_observation`, `stand_health_observation`, `stand_quality_observation`, `stand_observation`, `stand_deadwood_observation`, `crop_tree_event` ; tables existantes non étendues ; `core.check_attachment_link_org()` étendue (cas D1b inchangés) | § D |
| `run-4d` (Docker, exécuté par l'utilisateur) | base 856/856 (dont D2a 105) ; spatial 21/21 ; search_path 18/18 ; positions placettes 7/7 ; spatial D1b 26/26 ; auto-contrôle D1 10/10 ; auto-contrôle D2a 12/12 ; Combes 26/26 ; harnais 4/4 | § 0 |
| `run-5b` | 290/290 PASS ; 2 BLOCKED préexistants (B16, B34 : SER ↔ communes, couche SER officielle absente ; non causés par D2a) ; 20 INFO ; auto-contrôle 13/13 | § 0 |
| `run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; 0 BLOCKED ; 0 INFO ; empreintes figées 12/12 | § 0 |
| `run-5da` | PASS : 5D-A1 10/10, inventaire 12/12, auto-contrôle 23/23, empreintes figées 12/12 | § 0 |
| Preuves | résultats rapportés par l'utilisateur (`USER_EXECUTED_DOCKER_VALIDATION.md`) distingués des sorties brutes archivées des runners (`docker-runner-artifacts/`) ; validation locale antérieure conservée | `evidence/docker-5d-d2a-2026-10-07/` |
| Décisions ouvertes (non prises) | D-9, D-10a à D-10f, D-22, D-24, DA-13, identité permanente d'arbre entre campagnes, liste finale des diagnostics ; D1-16 toujours ouverte | § Y |
| Suite | **5D-C1 — OBSERVATION DU SOL peut être ouvert** ; 5D-D2b possible ensuite sous réserve des décisions métier / protocole ; C1, D2b, D3, B1, 5D-E non commencés | § Z |

## 5D-C1 — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT (2026-10-07)

Statut précédent : PARTIEL — validé localement, validation Docker en attente.

C1 valide techniquement une **structure de saisie** des observations et mesures de sol et de station. Il **ne valide pas** une classification pédologique, un référentiel de sols, un triangle textural, une méthode d'hydromorphie ou de réserve utile, un catalogue de stations ni un diagnostic stationnel.

| Élément | Statut | Référence |
|---|---|---|
| Migrations | `0022_soil_observations.sql` et `0022s_soil_observations_spatial.sql` APPLIED sous Docker, seconde passe idempotente ; ordre OK (33 fichiers) | `5D_C1_SOIL_OBSERVATION_IMPLEMENTATION.md` § 0 |
| Tables nouvelles | `core.soil_observation`, `soil_horizon`, `soil_feature_observation`, `soil_measurement`, `site_topography_observation`, `site_geomorphology_observation` ; aucune table existante modifiée ; `core.check_attachment_link_org()` étendue (cas D1b / D2a inchangés) | § E, § G |
| `run-4d` (Docker, exécuté par l'utilisateur) | base 1002/1002 ; spatial 21/21 ; search_path 18/18 ; positions placettes 7/7 ; spatial D1b 26/26 ; **spatial C1 15/15** ; auto-contrôles D1 10/10, D2a 12/12, **C1 15/15** (témoin 146 contrôles, FAIL 0) ; Combes 26/26 ; harnais 4/4 | § 0 |
| `run-5b` | 290/290 ; 2 BLOCKED historiques (B16, B34 : SER ↔ communes, couche officielle absente ; non causés par C1) ; 20 INFO ; 13/13 | § 0 |
| `run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; 0 BLOCKED ; 0 INFO ; empreintes 12/12 | § 0 |
| `run-5da` | PASS : 5D-A1 10/10, inventaire 12/12, auto-contrôle 23/23, empreintes 12/12 | § 0 |
| Preuves | sorties brutes des runners (`docker-runner-artifacts/`) distinguées du résultat rapporté par l'utilisateur (`USER_EXECUTED_DOCKER_VALIDATION.md`) ; preuves locales conservées | `evidence/docker-5d-c1-2026-10-07/`, `evidence/local-5d-c1-2026-10-07/` |
| Documents utilisateur | 4/4 étudiés, non modifiés, non promus : USER_SUPPLIED_REFERENCE ; tableau Jamagne / Baize = REFERENCE_METHOD_CANDIDATE_FOR_C2 (non actif) ; triangle Jamagne / Aisne = REFERENCE_CANDIDATE | § D |
| Numérotation D-19 | résolue : D-19 = triangle de texture (registre maître) ; référentiel humus = **D-33** (renommage documenté ; aucune décision prise) | § AP |
| Décisions ouvertes | D-5, D-6, D-19, D-33, hydromorphie (C-1), vocabulaire topographique (C-2), représentativité (C-3), D-16, D-17, D-18, méthode texture → RU, unités `ref.unit`, D1-16 | § AP |
| Suite | C2 peut être préparé (choix de référentiels requis) ; **C3 = guides, catalogues, unités stationnelles et clés de détermination (C3a corpus, C3b structure)** ; D2b et B1 possibles séparément ; aucun commencé | § AS |

## 5D-C2 — normalisations et interprétations pédologiques (2026-10-07) : CONCEPTION STABILISÉE SOUS CONDITIONS, NON VALIDÉE PÉDOLOGIQUEMENT NI JURIDIQUEMENT

**5D-C2 — CONCEPTION DES NORMALISATIONS ET INTERPRÉTATIONS PÉDOLOGIQUES STABILISÉE SOUS CONDITIONS, NON VALIDÉE PÉDOLOGIQUEMENT NI JURIDIQUEMENT.** Audit et conception seulement : aucune migration, aucun SQL, aucun test modifié, C1 inchangé.

| Élément | Statut | Référence |
|---|---|---|
| Architecture | stable : brut / normalisé / calculé / interprété séparés ; méthodes et vocabulaires versionnés ; adoption humaine (APPROVED_FOR_PROJECT) ; provenance figée ; NON_EVALUABLE ; preuves typées (hybride, pas d'EAV) ; aucune écriture dans C1 | `5D_C2_PEDOLOGICAL_NORMALIZATION_CONCEPTION.md` § F, § AN, § AO |
| Décisions BLOCKING (utilisateur) | D-6 (recommandé : Référentiel pédologique 2008) ; **D-19 = triangle textural** (recommandé : triangle de l'Aisne ; décompte 15 / 16 classes à éclaircir) ; **D-33 = référentiel humus** (recommandé : typologie RP 2008 + niveau simplifié) ; hydromorphie C-1 (recommandé : classes GEPPA / arrêté du 24 juin 2008) ; méthode RU (Bruand 2004 ou tableau Jamagne / Baize) ; profondeur exploitable | § AS, § AX |
| Décisions NON_BLOCKING | vocabulaire topographique C-2, D-16 CRS, D-17, D-18, g/cm³ dans `ref.unit`, drainage, géologie, représentativité C-3 | § AX |
| Documents utilisateur | 4/4 réutilisés, non promus ; tableau Jamagne / Baize = REFERENCE_METHOD_CANDIDATE_FOR_C2, aucune formule activée | annexe |
| Scénarios conceptuels | 15/15 ; 14/14 inférences interdites refusées (vérification en mémoire, méthodes fictives) | annexe |
| Registre maître | non modifié ; **D-33 à y ajouter** lors de sa prochaine révision | § D |
| Suite | décisions utilisateur → C2 implémentation (socle puis référentiels) ; C3a (corpus national des guides et catalogues) et C3b (unités et clés) non commencés ; B1, D2b, 5D-E non commencés | § AY, § AQ |

## 5D-C2a — socle des normalisations, méthodes et interprétations pédologiques (2026-10-07) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Arbitrages utilisateur du 2026-10-07 | enregistrés : D-6 = Référentiel pédologique 2008 (WRB en correspondance) ; **D-19 = AISNE_JAMAGNE_15** (16 classes = ALTERNATIVE_REFERENCE_VARIANT ; frontières non établies) ; **D-33 = humus RP 2008** (Humusica 2018 en correspondance) ; hydromorphie pédologique ≠ zone humide réglementaire ; RU principale = Bruand, Duval, Cousin 2004 (2 variantes, METADATA_ONLY) ; Jamagne / Baize = référence historique candidate ; profondeur exploitable sans méthode = NON_EVALUABLE | `5D_C2A_PEDO_FOUNDATION_IMPLEMENTATION.md` § B |
| Registre maître | ligne **D-33** ajoutée après D-32 ; aucune autre ligne modifiée | § C |
| Migration | `0023_pedo_foundation.sql` : 3 tables `ref.pedo_*`, 7 tables `core.pedo_*` (RLS forcée, 5 politiques, ajout seul, audit, garde), vue STALE_SOURCE ; pièces jointes étendues additivement ; `coordinate_crs_resolution` et `derived_position` reportées (D-16) | § D, § E |
| Amorçage | 11 référentiels, 13 méthodes ; seule méthode exécutable : conversion de pente ; seul contenu chargé : MULL / MODER / MOR / AMPHI ; aucune donnée protégée | § F |
| g/cm³ | **non ajouté** (dépendants : R56, C1-43c gelé, catalogue TypeScript) ; lot dédié requis | § E.3 |
| Tests | C2a 120/120 (69 négatifs) ; auto-contrôle C2a 24/24 mutations | § G |
| Non-régression locale (PG 16.15 sans PostGIS) | base 1031/1031 ; D1 10/10, D2a 12/12, C1 15/15 ; unitaires 245/245 ; Combes, 5B, 5C, 5D-A : voir preuves | `evidence/local-5d-c2a-2026-10-07/` |
| Docker (utilisateur, 2026-10-07) | `run-4d` : premier passage 1121/1122 (C2A-S03, tri dépendant de la collation) → test corrigé `ORDER BY code COLLATE "C"` (aucune règle ni donnée changée ; test `fe5ec6f4…`) → **1122/1122** ; 0023 APPLIED puis idempotente ; spatial 21/21, search_path 18/18, positions 7/7, D1b spatial 26/26, C1 spatial 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, **C2a 24/24** ; Combes 26/26 ; harnais 4/4. `run-5b` 290/290 (BLOCKED 2 historiques, INFO 20), auto-contrôle 13/13. `run-5c` : 2 tentatives ENVIRONMENT_NETWORK_FAILURE (Corepack / npm), puis T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12. `run-5da` : inventaire 12/12, auto-contrôle 23/23, 5D-A1 10/10, empreintes 12/12 | `evidence/docker-5d-c2a-2026-10-07/` ; § 0 |
| Dette technique | **RUNNER_OFFLINE_HARDENING_CANDIDATE** (pnpm non pré-installé dans l'image ; repli réseau dans `run-5c` / `run-5da`) : non bloquante, non corrigée | `RUNNER_OFFLINE_HARDENING_CANDIDATE.md` |
| Portée du statut | comportement du logiciel seulement ; RP 2008, D-19, D-33, Bruand 2004 non validés scientifiquement ; aucune RU Bruand calculée ; aucun diagnostic | § en-tête |
| Interdits | aucune station, aucun diagnostic stationnel, aucune recommandation d'essence, aucun score, aucun guide importé ; C1, D1b, D2a, flore, TAXREF, PDF inchangés | § A, § H |
| Suite | C2b, C3 (C3a corpus national des guides et catalogues ; C3b unités et clés), B1, D2b, 5D-E **non commencés** | § K |

## 5D-C2b1 — audit scientifique et juridique des référentiels pédologiques réels (2026-10-07) : AUDIT PARTIEL, RÉFÉRENTIELS OU DROITS BLOQUANTS ENCORE OUVERTS

| Élément | Statut | Référence |
|---|---|---|
| Nature | recherche, audit et conception ; aucune migration, aucun SQL, aucun test ; C1 et C2a inchangés | `5D_C2B1_PEDO_REFERENCE_AUDIT.md` |
| D-19 | `AISNE_JAMAGNE_15` **ambigu** : deux variantes à 15 classes (n° 2 et n° 3, Richer de Forges et al. 2008) ; fractions 2 / 50 / 2000 µm établies ; frontières numériques non disponibles → SCIENTIFIC_SPEC_REQUIRED | § D, § E |
| Bruand 2004 | source confirmée (EGS 11(3) 323-332) ; triangle de l'Aisne 15 classes (Jamagne et al. 1977), variante non établie ; θ volumiques, RU haute θ1,5−θ4,2 / basse θ2,0−θ4,2 ; éléments grossiers non traités ; droits non établis → RIGHTS_REVIEW_REQUIRED | § H à L |
| RP 2008 | ISBN 978-2-7592-0185-3, © 2009, reproduction interdite sans autorisation → RIGHTS_REVIEW_REQUIRED ; minimum fonctionnel proposé | § M, § N |
| Arrêté zones humides | annexe I en vigueur depuis le 2009-11-25 ; critère sol structurable ; Licence Ouverte → READY_FOR_C2B2 (critère sol seul) | § Q |
| WRB / Humusica | WRB 2022 (corr. 2024), Humusica 1 (Applied Soil Ecology 122, 2018) ; licences TO_VERIFY → METADATA_ONLY | § R, § S |
| OL / OF / OH | problème confirmé ; option D recommandée (table additive, C1_EXTENSION_REQUIRED) | § U |
| g/cm³ | dépendants : R56, C1-43c, **C2A-S09**, catalogue TS, U14 ; migration future recommandée (lot dédié, autorisations) | § V |
| Suite | C2b2 non commencé ; C3, B1, D2b, 5D-E non commencés | § Z |

## 5D-C2b2a — référentiels sûrs et extensions pédologiques minimales (2026-10-07) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Migration | `0024_safe_pedo_references.sql` (0001 → 0023 inchangées) | `5D_C2B2A_SAFE_PEDO_REFERENCES_IMPLEMENTATION.md` § D |
| g/cm³ | `g_cm3` (mass_density) ajouté → 22 unités ; seed 0004b inchangé (générateur : unités `seededBy` exclues) | § F |
| Tests gelés adaptés | R56, C1-43c, C2A-S09 (21 → 22) ; C2A-S00 (13 → 14 méthodes, liste exacte des exécutables) ; test C2a restauré en UTF-8 propre | § H |
| Couches organiques | `core.soil_organic_horizon` (option D) : rang vertical + épaisseur positive au-dessus de la surface minérale ; aucune forme d'humus déduite | § G |
| Critère sol zones humides | arrêté du 24 juin 2008 modifié, annexe I (Légifrance, revérifié le 2026-10-07) : MEETS / DOES_NOT_MEET / NON_EVALUABLE / EXPERT_REVIEW_REQUIRED ; jamais un verdict de zone humide ; distinct de l'hydromorphie pédologique | § I |
| Bruand | variantes θ1,5 / θ2,0 **non insérées** (croisement mal défini avec les 2 méthodes existantes) ; modèle P1 recommandé, décision utilisateur | § E |
| D-19, RP 2008, WRB, Humusica | METADATA_ONLY ; notes de statut seulement | § J |
| Tests | C2b2a 91/91 (33 négatifs) ; auto-contrôle 19/19 | § K |
| Non-régression locale | base 1122/1122 ; D1 10/10, D2a 12/12, C1 15/15, C2a 24/24 ; unitaires 245/245 ; Combes 26/26 ; 5B 290/290 ; 5C et 5D-A PASS | `evidence/local-5d-c2b2a-2026-10-07/` |
| Docker | `run-4d` 1213/1213 PASS après correction test-only C2B2A-U04 (`COLLATE "C"`) ; C2b2a mutations 19/19 ; `run-5b` 290/290 (BLOCKED 2 historiques) ; `run-5c` PASS ; `run-5da` PASS | § N ; `evidence/docker-5d-c2b2a-2026-10-07/` |
| Suite | reste de C2b2, C3, B1, D2b, 5D-E non commencés | § O |

## 5D-C2b2b — levée des verrous scientifiques, documentaires et de droits pédologiques (2026-10-08) : EN COURS — AUDIT ET LEVÉE DES VERROUS SCIENTIFIQUES / DOCUMENTAIRES / DROITS ; AUCUNE NOUVELLE MÉTHODE PÉDOLOGIQUE EXÉCUTABLE

| Élément | Statut | Référence |
|---|---|---|
| Nature | audit, arbitrage scientifique, préparation d'architecture ; aucune migration, aucun SQL, aucun test ni aucune donnée modifiés ; 0023 et 0024 inchangées | `5D_C2B2B_PEDO_BLOCKERS_RESOLUTION.md` |
| Sources nouvelles | Texturothèque CNPF Grand Est v1.2 (Gaudin, 2025 ; secondaire ; SHA-256 `e71c03d0…`) ; Richer de Forges et al. 2008, EGS 15(2) 97-111 (SHA-256 `715e34fc…`) ; Jamagne et al. 1977 (BTI 324-325) **non obtenu** | § C |
| D-19 | `AISNE_JAMAGNE_15` → **VARIANT_N2_STRONGLY_CORROBORATED** (corroboration visuelle zone S / SL : figure CNPF ↔ Aisne n° 2), toujours SCIENTIFIC_SPEC_REQUIRED et NON_EXECUTABLE ; pas VARIANT_ESTABLISHED ; aucune géométrie ni frontière ; lien Bruand ↔ n° 2 NOT_ESTABLISHED | § D |
| Granulométrie | 2 / 50 / 2000 µm et terre fine < 2 mm établis ; protocole analytique TO_VERIFY ; aucune tolérance de somme ; aucune renormalisation | § E |
| Bruand | **P1 VALIDÉ** (décision utilisateur du 2026-10-08, architecture seulement) : 2 méthodes de 0023 conservées (axe des entrées) ; θ1,5 / θ2,0 = second axe, futur `fc_potential_options` + paramètre obligatoire `parameters.fc_potential` tracé dans le résultat ; aucune valeur standard ; méthodes toujours METADATA_ONLY / RIGHTS_REVIEW_REQUIRED / NON_EXECUTABLE ; ceci remplace la mention « modèle P1 recommandé, décision utilisateur » de la section C2b2a, qui reste en l'état comme historique | § F |
| Constat 0023 | `parameters` du run non contrôlé et non injecté dans `inputs_snapshot` (besoin futur) ; spécification Bruand de 0023 citant `coarse_fragments_volume_pct` (correction des éléments grossiers non publiée par Bruand : méthode distincte requise) | § F.2, § F.4 |
| RP 2008 | RIGHTS_REVIEW_REQUIRED ; minimum fonctionnel inchangé ; rien chargé | § G |
| Conditions avant SQL | définies pour D-19, Bruand et RP 2008 ; complétées en deuxième passe (réponses écrites des ayants droit, sources primaires consultées) | § I |
| Deuxième passe (2026-10-08) | recherche des sources primaires et préparation des demandes de droits ; aucune migration, aucun SQL, aucun test ni aucune donnée modifiés | § K à N |
| Précisions | granulométrie : sans tolérance vérifiée et sourcée → NON_EVALUABLE, `SUM_OUT_OF_TOLERANCE` non employé comme seuil établi (§ E) ; éléments grossiers : entrée exigée ≠ correction appliquée (aucune) ≠ méthode scientifique (aucune adoptée) (§ F.5) ; RU : θ volumique → différence → mm par épaisseur (terre fine) → correction indépendante → profil (§ F.6) ; aucun calcul nouveau | § E, F.5, F.6 |
| Risques futurs P1 | paramètre absent ou hors liste ; `parameters` hors `inputs_hash` ; incohérence run ↔ paramètre ↔ résultat ; mélange θ1,5 / θ2,0 dans un profil ; affichage sans libellé ; choix implicite. Signalés, non traités | § F.7 |
| Sources primaires D-19 | Jamagne 1967 (Annales agronomiques 18 h.-s.) : référence vérifiée, **contenu non consulté** ; Jamagne et al. 1977 (BTI 324-325) : identifié, **inaccessible** ; Bruand et al. 2002 (EGS 9(2)) : lu, attribue le triangle à « Jamagne, 1967 », 15 étiquettes, pas de frontière ; sources citées par R (Delaunois et Maucorps 1980, Falipou et al. 1981, Baize 2000, Baize et Jabiol 1995) non trouvées en ligne. **Source primaire géométrique toujours non obtenue** ; statut inchangé : VARIANT_N2_STRONGLY_CORROBORATED, SCIENTIFIC_SPEC_REQUIRED, NON_EXECUTABLE | § K |
| Droits | aucune licence trouvée ; permissions distinguées (consulter, citer, transcrire, stocker, exploiter, redistribuer) ; transcription et au-delà soumises à autorisation ; contacts publiés : AFES / EGS, CNPF Grand Est, Quæ ; aucun contact pris ; analyse non juridique | § L ; `5D_C2B2B_SOURCE_AND_RIGHTS_REQUESTS.md` |
| Demandes | 4 projets de courriels **non envoyés** (DRAFT_READY) ; envoi soumis à autorisation utilisateur | `5D_C2B2B_SOURCE_AND_RIGHTS_REQUESTS.md` |
| Cadre d'utilisation (2026-10-08) | **usage personnel actuel — commercialisation professionnelle future éventuelle** (conditionnelle, non décidée) ; Appli PSG non commercialisée ; l'usage personnel n'autorise pas à lui seul la reproduction ; demandes rédigées pour les deux périmètres | `5D_C2B2B_SOURCE_AND_RIGHTS_REQUESTS.md` § 0 |
| Lot technique T1 (0026, 2026-10-08) | paramètres explicites des calculs : déclaration dans la version de méthode (requis, codes admis, **aucune valeur par défaut**), contrôle à l'exécution (requis exigé seulement si la méthode est exécutable), contexte (méthode, version, moteur, paramètres) et empreinte du calcul figés par la base dans chaque valeur ; correction à paramètres constants ; RU de profil sans mélange de paramètres. Mécanisme de la décision P1, **sans aucune donnée scientifique** ; Bruand et D-19 restent METADATA_ONLY ; aucun `fc_potential` déclaré sur une méthode existante. **5D-C2b2b-T1 : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT** (Docker utilisateur, 2026-10-08, tous `exit=0` : run-4d base 1350/1350, C2b2b 45/45 et 16/16 mutations, Combes 26/26 ; run-5b 290/290, 2 BLOCKED historiques B16/B34, 13/13 ; run-5c 38/44/44/52, empreintes 12/12, C51 PASS ; run-5da PASS ; statut précédent : validé localement, 1259/1259) | `5D_C2B2B_CALCULATION_PARAMETERS.md` § G ; `evidence/docker-5d-c2b2b-t1-2026-10-08/` (`MANIFEST.md`, `SHA256SUMS.txt`) ; `evidence/local-5d-c2b2b-t1-2026-10-08/` |
| Suite | lot 5D-C2b2b **non terminé** (D-19, Bruand, RP 2008 bloqués) ; C3, B1, D2b, 5D-E non commencés | — |

## 5D-D1-16 — durcissement des références vers `core.attachment` (2026-10-08) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT

Statut précédent (même jour) : PARTIEL — validé localement, validation Docker en attente.

Validation technique uniquement ; aucune validation juridique ni pédologique. 5D-C2b2b reste EN COURS (non touché).

| Élément | Statut | Référence |
|---|---|---|
| Inventaire (schéma réel) | **14 clés étrangères** simples vers `core.attachment(id)` + **1 référence sans clé** (`gov.data_export.attachment_id`) ; avant 0025 : **9 clés + 1 référence sans aucun contrôle d'organisation** (dont `core.soil_measurement`), 5 protégées à l'écriture par trigger, aucune protégée contre le transfert d'une pièce par le propriétaire de la base | `5D_D1_16_ATTACHMENT_HARDENING.md` § B |
| Choix | clé étrangère **composite** `(référence, organization_id) → core.attachment (id, organization_id)` pour 14 références (garantie native) ; garde d'immuabilité de l'organisation d'une pièce (trigger, SECURITY INVOKER) ; documents sources du corpus **non modifiés** (périmètre 5C figé, C51) mais couverts par la garde ; clés simples conservées | § C |
| Migration | `0025_attachment_fk_hardening.sql` : verrous puis contrôle préalable (arrêt avec rapport si incohérence, aucune correction automatique), UNIQUE (id, organization_id), 14 clés composites, garde ; 0001 → 0024 inchangées (0023 `59855b66…`, 0024 `e71a85e1…`) | § D, § M |
| Tests | `step5d_d1_16_attachment_hardening.test.sql` : **92/92** (INSERT, UPDATE, NULL, changements d'organisation, `core.data_provenance` avec RLS, défense en profondeur, non-régression) ; sur une base sans 0025 : 45 FAIL (faille démontrée) | § F |
| Auto-contrôle | `selftest-d1-16-mutations.sh` : **22/22 mutations détectées** ; contrôle préalable (refus 23503, rapport, rien posé) et concurrence (écriture bloquée pendant la migration) conformes | § G |
| Non-régression locale | base **1214/1214** ; D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19 ; unitaires 245/245 ; Combes 26/26 ; 5B 290/290 (2 BLOCKED historiques B16, B34) ; 5C T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12, C51 PASS ; 5D-A PASS | `evidence/local-5d-d1-16-2026-10-08/` |
| Docker (exécuté par l'utilisateur, 2026-10-08) | tous `exit=0` ; `run-4d` : 36 migrations, 0025 APPLIED puis idempotente, **base 1305/1305**, spatial 21/21, search_path 18/18, positions 7/7, D1b spatial 26/26, C1 spatial 15/15, auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, **D1-16 PASS (22/22, précontrôle et concurrence conformes)**, Combes 26/26, harnais 4/4 ; `run-5b` 290/290, **2 BLOCKED historiques B16, B34**, 20 INFO, 13/13 ; `run-5c` T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12, C51 PASS ; `run-5da` PASS (12/12, 23/23, 10/10, 12/12) | `evidence/docker-5d-d1-16-2026-10-08/` (`MANIFEST.md`, `SHA256SUMS.txt`) ; § J |
| Limites | corpus protégé par la garde seulement ; confidentialité intra-organisation non traitée ; propriété non vérifiable (pas de `property_id` sur la pièce) ; suppression d'un fichier d'export désormais refusée tant qu'il est cité (règle de purge à décider) | § K |
| Runner | une ligne ajoutée à `docker/runner/run-db-tests.sh` (appel de l'auto-contrôle) ; RUNNER_OFFLINE_HARDENING_CANDIDATE non traité | § H |
| Suite | **D1-16 résolue** pour le périmètre testé ; limites maintenues (purge des exports à décider, lecture des pièces confidentielles intra-organisation) ; 5D-C2b2b reste EN COURS ; C3, B1, D2b, 5D-E non commencés | § K, § N |

## 5D-C2c — premier moteur de calcul pédologique : conversion de pente de bout en bout (2026-10-08) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT

**5D-C2c : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Statut précédent : PARTIEL — validé localement, validation Docker en attente. Validation technique seulement : la
conversion de pente est une opération mathématique, ni un diagnostic pédologique ni une recommandation sylvicole.
5D-C2b2b-T1 reste clos et validé ; 5D-C2b2b reste EN COURS (D-19, Bruand 2004, RP 2008 bloqués et non exécutables) ;
aucune autre méthode n'est devenue exécutable.

| Élément | Statut | Référence |
|---|---|---|
| Fonctionnalité | relevés topographiques actifs d'une propriété → `SLOPE_DEGREE` et `SLOPE_PERCENT` par la méthode existante `slope_unit_conversion@1` (0023), après contrôle de l'exécutabilité, du cycle de vie, de l'adoption, de la formule et des unités ; NON_EVALUABLE motivé si pente absente, unité absente ou hors méthode, valeur invalide ou angle ≥ 90° ; écriture append-only par `foret_app` ; contexte et empreintes 0026 recalculés par le moteur et vérifiés avant validation ; idempotence ; recalcul en correction après correction d'un relevé | `5D_C2C_SLOPE_ENGINE.md` |
| Code | paquet pur `@foret/pedo-engine` ; orchestrateur `tooling/pedo/run-slope-conversion.ts` (+ `export-slope.sql`) ; aucune migration (37 inchangées) ; aucune méthode, paramètre ou référentiel ajouté | § B, § C |
| Tests locaux | tsc 0 erreur ; pureté OK ; unitaires 255/255 (dont 10 nouveaux, 23 contrôles C2CU) ; bout en bout 5D-C2c **20/20** ; mutations du moteur **14/14** ; base 1259/1259 inchangée ; auto-contrôles C2b2b 16/16, D1-16 22/22, C2a 24/24 ; Combes 26/26 | `evidence/local-5d-c2c-2026-10-08/` |
| Docker | **EXÉCUTÉ par l'utilisateur, 2026-10-08, `exit=0` ×4** : run-4d 37 migrations (aucune nouvelle), base 1350/1350, 5D-C2c **20/20**, moteur **14/14**, C2b2b-T1 16/16, D1-16 22/22, Combes 26/26, harnais 4/4 ; run-5b 290/290 (BLOCKED 2 historiques B16, B34 ; INFO 20 ; 13/13) ; run-5c T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12, C51 PASS ; run-5da lint 0, inventaire 12/12 (632), 23/23, 5D-A1 10/10, empreintes 12/12, 5C PASS. Total unitaire 255/255 non affiché par le journal (sortie tronquée à 4 lignes) | `evidence/docker-5d-c2c-2026-10-08/MANIFEST.md`, `SHA256SUMS.txt` ; § F |
| Limites | conversion de pente seulement ; arrondi technique à 4 décimales, pas d'incertitude ; méthode de mesure conservée sans pondération ; exécution à la demande (pas de déclenchement automatique) ; adoption humaine préalable | § G |
| Suite | 5D-C2b2b EN COURS ; C3, B1, D2b, 5D-E non commencés | — |

## 5D-C2d — restitution métier pédologique en lecture seule (2026-10-08) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT

**5D-C2d : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Statut précédent : « EN COURS — VALIDATION LOCALE À ÉTABLIR, VALIDATION DOCKER EN ATTENTE », inexact sur la validation locale, déjà effectuée et PASS (267/267 unitaires, 21/21 bout en bout, 12/12 mutations).

Consultation en lecture seule des observations de sol et des résultats de conversion de pente déjà enregistrés. Aucun calcul, aucune adoption, aucune écriture ; ni diagnostic pédologique, ni interprétation de station, ni recommandation. Statuts acquis inchangés : 5D-C2c, 5D-C2b2b-T1 et 5D-D1-16 validés pour leur périmètre technique sous Docker ; 5D-C2b2b EN COURS ; D-19, Bruand 2004 et RP 2008 bloqués et non exécutables.

| Élément | Statut | Référence |
|---|---|---|
| Audit | aucune interface graphique ni API dans le dépôt (`apps/` : README de phase B) ; intégration retenue : couche de consultation typée sur le patron 5D-C2c (`export-*.sql` en `foret_app` + module pur) | `5D_C2D_PEDO_RESTITUTION.md` § A, § B |
| Fonctionnalité | pour une propriété accessible : versions des relevés (pente brute, unité, méthode de mesure, provenance, visite), observation de sol et horizons tels qu'écrits ; résultats en degrés et en pourcentage (texte exact, unité, précision, statut, méthode et version, moteur, exécution, paramètres, contexte, empreintes, source) ; `NON_EVALUABLE` avec le motif enregistré, jamais 0 ; « calcul non lancé » sans valeur ; actifs et historiques clos ; méthode d'origine conservée si remplacée depuis | § C |
| Garde-fous | lecture par `foret_app` et la RLS existante, transaction terminée par `ROLLBACK` ; aucune migration (37 inchangées), aucun `SECURITY DEFINER`, aucune vue ni fonction ajoutée ; refus par un message unique ; moteur 5D-C2c inchangé | § D |
| Code | paquet pur `@foret/pedo-restitution` ; `tooling/pedo/export-restitution.sql`, `show-pedo-restitution.ts` ; tests `restitution-e2e.sh`, `fixture-restitution.sql`, `selftest-pedo-restitution-mutations.sh` ; deux lignes dans `docker/runner/run-db-tests.sh` ; entrée d'espace de travail dans `package.json` et `pnpm-lock.yaml` | § B, § E |
| Tests locaux (hors Docker) | tsc 0 erreur ; pureté OK ; unitaires 267/267 (dont 12 nouveaux, 15 contrôles C2DU) ; bout en bout 5D-C2d **21/21** ; mutations **12/12** ; base 1259/1259 (sans PostGIS) ; non-régression 5D-C2c 20/20 et 14/14 ; Combes 26/26 ; contre-épreuve d'écriture détectée | `evidence/local-5d-c2d-2026-10-08/` |
| Docker | **EXÉCUTÉ par l'utilisateur, 2026-10-08, `exit=0` ×4** : run-4d 37 migrations (aucune nouvelle), base 1350/1350, 5D-C2c 20/20, moteur 14/14, **5D-C2d 21/21**, **mutations de la restitution 12/12** (témoin `# pass 12 # fail 0`), Combes 26/26, harnais 4/4 ; run-5b 290/290 (BLOCKED 2 historiques B16, B34 ; INFO 20 ; 13/13) ; run-5c T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; run-5da inventaire 12/12 (632), 23/23, 5D-A1 10/10, empreintes 12/12. Total unitaire 267/267 : résultat local, non affiché par le journal Docker | `evidence/docker-5d-c2d-2026-10-08/MANIFEST.md`, `SHA256SUMS.txt` ; § F |
| Limites | pas d'interface graphique ni d'API ; seules les valeurs issues des relevés topographiques existent ; pas de journal d'accès (serait une écriture) ; aucune validation pédologique, scientifique ou juridique | § G |

## 5D-C2e — saisie et correction contrôlées des observations brutes de pente (2026-10-08) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT (clôture technique 2026-10-10)

**5D-C2e : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.** Statut antérieur (2026-10-08 → 2026-10-10) : EN COURS — VALIDATION DOCKER EN ATTENTE ; levé après lecture des journaux Docker du dossier commun `evidence/docker-5d-c2e-2026-10-08/`.

Saisie et correction des observations BRUTES de pente par une commande applicative (sans fixture d'observation), dans le modèle existant `core.site_topography_observation` (0022), avec les correctifs de sécurité 0027 (observations C1), 0028 (triggers pédologiques de 0023 et 0024) et 0029 (liens de pièces jointes) : lectures limitées à l'organisation et à la propriété, aucune divulgation d'existence. Aucun calcul, aucune conversion, aucune interprétation ; le calcul 5D-C2c se relance explicitement. Statuts acquis inchangés : 5D-C2c, 5D-C2d, 5D-C2b2b-T1 et 5D-D1-16 validés pour leur périmètre technique sous Docker ; 5D-C2b2b EN COURS ; D-19, Bruand 2004 et RP 2008 bloqués et non exécutables.

| Élément | Statut | Référence |
|---|---|---|
| Audit | modèle 0022 suffisant (rattachements par clés composites, RLS en écriture, auteur posé par la base, correction par nouvelle version et trigger existant) ; aucune interface graphique ni API | `5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § A |
| Fonctionnalité | `create` / `correct` / `--dry-run` : valeur et unité telles que saisies, méthode, source, visite déduite de la révision en vigueur, UG, auteur tel qu'écrit ; pente non relevée seulement si déclarée ; hors domaine enregistré avec avertissement ; correction = nouvelle version avec motif, reprise intégrale des autres colonnes, ancienne conservée et close par la base | § B, § C |
| Sécurité | `foret_app` + RLS existantes ; aucun `SECURITY DEFINER`, aucune vue ni fonction ajoutée ; refus à message fixe, aucun texte d'erreur de la base relayé ; défense en profondeur vérifiée en base ; aucune modification ni suppression ; corrections concurrentes : une seule aboutit | § D |
| Correctif 0027 | fuite reproduite : `core.before_soil_record` (0022, SECURITY DEFINER) lisait sans filtre de portée la version remplacée, l'observation de sol liée et le parent, et répondait différemment selon l'existence d'un identifiant d'une autre organisation ou d'une propriété non autorisée (avant même la RLS) ; correction : garde de portée SECURITY INVOKER `a_scope` + lectures limitées à l'organisation et à la propriété, messages fixes ; 0022 non modifiée ; **38 migrations** ; test `step5d_c2e_soil_record_scope` 19/19, mutations 8/8 (dont réintroduction exacte de 0022) ; même famille constatée dans 0023 et 0024, non traitée (décision à prendre) | `5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § H ; `evidence/local-5d-c2e-0027-2026-10-08/` |
| Code | paquet pur `@foret/slope-entry` ; `tooling/pedo/enter-slope-observation.ts`, `slope-entry-context.sql`, `slope-entry-insert.sql` ; tests `slope-entry-e2e.sh`, `fixture-entry-structure.sql` (structure seulement), `selftest-slope-entry-mutations.sh` ; lignes ajoutées dans `docker/runner/run-db-tests.sh` ; entrée d'espace de travail dans `package.json` et `pnpm-lock.yaml` ; 5D-C2c et 5D-C2d inchangés | § B, § E |
| Correctif 0028 | fuites reproduites dans `core.before_pedo_record` (0023 : version remplacée, exécution citée, adoption d'une autre organisation révélée), `core.before_soil_organic_horizon` et `core.before_wetland_soil_criterion` (0024 : version remplacée, état des observations d'une propriété non autorisée), et `core.pedo_method_is_adopted` (oracle des adoptions) ; correction : garde de portée SECURITY INVOKER `a_scope` sur neuf tables, lectures limitées, oracle passé en SECURITY INVOKER ; 0023, 0024 et 0027 non modifiées ; **39 migrations** ; test `step5d_c2e_pedo_scope` 25/25, mutations 12/12 (dont réintroduction exacte des trois fonctions), concurrence 6/6 ; aucune méthode rendue exécutable ; constat lié non traité : liens de pièces jointes (D1-16) | `5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § J ; `evidence/local-5d-c2e-0028-2026-10-09/` |
| Correctif 0029 | fuite reproduite dans `core.check_attachment_link_org` (SECURITY DEFINER, 0024) : pièce confidentielle invisible et objet d'une propriété non autorisée **acceptés** pour un collaborateur alors qu'un identifiant inexistant est refusé (lien créé, verrou de clé étrangère posé sur la pièce) ; lecture seule ou organisation déclarée étrangère : message de RLS si la pièce existe, message du trigger sinon ; correction : garde SECURITY INVOKER `attachment_link_a_scope` (INSERT et UPDATE) — organisation et droit d'écriture, puis pièce et objet visibles sous la RLS de l'appelant non gestionnaire, messages fixes, codes inchangés ; `check_attachment_link_org`, clés 0025, RLS et audit inchangés ; **40 migrations** ; test `step5d_c2e_attachment_scope` 28/28, mutations 10/10, concurrence 3/3 ; inventaire des 58 fonctions SECURITY DEFINER : constats hors périmètre **non traités, décision à prendre** (§ K.6 : `inv.before_stand_record`, pièces sources confidentielles, fonctions du corpus dont lecture de contenu d'une autre organisation) | `5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § K ; `evidence/local-5d-c2e-0029-2026-10-09/` |
| Tests locaux (hors Docker) | après 0029 : tsc 0 erreur ; pureté OK ; base **1331/1331** (sans PostGIS) ; unitaires 277/277 ; correctif 0029 **28/28**, **10/10** et concurrence **3/3** ; non-régression 0027 8/8, 0028 12/12 et 6/6, 5D-C2e 24/24 et 14/14, 5D-C2d 21/21 et 12/12, 5D-C2c 20/20 et 14/14, auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b 16/16 ; Combes 26/26. Avant, après 0028 : tsc 0 erreur ; pureté OK ; base **1303/1303** (sans PostGIS) ; unitaires 277/277 ; bout en bout 5D-C2e **24/24** ; mutations saisie **14/14** ; correctifs 0027 **19/19** et **8/8**, 0028 **25/25**, **12/12** et concurrence **6/6** ; non-régression 5D-C2d 21/21 et 12/12, 5D-C2c 20/20 et 14/14, auto-contrôles D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b ; Combes 26/26 | `evidence/local-5d-c2e-2026-10-08/`, `evidence/local-5d-c2e-0027-2026-10-08/`, `evidence/local-5d-c2e-0028-2026-10-09/`, `evidence/local-5d-c2e-0029-2026-10-09/` |
| Docker | **EXÉCUTÉ par l'utilisateur (2026-10-09 / 2026-10-10)**, preuves communes avec 5D-S1 : `run-4d.log` (1er essai **conservé**, FAIL code 1 sur le seul contrôle S1-S02 du lot 5D-S1, 1552/1553, aucun contrôle 5D-C2e en échec) ; `run-4d-2.log` **PASS** : 44 migrations, base **1553/1553**, **5D-C2e 24/24**, **@foret/slope-entry 14/14** (témoin `# pass 10 # fail 0`), **0027 8/8**, **0028 12/12 et 6/6**, **0029 10/10 et 3/3**, 5D-C2c 20/20 et 14/14, 5D-C2d 21/21 et 12/12, Combes 26/26, harnais 4/4 ; `run-5b` 290/290 (BLOCKED 2 historiques B16, B34 ; INFO 20 ; 13/13) ; `run-5c` T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12, auto-contrôle T2c 30/30 ; `run-5da` inventaire 12/12 (632), 23/23, 5D-A1 10/10, empreintes 12/12. Codes de sortie 0 rapportés par l'utilisateur. Total unitaire 277/277 : résultat local, non affiché par le journal | `evidence/docker-5d-c2e-2026-10-08/MANIFEST.md`, `SHA256SUMS.txt` ; `5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § L |
| Clôture technique (2026-10-10) | démontré : saisie et correction historisées, RLS et habilitations, donnée brute conservée, calcul 5D-C2c lancé séparément, restitution 5D-C2d en lecture seule. **Limites résiduelles** : réussite technique ≠ validation scientifique, pédologique, juridique ou réglementaire ; création **non idempotente** ; **aucune interface utilisateur ni API** ; **aucune relance automatique du calcul** après correction ; aucune méthode nouvelle exécutable, paramètres Bruand non acquis ; corpus SRGS 5C DRAFT / candidate ; B16, B34 BLOCKED ; pas de sécurité complète revendiquée ni de mise en production | `5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § L.2 |
| Limites | commande en ligne seulement ; pente seule saisissable ; **création non idempotente** (relancer `create` enregistre une seconde observation ; comportement conservé, à discuter, § I) ; liens de pièces jointes corrigés par 0029 ; constats de l'inventaire § K.6 non traités (décision à prendre) ; aucune validation pédologique, scientifique, juridique ou humaine | § G, § I |

## 5D-S1 — sécurité transversale des accès inter-organisations (2026-10-09) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER — NE VAUT NI AUDIT DE SÉCURITÉ COMPLET, NI VALIDATION JURIDIQUE OU RÉGLEMENTAIRE (clôture technique 2026-10-10)

**5D-S1 : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER — NE VAUT NI AUDIT DE SÉCURITÉ COMPLET, NI VALIDATION JURIDIQUE OU RÉGLEMENTAIRE.** Statut antérieur (2026-10-09 → 2026-10-10) : EN COURS — VALIDATION DOCKER EN ATTENTE ; levé après lecture des journaux Docker du dossier commun `evidence/docker-5d-c2e-2026-10-08/`.

Lot distinct de 5D-C2e, ouvert après l'inventaire de 0029. Migrations 0030 → 0033 (**44 migrations** ; 0033 : décision 1, références directes à `core.attachment`) ; 0001 → 0029 inchangées ; aucune donnée, règle SRGS, corpus scientifique ni empreinte figée modifiés ; aucune méthode pédologique rendue exécutable.

| Élément | Statut | Référence |
|---|---|---|
| Failles confirmées (avant) | V1 lecture du **contenu** de documents privés d'une autre organisation et de brouillons invisibles par les fonctions SECURITY DEFINER de lecture du corpus (gravité élevée) ; V2 métadonnées du corpus d'autrui ; V3 `corpus.review` (oracle + attente sur un verrou d'autrui) ; V4 `check_citation` (oracle) ; V5 empreinte d'une pièce confidentielle recopiée ; V6 `inv.before_stand_record` (oracles, verrous hors portée, pièce confidentielle) ; V7 pièces sources confidentielles C1 ; V8 `before_mu_version` (oracle, verrou et clôture transitoire hors portée, index unique) ; V9 liens de pièces jointes lisibles hors droits | `5D_S1_SECURITE_TRANSVERSALE.md` § B |
| Corrections | 0030 : 19 fonctions de lecture du corpus en SECURITY INVOKER, `corpus.review` limité à la portée de lecture, gardes INVOKER citation / pièce jointe ; 0031 : gardes INVOKER inventaire et versions d'UG, garde des pièces sources (4 tables), lectures limitées à la portée ; 0032 : lecture des liens alignée sur la visibilité de la pièce et de l'objet ; SECURITY DEFINER 58 → 39 sans PostGIS (59 → 40 avec PostGIS : + `core.check_mu_version_geo_feature`, 0020s) | § C |
| Décision 1 (0033) | 8 références à `core.attachment` gardées (geo_import, property_commitment, data_provenance, reconstruction_finding, declared_stand_description, inventory_campaign, import_batch, plot_revision) : pièce confidentielle invisible refusée, réponse identique pour confidentielle / autre organisation / inexistante (plus d'oracle par nom de clé), gestionnaires et règles de chaque table conservés ; `gov.data_export` sans défaut confirmé, non modifiée | § J |
| Garde-fou 5C | dérogation contrôlée du lot 5D-S1 : exception strictement nominative pour `0030_corpus_access_scope.sql`, épinglée par SHA-256, invalide si le fichier change ou sous un autre nom ; jamais désactivé globalement ; 12 empreintes figées intactes ; TC14h / TC14i / TC14j et contrôles P1, N1–N4 (5/5) | § C.1, § J.6 |
| Tests locaux (hors Docker) | reproduction sans 5D-S1 : 27/42 en échec ; sans 0033 : 30/89 S1R en échec ; après : base **1462/1462** ; S1 **42/42** ; S1R **89/89** ; mutations **25/25** (21 + 4 régressions S1-S02) et **14/14** ; concurrence **5/5** ; 0027–0029, D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b, C2c, C2d, C2e, 5B, 5C (empreintes figées 12/12), 5D-A, Combes : PASS | `evidence/local-5d-s1-2026-10-09/`, `evidence/local-5d-s1-refs-2026-10-09/` |
| Docker (1re exécution, 2026-10-09) | `run-4d` : 44 migrations, base **1552/1553**, échec **S1-S02** (40 fonctions SECURITY DEFINER au lieu de 39), code 1 ; journal `evidence/docker-5d-c2e-2026-10-08/run-4d.log` conservé tel quel. Cause : décompte global incluant la fonction spatiale applicative `core.check_mu_version_geo_feature` (0020s, PostGIS seulement) ; aucune fonction d'extension ; risque sondé : aucune fuite. Correctif du contrôle seulement (inventaire figé de 39 hors spatial + règle spatiale), aucune migration modifiée ; local avec PostGIS 1553/1553 | § K |
| Docker (relance, 2026-10-09) | **EXÉCUTÉE par l'utilisateur** : `run-4d-2.log` **PASS** : 44 migrations, base **1553/1553** (S1-S02 PASS), **Concurrence 5D-S1 5/5**, **AUTO-CONTRÔLE 5D-S1 (0030 → 0032) 25/25**, **AUTO-CONTRÔLE 5D-S1 RÉFÉRENCES AUX PIÈCES (0033) 14/14** (contre-épreuve Z00 comprise), 0027 8/8, 0028 12/12 et 6/6, 0029 10/10 et 3/3, Combes 26/26, harnais 4/4 ; `run-5b` 290/290 (B16, B34 BLOCKED ; INFO 20 ; 13/13) ; `run-5c` PASS, empreintes figées 12/12, auto-contrôle T2c 30/30 (exception nominative 0030 : TC14h, TC14i, TC14j), C51 PASS ; `run-5da` PASS (12/12, 632 entrées, 23/23, 10/10, empreintes 12/12). Codes de sortie 0 rapportés par l'utilisateur | `evidence/docker-5d-c2e-2026-10-08/MANIFEST.md`, `SHA256SUMS.txt` ; `5D_S1_SECURITE_TRANSVERSALE.md` § L |
| Clôture technique (2026-10-10) | démontré : migrations 0030 → 0033, corrections V1 → V9, références 0033, contrôle S1-S02 corrigé (39 fonctions SECURITY DEFINER applicatives hors spatial + `core.check_mu_version_geo_feature` si 0020s), garde-fou 5C avec exception nominative 0030 épinglée, mutations 25/25 et 14/14, concurrence 5/5. **Risques résiduels documentés, non traités** : identifiant de pièce confidentielle visible dans les lignes lisibles ; intégrité des liens `property` / `management_unit` (reportée, UV57j inchangé) ; `app.can_access_property` vrai pour un gestionnaire quelle que soit la propriété (refermé par la contrainte d'organisation et les clés composites) ; oracles généraux et `open_conflict` non revus. Pas d'audit de sécurité complet, pas de mise en production, aucune conformité réglementaire revendiquée | `5D_S1_SECURITE_TRANSVERSALE.md` § L.3 |
| Risques ouverts | identifiant d'une pièce confidentielle lisible dans les lignes visibles (masquage = refonte, décision demandée) ; liens `property` / `management_unit` **reportés à un lot dédié, non résolus** (UV57j inchangé) ; `open_conflict` non sondé | § H, § J.5 |

## 5D-D2b.1 — protocole de mesure étendu (2026-10-11 → 2026-10-12) : IMPLÉMENTATION TECHNIQUE TERMINÉE ; CAMPAGNE DOCKER PASS (4/4) ; CLÔTURE TECHNIQUE DOCUMENTÉE ; ACTIVATION DES PROTOCOLES RÉELS SOUMISE AUX VALIDATIONS RESTANTES

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | migrations `0034_inventory_measurement_reference.sql` (`ref`) et `0035_inventory_measurement_field.sql` (`inv`) ; **46 migrations**, 0001 → 0033 inchangées ; 17 tables (RLS forcée, audit) ; 20 fonctions SECURITY INVOKER, aucune SECURITY DEFINER nouvelle ; moteur pur `@foret/measurement-engine` ; calcul explicite, constats sans correction | `5D_D2B1_IMPLEMENTATION.md` § A → § F |
| Tests locaux (hors Docker) | base 1730/1730 (PostGIS) et 1639/1639 (sans) ; unitaires 296/296 ; D2b.1 32/32 mutations ; moteur 18/18 ; bout en bout 12/12 ; Combes 26/26 | `evidence/local-5d-d2b1-2026-10-11/` |
| Docker | **EXÉCUTÉ par l'utilisateur**, journaux originaux vérifiés le 2026-10-12 sans relance : `run-4d` 46 migrations, base **1730/1730**, CA-24 PASS, D2b.1 **32/32**, moteur **18/18**, bout en bout **12/12**, auto-contrôles historiques PASS, Combes **26/26**, harnais 4/4 ; `run-5b` **290/290** (B16, B34 BLOCKED historiques ; INFO 20 ; 13/13) ; `run-5c` T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes figées **12/12** ; `run-5da` 5D-A1 **10/10**, inventaire 12/12 (632), 23/23, empreintes 12/12. Codes de sortie 0 **rapportés par l'utilisateur** (absents des journaux) ; date d'exécution non établie par les journaux | `evidence/docker-5d-d2b1-2026-10-11/README.md`, `SHA256SUMS.txt` |
| Non acquis | validation scientifique des sources (IGN, AFI, PSDRF, CNPF…) ; droits d'usage ; audit indépendant du code ; V-01 → V-19 ; aucun profil sourcé, référentiel réel ni profil Combes ; aucune activation réelle | `5D_D2B1_CLOTURE.md` § E, § F |
| Suite | 5D-D2b.2 → 5D-D2b.5, D3, station / sol, module flore (pilote incomplet) : **non commencés** ; blocages des autres lots inchangés | `5D_D2B1_CLOTURE.md` § H |

## 5D-D2c — inventaire au compas forestier et module de cubage indépendant (2026-10-12) : IMPLÉMENTÉ LOCALEMENT — NON VALIDÉ SOUS DOCKER

| Élément | Statut | Référence |
|---|---|---|
| Lot | 5D-D2c (D2c.1 compas, D2c.2 catalogue, D2c.3 choix / calcul / comparaison) ; D2c.4 orchestrateur base → moteurs : **non commencé** ; D2b.2 → D2b.5 inchangés et non commencés | `5D_D2C_COMPAS_CUBAGE.md` § A |
| Implémentation | `@foret/caliper-inventory` (plein et placettes fixes ; effectifs, classes, G dans le périmètre ; N/ha, G/ha si seuil, surface horizontale et estimateur explicite ; classe ≠ mesure) ; `@foret/cubage` (méthodes versionnées avec source, droits, statut scientifique, définition du volume ; choix explicite ; NON_EVALUABLE motivé ; comparaison à définition identique) ; migration **0036** (5 tables, RLS forcée, audit, immuabilité, aucune SECURITY DEFINER) ; réutilise `@foret/dendro` et les estimateurs 4C | § C → § F |
| Tests locaux (hors Docker) | unitaires **353/353** (dont 28 CAL, 29 CUB) ; base **1821/1821** (PostGIS) et **1730/1730** (sans) dont 91 D2C ; mutations SQL D2c **20/20**, moteurs purs **29/29** ; non-régression des auto-contrôles existants, C2c / C2d / C2e (PE21 : 47 migrations), D2b.1, Combes 26/26, garde 5C : PASS | `evidence/local-5d-d2c-2026-10-12/` |
| Docker | **NON EXÉCUTÉ** : `run-4d`, `run-5b`, `run-5c`, `run-5da` à lancer par l'utilisateur | § L |
| Non acquis | aucune méthode de cubage réelle (Schaeffer, Algan, Chaudé, IGN, équations publiées, tarifs locaux : NON CHARGÉS, droits et sources non établis) ; aucune validation scientifique ni juridique ; aucun audit indépendant ; décisions D2C-D1 → D2C-D13 ouvertes ; pas d'interface ni d'API | § G, § I, § J |
| Docker (2026-10-12, ajout de clôture) | **EXÉCUTÉ par l'utilisateur, 4/4 PASS sur le périmètre testé** : run-4d 47 migrations, base 1821/1821, D2c 20/20, compas + cubage 29/29, Combes 26/26 ; run-5b 290/290 (B16, B34 BLOCKED préexistants ; 13/13) ; run-5c 38/38, 44/44, 44/44, 52/52, empreintes 12/12 ; run-5da 10/10, 12/12, 23/23, empreintes 12/12 ; aucun journal console brut dans le dépôt, codes 0 rapportés par l'utilisateur | `evidence/docker-5d-d2c-2026-10-12/README.md`, `SHA256SUMS.txt` ; `5D_D2C_CLOTURE.md` |

## 5D-D2c lot C — catalogue scientifique, écorce, campagnes, protocoles (2026-10-15 → 2026-12-07) : COMMITÉ ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-07), NON VALIDÉ SCIENTIFIQUEMENT NI JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | migration **0037** (48 migrations ; 0001 → 0036 inchangées) ; `@foret/cubage` : `qualification`, `rounding`, `display`, `official` ; `@foret/caliper-inventory` : `campaign`, exceptions de hauteur, arbres limites ; spécification `cubage-input/d2c-lot-c.1` ; **aucun tarif activé**, aucune formule ni conversion inventée, `dendro` inchangé | `5D_D2C_LOT_C_CATALOGUE_PROTOCOLS.md` § 1 → § 7 |
| Décisions appliquées | R-06, R-07, R-09 (validées le 2026-10-15) ; D2C-D2, D3, D5, D7, D12, D13 ; Q-T4, Q-T6 | § 3 |
| Contrôles locaux (2026-12-07, PAS Docker de l'utilisateur) | conteneur lancé par l'assistant comme contrôle local : run-4d base **1898/1898**, lot C 32/32 et 28/28, Combes 26/26 ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da 10/10, 12/12, 23/23 ; tsc 0 erreur ; PC : unitaires 396/396, pureté, garde dendro, ordre des migrations PASS | `evidence/local-5d-d2c-lotc-docker-2026-12-07/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-07, 4/4 PASS** (campagne commune aux lots C et D, `eacd56b`) : run-4d Combes 26/26, harnais 4/4, lot C 32/32 et 28/28, lot D 22/22 et 18/18 ; run-5b 290/290 (B16, B34 BLOCKED préexistants ; 13/13) ; run-5c 38/44/44/52, empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23, empreintes 12/12 ; lignes recopiées par l'utilisateur, journaux console non conservés | `evidence/docker-5d-d2c-lotcd-2026-12-07/README.md`, `SHA256SUMS.txt` |
| Questions ouvertes | limite « arbre ajouté tardivement » et confirmation « volumes saisis jamais désignables » (posées le 2026-12-07) ; R-01, R-02, R-03, R-04, R-05, R-08, R-10, R-11 inchangées | § 10, § 11 |
| Non acquis | aucun tarif réel ; aucune validation scientifique ni juridique ; pas d'interface ; le module flore reste très loin d'être terminé | § 11 |

## 5D-D2c lot D — mesures dendrométriques supplémentaires et provenance (Q-T3) (2026-12-07) : COMMITÉ ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-07), NON VALIDÉ SCIENTIFIQUEMENT NI JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | migration **0038** (49 migrations ; 0001 → 0037 inchangées) : `inv.tree_supplementary_measurement` (hauteur de découpe ou marchande avec définition de découpe, DMM, provenance de la hauteur totale relevée ; provenance, méthode, source ; corrections motivées ; immuable, RLS forcée, audit) ; `ref.check_volume_method_version` remplacée à l'identique sauf nouvelles grandeurs `CUT_HEIGHT`, `CIRCUMFERENCE`, `DMM` et provenances admises ; moteurs `@foret/caliper-inventory` et `@foret/cubage` (données facultatives, obligatoires seulement pour la méthode qui les déclare) ; aucun tarif, aucune valeur, aucune conversion inventée | `5D_D2C_LOT_D_MESURES_SUPPLEMENTAIRES.md` § 1 → § 4 |
| Décision appliquée | Q-T3 ; décision 3 du 2026-12-07 (provenance et référence) | `5D_D2C_DECISIONS_METIER.md` § 4 ter |
| Contrôles locaux (2026-12-07, PAS Docker de l'utilisateur) | conteneur lancé par l'assistant : run-4d base **1944/1944**, lot D **22/22** et **18/18**, lot C 32/32 et 28/28, PE21 (49), Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **410/410** | `evidence/local-5d-d2c-lotd-docker-2026-12-07/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-07, 4/4 PASS** (campagne commune aux lots C et D, `eacd56b`) : run-4d Combes 26/26, harnais 4/4, lot C 32/32 et 28/28, lot D 22/22 et 18/18 ; run-5b 290/290 (B16, B34 BLOCKED préexistants ; 13/13) ; run-5c 38/44/44/52, empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23, empreintes 12/12 ; lignes recopiées par l'utilisateur, journaux console non conservés | `evidence/docker-5d-d2c-lotcd-2026-12-07/README.md`, `SHA256SUMS.txt` |
| Non acquis | aucune méthode réelle n'utilise ces entrées ; lecture base → moteur au lot F ; aucune validation scientifique ni juridique ; le module flore reste très loin d'être terminé | § 6 |

## 5D-D2c lot G1 — restitution des volumes par le moteur (total partiel, stère, comparaisons) (2026-12-07) : COMMITÉ ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-07), NON VALIDÉ SCIENTIFIQUEMENT NI JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | `@foret/cubage` : `restitution.ts` (total partiel libellé avec effectifs, motifs, limites ; aucune valeur à l'hectare si partiel ; conversion en stères seulement avec un coefficient choisi, sourcé, conservé), `compareCubage` (R-01), affichage « st » ; migration **0039** `ref.stacked_volume_unit` (50 migrations ; `ref.unit` inchangé) ; aucun coefficient réel | `5D_D2C_LOT_G1_RESTITUTION.md` |
| Décisions appliquées | D2C-D8, D2C-D9, D2C-D10 ; R-01, R-04, R-10 (option A) du 2026-12-07 | `5D_D2C_DECISIONS_METIER.md` § 4 ter |
| Contrôles locaux (2026-12-07, PAS Docker de l'utilisateur) | run-4d (relance) base **1952/1952**, G1 **4/4** et **13/13**, C et D inchangés, PE21 (50), Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **421/421** | `evidence/local-5d-d2c-lotg1-docker-2026-12-07/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-07, 4/4 PASS** (campagne commune aux lots G1 et E, `cec7b96`) : run-4d Combes 26/26, harnais 4/4, G1 4/4 et 13/13, E 8/8, C et D inchangés ; run-5b 290/290 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotg1e-2026-12-07/` |
| Non acquis | conversions en stères non enregistrées en base (G2) ; aucune validation scientifique ni juridique ; le module flore reste très loin d'être terminé | § 6 |

## 5D-D2c lot E — premières fiches Schaeffer (rapide, lent, intermédiaire) en BROUILLON (2026-12-07) : COMMITÉ ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-07) ; FICHES NON VALIDÉES SCIENTIFIQUEMENT (BROUILLON)

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | données versionnées `packages/cubage/fiches/schaeffer-2026-12.json` : SchR et SchL (FORMULA, contrôles K-01 et K-02), SchI `NOT_LOADED` (Q-T2, A-01) ; toutes DRAFT, droits UNKNOWN, statut non vérifié, BROUILLON ; **aucune inscription en base**, aucune activation, aucun calcul possible | `5D_D2C_LOT_E_FICHES_SCHAEFFER.md` |
| Contrôles locaux (2026-12-07, PAS Docker de l'utilisateur) | run-4d (relance) base **1952/1952**, tous les auto-contrôles PASS dont lot E **8/8**, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **428/428** | `evidence/local-5d-d2c-lote-docker-2026-12-07/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-07, 4/4 PASS** (campagne commune aux lots G1 et E, `cec7b96`) : run-4d Combes 26/26, harnais 4/4, G1 4/4 et 13/13, E 8/8, C et D inchangés ; run-5b 290/290 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotg1e-2026-12-07/` |
| Ouvert | R-08 (nature du volume) ; droits indiqués par Loumaye après rédaction (v2 des fiches à venir) | § 4 |

## 5D-D2c lot F, partie F1 — rattachement placette → UG, volumes par UG, arbres ajoutés tardivement (2026-12-07) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | migration **0040** `inv.plot_management_unit_assignment` (décision humaine par placette ou par strate, carte = suggestion seulement ; 51 migrations) ; `@foret/cubage` `units.ts` (volumes par UG : estimateur du protocole restreint, total seulement si surface validée ; plein = somme ; partiel) ; `@foret/caliper-inventory` `lateAddedTrees` | `5D_D2C_LOT_F_LIAISON_BASE_MOTEUR.md` |
| Décisions appliquées | D2C-D11 ; R-05 option A ; règle « volumes par UG » ; décision 1 (arbres tardifs) | `5D_D2C_DECISIONS_METIER.md` § 4 ter, § 4 quater |
| Contrôles locaux (2026-12-07, PAS Docker de l'utilisateur) | run-4d base **1972/1972**, lot F **9/9** et **13/13**, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **436/436** | `evidence/local-5d-d2c-lotf-docker-2026-12-07/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (campagne commune aux lots F1, F2, H et G2, `5e2617a` ; premier run-5b en échec d'environnement réseau, relancé) : run-4d Combes 26/26, harnais 4/4, F 9/9 et 13/13, F2 8/8, 11/11 et 12/12, H 7/7, 12/12 et 10/10, G2 9/9 ; run-5b 290/290 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotsf-h-g2-2026-12-08/` |
| Reste (F2) | orchestrateur base → moteurs, surface d'UG validée en base, test de bout en bout | § 1 |

## 5D-D2c lot F, partie F2 — orchestrateur base → moteurs, surface d'UG validée (2026-12-07/08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | migration **0041** `inv.management_unit_area_validation` (52 migrations) ; export `tooling/inventory/export-cubage-campaign.sql` ; correspondance pure `@foret/cubage` `campaign-input.ts` ; orchestrateur **lecture seule** `tooling/inventory/run-cubage-campaign.ts` (estimateur choisi, jamais déduit) | `5D_D2C_LOT_F_LIAISON_BASE_MOTEUR.md` § 7 |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d (relance) base **1988/1988**, F2 **8/8** et **11/11**, orchestrateur de bout en bout **10/10**, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **444/444** | `evidence/local-5d-d2c-lotf2-docker-2026-12-07/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (campagne commune aux lots F1, F2, H et G2, `5e2617a` ; premier run-5b en échec d'environnement réseau, relancé) : run-4d Combes 26/26, harnais 4/4, F 9/9 et 13/13, F2 8/8, 11/11 et 12/12, H 7/7, 12/12 et 10/10, G2 9/9 ; run-5b 290/290 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotsf-h-g2-2026-12-08/` |
| À arbitrer | groupes d'affectation de 0011 (`inv.assignment_group`) : proposition de les présenter comme suggestions face au lien 0040 | § 7.3 |
## 5D-D2c lot H — barèmes personnels du gestionnaire (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08) ; BARÈMES NON VALIDÉS SCIENTIFIQUEMENT (BROUILLON)

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | migration **0042** `ref.volume_method_origin` (53 migrations ; déclencheur ajouté sur `ref.volume_method_version`, aucun objet existant modifié) ; `@foret/cubage` `manager-tariff.ts` (CSV Excel en français, tables à une ou deux entrées, BROUILLON, droits selon l'origine) ; outil `tooling/inventory/import-manager-tariff.ts` (transaction unique, `--dry-run`) | `5D_D2C_LOT_H_BAREMES_PERSONNELS.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d base **2006/2006**, LHS 18/18, lot H **7/7** et **12/12**, saisie de bout en bout **10/10**, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **451/451** | `evidence/local-5d-d2c-loth-docker-2026-12-08/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (campagne commune aux lots F1, F2, H et G2, `5e2617a` ; premier run-5b en échec d'environnement réseau, relancé) : run-4d Combes 26/26, harnais 4/4, F 9/9 et 13/13, F2 8/8, 11/11 et 12/12, H 7/7, 12/12 et 10/10, G2 9/9 ; run-5b 290/290 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotsf-h-g2-2026-12-08/` |
| Limites | saisie de formules par CSV non couverte ; pièce justificative non reliée (garde D116-S03) ; R-08 ouverte | § 4 |

## 5D-D2c lot G2 — fichiers de restitution pour Excel en français (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Implémentation | `@foret/cubage` `excel-export.ts` (mise en forme pure : lisez-moi, synthèse, UG, arbres, méthodes ; « ; », virgule décimale, trois décimales, BOM, CRLF ; valeur inconnue jamais écrite comme un nombre) ; orchestrateur : fichiers dans `--out/excel/` ; aucune migration | `5D_D2C_LOT_G2_FICHIERS_EXCEL.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d base **2006/2006**, G2 **9/9**, orchestrateur de bout en bout **12/12**, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **457/457** | `evidence/local-5d-d2c-lotg2-docker-2026-12-08/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (campagne commune aux lots F1, F2, H et G2, `5e2617a` ; premier run-5b en échec d'environnement réseau, relancé) : run-4d Combes 26/26, harnais 4/4, F 9/9 et 13/13, F2 8/8, 11/11 et 12/12, H 7/7, 12/12 et 10/10, G2 9/9 ; run-5b 290/290 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotsf-h-g2-2026-12-08/` |
| Limites | conversion en stères ni restituée ni enregistrée (G2b proposé) ; codes d'essence ; R-08 ouverte | § 4 |

## 5D-D2c lot H2 — construire un barème personnel depuis ses propres mesures (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Décision | § 4 quinquies du registre (Loumaye, 2026-12-08) : moyenne arithmétique par classe déclarée, effectif affiché, aucun effectif minimum, import en BROUILLON | `5D_D2C_DECISIONS_METIER.md` |
| Implémentation | `@foret/cubage` `tariff-builder.ts` (classes déclarées, chevauchement et trou refusés, classe sans arbre : pas de barème, arbres écartés avec motif) ; outil `tooling/inventory/build-tariff-from-measurements.ts` (fichiers seulement) ; sortie au format exact de l'import du lot H ; aucune migration | `5D_D2C_LOT_H2_BAREME_DEPUIS_MESURES.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d base **2006/2006**, H2 auto-contrôle **9/9**, bout en bout **7/7**, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **463/463** | `evidence/local-5d-d2c-loth2-docker-2026-12-08/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (`cc335f9`) : run-4d Combes 26/26, harnais 4/4, H2 9/9 et 7/7 ; run-5b 290/290, 13/13 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-loth2-2026-12-08/` |
| Limites | seule la moyenne arithmétique (pas de régression ni de lissage sans nouvelle décision) ; barème importé en BROUILLON, activation selon lots C et E ; R-08 ouverte | § 4 |

## 5D-D2c lot M1 — fiche de martelage avec l'échelle de qualité du gestionnaire (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Décision | § 4 quinquies du registre (Loumaye, 2026-12-08) : fiche de martelage, qualité selon l'échelle déclarée par chaque gestionnaire, jamais interprétée ; vente ou suivi **non tranché** | `5D_D2C_DECISIONS_METIER.md` |
| Implémentation | `@foret/cubage` `marking.ts` (échelle déclarée contrôlée ; arbres écartés avec motif ; nombre et volume par essence × classe × qualité ; total PARTIEL ou NON ÉVALUABLE, jamais 0 ; jamais « commercial ») ; outil `tooling/inventory/build-marking-sheet.ts` (fichiers seulement, volumes NON ÉVALUABLES tant que le lot M2 n'existe pas) ; aucune migration | `5D_D2C_LOT_M1_FICHE_DE_MARTELAGE.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d base **2006/2006**, M1 auto-contrôle **12/12**, bout en bout **8/8**, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **475/475** | `evidence/local-5d-d2c-lotsm1-g2b-docker-2026-12-08/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (`5e5ea0b`, image reconstruite) : run-4d Combes 26/26, harnais 4/4, M1 12/12 et 8/8 ; run-5b 290/290, 13/13 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotsm1-g2b-2026-12-08/` |
| Limites | l'outil ne cube pas encore (lot M2) ; codes d'essence pris tels que saisis ; R-08 ouverte | § 4 du document du lot |

## 5D-D2c lot G2b — stères dans les fichiers pour Excel (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Décision | D2C-D10, R-10 et § 4 quinquies du registre (Loumaye, 2026-12-08) : stères ajoutés aux fichiers Excel, uniquement avec un coefficient choisi, sourcé, justifié et restitué | `5D_D2C_DECISIONS_METIER.md` |
| Implémentation | `excel-export.ts` (`stackedCoefficient` facultatif ; sans coefficient, fichiers du lot G2 inchangés ; avec coefficient, colonnes en stères et `conversion-steres.csv`) ; `run-cubage-campaign.ts --stere-coefficient` (fichier fautif refusé avant tout calcul) ; aucun coefficient par défaut ; aucune migration | `5D_D2C_LOT_G2B_STERES_EXCEL.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d base **2006/2006**, G2b auto-contrôle **8/8**, orchestrateur **14/14**, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **475/475** | `evidence/local-5d-d2c-lotsm1-g2b-docker-2026-12-08/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (`5e5ea0b`, image reconstruite) : run-4d Combes 26/26, harnais 4/4, G2b 8/8 et orchestrateur 14/14 ; run-5b 290/290, 13/13 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotsm1-g2b-2026-12-08/` |
| Limites | coefficient non enregistré en base ; aucune valeur de coefficient fournie par l'application ; R-08 ouverte | § 4 du document du lot |

## 5D-D2c lot F3 — suggestions d'UG des groupes d'affectation 0011 (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Décision | § 4 quinquies du registre (Loumaye, 2026-12-08) : rattachement 0040 = référence ; groupes 0011 confirmés = suggestions ; divergence signalée, jamais corrigée automatiquement | `5D_D2C_DECISIONS_METIER.md` |
| Implémentation | `@foret/cubage` `unit-suggestions.ts` (CONCORDANTE, DIVERGENTE avec détail, SANS RATTACHEMENT 0040 ; groupes non confirmés et autres niveaux écartés avec motif) ; export `unit_suggestions` dans `export-cubage-campaign.sql` ; rapport et `suggestions-ug.csv` dans l'orchestrateur ; volumes inchangés ; aucune migration | `5D_D2C_LOT_F3_SUGGESTIONS_0011.md` |
| Contrôles dans le conteneur (PAS Docker de l'utilisateur) | tsc 0 erreur ; unitaires **482/482** ; F3 auto-contrôle **12/12** ; orchestrateur de bout en bout **18/18** ; non-régression M1, G2b, G2, H2 ; campagne locale complète commune avec M2 : run-4d base **2037/2037**, Combes **26/26**, harnais 4/4 ; run-5b 290/290, 13/13 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **484/484** | `evidence/local-5d-d2c-lotsf3-m2-docker-2026-12-08/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (`05fdf08`) : run-4d Combes 26/26, harnais 4/4, F3 12/12 mutations détectées, orchestrateur 18/18 ; run-5b 290/290, 13/13 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotsf3-m2-2026-12-08/` |
| Limites | groupes de strate ou de visite non repris ; aucune aide à la décision ; R-08 ouverte | § 4 du document du lot |

## 5D-D2c lot M2 — martelage en base, avec les volumes de la méthode choisie (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Décision | § 4 quinquies du registre (Loumaye, 2026-12-08) : fiche de martelage avec la méthode de cubage choisie ; échelle de qualité déclarée par chaque gestionnaire, jamais interprétée ; vente ou suivi **non tranché** | `5D_D2C_DECISIONS_METIER.md` |
| Implémentation | migration **0043** : `inv.campaign_quality_scale` (une échelle en vigueur par campagne, codes uniques, remplacement sans conversion) et `inv.tree_quality_grade` (une note en vigueur par arbre, code de l'échelle en vigueur, casse exacte) ; RLS, garde de portée, audit, immuabilité ; `marking.ts` (`qualityIssue`) ; outil `tooling/inventory/run-marking-campaign.ts` + `export-marking-grades.sql` (lecture seule, même cubage que l'orchestrateur) | `5D_D2C_LOT_M2_MARTELAGE_EN_BASE.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d base **2037/2037**, Combes **26/26**, harnais 4/4 ; run-5b 290/290, 13/13 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **484/484** ; LM2S **31/31** ; mutations base **14/14**, module **3/3** ; bout en bout **9/9** | `evidence/local-5d-d2c-lotsf3-m2-docker-2026-12-08/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (`05fdf08`) : run-4d Combes 26/26, harnais 4/4, M2 base 14/14 et module 3/3, fiche de martelage en base 9/9 et sans base 8/8 ; run-5b 290/290, 13/13 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotsf3-m2-2026-12-08/` |
| Limites | saisie des notes par SQL (import Excel : suite proposée) ; modèles d'échelle NF EN facultatifs : lot suivant ; codes d'essence tels que saisis ; R-08 ouverte | § 4 du document du lot |

## 5D-D2c lot M3 — martelage pratique : modèles d'échelle et notes depuis Excel (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-08)

| Élément | Statut | Référence |
|---|---|---|
| Décision | § 4 quinquies et § 4 sexies du registre (Loumaye, 2026-12-08) : échelle du gestionnaire, modèles facultatifs tirés des normes (codes et référence seulement, aucun critère recopié) ; vente ou suivi **non tranché** | `5D_D2C_DECISIONS_METIER.md` |
| Implémentation | moteur pur `@foret/cubage` `grading.ts` ; outils `declare-quality-scale.ts` (+ `quality-scale-template.ts`), `grading-sheet.ts` + `export-grading-sheet.sql` (feuille préremplie, import à blanc puis réel, tout ou rien) ; aucune migration | `5D_D2C_LOT_M3_MARTELAGE_PRATIQUE.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d base **2037/2037**, M3 **16/16** mutations, bout en bout **12/12**, garde dendro PASS, Combes **26/26**, harnais 4/4 ; run-5b 290/290, 13/13 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **494/494** | `evidence/local-5d-d2c-lotm3-docker-2026-12-08/` |
| Docker (utilisateur) | **EXÉCUTÉ par l'utilisateur le 2026-12-08, 4/4 PASS** (`46521c6`) : run-4d Combes 26/26, harnais 4/4, M3 16/16 mutations détectées, martelage pratique de bout en bout 12/12, M2 14/14, 9/9 et 8/8, orchestrateur 18/18, garde dendro sans violation ; run-5b 290/290, 13/13 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 | `evidence/docker-5d-d2c-lotm3-2026-12-08/` |
| Limites | critères des normes non fournis ; arbres non importés depuis Excel ; R-08 ouverte | § 4 du document du lot |

## 5D-A1 bis — verrouillage documentaire des 16 autres guides CNPF (2026-12-08) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; DOCKER (UTILISATEUR) PASS

| Élément | Statut | Référence |
|---|---|---|
| Décision | cadrage accepté par Loumaye le 2026-12-08 : un lot par fichier, verrouillage (A) avant inventaire (B), `guide_sylvicole` | `5D_A1BIS_CADRAGE_16_GUIDES_CNPF.md` |
| Implémentation | 16 lots `fr-cnpf-<essence>-2020` (`user_supplied`, `cnpf_technical`, `unknown` avec note), 83 citations de métadonnées p. 1, 16 entrées de verrou ajoutées ; `run-5da.sh` étendu ; A01 compare sans dépendre de la collation ; aucune migration, aucune règle, aucune valeur | § 7 du document du lot |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-4d base **2037/2037**, Combes **26/26**, harnais 4/4 ; run-5b 290/290, 13/13 ; run-5da : run-5c PASS, empreintes figées **12/12**, 5D-A1 **10/10** (18 documents, 98 citations), 12/12, 23/23 | `evidence/local-5da-a1bis-docker-2026-12-08/` |
| Docker (utilisateur) | **PASS** le 2026-12-08 sur `5e6d8d1` : run-5da (lint 18 lots, 18 documents / 98 citations, run-5c PASS, 5D-A1 **10/10**, inventaire 12/12, 23/23, empreintes figées **12/12**) ; run-5b **290/290** (B16, B34 BLOCKED préexistants), 13/13 ; run-4d non relancé (26/26 attesté localement et par la campagne M3 sur le commit parent) | `evidence/docker-5da-a1bis-2026-12-08/` |
| Limites | provenance officielle non établie (copies retraitées) ; inventaire des 16 guides (étape B) non commencé ; territoires et taxons non rattachés ; aucune validation juridique ni sylvicole | § 3 et 7 du document du lot |

## 5D-A2 bis — inventaire du guide CNPF hêtre (2026-12-09) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; DOCKER (UTILISATEUR) PASS

| Élément | Statut | Référence |
|---|---|---|
| Décision | étape B du cadrage 5D-A1 bis, en commençant par le hêtre (accord de Loumaye du 2026-12-08) ; une campagne Docker à la fin du hêtre | `5D_A2BIS_INVENTAIRE_HETRE.md` |
| Implémentation | `fr-cnpf-hetre-2020.inventory.json` : **621 relevés, 34 pages, 17 itinéraires** ; ambiguïtés propres DA-26 à DA-34, toutes ouvertes ; `inventory_5da.py` (héritage de vocabulaire, rendu générique, D06, déclencheur « t/ha » isolé, M24) ; `run-5da.sh` contrôle le hêtre ; aucune migration, aucune règle, aucune valeur interprétée | § 5 à 7 du document du lot |
| Contrôles locaux (PAS Docker de l'utilisateur) | sur `f8217b8` : run-5da PASS (run-5c PASS, empreintes figées **12/12**, 5D-A1 10/10, inventaire 5D-A2 12/12, auto-contrôle **24/24**, inventaire hêtre **12/12**) ; run-5b 290/290, 13/13 ; run-4d base **2037/2037**, garde dendro 20/20, Combes **26/26**, harnais 4/4 | `evidence/local-5da-a2bis-2026-12-09/` |
| Docker (utilisateur) | **PASS** le 2026-12-09 sur `0fdbbe8` : run-5da (run-5c PASS, 5D-A1 10/10, inventaire 5D-A2 12/12, auto-contrôle **24/24**, inventaire hêtre **12/12**, empreintes figées **12/12**) ; run-5b **290/290** (B16, B34 BLOCKED préexistants), 13/13 ; run-4d non relancé (26/26 attesté localement) ; journaux intégraux non conservés, fins de sortie seulement | `evidence/docker-5da-a2bis-2026-12-09/` |
| Limites | provenance officielle non établie ; relevés non rattachés à des règles ; 15 autres guides non inventoriés ; aucune validation sylvicole, botanique ni juridique | § 7 du document du lot |

## 5D-A2 ter, lot 1 — inventaires des guides CNPF cèdre, chêne rouge, châtaignier (2026-12-09) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; DOCKER (UTILISATEUR) PASS

| Élément | Statut | Référence |
|---|---|---|
| Décision | demande de Loumaye du 2026-12-09 : inventorier les 15 autres guides, guide par guide, une campagne Docker par lot ; lot 1 = cèdre, chêne rouge, châtaignier | `5D_A2TER_INVENTAIRE_LOT1.md` |
| Implémentation | trois inventaires (`CE` 125, `CR` 203, `CA` 390 relevés ; **718** en tout, 31 pages, 16 itinéraires) ; ambiguïtés DA-35 à DA-41, toutes ouvertes ; `run-5da.sh` contrôle tous les inventaires de guides ; rendu en LF (`99dcdd1`) ; aucun contrôle D01–D12 modifié, aucune migration | § 2 à 5 du document du lot |
| Contrôles locaux (PAS Docker de l'utilisateur) | sur `3834261` : run-5da PASS (run-5c PASS, empreintes figées **12/12**, 5D-A1 10/10, 5D-A2 12/12, auto-contrôle **24/24**, cèdre / chêne rouge / châtaignier / hêtre **12/12**) ; run-5b 290/290, 13/13 ; run-4d base **2037/2037**, garde dendro 20/20, Combes **26/26**, harnais 4/4 | `evidence/local-5da-a2ter-lot1-2026-12-09/` |
| Docker (utilisateur) | **PASS** le 2026-12-09 sur `ff1854e` : run-5da (run-5c PASS, 5D-A1 10/10, 5D-A2 12/12, auto-contrôle **24/24**, CE / CA / CR / HE **12/12**, empreintes figées **12/12**) ; run-5b **290/290** (2 BLOCKED préexistants), 13/13 ; run-4d non relancé (26/26 attesté localement) ; fins de sortie seulement | `evidence/docker-5da-a2ter-lot1-2026-12-09/` |
| Limites | relevés non rattachés à des règles ; 12 autres guides non inventoriés ; aucune validation sylvicole, botanique ni juridique | § 7 du document du lot |

## 5D-A2 ter, lot 2 — inventaires des guides CNPF feuillus précieux, pin sylvestre, pins noirs (2026-12-09) : COMMITÉ ; CONTRÔLES LOCAUX PASS ; DOCKER (UTILISATEUR) PASS

| Élément | Statut | Référence |
|---|---|---|
| Décision | demande de Loumaye du 2026-12-09 (15 guides, une campagne Docker par lot) ; lot 2 = feuillus précieux, pin sylvestre, pins noirs | `5D_A2TER_INVENTAIRE_LOT2.md` |
| Implémentation | trois inventaires (`FP` 229, `PS` 220, `PN` 181 relevés ; **630** en tout, 28 pages, 14 itinéraires) ; ambiguïtés DA-35 (étendue) et DA-42, ouvertes ; texte invisible déclaré (`hidden_text_as_found`), altérations M25 et M26 ajoutées à l'auto-contrôle (24 → 26) ; aucune migration | § 2 à 5 du document du lot |
| Contrôles locaux (PAS Docker de l'utilisateur) | sur `b13edcd` : run-5da PASS (run-5c PASS, empreintes figées **12/12**, 5D-A1 10/10, 5D-A2 12/12, auto-contrôle **26/26**, CE / CA / CR / FP / HE / PS / PN **12/12**) ; run-5b 290/290, 13/13 ; run-4d base **2037/2037**, garde dendro 20/20, Combes **26/26**, harnais 4/4 | `evidence/local-5da-a2ter-lot2-2026-12-09/` |
| Docker (utilisateur) | **PASS** le 2026-12-09 sur `8252b9d` : run-5da (run-5c PASS, 5D-A1 10/10, 5D-A2 12/12, auto-contrôle **26/26**, CE / CA / CR / FP / HE / PS / PN **12/12**, empreintes figées **12/12**) ; run-5b **290/290** (2 BLOCKED préexistants), 13/13 ; run-4d non relancé (26/26 attesté localement) ; fins de sortie seulement | `evidence/docker-5da-a2ter-lot2-2026-12-09/` |
| Limites | relevés non rattachés à des règles ; 9 autres guides non inventoriés dans ce lot (lot 3) ; aucune validation sylvicole, botanique ni juridique | § 7 du document du lot |

## 5D-A2 ter, lot 3 — inventaires des guides CNPF peuplier, épicéa de Sitka, pin maritime, noyers, pin d'Alep, sapins, mélèzes, épicéa commun, robinier (2026-12-09) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Décision | demande de Loumaye du 2026-12-09 (15 guides, une campagne Docker par lot) ; lot 3 = les 9 derniers guides | `5D_A2TER_INVENTAIRE_LOT3.md` |
| Implémentation | neuf inventaires (**1 049** relevés, dont 529 valués, 37 pages, 19 itinéraires) ; ambiguïtés DA-43 à DA-56, ouvertes ; contrôle D11 de `inventory_5da.py` corrigé (un mot du PDF contenant des espaces compte pour chacun de ses morceaux ; tests négatifs décrits) ; aucune migration | § 2 à 5 du document du lot |
| Contrôles locaux (PAS Docker de l'utilisateur) | sur `eb34e4c` : run-5da PASS (run-5c PASS, empreintes figées **12/12**, 5D-A1 10/10, 5D-A2 12/12, auto-contrôle **26/26**, les 16 guides CE / CA / CR / EC / ES / FP / HE / M / N / PE / PA / PM / PS / PN / R / SP **12/12**) ; run-5b 290/290, 13/13 ; run-4d base **2037/2037**, garde dendro 20/20, Combes **26/26**, harnais 4/4 | `evidence/local-5da-a2ter-lot3-2026-12-09/` |
| Docker (utilisateur) | **PASS** le 2026-12-09 sur `2668cb2` : run-5da (run-5c PASS, 5D-A1 10/10, 5D-A2 12/12, auto-contrôle **26/26**, les 16 guides **12/12**, empreintes figées **12/12**) ; run-5b **290/290** (2 BLOCKED préexistants), 13/13 ; run-4d non relancé (26/26 attesté localement) ; fins de sortie seulement | `evidence/docker-5da-a2ter-lot3-2026-12-09/` |
| Limites | relevés non rattachés à des règles ; aucune validation sylvicole, botanique ni juridique ; les 16 guides CNPF sont inventoriés | § 7 du document du lot |

## 5D-C3a, étape A — verrouillage des 14 guides de stations et de choix des essences fournis (2026-12-09) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Décision | « 1-2-3 » et « vasy go » de Loumaye (2026-12-09) : verrouiller les 14 guides du dossier « Guide des stations et le choix des essences », puis inventorier Morvan et Autunois ; recommandations Q1 à Q5 appliquées | `5D_C3A_CADRAGE_GUIDES_STATIONS_BFC.md` |
| Implémentation | 14 lots `fr-stations-*` (`other_technical` / `catalogue_stations`, provenance fournie, statut juridique et vérification « unknown ») ; 14 empreintes au verrou ; 17 citations de métadonnées ; A01 de `check_5da.py` fixé par préfixe de lot ; aucune migration ; rien d'inventorié | § 8 du cadrage |
| Contrôles locaux (PAS Docker de l'utilisateur) | sur `8cfabb0` : run-5da PASS (empreintes figées **12/12**, 5D-A1 **10/10**, 32 documents, 115 citations, auto-contrôle **26/26**) ; test négatif A01 refusé comme attendu ; run-5b 290/290, 13/13 ; Combes **26/26**, harnais 4/4 | `evidence/local-5dc3a-2026-12-09/` |
| Docker (utilisateur) | **PASS** le 2026-12-09 sur `530e571` : run-5da (run-5c PASS, 5D-A1 **10/10**, auto-contrôle **26/26**, les 16 guides **12/12**, empreintes figées **12/12**) ; run-5b **290/290** (2 BLOCKED préexistants), 13/13 ; run-4d non relancé (Combes 26/26 attesté localement) ; fins de sortie seulement | `evidence/docker-5dc3a-2026-12-09/` |
| Limites | zone de validité : aucun guide ne couvre les communes Combes par liste (DC3-01 ouvert à cette date ; tranché le 2026-12-10, voir ligne « DC3-01 (décision) ») ; guides IGN téléchargés verrouillés à l'étape C (2026-12-10) ; aucune validation stationnelle, pédologique ni juridique | `5D_C3A_INVENTAIRE_IGN_BFC.md` |


## 5D-C3a, étape B — inventaires contrôlés des guides de stations Morvan (2015) et Autunois-Pays d'Uchon (2026-12-10) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10), NON VALIDÉ JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Décision | « ok » de Loumaye (2026-12-09, 22 h 15 UTC) : un fichier contrôlé par guide, aucune règle, campagne Docker ensuite | § 9 du cadrage |
| Implémentation | schéma `stations-guide-inventory-v1` ; vérificateur `inventory_stations.py` (S01 à S09 et auto-contrôle par altérations) ; Morvan : 13 unités, 4 nœuds de clé, couche texte ; Autunois-Uchon : 10 unités, 2 nœuds de clé, scan lu visuellement (AI_VISUAL_READ, deux lectures, un écart corrigé) ; ambiguïté DA-C3-AU-01 ouverte ; boucle `STATIONS` de `run-5da.sh` ; statut UNREVIEWED ; aucune migration, aucune règle, aucun seuil | `5D_C3A_INVENTAIRE_STATIONS_MORVAN_2015.md`, `5D_C3A_INVENTAIRE_STATIONS_AUTUNOIS_UCHON.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | sur `adaa7a4` : run-5da PASS (run-5c PASS, empreintes figées **12/12**, 5D-A1 10/10, auto-contrôle **26/26**, les 16 guides **12/12**, Morvan **9/9** et auto-contrôle **17/17**, Autunois **8/9 + 1 NON_EVALUABLE** (S09, scan sans couche texte) et auto-contrôle **15/15**) ; run-5b 290/290, 13/13 | `evidence/local-5dc3b-2026-12-10/` |
| Docker (utilisateur) | `run-5da` **PASS** le 2026-12-10 (10:04 UTC) sur `feat/5dc3a-lot-ign` (`f15b088`, qui contient cette étape) : inventaire Morvan 2015 **9/9** (auto-contrôle 17/17), Autunois-Uchon **8/9 + 1 NON_EVALUABLE** (15/15), run-5c PASS, empreintes figées 12/12 ; `run-5b` **PASS** le même jour (10:41 UTC, même commit) : 290/290, BLOCKED 2 connus (B16, B34), INFO 20, auto-contrôle 13/13 | `evidence/docker-postgis-5da-lot-ign-brochures-2026-12-10/` |
| Limites | aucune unité rattachée aux Combes (DC3-01 ouvert à cette date ; tranché le 2026-12-10, voir ligne « DC3-01 (décision) ») ; descriptions des fiches (flore, sol, peuplement) non relevées ; aucune validation stationnelle, pédologique, botanique ni juridique | § 9 du cadrage |

## 5D-C3a, étape C — verrouillage des 23 guides et catalogues de stations de la base IGN (2026-12-10) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10), NON VALIDÉ JURIDIQUEMENT

| Élément | Statut | Référence |
|---|---|---|
| Décision | téléchargement autorisé par Loumaye (2026-12-09, 21 h 23) ; consigne de nuit (« prends les meilleures décisions toi-même ») : choix de l'assistant listés et réversibles (lots séparés `fr-ign-stations-*`, vérification `official_copy`, émetteurs tirés des notices IGN signalés) — **à relire** | `5D_C3A_LOT_IGN.md` |
| Implémentation | 18 lots, 23 fichiers, 23 documents `other_technical` / `catalogue_stations`, 25 citations de métadonnées (pages à couche texte et 3 pages d'avertissement de numérisation) ; URL IGN et date de récupération (2026-12-09) au manifeste et au verrou ; A01 étendu (copies IGN : `official_copy`, URL du manifeste, date du verrou) ; lots ajoutés à `run-5da.sh` ; aucune migration, aucune station, aucune règle, aucun seuil | `5D_C3A_LOT_IGN.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-5da PASS : run-5c PASS, empreintes figées **12/12**, 5D-A1 **10/10** (A01 : 55 documents ; A02 : 140 citations), inventaires inchangés ; test négatif A01 (lot IGN déclaré `cnpf_technical`, jamais commité) : voir preuves | `evidence/local-5dc3a-ign-2026-12-10/` |
| Docker (utilisateur) | `run-5da` **PASS** le 2026-12-10 (10:04 UTC), `f15b088` : lint 0 erreur sur 75 lots, 80 fichiers VERIFIED, 5D-A1 **10/10** (80 documents, 178 citations), run-5c PASS, empreintes figées **12/12** avant et après chargement ; `run-5b` **PASS** le même jour (10:41 UTC, même commit) : 290/290, BLOCKED 2 connus (B16, B34), INFO 20, auto-contrôle 13/13 | `evidence/docker-postgis-5da-lot-ign-brochures-2026-12-10/` |
| DC3-01 (observation) | carte de la pré-étude Côte chalonnaise 1992 : Châtel-Moron et Sainte-Hélène en limite ouest de la zone d'étude (lecture visuelle, non vérifiée, ne tranche rien) | `5D_C3A_NOTE_DC3-01_COTE_CHALONNAISE.md` |
| DC3-01 (décision) | **tranché par Loumaye le 2026-12-10 (10:59 UTC, « ok morvan »)** : guide du Morvan 2015 retenu pour les Combes **par analogie, hors aire de validité écrite** (parcelles dans une enclave SER G23, substrat acide ; aucun guide ne couvre l'enclave) ; Autunois – Pays d'Uchon en comparaison ; mention obligatoire « hors aire de validité » ; aucune unité, règle ni seuil validé ; rien d'implémenté | `5D_C3A_CADRAGE_GUIDES_STATIONS_BFC.md` § 10 ; `5D_C3A_NOTE_DC3-01_COTE_CHALONNAISE.md` |
| 5D-C3c (cadrage) | proposé le 2026-12-10, **accepté** le même jour par la règle permanente de Loumaye (11:07 UTC) : DC3-01 enregistrée en base comme décision du gestionnaire (`corpus.record_manager_decision()`, sans migration) | `5D_C3C_CADRAGE_GUIDE_COMBES.md` |
| 5D-C3c (réalisation) | **IMPLÉMENTÉ ; CONTRÔLE LOCAL PASS (2026-12-10), DOCKER DE L'UTILISATEUR À FAIRE** : étape 7 de `combes-chain.sh` ; `run-combes-e2e` lancé par l'assistant (pas une validation Docker) 34/34 PASS (CE inchangés, GS01 à GS06, GN01, GN02), harnais 4/4 ; référence dorée non régénérée ; aucune unité, règle ni seuil créé | `evidence/local-5dc3c-2026-12-10/` |
| 5D-C3c (Docker) | **VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)** : `run-combes-e2e` exécuté par l'utilisateur sur `bf5d2f7`, fin 11:23:56Z, **34/34 PASS** (GS01 à GS06, GN01, GN02, CE inchangés), harnais **4/4 PASS** ; DC3-01 reste un choix de l'utilisateur, aucune validation stationnelle | `evidence/docker-postgis-5dc3c-2026-12-10/` |
| Limites | copies IGN de Morvan 2015 et d'Autunois : 256 octets de moins que les copies de l'utilisateur, identité non établie ; identité de chaque copie IGN avec l'édition originale non vérifiée ; stations de ces guides non inventoriées ; aucune validation stationnelle ni juridique | `5D_C3A_LOT_IGN.md` |

## Préparation 5D-D3 — verrouillage des 25 brochures chênes et Douglas et inventaires contrôlés de 13 brochures (chêne, douglas, fiches du Morvan) (2026-12-10) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10), AUCUN SEUIL ACTIVÉ

| Élément | Statut | Référence |
|---|---|---|
| Décision | « ok » de Loumaye (2026-12-09, 19 h 11 UTC) : verrouiller les 25 brochures, puis inventorier d'abord les 4 brochures « Développer le chêne en Bourgogne » ; aucun seuil activé sans décision | `5D_D3_BROCHURES_VERROUILLAGE.md` |
| Implémentation | 25 lots `fr-cnpf-brochure-*` (copies fournies, `cnpf_technical` / `guide_sylvicole`, vérification `unknown`), 38 citations de métadonnées ; lots ajoutés à `run-5da.sh` ; aucune migration, aucune règle | `5D_D3_BROCHURES_VERROUILLAGE.md` |
| Contrôles locaux (PAS Docker de l'utilisateur) | run-5da PASS : run-5c PASS, empreintes figées **12/12**, 5D-A1 **10/10** (80 documents, 178 citations) | `evidence/local-5dd3-brochures-2026-12-10/` |
| Inventaire des énoncés chiffrés (8 documents chêne) | schéma `brochure-statements-inventory-v1`, vérificateur `inventory_brochures.py` (B01–B07, auto-contrôle 18 altérations), branché dans `run-5da.sh` ; 8 documents chêne, **107 énoncés** (prix indicatifs 2011 non relevés), lecture IA **UNREVIEWED**, `activation: NONE` ; ambiguïtés AMB-1 à AMB-8 ouvertes ; contrôles locaux : 8 × 7/7 PASS, auto-contrôles 8 × toutes altérations détectées (un premier passage en échec conservé) | `5D_D3_INVENTAIRE_BROCHURES_CHENE.md`, `evidence/local-5dd3-inventaire-brochures-2026-12-10/` |
| Inventaire des énoncés chiffrés (3 brochures douglas) | 36 énoncés (quand récolter 2010, douglas sur calcaire 2014, itinéraires nationaux), UNREVIEWED, `activation: NONE`, AMB-9 à AMB-11 ouvertes ; thèmes `station` et `climat` ajoutés au contrôleur ; contrôles locaux 3 × 7/7 PASS, run-5da PASS | `5D_D3_INVENTAIRE_BROCHURES_DOUGLAS.md` |
| Transcription des fiches chêne du guide du sylviculteur en Morvan (scans) | 53 énoncés tous `VISUAL` (chêne sessile 31, chêne rouge 22), non vérifiables par la machine, UNREVIEWED, `activation: NONE`, AMB-12 à AMB-16 ouvertes ; contrôleur étendu aux scans (B02, M20) ; contrôles 2 × 7/7 et 2 × 18/18 ; **campagne run-5da complète interrompue, à refaire** | `5D_D3_INVENTAIRE_FICHES_MORVAN.md` |
| Docker (utilisateur) | `run-5da` **PASS** le 2026-12-10 (10:04 UTC), `f15b088` : 25 lots VERIFIED et chargés ; inventaires de brochures **7/7 × 13**, auto-contrôles 18/18 × 11 et 15/15 × 2 ; empreintes figées 12/12. Technique seulement : énoncés UNREVIEWED, AMB-1 à AMB-16 ouvertes, extraits VISUAL non vérifiés par la machine | `evidence/docker-postgis-5da-lot-ign-brochures-2026-12-10/` |

### 5D-B0f — Herbacées : seconde lecture IA et candidats TAXREF (2026-12-10)

| Élément | État | Référence |
|---|---|---|
| Statut | **TRAVAIL EN COURS, NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT** ; module flore non terminé ; aucune relecture humaine | `5D_B0F_HERBACEES_SECONDE_PASSE_TAXREF.md` |
| Seconde lecture IA (569 fiches) | version 2 : textes 42 corrigés (dont 24 mentions de station ou de climat ajoutées après vérification ciblée des 569 fiches), 3 première passe conservée, 52 remarques ; grilles : 6 corrigées | § B |
| TAXREF 18.0 | 562 PENDING_REVIEW (dont 303 sans motif), 5 AMBIGUOUS, 2 NOT_FOUND, **0 MATCHED** | § C |
| Données | hors Git : `data/flore/herbacees-seconde-passe-v2/` (version à utiliser ; v1 conservée dans `herbacees-seconde-passe/`), `data/flore/matches/taxref-18.0-herbacees/` | § B, § C |

### 4C-D3 — décisions D3 de l'utilisateur sur l'inventaire Combes (2026-12-10) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)

| Élément | État | Référence |
|---|---|---|
| Décisions | D3-1 : total des fiches v1 = Σ colonnes imprimées ; D3-2 : rayon corrigé de la pente selon la formule de référence (surface à plat visée), **hypothèse déclarée** (longueur tendue non retrouvée par l'utilisateur) ; remplace D2 `slope_correction = unknown` | `4C_D3_DECISIONS_COMBES.md` § 1 |
| Moteur | `@foret/inventory-engine` 4c.3 ; tests 32/32 (IE04c à IE04h, IE45 adapté) ; unitaires du dépôt 496/496 (local) | § 2 |
| Chaîne et référence | `combes-referentials.sql`, contrôles K (33/33), rapport ; **référence dorée régénérée volontairement** | § 3 |
| Contrôles locaux (PAS Docker de l'utilisateur) | `run-combes-e2e` **34/34 PASS**, harnais **4/4 PASS** ; N/ha total calculé dans les 9 strates en strict | `evidence/local-4cd3-2026-12-10/` |
| Docker (utilisateur) | `run-combes-e2e` exécuté par l'utilisateur sur `820a349`, fin 12:45:13Z : **34/34 PASS**, harnais **4/4 PASS** ; D3-2 reste une hypothèse déclarée | `evidence/docker-postgis-4cd3-2026-12-10/` |
| Limites | G/ha, Dg, Hdom, volumes, composition par essence : inchangés (`NOT_COMPUTABLE`) | § 5 |

### 4C-D4 — rayon de placette à tendre selon la pente (2026-12-10) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)

| Élément | État | Référence |
|---|---|---|
| Demande | utilisateur, 2026-12-10 12:00 et 12:26 UTC : taille de placette selon la pente, formule de référence | `4C_D4_RAYON_SELON_PENTE.md` |
| Réalisation | module pur `slope-radius.ts` (R / √cos θ), outil CSV `slope-radius-table.ts`, tests SR01 à SR05 | idem |
| Contrôles locaux (PAS Docker de l'utilisateur) | unitaires 502/502 sur le PC ; gardes cœur pur et dendro sans violation | idem |
| Docker (utilisateur) | `run-combes-e2e` sur `6ab6565` (contient le lot), tests unitaires compris : 34/34 PASS, harnais 4/4, fin 13:24:00Z | `evidence/docker-postgis-4cd5-e2e-2026-12-10/` |

### 4C-D5 — classes de diamètre des Combes, surface terrière et diamètres (2026-12-10) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)

| Élément | État | Référence |
|---|---|---|
| Décision | D4 de l'utilisateur (2026-12-10) : classe = libellé ± 2,5 cm (deux grilles), diamètre représentatif = centre de classe | `4C_D5_CLASSES_DIAMETRE_COMBES.md` § 1 |
| Moteur | 4c.4 : une convention par grille dans un calcul ; tests IE31b à IE31e | idem § 2 |
| Base | migration 0044 (`dbh_class_convention_ids`), tests CC01 à CC12 | idem § 3 |
| Chaîne | conventions `COMBES_CLASSES_10` et `COMBES_CLASSES_5` ; G/ha, Dg, Dm calculés pour les 9 strates ; contrôles K16 à K19, K17b, K31 ; référence dorée régénérée | idem § 4 |
| Contrôles locaux (PAS Docker de l'utilisateur) | unitaires 503/503 ; base 2049/2049 ; concordance 23/23 ; 4C 37/37 ; e2e 34/34 | `evidence/local-4cd5-2026-12-10/` |
| Docker (utilisateur) | `run-combes-e2e` sur `6ab6565` : 34/34 PASS, harnais 4/4, moteur 4c.4 (fin 13:24:00Z) ; `run-db-tests` sur `0dc4345` : base 2049/2049 (CC01 à CC12), 41 auto-contrôles PASS | `evidence/docker-postgis-4cd5-e2e-2026-12-10/`, `evidence/docker-postgis-4cd5-4cd6-db-2026-12-10/` |

### 4C-D6 — composition par essence des Combes (2026-12-10) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)

| Élément | État | Référence |
|---|---|---|
| Décision | D5 de l'utilisateur (2026-12-10) : interprétation des 17 libellés d'essence ; « Douglas sec » mort sur pied, laissé à part | `4C_D6_COMPOSITION_ESSENCES_COMBES.md` § 1 |
| Référentiel | migration 0045 : `alnus_glutinosa`, `quercus_spp`, `broadleaf_misc` ; tests R57, SP07 mis à jour | idem § 2 |
| Moteur | 4c.5 : morts sur pied jamais attribués à une essence, dénominateur inchangé ; test IE32b | idem § 3 |
| Chaîne | `combes-species-decisions.sql` ; contrôles K29, K29b, K29c ; rapport § 5 bis ; référence dorée régénérée ; garde PE21 : 56 migrations | idem § 4 |
| Contrôles locaux (PAS Docker de l'utilisateur) | unitaires 504/504 ; `run-db-tests` complet en local : 2049/2049, toutes séries PASS ; concordance 23/23 ; 4C 39/39 ; e2e 34/34 | `evidence/local-4cd6-2026-12-10/` |
| Docker (utilisateur) | `run-db-tests` sur `0dc4345` : base 2049/2049 (R57, SP07), 41 auto-contrôles PASS, PE21 PASS ; `run-combes-e2e` : 34/34, harnais 4/4, moteur 4c.5, 4C 39/39 (fin 15:25:54Z) | `evidence/docker-postgis-4cd5-4cd6-db-2026-12-10/`, `evidence/docker-postgis-4cd6-e2e-2026-12-10/` |

### 4C-D7 — placettes en pente : ovale tendu selon la fiche de terrain (2026-12-10) : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)

| Élément | État | Référence |
|---|---|---|
| Décision | D6 de l'utilisateur (2026-12-10) : sa fiche « Classification » (R × (1 + pente), ovale) a servi aux Combes 2024 ; remplace l'hypothèse D3-2 | `4C_D7_PLACETTE_OVALE_PENTE.md` § 1 |
| Moteur | 4c.6 : convention `along_ground_radius_lengthened_by_slope_pct_along_slope_only`, surface π R L cos θ × fraction ; IE04i, IE04j | idem § 2 |
| Chaîne | décision D6 dans `combes-referentials.sql` ; K10, K11, K12, K27 ; rapport ; référence dorée régénérée | idem § 2, 3 |
| Outil | table « ovale » à 10 ares (`--mode oval`), SR06, SR07 | idem § 4 |
| Contrôles locaux (PAS Docker de l'utilisateur) | unitaires 506/506 ; base 2049/2049 ; concordance 23/23 ; 4C 39/39 ; e2e 34/34 | `evidence/local-4cd7-2026-12-10/` |
| Docker (utilisateur) | `run-combes-e2e` sur `3c15535` : 34/34, harnais 4/4, moteur 4c.6 (fin 16:22:47Z) | `evidence/docker-postgis-4cd7-e2e-2026-12-10/` |

### PSG-G1 — générateur de brouillon de PSG (Word), trame CNPF 2026 (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ

| Élément | État | Référence |
|---|---|---|
| Décision | cap « générateur de plan de gestion » (Loumaye, 2026-12-10) ; trame : formulaire CNPF 2026 (délégation IFC, contenu obligatoire national ; version BFC demandée) | `PSG_G1_GENERATEUR_BROUILLON.md` § 1, 2 |
| Outil | `tooling/psg/build_psg_docx.py` : 25 rubriques, encadrés « À COMPLÉTER », contrôle des surfaces de la notice | idem § 3 |
| Combes | 0 remplie, 6 partielles, 19 à compléter ; écarts de surface affichés (UG 25,81 ha pour 25,8179 ha) | idem § 4 |
| Contrôles locaux (PAS Docker) | PG01–PG08 : 8/8 ; brouillon des Combes conforme | `evidence/local-psg-g1-2026-12-10/` |

### PSG-G2 — fiche de saisie Excel des textes et choix du propriétaire (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ

| Élément | État | Référence |
|---|---|---|
| Outil | `tooling/psg/psg_form.py` (fiche « Saisie », 43 questions à clé stable) ; `build_psg_docx.py --answers` | `PSG_G2_FICHE_DE_SAISIE.md` § 1 |
| Combes | sans réponse : 8 partielles, 17 à compléter | idem § 2 |
| Contrôles locaux (PAS Docker) | PG01–PG12 : 12/12 ; aller-retour réel par Excel OK | `evidence/local-psg-g2-2026-12-10/` |

### PSG-G3 — programme de coupes et travaux structuré (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ

| Élément | État | Référence |
|---|---|---|
| Outil | feuille « Programme » de la fiche ; contrôles année, parcelle, surfaces, OLD ; lignes refusées listées | `PSG_G3_PROGRAMME_COUPES_TRAVAUX.md` |
| Contrôles locaux (PAS Docker) | PG01–PG15 : 15/15 ; aller-retour réel par Excel OK | `evidence/local-psg-g3-2026-12-10/` |

### PSG-G4a — relief sourcé IGN dans le PSG (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ ; géologie et climat À FAIRE

| Élément | État | Référence |
|---|---|---|
| Outil | `tooling/psg/relief.py` (RGE ALTI®, grille 25 m) ; rubrique 2.5 du PSG | `PSG_G4_MILIEU_NATUREL.md` § 1 |
| Combes | 401–497 m, moyenne 456 m, pente moyenne 18 % ; expositions dominantes S, O, SE, SO | `evidence/local-psg-g4-2026-12-10/` |
| Contrôles locaux (PAS Docker) | PG01–PG17 : 17/17 | idem |

### PSG-G4b — géologie BRGM dans le PSG (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ ; climat À FAIRE

| Élément | État | Référence |
|---|---|---|
| Outil | `tooling/psg/geologie.py` (BD Charm-50 dpt 71, Lambert-93 contrôlé contre l'IGN) ; tableau « Roche-mère » en 2.3 | `PSG_G4_MILIEU_NATUREL.md` § 2 |
| Combes | leucogranites de type Mesvres 71 %, paragneiss feldspathiques 29 % | `evidence/local-psg-g4b-2026-12-10/` |
| Contrôles locaux (PAS Docker) | PG01–PG20 : 20/20 | idem |

### PSG-G4c — climat Météo-France dans le PSG (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ

| Élément | État | Référence |
|---|---|---|
| Outil | `tooling/psg/climat.py` (fiches climatologiques 1991-2020) ; tableau des stations proches en 2.2, sans correction d'altitude | `PSG_G4_MILIEU_NATUREL.md` § 3 |
| Combes | St-Maurice-lès-Couches 12 km : 11,5 °C, 804 mm ; station de référence à choisir par le rédacteur | `evidence/local-psg-g4c-2026-12-10/` |
| Contrôles locaux (PAS Docker) | PG01–PG22 : 22/22 | idem |

### PSG-G5 — cartes du PSG (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ

| Élément | État | Référence |
|---|---|---|
| Outil | `tooling/psg/cartes.py` (fonds IGN WMTS en cache, contours cadastraux) ; images dans le .docx ; annexes 2 et 3 | `PSG_G5_CARTES.md` |
| Combes | localisation (Plan IGN) ; parcellaire cadastral sur orthophoto ≈ 1/8 700 ; unités et peuplements non cartographiés | `evidence/local-psg-g5-2026-12-10/` |
| Contrôles locaux (PAS Docker) | PG01–PG24 : 24/24 | idem |

### PSG-G6 — choix des essences par unité (guide de stations) (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ, RELEVÉ NON VÉRIFIÉ

| Élément | État | Référence |
|---|---|---|
| Relevé du guide du Morvan (13 unités, lecture IA, hors Git) | fait, à vérifier par Loumaye | `PSG_G6_CHOIX_DES_ESSENCES.md` § 1 |
| Feuille « Stations » et rubrique 5.5 | stations attribuées par le rédacteur ; aucune station déduite par l'application | idem § 2 |
| ClimEssences | non intégré (droits réservés, pas de données téléchargeables) | idem § 3 |
| Contrôles locaux (PAS Docker) | PG01–PG26 : 26/26 ; aller-retour Excel | `evidence/local-psg-g6-2026-12-10/` |

### PSG-G7 — enjeux d'après les services publics (2026-12-10) : LOCAL UNIQUEMENT, BROUILLON NON VALIDÉ

| Élément | État | Référence |
|---|---|---|
| Outil | `tooling/psg/enjeux.py` (IGN API Carto nature et GPU, Géorisques ; cache) ; rubriques 3.3 et 3.5 | `PSG_G7_ENJEUX_PUBLICS.md` |
| Combes | 2 ZNIEFF (types 1 et 2) ; pas de Natura 2000 ni de servitude publiée ; zone humide sur H 51 ; pas de PPRN | `evidence/local-psg-g7-2026-12-10/` |
| Contrôles locaux (PAS Docker) | PG01–PG27 : 27/27 | idem |

### PSG-G7b — coupes et travaux en deux tableaux (2026-12-10) : LOCAL UNIQUEMENT

Feuilles « Coupes » et « Travaux » dans la fiche, deux tableaux en 5.2 ; ancienne feuille « Programme » encore lue.
PG01–PG27 : 27/27 en local (PAS Docker). Référence : `PSG_G3_PROGRAMME_COUPES_TRAVAUX.md`.

### PSG-G8 — propositions de coupes et travaux d'après le SRGS (2026-12-10) : CADRAGE, RÈGLES CANDIDATES

21 règles et la matrice des possibilités du SRGS BFC 2023 relevées (`tooling/psg/regles_srgs_bfc_2023.json`, statut
`candidate`, page par page) ; décisions D1 à D4 demandées à Loumaye. Aucun code de proposition, aucune règle validée.
Référence : `PSG_G8_CADRAGE_PROPOSITIONS_COUPES.md`.
- G8b (2026-12-10) : moteur `propositions.py`, feuille « Itinéraires », rubrique 5.2 ; PG01–PG31 : 31/31 en local (PAS
  Docker) ; aucune règle validée, donc aucune proposition sur les Combes.

### 5B — SRGS de toutes les régions (2026-12-10) : MANIFESTES ÉCRITS, NON CHARGÉS

12 lots ajoutés (`sources/corpus/lots/fr-*-srgs-*.json`), lint 0 erreur en local ; verrou : ajouts seuls (`observed`).
Nouvelle-Aquitaine et Corse : `legal_status = unknown` (questions ouvertes). Chargement par `run-5b` sous Docker, à lancer
par Loumaye. Référence : `5B_SRGS_FRANCE.md`.
- G8c (2026-12-10) : règles SRGS BFC **validées par le propriétaire** (« regles ok ») ; liste des itinéraires conseillés par
  unité en 5.2 ; 31/31 en local (PAS Docker). Robinier (T8, T9) : classe à choisir (FRE ou MFT).
- G8d (2026-12-10) : moteur corrigé (règle par groupe d'essences, rotation par nature de coupe, 7.0) ; Combes : itinéraires et
  programme repris de l'ancien PSG, 0 alerte sur 47 coupes, 8 passages proposés ; 31/31 en local (PAS Docker).
- G8e (2026-12-10) : relevé des règles recomparé au SRGS (chiffres et matrice concordants) ; avis « à argumenter » de la
  moindre intervention (7.0, p. 73) ajouté ; 31/31 en local (PAS Docker). Docker run-5b 14 lots (utilisateur, 20 h 47) :
  FAIL 624/626 (B17/B19 comptaient la décision DC3-01 de la chaîne Combes) ; contrôles corrigés, à relancer.
- G8f (2026-12-10) : fiche des Combes v6, 30 réponses sur 41 rédigées par l'assistant d'après le PSG existant et les données
  enregistrées (à relire par le propriétaire) ; brouillon : 18 rubriques remplies, 6 partielles, 3 à compléter (local, PAS Docker).
- 5B SRGS France (2026-12-10, 21 h 04) : **chargés sous Docker par l'utilisateur**, run-5b PASS 626/626 ; BLOCKED 2 (B16, B34) ;
  INFO 49 ; 50 documents sources, 38 citations (`evidence/docker-srgs-france-2026-12-10-relance/`). Aucune règle transcrite ni
  validée par ce chargement ; Nouvelle-Aquitaine et Corse : `legal_status = unknown`.
- G8g (2026-12-10) : relevé corrigé avec l'accord du propriétaire (« moins de » strict sur 6 règles, F12r sans la fiche 5.5.2,
  diamètres « hors éclaircies ») ; le moteur alerte sur un taux égal à une limite stricte ; Combes : 4 cellules changent,
  aucune alerte nouvelle ; 32/32 en local (PAS Docker). Reste à soumettre : note de G02, avis de la moindre intervention, F431.
- G8h (2026-12-10) : 18 règles candidates (13 de travaux ; fiches 2.1, 3.1, 6.2, 6.5, 7.0) et 27 renvois entre fiches
  relevés, à valider par le propriétaire ; moteur des travaux (rappels, visites diagnostic, renouvellement sous 5 ans, travaux
  « à préciser », 10 % de moindre intervention), inactif tant que les règles sont candidates ; Combes : brouillon inchangé hors
  deux phrases ; 34/34 en local (PAS Docker). Rectificatif de G8g : le point F431 n'avait pas à être soumis.
- G8i (2026-12-10) : contrôle des taux avec les limites validées de la 1re intervention (F12a/F12b ≤ 45 %, F53 jusqu'à 50 %)
  et des coupes avec cloisonnements (F51 < 50 %) ; fiche 5.3 contrôlée (< 25 % ensuite) ; Combes inchangé ; 35/35 en local
  (PAS Docker).
- G8j (2026-12-10) : contrôle de cohérence « nature saisie / itinéraire de l'unité » (futaie irrégulière citée hors
  itinéraire irrégulier ; à vérifier, pas une règle du SRGS) ; Combes : alerte sur 7-T1 (2040), corrigée dans la fiche v8
  d'après l'ancien PSG p. 12 (1re éclaircie) ; 36/36 en local (PAS Docker).
- G8k (2026-12-10) : 18 règles (travaux, fiches 2.1, 3.1, 6.2, 6.5, 7.0) et renvois validés par le propriétaire (22:34,
  « ok dans l'ensemble ») ; SRGS-G02 étendue aux fiches 2.2 et 3.3 (1.2 : si changement d'essence) ; dernière coupe « 2015 au
  plus tard » ou « jamais » ; Combes fiche v9 : 58 propositions ; 38/38 en local (PAS Docker).
- G8l (2026-12-10) : extension de SRGS-G02 refusée par le propriétaire (22:44), règle remise dans son état validé du 20:17 ;
  tiges d'avenir « au moins 30 » ; Combes fiche v10 (robiniers 1.2, friches 10A-C en 7.0, 9,5 %) ; 39/39 en local (PAS Docker).
- G8m (2026-12-10) : contrôle de la rotation maximale du programme saisi et bilan par unité ; Combes : 5 unités à revoir ;
  fiche v11 (rubrique 4.1) ; 40/40 en local (PAS Docker).
- G8n (2026-12-10) : programme des Combes mis en conformité (fiche v12, hors git) ; 0 écart de rotation, 0 alerte de travaux
  ou de coupes ; pas de changement de code (local, PAS Docker).
- G9a (2026-12-10) : écrans de saisie simples (serveur local 127.0.0.1, itinéraires, coupes, travaux, contrôles du SRGS en
  direct, enregistrement en nouvelle version, brouillon) ; 50/50 tests (local, PAS Docker).
- G7b (2026-12-11) : rubriques 3.3 et 3.5 des Combes complétées d'après les textes et couches officiels (fiche v13, hors
  git) ; 21 rubriques remplies ; pas de changement de code (local, PAS Docker).
- G10 (2026-12-11) : hauteurs du couvert par unité d'après le LiDAR HD de l'IGN (`hauteurs_lidar.py`), tableau en 4.4
  (hauteur dominante approchée, médiane, classe du formulaire à confirmer) ; contours tirés de la carte du propriétaire ;
  fiche v14 (hors git) ; 63/63 tests (local, PAS Docker).
- G11 (2026-12-11) : carte des peuplements en annexe 3 (unités colorées par type, parcelles forestières numérotées avec
  surface, légende), projection Lambert-93 inverse ; fiche v15 (hors git) ; 65/65 tests (local, PAS Docker).
- 5D-N1 (2026-12-11) : documents de la nuit verrouillés au corpus ([5D_N1_DOCUMENTS_NUIT_2026-12-11.md](5D_N1_DOCUMENTS_NUIT_2026-12-11.md)) :
  4 lots de copies remises (5 fichiers) et 15 lots téléchargés (101 fichiers : fiches IFC, IBP FR v3.2, modules eforOwn,
  méthodologie IGN, fiches essences Morvan, ARCHI, Forêt-entreprise, couvert continu, dégâts de gibier, label bas-carbone) ;
  60 téléchargements identiques à 58 fichiers déjà verrouillés (non dupliqués) ; aucune règle, aucun seuil ; lint 0 erreur,
  277 citations retrouvées sur leur page (local, PAS Docker) ; contrôle local Docker de `run-5da` (assistant, PAS
  validation) : FAIL à run-5c, garde-fou 5C refusant la migration 0045 du lot 4C-D6 (faux positif probable, question
  N1-Q4, rien corrigé) ; A01–A10 NON_EVALUABLE pour ces lots.
- 5D-N2 (2026-12-11) : relevés contrôlés des énoncés chiffrés de cinq documents de 5D-N1 (IBP FR v3.2, clé des types de
  peuplement et typologie des chênaies du CNPF IFC, inventaire par échantillonnage eforOwn, méthodologie IGN 2024 ;
  129 énoncés, dont 11 en lecture visuelle) ([5D_N2_RELEVES_NUIT_2026-12-11.md](5D_N2_RELEVES_NUIT_2026-12-11.md)) ;
  UNREVIEWED, activation NONE, aucun seuil activé ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker) ;
  `run-5da` étendu aux fichiers `fr-web-*.statements.json`, non exécuté (bloqué par N1-Q4).
- 5D-N3 (2026-12-11) : relevés contrôlés de six documents sur les taillis, les mélanges futaie-taillis, la conversion en
  futaie irrégulière (fiches IFC 18 à 20, eforOwn 13a et 13b) et l'inventaire des dégâts de gibier en couvert continu
  (78 énoncés) ([5D_N3_RELEVES_SYLVICULTURE_2026-12-11.md](5D_N3_RELEVES_SYLVICULTURE_2026-12-11.md)) ; UNREVIEWED,
  activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N4 (2026-12-11) : relevés contrôlés robinier (CRPF Bourgogne 2014, fiche Essence 6 du CNPF IFC), chênes (fiche
  Essence 1) et éclaircie des jeunes feuillus (fiche Gestion 15) : 53 énoncés
  ([5D_N4_RELEVES_ESSENCES_2026-12-11.md](5D_N4_RELEVES_ESSENCES_2026-12-11.md)) ; UNREVIEWED, activation NONE, aucun
  prix relevé ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N5 (2026-12-11) : relevés visuels de sept fiches essences du Guide du sylviculteur en Morvan (aulne, bouleau,
  châtaignier, érable sycomore, frêne, hêtre, saule marsault) : 84 énoncés
  ([5D_N5_RELEVES_FICHES_MORVAN_2026-12-11.md](5D_N5_RELEVES_FICHES_MORVAN_2026-12-11.md)) ; transcription de
  l'assistant à relire, UNREVIEWED, activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N6 (2026-12-11) : relevés contrôlés des fiches « arbustes méconnus du Morvan » (bourdaine, cerisier à grappes,
  houx, sorbier des oiseleurs, sureau à grappes) et de la plaquette peuplier 2014 : 48 énoncés
  ([5D_N6_RELEVES_ARBUSTES_PEUPLIER_2026-12-11.md](5D_N6_RELEVES_ARBUSTES_PEUPLIER_2026-12-11.md)) ; UNREVIEWED,
  activation NONE, aucun coût relevé ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N7 (2026-12-11) : relevés contrôlés eforOwn 13c, 13d et 13e (futaie régulière, futaie irrégulière, types de
  peuplements) : 29 énoncés ([5D_N7_RELEVES_FUTAIES_EFOROWN_2026-12-11.md](5D_N7_RELEVES_FUTAIES_EFOROWN_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker) ; clé ARCHI non versée
  (auto-contrôle M12 impossible sur un PDF d'une page).
- 5D-N8 (2026-12-11) : relevés contrôlés des fiches de gestion 6, 7, 13 et 16 du CNPF Île-de-France Centre
  (description des peuplements, régénération des chênes, cloisonnements, taille et élagage) : 56 énoncés
  ([5D_N8_RELEVES_FICHES_GESTION_IFC_2026-12-11.md](5D_N8_RELEVES_FICHES_GESTION_IFC_2026-12-11.md)) ; UNREVIEWED,
  activation NONE ; divergence des catégories de grosseur avec eforOwn déclarée ; B01–B07 PASS et auto-contrôles
  complets (local, PAS Docker).
- 5D-N9 (2026-12-11) : relevés contrôlés des fiches essences douglas, châtaignier et chêne rouge du CNPF Île-de-France
  Centre : 46 énoncés ([5D_N9_RELEVES_ESSENCES_IFC_2026-12-11.md](5D_N9_RELEVES_ESSENCES_IFC_2026-12-11.md)), dont les
  classes de fertilité des taillis de châtaignier (lecture visuelle) ; UNREVIEWED, activation NONE ; B01–B07 PASS et
  auto-contrôles complets (local, PAS Docker).
- 5D-N10 (2026-12-11) : relevés contrôlés des fiches de gestion 8 à 11 du CNPF Île-de-France Centre (plantation,
  biodiversité, sol, changement climatique) : 27 énoncés
  ([5D_N10_RELEVES_SOL_CLIMAT_BIODIVERSITE_2026-12-11.md](5D_N10_RELEVES_SOL_CLIMAT_BIODIVERSITE_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N11 (2026-12-11) : relevés contrôlés des fiches de gestion 14, 17 et 12 du CNPF Île-de-France Centre
  (incendies, résineux, desserte) : 28 énoncés
  ([5D_N11_RELEVES_INCENDIE_RESINEUX_DESSERTE_2026-12-11.md](5D_N11_RELEVES_INCENDIE_RESINEUX_DESSERTE_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; obligations légales citées sans conclusion juridique ; B01–B07 PASS et auto-contrôles
  complets (local, PAS Docker).
- 5D-N12 (2026-12-11) : relevés contrôlés des fiches essences pin sylvestre, fruitiers forestiers, cèdre et noyers du
  CNPF Île-de-France Centre : 46 énoncés
  ([5D_N12_RELEVES_ESSENCES_IFC_SUITE_2026-12-11.md](5D_N12_RELEVES_ESSENCES_IFC_SUITE_2026-12-11.md)) ; UNREVIEWED,
  activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N13 (2026-12-11) : relevés contrôlés des fiches essences peupliers, pin laricio de Corse et pin maritime du CNPF
  Île-de-France Centre (série des 12 fiches essences complète) : 33 énoncés
  ([5D_N13_RELEVES_PEUPLIERS_PINS_2026-12-11.md](5D_N13_RELEVES_PEUPLIERS_PINS_2026-12-11.md)) ; UNREVIEWED,
  activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N14 (2026-12-11) : relevés contrôlés des fiches de gestion 3 (documents de gestion durable) et 21 (estimer et
  vendre ses bois) du CNPF Île-de-France Centre : 16 énoncés
  ([5D_N14_RELEVES_DOCUMENTS_GESTION_VENTE_2026-12-11.md](5D_N14_RELEVES_DOCUMENTS_GESTION_VENTE_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; seuils du PSG relevés sans conclusion juridique (bornes 20 et 25 ha à relire) ; aucun
  prix ni table Chaudé ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N15 (2026-12-11) : relevés contrôlés du guide « La sylviculture des peuplements feuillus irréguliers » (2017) et de
  la typologie des peuplements feuillus irréguliers de Franche-Comté (clé de détermination comprise) : 53 énoncés
  ([5D_N15_RELEVES_FEUILLUS_IRREGULIERS_FC_2026-12-11.md](5D_N15_RELEVES_FEUILLUS_IRREGULIERS_FC_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; 5 lectures visuelles à relire ; B01–B07 PASS et auto-contrôles complets (local, PAS
  Docker).
- 5D-N16 (2026-12-11) : relevés contrôlés des fiches Douglas 1 à 4 du CRPF Bourgogne-Franche-Comté (2023, dont la grille
  de vigilance climatique) et de la plaquette « Raisonner et réussir sa plantation de résineux » (2011) : 35 énoncés
  ([5D_N16_RELEVES_DOUGLAS_BFC_RESINEUX_2026-12-11.md](5D_N16_RELEVES_DOUGLAS_BFC_RESINEUX_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; aucun coût ni prix ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N17 (2026-12-11) : relevés visuels de deux plaquettes scannées du CRPF de Bourgogne (régénération naturelle du
  douglas en Morvan ; futaie irrégulière) : 22 énoncés
  ([5D_N17_RELEVES_SCANS_MORVAN_BOURGOGNE_2026-12-11.md](5D_N17_RELEVES_SCANS_MORVAN_BOURGOGNE_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; toutes les lectures sont visuelles et à relire ; B01–B07 PASS et auto-contrôles
  complets (local, PAS Docker).
- 5D-N18 (2026-12-11) : relevés visuels des plaquettes scannées « Vers la futaie irrégulière de douglas » (CRPF de
  Bourgogne, 2013) et « L'élagage du douglas » (CNPF) : 19 énoncés
  ([5D_N18_RELEVES_SCANS_DOUGLAS_IRREGULIER_ELAGAGE_2026-12-11.md](5D_N18_RELEVES_SCANS_DOUGLAS_IRREGULIER_ELAGAGE_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; lectures visuelles à relire ; aucun prix, taux ni volume Chaudé ; B01–B07 PASS et
  auto-contrôles complets (local, PAS Docker).
- 5D-N19 (2026-12-11) : relevés du guide d'évaluation des dégâts de cervidés (Cemagref, 2009) et du bilan 2022 du
  traitement irrégulier en Bretagne (CNPF) : 23 énoncés
  ([5D_N19_RELEVES_DEGATS_GIBIER_BILAN_IRREGULIER_BRETAGNE_2026-12-11.md](5D_N19_RELEVES_DEGATS_GIBIER_BILAN_IRREGULIER_BRETAGNE_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N20 (2026-12-11) : relevés des fiches ICE de pression sur la flore (ONCFS, 2015), du guide de l'équilibre
  forêt-gibier (FDC 22, 2016) et du bilan des marteloscopes du Centre (CRPF, 2014) : 26 énoncés
  ([5D_N20_RELEVES_PRESSION_FLORE_EQUILIBRE_GIBIER_MARTELOSCOPES_2026-12-11.md](5D_N20_RELEVES_PRESSION_FLORE_EQUILIBRE_GIBIER_MARTELOSCOPES_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; aucune formule activée ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N21 (2026-12-11) : relevés du protocole de diagnostic de station et du relevé floristique du guide des habitats
  de la région Centre (CNPF, 2023) : 9 énoncés
  ([5D_N21_RELEVES_GUIDE_HABITATS_CENTRE_2026-12-11.md](5D_N21_RELEVES_GUIDE_HABITATS_CENTRE_2026-12-11.md)) ;
  `run-5da.sh` contrôle aussi les inventaires `fr-cnpf-pub-*` ; UNREVIEWED, activation NONE ; B01–B07 PASS et
  auto-contrôle complet (local, PAS Docker).
- 5D-N22 (2026-12-11) : relevés des repères du traitement irrégulier dans Forêt-entreprise n°189 (2009) et n°195
  (2010, chênaies bourguignonnes) : 17 énoncés
  ([5D_N22_RELEVES_FORET_ENTREPRISE_TRAITEMENT_IRREGULIER_2026-12-11.md](5D_N22_RELEVES_FORET_ENTREPRISE_TRAITEMENT_IRREGULIER_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N23 (2026-12-11) : relevés du guide de la méthode ARCHI (vitalité des arbres) et de la méthode boisement du
  Label bas-carbone (2025) : 10 énoncés
  ([5D_N23_RELEVES_ARCHI_LABEL_BAS_CARBONE_2026-12-11.md](5D_N23_RELEVES_ARCHI_LABEL_BAS_CARBONE_2026-12-11.md)) ;
  UNREVIEWED, activation NONE ; B01–B07 PASS et auto-contrôles complets (local, PAS Docker).
- 5D-N24 (2026-12-11) : synthèse de lecture des divergences ouvertes entre sources (seuil des très gros bois, seuil
  du PSG, capital du douglas irrégulier, capital des chênaies irrégulières et taillis, pluviométrie du douglas)
  ([5D_N24_SYNTHESE_DIVERGENCES_OUVERTES_2026-12-11.md](5D_N24_SYNTHESE_DIVERGENCES_OUVERTES_2026-12-11.md)) ;
  rien n'est tranché ni activé ; aucun relevé ajouté.
- 5D-N1c (2026-12-11) : recherches complémentaires hors Bourgogne-Franche-Comté, 4 lots verrouillés (synthèse AFI
  2020 et article Forêt.Nature, guides INRAE de reconstitution après tempête, fiche CRPF des traitements sylvicoles,
  douglas en Bretagne 2019 ; 6 fichiers, 17 citations)
  ([5D_N1C_RECHERCHES_COMPLEMENTAIRES_2026-12-11.md](5D_N1C_RECHERCHES_COMPLEMENTAIRES_2026-12-11.md)) ; lint 0 erreur
  (local, PAS Docker) ; aucune règle ni seuil.
- 5D-N25 (2026-12-11) : 5 relevés des documents de 5D-N1c, 29 énoncés (réseau AFI 2020, Forêt.Nature 156, fiche CRPF
  des traitements 2013, douglas en Bretagne 2019, reconstitution INRAE 2021)
  ([5D_N25_RELEVES_HORS_BFC_AFI_INRAE_DOUGLAS_2026-12-11.md](5D_N25_RELEVES_HORS_BFC_AFI_INRAE_DOUGLAS_2026-12-11.md)) ;
  35 PASS, 18/18 × 5 (local, PAS Docker) ; UNREVIEWED, aucune valeur activée.
- 5D-N1d (2026-12-11) : 3 lots sur les matériels forestiers de reproduction (arrêté régional BFC du 6 juillet 2026,
  instructions DGPE 2025-782 et 2026-462, 8 fiches ministérielles de conseils et 2 documents d'accompagnement ;
  13 fichiers, 35 citations) ([5D_N1D_MATERIELS_FORESTIERS_REPRODUCTION_2026-12-11.md](5D_N1D_MATERIELS_FORESTIERS_REPRODUCTION_2026-12-11.md)) ;
  lint 0 erreur (local, PAS Docker) ; conditions d'aide citées, rien d'activé.
- 5D-N26 (2026-12-11) : 6 relevés des documents de 5D-N1d, 21 énoncés (arrêté régional BFC du 6 juillet 2026 sur les
  plants aidés : densités minimales ; autécologie des fiches ministérielles chênes sessile, pédonculé, pubescent, hêtre,
  douglas) ([5D_N26_RELEVES_MFR_ARRETE_BFC_FICHES_2026-12-11.md](5D_N26_RELEVES_MFR_ARRETE_BFC_FICHES_2026-12-11.md)) ;
  42 PASS, 18/18 × 6 (local, PAS Docker) ; conditions d'aide citées, rien d'activé.
- 5D-N27 (2026-12-11) : lot du guide national « Réussir la plantation forestière » (2014) et de la fiche MFR du
  bouleau pubescent, relevé de 7 énoncés ([5D_N27_GUIDE_REUSSIR_PLANTATION_2026-12-11.md](5D_N27_GUIDE_REUSSIR_PLANTATION_2026-12-11.md)) ;
  lint 0 erreur, 7 PASS, 18/18 (local, PAS Docker) ; rien d'activé.
- 5D-N28 (2026-12-11) : habitats forestiers de Bourgogne pour le volet flore : 2 lots (5 rapports du CBNBP dont la
  hêtraie xérophile à houx sur éboulis de la Côte dijonnaise et les buxaies 5110, listes ZNIEFF BFC 2024 ; 6 fichiers,
  23 citations) et 2 relevés (8 énoncés) ([5D_N28_HABITATS_FORESTIERS_BOURGOGNE_CBNBP_2026-12-11.md](5D_N28_HABITATS_FORESTIERS_BOURGOGNE_CBNBP_2026-12-11.md)) ;
  lint 0 erreur, 14 PASS, 18/18 × 2 (local, PAS Docker) ; module flore toujours incomplet.
- 5D-N29 (2026-12-11) : protocoles publics d'inventaire et de suivi (PSDRF 2012, naturalité 2014, guide habitats
  CBNFC 2008) : 1 lot (3 fichiers, 8 citations) et 2 relevés (12 énoncés)
  ([5D_N29_PROTOCOLES_INVENTAIRE_SUIVI_2026-12-11.md](5D_N29_PROTOCOLES_INVENTAIRE_SUIVI_2026-12-11.md)) ; lint 0 erreur,
  14 PASS, 18/18 × 2 (local, PAS Docker) ; rien d'activé.
- 5D-N25 correctif (2026-12-11) : contrôle des relevés par l'assistant dans le conteneur `runner` (pas une validation
  Docker de l'utilisateur) : run 4, 84 inventaires sans FAIL ; run 5, 93 inventaires dont 1 FAIL (B05, extrait AFI-03
  avec ligatures typographiques) ; AFI-03 scindé (AFI-09), 7/7 PASS et 18/18 après correctif
  ([evidence/local-5d-conteneur-2026-12-11/LISEZMOI.md](evidence/local-5d-conteneur-2026-12-11/LISEZMOI.md)).
- 5D-N30 (2026-12-11) : SER Morvan et Autunois et santé des forêts BFC : 3 lots (étude DRAAF après scolytes, charte
  forestière du Morvan 2022-2028, 4 publications du DSF ; 7 fichiers, 15 citations) et 1 relevé (4 énoncés)
  ([5D_N30_MORVAN_AUTUNOIS_SANTE_FORETS_2026-12-11.md](5D_N30_MORVAN_AUTUNOIS_SANTE_FORETS_2026-12-11.md)) ; lint 0
  erreur ; relevé 7/7 et 18/18 au vrai outil dans le conteneur (contrôle de l'assistant, PAS une validation Docker).
- 5D-N31 (2026-12-11) : repères Saône-et-Loire (DDAF 2008) et carte DRAAF BFC des sylvoécorégions et régions
  forestières (2017) : 1 lot (2 fichiers, 6 citations), 1 relevé (3 énoncés)
  ([5D_N31_REPERES_SAONE_ET_LOIRE_SER_2026-12-11.md](5D_N31_REPERES_SAONE_ET_LOIRE_SER_2026-12-11.md)) ; rattachement
  des Combes non tranché ; relevé 7/7 et 18/18 au vrai outil dans le conteneur (contrôle de l'assistant, PAS Docker).
- 5D-N32 (2026-12-11) : panoramas forestiers Saône-et-Loire (DDT 2014, 2023) et BFC (DRAAF 2017) : 1 lot (3 fichiers,
  8 citations), 2 relevés (8 énoncés)
  ([5D_N32_PANORAMAS_FORESTIERS_71_BFC_2026-12-11.md](5D_N32_PANORAMAS_FORESTIERS_71_BFC_2026-12-11.md)) ; relevés
  7/7 et 18/18 au vrai outil dans le conteneur (contrôle de l'assistant, PAS une validation Docker).
- 5D-N33 (2026-12-11) : flore, liste rouge régionale de la flore vasculaire de Franche-Comté 2014 (CBNFC) : 1 lot
  (1 fichier, 3 citations), aucun relevé, aucun statut activé ; ne vaut pas pour la Bourgogne
  ([5D_N33_FLORE_LISTE_ROUGE_FRANCHE_COMTE_2026-12-11.md](5D_N33_FLORE_LISTE_ROUGE_FRANCHE_COMTE_2026-12-11.md)).
- 5D-N34 (2026-12-11) : méthode du label Bas-Carbone « conversion de taillis en futaie sur souches » (CNPF, v2 du
  27/07/2020) : 1 lot (1 fichier, 3 citations), 1 relevé (6 énoncés, sans coût ni recette)
  ([5D_N34_LBC_CONVERSION_TAILLIS_2026-12-11.md](5D_N34_LBC_CONVERSION_TAILLIS_2026-12-11.md)) ; relevé 7/7 et 18/18
  au vrai outil dans le conteneur (contrôle de l'assistant, PAS une validation Docker).
- 5D-N35 (2026-12-11) : méthode du label Bas-Carbone « reconstitution de peuplements forestiers dégradés » (CNPF, v3
  du 14/02/2025) et décision du 4 septembre 2025 approuvant une nouvelle version (non disponible : question ouverte) :
  2 lots (2 fichiers, 6 citations), 1 relevé (8 énoncés)
  ([5D_N35_LBC_RECONSTITUTION_PEUPLEMENTS_DEGRADES_2026-12-11.md](5D_N35_LBC_RECONSTITUTION_PEUPLEMENTS_DEGRADES_2026-12-11.md)) ;
  relevé 7/7 et 18/18 au vrai outil dans le conteneur (contrôle de l'assistant, PAS une validation Docker).
- 5D-N24 complété (2026-12-11) : classes de diamètre de la méthode Bas-Carbone reconstitution (section 1) et nouvelle
  section 7 « âge de la coupe rase du taillis simple » (7 énoncés de 6 sources, rien de retenu).
- 5D-N36 (2026-12-11) : méthodes d'inventaire (Forêt.Nature n° 144 2017 ; fiche « Qu'est-ce que la surface
  terrière ? ») : 1 lot (2 fichiers, 4 citations), 1 relevé (5 énoncés ; formule citée, non implémentée)
  ([5D_N36_METHODES_INVENTAIRE_2026-12-11.md](5D_N36_METHODES_INVENTAIRE_2026-12-11.md)) ; relevé 7/7 et 18/18 au
  vrai outil dans le conteneur (contrôle de l'assistant, PAS une validation Docker).
- 5D-N37 (2026-12-11) : prospective de la filière forêt-bois BFC 2040 (rapport final, février 2026, pour la DRAAF) :
  1 lot (1 fichier, 4 citations), 1 relevé (3 énoncés : boisement, douglas et chênaies, prélèvement dans le Morvan)
  ([5D_N37_PROSPECTIVE_FILIERE_BFC_2040_2026-12-11.md](5D_N37_PROSPECTIVE_FILIERE_BFC_2040_2026-12-11.md)) ; relevé
  7/7 et 18/18 au vrai outil dans le conteneur (contrôle de l'assistant, PAS une validation Docker).
- 5D-N38 (2026-12-11) : cadre type national du PSG (circulaire C2012-3076), instruction 2020-567 (garantie de gestion
  durable), synthèses des consultations du SRGS de BFC : 2 lots (4 fichiers, 9 citations), 3 relevés (7 énoncés)
  ([5D_N38_TEXTES_PSG_SRGS_2026-12-11.md](5D_N38_TEXTES_PSG_SRGS_2026-12-11.md)) ; relevés 7/7 et 18/18 au vrai outil
  dans le conteneur après retrait d'un extrait de tableau (contrôle de l'assistant, PAS une validation Docker).
- 5D-N39 (2026-12-11) : instructions DGPE 2015-450 (instruction des PSG) et 2017-69 (autorisations de coupe sans
  document de gestion durable) : 1 lot (2 fichiers, 4 citations), 2 relevés (7 énoncés)
  ([5D_N39_INSTRUCTIONS_PSG_COUPES_2026-12-11.md](5D_N39_INSTRUCTIONS_PSG_COUPES_2026-12-11.md)) ; citations au vrai
  prepare et relevés 7/7 et 18/18 dans le conteneur (contrôles de l'assistant, PAS une validation Docker).
- 5D-N40 (2026-12-11) : loi 2023-580 (article 30, seuil du PSG de 25 à 20) et décret 2023-1281 : 1 lot (2 fichiers,
  6 citations), 1 relevé (2 énoncés) ([5D_N40_LOI_2023_580_SEUIL_PSG_2026-12-11.md](5D_N40_LOI_2023_580_SEUIL_PSG_2026-12-11.md)) ;
  ligne ajoutée à la divergence n° 2 de la synthèse 5D-N24, rien de tranché ; citations au vrai prepare et relevé 7/7
  et 18/18 dans le conteneur (contrôles de l'assistant, PAS une validation Docker).
- 5D-N41 (2026-12-11) : PSG concerté (instruction DGPE 2016-492) ; diaporama CNPF BFC sur le bois mort et la libre
  évolution dans les documents de gestion : 2 lots (2 fichiers, 6 citations), 1 relevé (3 énoncés)
  ([5D_N41_PSG_CONCERTE_BOIS_MORT_DGD_2026-12-11.md](5D_N41_PSG_CONCERTE_BOIS_MORT_DGD_2026-12-11.md)) ; citations au
  vrai prepare et relevé 7/7 et 18/18 dans le conteneur (contrôles de l'assistant, PAS une validation Docker).
- 5D-N42 (2026-12-11) : « Les écosystèmes remarquables associés à la forêt » (CRPF de Bourgogne, 2006) pour le module
  flore (très incomplet) : 1 lot (1 fichier, 4 citations), sans relevé
  ([5D_N42_ECOSYSTEMES_REMARQUABLES_FLORE_2026-12-11.md](5D_N42_ECOSYSTEMES_REMARQUABLES_FLORE_2026-12-11.md)) ;
  citations au vrai prepare dans le conteneur (contrôle de l'assistant, PAS une validation Docker).
- 5D-N43 (2026-12-11) : « Dire de l'État » forêt-bois BFC (DRAAF, novembre 2025) : 1 lot (1 fichier, 4 citations),
  1 relevé (4 énoncés) ([5D_N43_DIRE_ETAT_FORET_BOIS_BFC_2026-12-11.md](5D_N43_DIRE_ETAT_FORET_BOIS_BFC_2026-12-11.md)) ;
  ligne ajoutée à la divergence n° 2 de la synthèse 5D-N24, rien de tranché ; citations au vrai prepare et relevé 7/7
  et 18/18 dans le conteneur (contrôles de l'assistant, PAS une validation Docker).
- 5D-N44 (2026-12-11) : méthode DEPERIS du DSF (note de service 2018-433, présentation 2018, fiche hêtre, mémento
  2025) : 1 lot (4 fichiers, 11 citations), 3 relevés (7 énoncés)
  ([5D_N44_DEPERIS_ETAT_SANITAIRE_2026-12-11.md](5D_N44_DEPERIS_ETAT_SANITAIRE_2026-12-11.md)) ; section 8 ajoutée à la
  synthèse 5D-N24, rien de tranché ; citations au vrai prepare (après correction d'une citation) et relevés 7/7 et
  18/18 dans le conteneur (contrôles de l'assistant, PAS une validation Docker).
- 5D-N45 (2026-12-11) : guide de gestion des crises sanitaires en forêt (RMT AFORCE, 2e édition 2020) : 1 lot
  (1 fichier, 4 citations), 1 relevé (6 énoncés) ([5D_N45_GUIDE_CRISES_SANITAIRES_2026-12-11.md](5D_N45_GUIDE_CRISES_SANITAIRES_2026-12-11.md)) ;
  citations au vrai prepare (après correction d'une citation) et relevé 7/7 et 18/18 dans le conteneur (contrôles de
  l'assistant, PAS une validation Docker).
- 5D (2026-12-11, vers 8 h 45 Paris) : citations de tous les lots de `run-5da.sh` passées au vrai `corpus_lot.py
  prepare` dans le conteneur : 2 citations corrigées (efg-essentiel-demarche-c2, ddt71-foret-multiples-enjeux-2023-c2),
  puis 232 lots, 637 citations, rc=0 ([evidence/local-5d-conteneur-2026-12-11/LISEZMOI.md](evidence/local-5d-conteneur-2026-12-11/LISEZMOI.md)) ;
  contrôle de l'assistant, PAS une validation Docker.
- N1-Q4 (2026-12-11, 9 h 03 Paris) : sur décision de l'utilisateur, exception nominative épinglée
  `0045_species_combes_additions.sql` (SHA-256 e25fd2fb…) ajoutée au garde-fou 5C (`tooling/corpus/rules_5c.py`) ; dans
  le conteneur : aucune violation du périmètre, auto-contrôles T1 25/25, T2a 19/19, T2b 16/16, T2c 30/30
  ([evidence/local-5d-n1q4-2026-12-11/controles.txt](evidence/local-5d-n1q4-2026-12-11/controles.txt)) ; contrôle de
  l'assistant, PAS une validation Docker ; `run-5c` et `run-5da` à relancer par l'utilisateur.
- run-5c (2026-12-11) : Docker de l'utilisateur après l'exception 0045 : FAIL au seul C03 dans les 4 lots, la décision
  DC3-01 de la chaîne Combes étant comptée comme règle active ([evidence/docker-5c-2026-12-11-c03-fail/MANIFEST.md](evidence/docker-5c-2026-12-11-c03-fail/MANIFEST.md)) ;
  C03 corrigé (décisions du gestionnaire exclues, listées en C03b INFO) ; run-5c de l'assistant dans le conteneur :
  PASS 38/38, 44/44, 44/44, 52/52, empreintes 12/12 ([evidence/local-5c-c03-2026-12-11/LISEZMOI.md](evidence/local-5c-c03-2026-12-11/LISEZMOI.md)) ;
  PAS une validation Docker de l'utilisateur, à relancer par lui.
- run-5c (2026-12-11, vers 9 h 50 Paris) : **Docker de l'utilisateur PASS** — T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52,
  INFO 1 par lot (C03b), empreintes figées 12/12 ([evidence/docker-5c-2026-12-11-pass/MANIFEST.md](evidence/docker-5c-2026-12-11-pass/MANIFEST.md)).
  VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER ; `run-5da` (relevés et lots de la nuit) reste à lancer.
- run-5da (2026-12-11) : Docker de l'utilisateur FAIL au chargement (16 `document_code` hors motif, lots N38–N45)
  ([evidence/docker-5da-2026-12-11-doccode-fail/MANIFEST.md](evidence/docker-5da-2026-12-11-doccode-fail/MANIFEST.md)) ;
  codes corrigés, lint renforcé, A10 corrigé (décision DC3-01 exclue, A10b INFO) ; run-5da de l'assistant dans le
  conteneur : PASS ([evidence/local-5da-doccode-2026-12-11/LISEZMOI.md](evidence/local-5da-doccode-2026-12-11/LISEZMOI.md)) ;
  PAS une validation Docker de l'utilisateur, à relancer par lui.
- run-5da (2026-12-11, vers 11 h 16 Paris) : **Docker de l'utilisateur PASS** — run-5c PASS, contrôles 5D-A1 10/10
  (INFO 1), tous les inventaires et auto-contrôles PASS, empreintes figées 12/12 après chargement
  ([evidence/docker-5da-2026-12-11-pass/MANIFEST.md](evidence/docker-5da-2026-12-11-pass/MANIFEST.md)).
  VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (chargement et traçabilité) ; aucun énoncé relevé n'est validé
  sur le fond : tous restent non relus, aucune règle créée.
- PSG-G12 (2026-12-11) : **cadrage proposé, en attente de l'accord de Loumaye** — visite de terrain par unité (fiche
  imprimable, feuilles « Flore » et « Sol », rubrique 2.4 remplie depuis les saisies, 5.5 inchangée, vérification du
  relevé du guide du Morvan) ; aucune implémentation ([PSG_G12_CADRAGE_VISITE_TERRAIN.md](PSG_G12_CADRAGE_VISITE_TERRAIN.md)).
- PSG-G12 (2026-12-11, accord de Loumaye à 12 h 12) : **réalisé, local, PAS Docker** — fiche de terrain imprimable
  (`terrain.py`, une page par unité de gestion, sol à la tarière, espèces à cocher sourcées), feuilles « Flore », « Sol »
  et « Vérification guide » dans la fiche de saisie et les écrans G9, rubrique 2.4 remplie seulement depuis des relevés
  (mention hivernale), sondages en 2.3, observations rappelées en 5.5 sans aucune déduction de station ; relevé du guide
  « vérifié » seulement sur coche du rédacteur ; Combes : fiche v16, brouillon v16 (21 / 4 / 2, inchangé tant que la
  visite n'est pas faite) et fiche de terrain hors git ; 72/72 tests en local ([PSG_G12_VISITE_TERRAIN.md](PSG_G12_VISITE_TERRAIN.md),
  [evidence/local-psg-g12-2026-12-11/](evidence/local-psg-g12-2026-12-11/README.md)). Module flore toujours très loin
  d'être terminé.
- PSG-G12, complément (2026-12-11, après-midi) : **réalisé, local, PAS Docker** — saisie des relevés papier de Loumaye
  du 30/03/2024 (placettes 7, 9 et 17, transcription par lecture IA des photos, **non vérifiée**) ; une observation peut
  porter une unité incertaine « 1-T3 ou 2-T3 » (Loumaye ne sait plus laquelle) : gardée telle quelle, comptée pour aucune
  unité, signalée dans le brouillon ; placette 7 rattachée à 1-T11 par déduction de l'assistant, non confirmée ; fiche
  « parcelle 2 » non saisie (unité et date inconnues) ; Combes : fiches v17-v18, brouillon v18 (21 / 5 / 1 : 2.4 passe
  de « à compléter » à « partiel ») ; 73/73 tests en local ([PSG_G12_VISITE_TERRAIN.md](PSG_G12_VISITE_TERRAIN.md) § 7,
  [evidence/local-psg-g12-releves-2026-12-11/](evidence/local-psg-g12-releves-2026-12-11/README.md)). Module flore
  toujours très loin d'être terminé.
- PSG-G13 (2026-12-11, vers 14 h) : **cadrage proposé et accepté par la règle permanente de Loumaye** (« prends toujours
  les meilleures décisions et prends-les tout seul », 2026-12-10) — pré-diagnostic des stations à distance
  ([PSG_G13_CADRAGE_PREDIAGNOSTIC_STATIONS.md](PSG_G13_CADRAGE_PREDIAGNOSTIC_STATIONS.md)).
- PSG-G13 (2026-12-11, après-midi) : **réalisé, local, PAS Docker** — `prediag.py` (faits par unité : relief, roche-mère,
  hauteur LiDAR, relevés ; contrôle des propositions de l'assistant ; document Word) et `terrain.py --prediag` ; une
  unité du guide n'est écartée que par un critère chiffré de la clé (liste fermée, page citée, incertitude de lecture),
  revérifié dans les faits ; une donnée incertaine n'écarte rien. Combes : unités 5 et 6 écartées partout (sous 500 m),
  12 pour 1-T11 (placette 7) ; unités plus probables proposées par **lecture IA, non vérifiée** ; aucune station
  attribuée, 5.5 reste « à compléter », brouillon v18 inchangé ; fiche de terrain v2 (29 pages, contrôlée dans Word) et
  pré-diagnostic hors git ; 78/78 tests en local ([PSG_G13_CADRAGE_PREDIAGNOSTIC_STATIONS.md](PSG_G13_CADRAGE_PREDIAGNOSTIC_STATIONS.md) § 6,
  [evidence/local-psg-g13-2026-12-11/](evidence/local-psg-g13-2026-12-11/README.md)). Guide hors aire de validité
  (DC3-01) ; module flore toujours très loin d'être terminé.
- PSG-G14 (2026-12-11, vers 15 h) : **cadrage proposé et accepté par la règle permanente de Loumaye** — types de
  peuplement dans la nomenclature du formulaire, rubrique 4.4 ([PSG_G14_CADRAGE_NOMENCLATURE_4_4.md](PSG_G14_CADRAGE_NOMENCLATURE_4_4.md)).
- PSG-G14 (2026-12-11, après-midi) : **réalisé, local, PAS Docker** — `nomenclature.py` et option `--nomenclature` du
  générateur (`psg-g14@1`) : tableau de la page 10 du formulaire dans la rubrique 4.4, contrôlé (liste fermée, cohérence
  avec la classe SRGS déclarée, exploitabilité du taillis, classe de hauteur lue sur le LiDAR) ; Combes : classement des
  27 unités proposé par **lecture IA, non validé par Loumaye**, brouillon v19 (21 / 5 / 1, 4.4 reste partielle avec la
  question « valider le classement proposé ») ; 82/82 tests en local
  ([PSG_G14_CADRAGE_NOMENCLATURE_4_4.md](PSG_G14_CADRAGE_NOMENCLATURE_4_4.md) § 6,
  [evidence/local-psg-g14-2026-12-11/](evidence/local-psg-g14-2026-12-11/README.md)).
- PSG-G14, Combes (2026-12-11, 16 h 09) : **classement 4.4 validé par Loumaye** après deux choix de sa part (futaies adultes
  de chêne sur taillis en « peuplement en conversion vers la futaie irrégulière », 3-T6 laissée en futaie résineuse
  régulière) ; brouillon v22 hors git (22 / 4 / 1, 4.4 remplie), local, PAS Docker ([evidence/local-psg-g14-2026-12-11/combes-v22-validation.txt](evidence/local-psg-g14-2026-12-11/combes-v22-validation.txt)).
- PSG-G15 (2026-12-11, fin d'après-midi) : **cadrage proposé et accepté par la règle permanente de Loumaye, réalisé, local,
  PAS Docker** — `tableaux_cnpf.py` (`psg-g15@1`) remplit une copie du classeur officiel des tableaux du formulaire CNPF
  2026 (pages 10, tableaux de coupes et travaux avec feuilles de suite, page 17, annexe 1, feuille « À lire ») ; unités
  imposées par le modèle (ares, centiares) ; total du second bloc de l'annexe 1(2) corrigé ; 88/88 tests en local.
  Combes : répartition des coupes et travaux dans les colonnes **proposée par lecture IA, non validée par Loumaye** ;
  classeur v1 hors git (pages 10 = 25,81 ha ; coupes 64,12 ha et travaux 92,96 ha rapprochés du programme, dont
  25,60 ha de visites en observation) ; brouillon Word inchangé
  ([PSG_G15_CADRAGE_TABLEAUX_CNPF.md](PSG_G15_CADRAGE_TABLEAUX_CNPF.md) § 6,
  [evidence/local-psg-g15-2026-12-11/](evidence/local-psg-g15-2026-12-11/README.md)).
- PSG-G15, Combes (2026-12-11, 16 h 54) : **répartition des coupes et travaux validée par Loumaye** après lecture du
  classeur v1 ; il confirme qu'aucune obligation de débroussaillement ne s'applique (fiche v20 : OLD « non » sur les 51
  coupes) ; OLD rattachées aux seules coupes dans l'outil (88/88) ; classeur v2 et brouillon v23 (22 / 4 / 1) hors git,
  local, PAS Docker ([evidence/local-psg-g15-2026-12-11/combes-v2-validation.txt](evidence/local-psg-g15-2026-12-11/combes-v2-validation.txt)).
- PSG-G16 (2026-12-11, vers 17 h) : **cadrage proposé (interface : tableau de bord, rubriques, documents dans le serveur local
  du lot G9), maquettes montrées à Loumaye, AUCUN CODE** ; réalisation après son retour sur les maquettes
  ([PSG_G16_CADRAGE_INTERFACE.md](PSG_G16_CADRAGE_INTERFACE.md)).
- PSG-G16 (2026-12-11, soirée) : **réalisé après l'accord de Loumaye sur les maquettes refaites (« oui vasy »)** : tableau de
  bord, rubriques (réponses et stations), documents (brouillon, tableaux du CNPF, fiche de terrain, jamais écrasés) dans le
  serveur local ; tests `tooling/psg` 94/94 ; documents produits depuis l'écran identiques octet pour octet au brouillon
  v23 et au classeur v2 ; local, PAS Docker ([PSG_G16_CADRAGE_INTERFACE.md](PSG_G16_CADRAGE_INTERFACE.md) § 6,
  [evidence/local-psg-g16-2026-12-11/](evidence/local-psg-g16-2026-12-11/README.md)).
- PSG-G17 (2026-12-11, soirée) : **écran « Peuplements » réalisé après l'accord de Loumaye sur la maquette (« c'est top pour
  la partie peuplment tu peux mettre sur l'appli »)** : description de chaque type pour la rubrique 4.3 (strate choisie,
  mesures et hauteurs LiDAR en lecture seule, dix cases en texte libre avec leur source), feuille facultative
  « Peuplements » de la fiche, tableau imprimé en 4.3 du brouillon ; sans cette feuille, brouillon v23 identique octet pour
  octet ; tests `tooling/psg` 95/95 ; local, PAS Docker ([PSG_G17_ECRAN_PEUPLEMENTS.md](PSG_G17_ECRAN_PEUPLEMENTS.md),
  [evidence/local-psg-g17-2026-12-11/](evidence/local-psg-g17-2026-12-11/README.md)).
- PSG-G18 (2026-12-11, soirée) : **écran « Relevé de terrain » réalisé après l'accord de Loumaye (« vasy chaud on fais
  ça »)** : par unité, liste à cocher (groupes de l'Autunois, végétation concurrente de l'ancien PSG) et recherche dans une
  liste de référence de 859 espèces (noms lus dans la Flore forestière française par l'assistant, non vérifiés, restés
  dans data/ hors Git) ; colonne « Nom latin » de la feuille Flore, repris entre crochets en 2.4 ; sans nom latin,
  brouillon v23 identique octet pour octet ; tests `tooling/psg` 103/103 ; local, PAS Docker ; module flore toujours non
  terminé ([PSG_G18_RELEVE_DE_TERRAIN.md](PSG_G18_RELEVE_DE_TERRAIN.md),
  [evidence/local-psg-g18-2026-12-11/](evidence/local-psg-g18-2026-12-11/README.md)).
- PSG-G18b (2026-12-11, soirée) : **indications écologiques dans le « Relevé de terrain »** (demande de Loumaye :
  « relève de nouvelles infos sur les pages afin d'aider pour les acidités ») : écogrammes et extraits « Données
  autécologiques » lus par l'assistant pour 291 fiches hors herbacées (data/, hors Git, lecture IA non vérifiée), joints
  à la seconde passe des herbacées ; mini-écogramme par espèce notée et superposition par unité, sans diagnostic ;
  contrôle de cohérence de lecture (11 fiches à relire) ; tests `tooling/psg` 104/104 ; local, PAS Docker ; module flore
  toujours non terminé ([PSG_G18B_ECOLOGIE_FLORE.md](PSG_G18B_ECOLOGIE_FLORE.md),
  [evidence/local-psg-g18b-2026-12-11/](evidence/local-psg-g18b-2026-12-11/README.md)).
- PSG-G19 (2026-12-11, soirée) : **aide au choix de la station dans le « Relevé de terrain »**, maquette acceptée par
  Loumaye (« vasy ») : espèces notées rapprochées des 11 groupes indicateurs de l'Autunois et des questions de la clé
  (pré-diagnostic G13), unités probables rappelées, choix de la station dans le même champ que la 5.5 ; aucune station
  proposée par l'application, aucun seuil ; tests `tooling/psg` 104/104 ; local, PAS Docker
  ([PSG_G19_AIDE_CHOIX_STATION.md](PSG_G19_AIDE_CHOIX_STATION.md),
  [evidence/local-psg-g19-2026-12-11/](evidence/local-psg-g19-2026-12-11/README.md)).
- PSG-G20 (2026-12-11, soirée) : **propositions de description des types de peuplement d'après l'ancien PSG** (accord
  de Loumaye, « vasy ») : 45 cases pour T3 à T13 lues par l'assistant (data/, hors Git, non vérifiées), affichées sous
  les cases de l'écran Peuplements et reprises seulement au clic, source « ancien PSG » ; tests `tooling/psg` 105/105 ;
  local, PAS Docker ([PSG_G20_PROPOSITIONS_PEUPLEMENTS.md](PSG_G20_PROPOSITIONS_PEUPLEMENTS.md),
  [evidence/local-psg-g20-2026-12-11/](evidence/local-psg-g20-2026-12-11/README.md)).
- PSG-G21 (2026-12-11, soirée) : **fiche de terrain complétée** (demande de Loumaye, maquette montrée) : une page par
  type de peuplement (cases de la rubrique 4.3, rappel de la fiche de saisie avec sources, mesures d'inventaire et LiDAR)
  et fiches de placette d'inventaire vierges sur la méthode de 2024 (classes de 5 cm, ovale selon la pente) ; hauteurs
  notées mais non calculées ; tests `tooling/psg` 107/107 ; local, PAS Docker
  ([PSG_G21_FICHES_PEUPLEMENT_INVENTAIRE.md](PSG_G21_FICHES_PEUPLEMENT_INVENTAIRE.md),
  [evidence/local-psg-g21-2026-12-11/](evidence/local-psg-g21-2026-12-11/README.md)).
- PSG-G22 (2026-12-11, soirée) : **vérification du relevé du guide depuis la rubrique 5.5** (accord de Loumaye,
  « vasy ») : une fiche par unité stationnelle attribuée, « Conforme au guide » ou « À corriger » ; seules les unités
  attribuées sont à vérifier ; empreinte du relevé désormais calculée par l'appli ; tests `tooling/psg` 108/108 ; local,
  PAS Docker ([PSG_G22_VERIFICATION_GUIDE.md](PSG_G22_VERIFICATION_GUIDE.md),
  [evidence/local-psg-g22-2026-12-11/](evidence/local-psg-g22-2026-12-11/README.md)).
- PSG-G23 (2026-12-11, soirée) : **contrôles de cohérence** (accord de Loumaye, « vasy » sur la maquette) : essences
  des travaux contre le tableau du guide pour la station attribuée, objectif contre programme, densités écrites en 4.3
  contre l'inventaire ; les deux valeurs montrées, aucun seuil, rien de corrigé ; carte du tableau de bord et encadré du
  brouillon après la 5.5 ; tests `tooling/psg` 123/123 ; local, PAS Docker
  ([PSG_G23_CONTROLES_COHERENCE.md](PSG_G23_CONTROLES_COHERENCE.md),
  [evidence/local-psg-g23-2026-12-11/](evidence/local-psg-g23-2026-12-11/README.md)).
- PSG-G24 (2026-12-11, soirée) : **page d'accueil** (maquette retenue par Loumaye, « on va faire ça ») : style clair,
  quatre boutons à venir (nouveau PSG, en transition, en application, RTG / CBPS), PSG en rédaction et « À faire » tirés du
  tableau de bord, barre en bas sur téléphone ; l'appli s'ouvre sur l'accueil ; tests `tooling/psg` 123/123 ; local, PAS
  Docker ([PSG_G24_PAGE_ACCUEIL.md](PSG_G24_PAGE_ACCUEIL.md),
  [evidence/local-psg-g24-2026-12-11/](evidence/local-psg-g24-2026-12-11/README.md)).
- PSG-G25 (2026-12-11, nuit) : **écran Carte** (maquette retenue par Loumaye, « vasy ») : contours des 27 unités lus
  dans le GeoJSON Lambert-93 de la carte du propriétaire (clé `carte` de la configuration, facultative), couleurs par
  peuplements, stations saisies ou programme saisi, fiche de l'unité (inventaire du type, hauteur LiDAR, contrôles à
  relire, coupes et travaux, terrain), zoom et déplacement, version téléphone ; contour absent ou fichier en degrés :
  signalé, rien d'inventé ; tests `tooling/psg` 125/125 ; local, PAS Docker
  ([PSG_G25_ECRAN_CARTE.md](PSG_G25_ECRAN_CARTE.md),
  [evidence/local-psg-g25-2026-12-11/](evidence/local-psg-g25-2026-12-11/README.md)).
- PSG-G26 (2026-12-11, nuit) : **fonds de carte et accueil dans le cadre de la carte** (demande de Loumaye) : sept fonds
  IGN de la Géoplateforme demandés en Lambert-93 (photo aérienne, infrarouge, Plan IGN, relief et hauteur des arbres
  LiDAR HD, cadastre, état-major 1820-1866), calés sur les contours sans conversion, téléchargés une fois puis gardés sur
  le PC ; couleur « Contours » ; accueil avec la bande verte, la colonne d'icônes, la recherche d'unité et un aperçu de
  la carte ; tests `tooling/psg` 128/128 ; local, PAS Docker ([PSG_G26_FONDS_ET_ACCUEIL.md](PSG_G26_FONDS_ET_ACCUEIL.md),
  [evidence/local-psg-g26-2026-12-11/](evidence/local-psg-g26-2026-12-11/README.md)).
- PSG-G27 (2026-12-11, nuit) : **rédaction dans le style de l'accueil** (demande de Loumaye) : tableau de bord,
  rubriques, peuplements, itinéraires, coupes, travaux, terrain, flore, sol et documents dans le même cadre que
  l'accueil et la carte (bande verte, colonne d'icônes, barre du bas au téléphone), ancien menu sombre remplacé par une
  colonne claire, couleurs de l'accueil (le mode sombre est retiré, comme sur l'accueil) ; aucune fonction de saisie
  changée ; tests `tooling/psg` 128/128 ; local, PAS Docker ([PSG_G27_REDACTION_STYLE_ACCUEIL.md](PSG_G27_REDACTION_STYLE_ACCUEIL.md),
  [evidence/local-psg-g27-2026-12-11/](evidence/local-psg-g27-2026-12-11/README.md)).
- PSG-G28 (2026-12-12, nuit) : **écran Programme et Documents** (maquettes 5, accord de Loumaye « vasy ») :
  calendrier 2026-2045 des coupes (C) et travaux (T) par unité, fiche de la ligne à droite (mêmes lignes que les
  tableaux Coupes et Travaux), case vide pour ajouter, état des contrôles par ligne, liste par année ou par unité au
  téléphone ; Documents : pastille d'état par document et « Ouvrir le dernier » ; tests `tooling/psg` 128/128 ;
  local, PAS Docker ([PSG_G28_PROGRAMME_DOCUMENTS.md](PSG_G28_PROGRAMME_DOCUMENTS.md),
  [evidence/local-psg-g28-2026-12-12/](evidence/local-psg-g28-2026-12-12/README.md)).
- PSG-G29 (2026-12-12, nuit) : **appli terrain sur téléphone, iPhone et Android** (maquette 6, accord de Loumaye) :
  appli web hors connexion sans données propres (carte avec photo aérienne emportée, position GPS en Lambert-93,
  placette en comptage brut, flore, sol, photo) ; côté PC « Préparer le téléphone » et « Importer un relevé »
  (archive, lignes relues avant ajout, aucun calcul) ; tests `tooling/psg` 134/134 ; local, PAS Docker, pas encore
  essayé sur un vrai téléphone ([PSG_G29_APPLI_TERRAIN_TELEPHONE.md](PSG_G29_APPLI_TERRAIN_TELEPHONE.md),
  [evidence/local-psg-g29-2026-12-12/](evidence/local-psg-g29-2026-12-12/README.md)).
- PSG-G30 (2026-12-12, nuit) : **appli terrain, version 2** (« améliore l'appli ») : relevés placés sur la carte et
  ouverts d'un appui, carte sans photo aérienne, centre de placette pris sur place, écran gardé allumé pendant le
  comptage, corrections depuis Relevés, espèces déjà dans la fiche proposées par unité, mise à jour automatique ;
  tests `tooling/psg` 134/134 ; local, PAS Docker ([PSG_G30_APPLI_TERRAIN_V2.md](PSG_G30_APPLI_TERRAIN_V2.md),
  [evidence/local-psg-g30-2026-12-12/](evidence/local-psg-g30-2026-12-12/README.md)).
- PSG-G31 (2026-12-12, nuit) : **appli terrain, version 3 : accueil « Mes forêts »** (maquette 7b, accord de
  Loumaye) : plusieurs forêts sur le téléphone, accueil dans le style de l'appli du PC, petites cartes sur photo
  aérienne, forêt trouvée au GPS, retrait refusé tant que des relevés ne sont pas envoyés, reprise de la version 2 ;
  tests `tooling/psg` 134/134 ; local, PAS Docker ([PSG_G31_APPLI_TERRAIN_ACCUEIL.md](PSG_G31_APPLI_TERRAIN_ACCUEIL.md),
  [evidence/local-psg-g31-2026-12-12/](evidence/local-psg-g31-2026-12-12/README.md)).
- PSG-G32 (2026-12-12, nuit) : **écran « Nouveau PSG » et plusieurs PSG sur le PC** (maquette 8, accord de Loumaye) :
  forêt, parcelles du cadastre IGN par référence ou clic sur la photo aérienne, période et méthode choisies par
  l'utilisateur, préparation automatique (relief, plans, géologie, climat, enjeux, LiDAR, brouillon et fiche vides),
  une seule unité de départ, brouillon possible sans inventaire ; tests `tooling/psg` 145/145 ; local, PAS Docker
  ([PSG_G32_NOUVEAU_PSG.md](PSG_G32_NOUVEAU_PSG.md), [evidence/local-psg-g32-2026-12-12/](evidence/local-psg-g32-2026-12-12/README.md)).
- PSG-G33 (2026-12-12, matin) : **écran « Unités »** pour les forêts créées dans l'appli : limites tracées sur la
  photo aérienne, fusion, types nommés par l'utilisateur, contrôle des surfaces, hauteurs LiDAR par unité, nouvelle
  version de la fiche ; tests `tooling/psg` 148/148 ; local, PAS Docker
  ([PSG_G33_UNITES.md](PSG_G33_UNITES.md), [evidence/local-psg-g33-2026-12-12/](evidence/local-psg-g33-2026-12-12/README.md)).
- PSG-G33b (2026-12-12, matin) : **fond cadastre lent ou absent** (signalé par Loumaye) : tuiles en parallèle,
  délai de 8 s et second essai, message de chargement sur la carte ; tests `tooling/psg` 148/148 ; local, PAS Docker
  ([PSG_G33b_FOND_CADASTRE.md](PSG_G33b_FOND_CADASTRE.md), [evidence/local-psg-g33b-2026-12-12/](evidence/local-psg-g33b-2026-12-12/README.md)).
- PSG-G34 (2026-12-12, matin) : **découper une parcelle, tracer une parcelle à la main** (maquette 9) dans « Nouveau PSG » :
  contour mesuré par le serveur, contour IGN d'origine gardé, mention « dessin de l'utilisateur » ; tests `tooling/psg`
  150/150 ; local, PAS Docker ([PSG_G34_PARCELLES_DESSINEES.md](PSG_G34_PARCELLES_DESSINEES.md),
  [evidence/local-psg-g34-2026-12-12/](evidence/local-psg-g34-2026-12-12/README.md)).
- PSG-G35 (2026-12-12, midi) : **une unité par parcelle** dans l'écran Unités, bouton « Découper en unités » sur
  l'accueil et la carte ; inventaire statistique en attente de l'accord de Loumaye sur la méthode ; tests `tooling/psg`
  150/150 ; local, PAS Docker ([PSG_G35_UNITE_PAR_PARCELLE.md](PSG_G35_UNITE_PAR_PARCELLE.md),
  [evidence/local-psg-g35-2026-12-12/](evidence/local-psg-g35-2026-12-12/README.md)).
- PSG-G36 (2026-12-12, midi) : **plan d'inventaire statistique** (méthode acceptée par Loumaye) : n = (t × CV / E)²
  par strate, CV et précision donnés par l'utilisateur, grille de placettes sur la carte, points sur le téléphone
  (version 4) ; tests `tooling/psg` 156/156 ; local, PAS Docker ([PSG_G36_PLAN_INVENTAIRE.md](PSG_G36_PLAN_INVENTAIRE.md),
  [evidence/local-psg-g36-2026-12-12/](evidence/local-psg-g36-2026-12-12/README.md)).
- PSG-G37 (2026-12-12, après-midi) : **CV mesuré** pour le plan d'inventaire : CV par strate lu dans les valeurs par
  placette du moteur d'inventaire (calcul strict), repris au choix de l'utilisateur, « encore k à faire » ; tests
  `tooling/psg` 159/159 ; local, PAS Docker ([PSG_G37_CV_MESURE.md](PSG_G37_CV_MESURE.md),
  [evidence/local-psg-g37-2026-12-12/](evidence/local-psg-g37-2026-12-12/README.md)).
- PSG-G38 (2026-12-12, après-midi) : plan d'inventaire, **précision sur toute la forêt** par défaut (une grille,
  répartition proportionnelle ; Combes 31 placettes au lieu de 147), mode par strate gardé au choix ; ajout de
  `run-psg` (tests de `tooling/psg` sous Docker, **pas encore lancé**) ; tests 160/160 ; local, PAS Docker
  ([PSG_G38_PRECISION_FORET_DOCKER.md](PSG_G38_PRECISION_FORET_DOCKER.md),
  [evidence/local-psg-g38-2026-12-12/](evidence/local-psg-g38-2026-12-12/README.md)).
- PSG-G39 (2026-12-12, après-midi) : plan d'inventaire, **repères** des bases fournies : CV mesurés des autres forêts
  du PC et 16 énoncés d'échantillonnage du corpus (UNREVIEWED, non activés), cités, jamais appliqués d'office ;
  tests 162/162 ; local, PAS Docker ([PSG_G39_REPERES_INVENTAIRE.md](PSG_G39_REPERES_INVENTAIRE.md),
  [evidence/local-psg-g39-2026-12-12/](evidence/local-psg-g39-2026-12-12/README.md)).
- PSG-G40 (2026-12-12, après-midi) : placettes prévues **faites / à faire** d'après les relevés importés (lien du
  relevé ou GPS dans le cercle), sur le PC et sur le téléphone (version 5) ; tests 163/163 ; local, PAS Docker
  ([PSG_G40_PLACETTES_FAITES.md](PSG_G40_PLACETTES_FAITES.md),
  [evidence/local-psg-g40-2026-12-12/](evidence/local-psg-g40-2026-12-12/README.md)).
- PSG-G41 (2026-12-12, après-midi) : placettes prévues **en lisière** (part du cercle dans l'unité et dans la forêt,
  information seulement), champ « surface conservée » sur le téléphone (version 6) et dans le CSV ; tests 164/164 ;
  local, PAS Docker ([PSG_G41_LISIERE.md](PSG_G41_LISIERE.md),
  [evidence/local-psg-g41-2026-12-12/](evidence/local-psg-g41-2026-12-12/README.md)).
- Docker `run-psg` de l'utilisateur (2026-12-12, 13 h 37 Paris), code cb5e791 (G41) : **PASS**, tests `tooling/psg`
  164/164, aucun sauté ; premier passage Docker de l'appli PSG (lots G1 à G41) ; règles DRAFT non validées pour autant
  ([evidence/docker-psg-2026-12-12/MANIFEST.md](evidence/docker-psg-2026-12-12/MANIFEST.md)).
- PSG-G42 (2026-12-12, après-midi) : plan d'inventaire, **placettes entièrement dans leur unité** (option cochée par
  défaut, demande de Loumaye), jamais de chevauchement, précision obtenue affichée quand la place manque ; tests
  165/165 ; local, PAS Docker ([PSG_G42_PLACETTES_DANS_UNITE.md](PSG_G42_PLACETTES_DANS_UNITE.md),
  [evidence/local-psg-g42-2026-12-12/](evidence/local-psg-g42-2026-12-12/README.md)).
- PSG-G43 (2026-12-12, après-midi) : plan d'inventaire, **rayon réduit en bordure** (cercle raccourci jusqu'au bord
  de l'unité, rayon minimum donné par l'utilisateur, aucune valeur par défaut), surface exacte par placette, rayon et
  longueur à tendre sur le téléphone (v7), colonne « rayon (m) » ; tests 166/166 ; local, PAS Docker
  ([PSG_G43_RAYON_REDUIT.md](PSG_G43_RAYON_REDUIT.md),
  [evidence/local-psg-g43-2026-12-12/](evidence/local-psg-g43-2026-12-12/README.md)).
- PSG-G44 (2026-12-12, après-midi) : téléphone v8, **guidage vers les placettes prévues** (flèche, distance,
  boussole si disponible, « Vous y êtes »), moyenne GPS du centre sur 30 s (sans précision inventée), vibration au
  comptage, fiche placette raccourcie ; tests 166/166 ; local, PAS Docker, pas d'essai en forêt
  ([PSG_G44_TELEPHONE_GUIDAGE.md](PSG_G44_TELEPHONE_GUIDAGE.md),
  [evidence/local-psg-g44-2026-12-12/](evidence/local-psg-g44-2026-12-12/README.md)).
- Vérification complète (2026-12-12, après-midi, code 5d3e7bb) : campagnes Docker run-4d, run-5b, run-5c, run-5da,
  run-psg lancées par Claude sur une copie isolée, toutes PASS (base 2049/2049, Combes 34/34, empreintes 12/12,
  appli 166/166) ; unitaires moteurs 506/506 ; contrôles LOCAUX, PAS une validation Docker de l'utilisateur ;
  correctif écran Unités vide ([evidence/local-verif-complete-docker-2026-12-12/](evidence/local-verif-complete-docker-2026-12-12/README.md)).
- PSG-G45 (2026-12-12, fin d'après-midi) : **échanges téléphone ↔ PC par le Wi-Fi, sans fichier** (relevé envoyé
  au PC, forêt reprise du PC par le service worker), réception locale limitée à deux adresses avec code d'appairage,
  renvois sans doublon (ancienne version gardée) ; téléphone v10 ; tests 175/175 ; local, PAS Docker, pas d'essai sur
  un vrai téléphone ([PSG_G45_ENVOI_WIFI.md](PSG_G45_ENVOI_WIFI.md),
  [evidence/local-psg-g45-2026-12-12/](evidence/local-psg-g45-2026-12-12/README.md)).
- PSG-G46 (2026-12-12, fin d'après-midi) : écran **« Placettes relevées »** sur le PC (liste et détail des comptages
  tels que saisis au téléphone, filtre par unité, aucun calcul) ; tests 176/176 ; local, PAS Docker
  ([PSG_G46_PLACETTES_RELEVEES.md](PSG_G46_PLACETTES_RELEVEES.md),
  [evidence/local-psg-g46-2026-12-12/](evidence/local-psg-g46-2026-12-12/README.md)).
- PSG-G47 (2026-12-12, soir) : inventaire des écrans sans accès ; **relance des étapes de préparation** restées à
  compléter (carte « Données du milieu » du tableau de bord) ; bouton « Placette » de la carte branché ; tests 181/181 ;
  local, PAS Docker ([PSG_G47_ACCES_ECRANS.md](PSG_G47_ACCES_ECRANS.md),
  [evidence/local-psg-g47-2026-12-12/](evidence/local-psg-g47-2026-12-12/README.md)).
- PSG-G48 (2026-12-12, soir) : bouton **« Mettre à jour » du pré-diagnostic des stations** (écran Relevé de terrain,
  lecture IA à relire, nouvelle version sans rien écraser) ; tests 184/184 ; local, PAS Docker
  ([PSG_G48_PREDIAG_BOUTON.md](PSG_G48_PREDIAG_BOUTON.md),
  [evidence/local-psg-g48-2026-12-12/](evidence/local-psg-g48-2026-12-12/README.md)).
- PSG-G49 (2026-12-12, soir) : réponses rédigées dans le PSG (modes automatique, manuel et corrigé, gardés dans la fiche ;
  mise en forme déterministe, rien d'ajouté ni retiré) et rubrique 2.1 rédigée par l'application (annexe 11 du SRGS
  2023, SER lue sur la couche IGN et résumé du SRGS en lecture IA à relire) ; tests 196/196 ; local, PAS Docker
  ([PSG_G49_REDACTION_REPONSES.md](PSG_G49_REDACTION_REPONSES.md),
  [evidence/local-psg-g49-2026-12-12/](evidence/local-psg-g49-2026-12-12/README.md)).
- PSG-G50 (2026-12-12, soir) : correcteur d'orthographe et de grammaire hors ligne (Grammalecte 2.3.0 installé hors
  du dépôt ; corrections proposées à cocher dans l'écran Rubriques) ; tests 201/201 ; local, PAS Docker
  ([PSG_G50_CORRECTEUR.md](PSG_G50_CORRECTEUR.md), [evidence/local-psg-g50-2026-12-12/](evidence/local-psg-g50-2026-12-12/README.md)).
- PSG-G51 (2026-12-12, soir) : l'application rédige les rubriques sans décision (climat, sol, végétation, date, peuplements depuis les placettes du téléphone), propositions à valider ; tests 209/209 ; local, PAS Docker
  ([doc](PSG_G51_REDACTION_AUTOMATIQUE.md), [evidence/local-psg-g51-2026-12-12/](evidence/local-psg-g51-2026-12-12/README.md)).
- PSG-G52 (2026-12-12, soir) : traitements (5.1) et travaux (5.3) rédigés par l'application depuis les itinéraires et les règles SRGS validées ; ajout de toutes les coupes proposées en un clic ; tests 211/211 ; local, PAS Docker
  ([doc](PSG_G52_PROGRAMME_AUTOMATIQUE.md), [evidence/local-psg-g52-2026-12-12/](evidence/local-psg-g52-2026-12-12/README.md)).
- PSG-G53 (2026-12-12, soir) : classement automatique des unités dans la nomenclature du formulaire (4.4), explication de l'écart de surface, carte des peuplements (annexe 3) refaite par l'application ; tests 214/214 ; local, PAS Docker
  ([doc](PSG_G53_SURFACES_CARTE_AUTO.md), [evidence/local-psg-g53-2026-12-12/](evidence/local-psg-g53-2026-12-12/README.md)).
- PSG-G54 (2026-12-12, soir) : canton de chaque commune (1.3) écrit par l'application depuis le Code officiel géographique INSEE 2025 ; tests 215/215 ; local, PAS Docker
  ([doc](PSG_G54_CANTON.md), [evidence/local-psg-g54-2026-12-12/](evidence/local-psg-g54-2026-12-12/README.md)).
- PSG-G55 (2026-12-12, soir) : accès, cours et plans d'eau de l'annexe 3 lus dans la BD TOPO de l'IGN et écrits par l'application ; tests 216/216 ; local, PAS Docker
  ([doc](PSG_G55_ACCES_EAU.md), [evidence/local-psg-g55-2026-12-12/](evidence/local-psg-g55-2026-12-12/README.md)).
- PSG-G56 (2026-12-13, nuit) : SER demandée au service public ser_l93, guide absent dit en 2.1, choix des essences (5.5) proposé sans guide (essences en place) ; tests 217/217 ; local, PAS Docker
  ([doc](PSG_G56_SER_ESSENCES.md), [evidence/local-psg-g56-2026-12-13/](evidence/local-psg-g56-2026-12-13/README.md)).
- PSG-G57 (2026-12-13, nuit) : coupes proposées enregistrées (vérifié), bouton des visites, brouillon allégé, écran « À vous » ; tests 218/218 ; local, PAS Docker
  ([doc](PSG_G57_PROGRAMME_ALLEGEMENT_PROPRIETAIRE.md), [evidence/local-psg-g57-2026-12-13/](evidence/local-psg-g57-2026-12-13/README.md)).
- PSG-G58 (2026-12-13) : observations répétées du programme en notes ; tests 219/219 ; local, PAS Docker
  ([doc](PSG_G58_NOTES_PROGRAMME.md), [evidence/local-psg-g58-2026-12-13/](evidence/local-psg-g58-2026-12-13/README.md)).
- PSG-G59 (2026-12-13) : souhaits du gestionnaire (feuille facultative, utilisés pour rédiger, jamais imprimés) et analyse des peuplements en 5.1 ; tests 221/221 ; local, PAS Docker
  ([doc](PSG_G59_SOUHAITS_GESTIONNAIRE.md), [evidence/local-psg-g59-2026-12-13/](evidence/local-psg-g59-2026-12-13/README.md)).
- PSG-G59b (2026-12-13) : bouton des travaux souhaités aussi sur le calendrier du Programme ; une année écrite dans le travail prime ; local, PAS Docker.
- PSG-G60 (2026-12-13) : coupes et travaux souhaités en lignes structurées, calendrier exact, contrôles SRGS ; tests 224/224 ; local, PAS Docker
  ([doc](PSG_G60_SOUHAITS_EN_LIGNES.md), [evidence/local-psg-g60-2026-12-13/](evidence/local-psg-g60-2026-12-13/README.md)).
- PSG-G61 (2026-12-13) : formulaire guidé des souhaits, cause du contrôle en échec corrigée, « dégagement de plantation » ; tests 224/224 ; local, PAS Docker
  ([doc](PSG_G61_SOUHAITS_FORMULAIRE_GUIDE.md), [evidence/local-psg-g61-2026-12-13/](evidence/local-psg-g61-2026-12-13/README.md)).
- PSG-G62 (2026-12-13) : listes Coupes et Travaux triables (date croissante ou décroissante, unité, nature ; clic sur l’en-tête) et filtrables (unité, nature, années) à l’affichage, sans changer l’ordre de la fiche ; tests de saisie OK ; local, PAS Docker.
- PSG-G63 (2026-12-13) : écrans Coupes et Travaux remis en forme (chiffres clés, barre de tri et filtres, regroupement par année, unité en pastille, nature en gras) ; tests de saisie OK ; local, PAS Docker.
- PSG-G64 (2026-12-13) : panneau des contrôles du SRGS refait en cartes (état global, onglets À traiter / Propositions / Par unité, lignes désignées par unité et année) ; tests de saisie OK ; local, PAS Docker.
- PSG-G65/G66 (2026-12-13) : souhaits et propositions du SRGS (unités aux coupes fixées, renouvellement hors itinéraire), jeton repris après relance, tableaux harmonisés ; 225 tests ; local, PAS Docker.
- PSG-G67 (2026-12-13) : signalement des travaux en double probable (même unité, même année) ; 226 tests ; local, PAS Docker.
- PSG-G68 (2026-12-13) : un seul style pour tous les tableaux de l appli (en-tête, lignes, survol, champs discrets) ; tests de saisie OK ; local, PAS Docker.
- Docker run-psg de l utilisateur (2026-12-13, 16 h 13 Paris), code b6c1659 (G56 à G67) : **PASS**, 226 tests, 2 sautés (Grammalecte absent du conteneur). G68 (style des tableaux, HTML seul) postérieur : local seulement.
- PSG-G69 (2026-12-13) : appli terrain v11, carte de la placette sur la page d inventaire (limites, cercle réel, position, distance à la limite) ; 226 tests ; position simulée sur PC, pas encore essayé sur téléphone ; local, PAS Docker.
- PSG-G70 (2026-12-13) : relevés du téléphone repris seuls par le PC depuis OneDrive\Relevés PSG (appli terrain v12, bouton « Envoyer au PC (OneDrive) ») ; 227 tests ; pas encore essayé avec un vrai iPhone ; local, PAS Docker.
- PSG-G70b (2026-12-13) : un relevé « releve-*.json » posé à la racine du OneDrive est aussi repris (1er essai réel de Loumaye : fichier hors du dossier) ; relevé du 13/12 repris, 6 placettes ; 227 tests ; local, PAS Docker.
- PSG-G71 (2026-12-13) : interface du PC allégée (textes longs repliés, tableaux Flore/Sol/Itinéraires/Placettes au style Coupes et Travaux) ; 227 tests ; local, PAS Docker.
- PSG-G72 (2026-12-13) : Word du PSG lisible (sources en annexe 5, contrôles en notes pour le rédacteur, page de garde, types et règles de culture comme le PSG des Combes) ; 229 tests ; local, PAS Docker.
- PSG-G73 (2026-12-13) : reprise de la liste (Word : département, zonages, 5.1, buts, diamètres, rotation ; relecture de tous les textes ; Peuplements ; téléphone v13) ; 230 tests ; local, PAS Docker.
- PSG-G68 à G73 (2026-12-13) : run-psg Docker de l'utilisateur PASS sur 481701f (230 tests, OK, 2 sautés : Grammalecte absent du conteneur), lancé à 18 h 58 (Paris). Preuves : evidence/docker-psg-2026-12-13b. G68 à G73 VALIDÉS Docker.
- 2026-12-13 — G74 (local, non Docker) : guide de stations du V2 = catalogue de la Plaine de Saône (Bailly, 1995), relevé IA non vérifié hors Git (31 types) ; guide sans liste patrimoniale géré ; texte 5.5 conservé tant qu aucune station n est attribuée. 232 tests locaux OK. Preuves : evidence/local-psg-g74-2026-12-13.
- PSG-G75 (2026-12-13) : flore, groupes d espèces indicatrices du catalogue de la Plaine de Saône (24 groupes, 169 espèces, lecture IA non vérifiée, hors Git) ; liste à cocher et aide au choix de la station suivant le guide de la forêt ; groupes représentés par unité en note du Word (pas un diagnostic) ; 236 tests ; local, PAS Docker.
- PSG-G76 (2026-12-13) : flore, clé des niveaux trophiques du catalogue de la Plaine de Saône (lecture IA non vérifiée, hors Git) dans l aide au choix de la station : espèces notées par question, humus laissé au rédacteur, aucune conclusion ; 237 tests ; local, PAS Docker.
- PSG-G74, G75, G76 VALIDÉS PAR DOCKER (2026-12-13, run-psg de l utilisateur sur 627fb32 : 237 tests OK, 2 sautés, PASS ; preuve docker-psg-2026-12-13c).
- PSG-G77 (2026-12-13) : 2.1, guide de stations retenu « à titre indicatif » quand le relevé le marque ainsi ; V2 : région IFN 218 lue sur la carte DRAAF 2017 (lecture IA, hors Git) ; 238 tests ; local, PAS Docker.
- PSG-G78 (2026-12-13) : écran RTG / CBPS (accueil) : dossier d adhésion au CBPS de Bourgogne-Franche-Comté (arrêté du 9 avril 2026 ; relevé des règles lecture IA non vérifiée, hors Git), contrôles d après les règles écrites, Word de la demande ; tableau des parcelles pour un RTG ; 248 tests ; local, PAS Docker.
- PSG-G79 (2026-12-13) : écrans RTG / CBPS refaits (cartes, parcours par étapes, frise du programme, contrôles par étape et par parcelle, textes raccourcis) ; 248 tests ; local, PAS Docker.
- PSG-G80 (2026-12-13) : travaux du CBPS en 5 familles (26 libellés sourcés), corbeille pour PSG / CBPS / RTG (supprimer sans effacer, restaurer), carte des parcelles par peuplement dans l écran et le Word du CBPS ; 253 tests ; local, PAS Docker.
- Docker run-psg 2026-12-13 (code 32632d7, G77-G80) : FAIL, 1 erreur (Pillow absent du conteneur, carte du Word CBPS) ; preuve docker-psg-2026-12-13d.
- PSG-G81 (2026-12-13) : carte du CBPS facultative sans Pillow (le Word le dit), test adapté ; 253 tests ; local, PAS Docker.
- Docker run-psg 2026-12-13 (code 3f85d80) : PASS, 253 tests OK (2 sautés) : G77 à G81 VALIDÉS PAR DOCKER ; preuve docker-psg-2026-12-13e.
- PSG-G82 (2026-12-14) : relevés du téléphone (flore, sol) à ajouter signalés dans « À faire » et dans Terrain, relecture ouverte en un clic ; 254 tests ; local, PAS Docker.
- PSG-G83 (2026-12-14) : Word du PSG resserré (parties à la suite, espacements réduits, sommaire sur une page, images limitées en hauteur) ; V2 27 → 21 pages ; 254 tests ; local, PAS Docker.
- PSG-G84 (14/12/2026, local, PAS Docker) : le générateur allège et corrige seul le PSG (fichier de notes joint, signature CNPF, périodes au tableau 5.2, contrôles du programme, correction Grammalecte des réponses) ; 258 tests OK ; preuve docs/step-5/evidence/local-psg-g84-2026-12-14/
- PSG-G85 (14/12/2026, local, PAS Docker) : argumentaire des choix sylvicoles par unité (5.1-2) tiré des placettes, du LiDAR, des types, des fiches SRGS validées et des décisions du gestionnaire ; écarts dans les notes ; 261 tests OK ; preuve docs/step-5/evidence/local-psg-g85-2026-12-14/
- Docker run-psg du 14/12/2026 (Loumaye, code 2f23df9) : PASS, 261 tests OK (3 sautés, Grammalecte absent du conteneur) ; lots G82 à G85 validés Docker ; preuve docs/step-5/evidence/docker-psg-2026-12-14/
- PSG-G86 (14/12/2026, local, PAS Docker) : sommaire Word avec pages, 5.1 sans répétitions (règles de culture fondues), 2.3/2.4 allégés, scories 1.1/1.3/3.3/3.5, tableaux non coupés ; 264 tests OK ; preuve docs/step-5/evidence/local-psg-g86-2026-12-14/
- PSG-G87 (14/12/2026, local, PAS Docker) : le SRGS nommé une fois en tête de la partie V (fiches citées sans « du SRGS ») et sans répétition en 2.1 ; V2 : 14 mentions → 3 ; 265 tests OK ; preuve docs/step-5/evidence/local-psg-g87-2026-12-14/
- PSG-G88/G89 (14/12/2026, local, PAS Docker) : écran Programme, proposition de retrait des travaux en double (8 sur le V2, choix de l utilisateur) ; 2.1 resserrée (291 → 233 mots, PSG des Combes : environ 185) ; 272 tests OK ; preuve docs/step-5/evidence/local-psg-g88-g89-2026-12-14/
- PSG-G90 (14/12/2026, local, PAS Docker) : répétitions retirées (2.3 colonne vide, 4.3 chiffres déjà au tableau et strates, 5.3 travaux déjà en 5.2) ; 275 tests OK ; preuve docs/step-5/evidence/local-psg-g90-2026-12-14/
- PSG-G91 (14/12/2026, local, PAS Docker) : 4.4 hauteurs LiDAR sans type ni surface, 5.5 sans composition redite ; 276 tests OK ; preuve docs/step-5/evidence/local-psg-g91-2026-12-14/
- PSG-G91 correctif (14/12/2026, local) : ff297e9 portait 1 test en échec (indices de colonnes) ; test corrigé, 276 tests OK (tests-unitaires-2.txt)
- PSG-G92/G93 (14/12/2026, local, PAS Docker) : bouton « Refaire » du brouillon (ancien gardé, tout ou rien si ouvert dans Word) ; 2.2 sans chiffres répétés ; 278 tests OK ; preuve docs/step-5/evidence/local-psg-g92-g93-2026-12-14/
- PSG-G94 (14/12/2026, local, PAS Docker) : rotation non répétée, 4.4 en une phrase, canton dans le tableau 1.3, parcelle dessinée signalée en annexe 1, 2.4 sans « strate non indiquée » ; 279 tests OK ; preuve docs/step-5/evidence/local-psg-g94-2026-12-14/
- PSG-G95 (14/12/2026, local, PAS Docker) : plusieurs unités sur une ligne de travaux (cases à cocher, surface = somme, une ligne au tableau 5.2) ; 281 tests OK ; preuve docs/step-5/evidence/local-psg-g95-2026-12-14/
- PSG-G96 (14/12/2026, local, PAS Docker) : « Voir » d un point « Programme » des contrôles de cohérence ouvre la case du programme (et non la page T1) ; 282 tests OK ; preuve docs/step-5/evidence/local-psg-g96-2026-12-14/
- G97 (14/12/2026, local, PAS Docker) : rédaction rapprochée du PSG des Combes : types de peuplement en phrases (4.3), travaux par unité dans l'ordre (5.1), synthèse du parcellaire (4.4), durée du plan (V) ; 284 tests OK en local ; preuves `evidence/local-psg-g97-2026-12-14/`.
- G98 (14/12/2026, local, PAS Docker) : correcteur plus efficace (locutions, accents, second passage, souhaits corrigés), souhaits de travaux retirés de 5.3 (notes), rappels des fiches seulement sans travaux datés, taux uniformisés en 5.2, textures regroupées en 2.3 ; 288 tests OK en local (un échec intermédiaire gardé) ; preuves `evidence/local-psg-g98-2026-12-14/`.
- G99 (14/12/2026, local, PAS Docker) : 5.1 sans liste répétée, phrase strates/types avant les types (4.3), noms de stations en minuscules (2.2) ; 290 tests OK en local ; preuves `evidence/local-psg-g99-2026-12-14/`.
- G99 bis (14/12/2026, local, PAS Docker) : enregistrement refusé depuis une page ouverte sur une version antérieure de la fiche (plus d'écrasement silencieux) ; prénoms plus touchés par le correcteur ; exemples de docstring rendus fictifs ; 291 tests OK en local.
- G100 (15/12/2026, local, PAS Docker) : appli téléphone v14 : défilement gardé, comptage en haut de la placette, effacement refusé si relevés non envoyés, accueil remis à zéro, placette à zéro tige gardée ; 291 tests OK en local.
- G101 (15/12/2026, local, PAS Docker) : classes 95, 105, 115 ajoutées (décision utilisateur du 15/12) ; appli téléphone v15 : photos stockées à part, sondage gardé au fil, annulation des suppressions, n° en double signalé, GPS coupé hors usage, plus de prompt() ; 291 tests OK en local.
- G102 (15/12/2026, local, PAS Docker) : appli téléphone v16 (flore : tout le déjà noté de l'unité ; poids du fichier à envoyer) ; écran PC : placette à zéro tige signalée ; envoi séparé des photos écarté (risque de perte) ; 291 tests OK en local.
- G103 (15/12/2026, local, PAS Docker) : interface de l'appli téléphone v17 (accueil avec avancement des placettes prévues et bouton Continuer, bandeau GPS, flore et sondage plus rapides, dates françaises, étapes d'envoi) ; 291 tests OK en local.
- Docker run-psg PASS (15/12/2026, utilisateur) sur 200560a = 200560a après réécriture (lots G86 à G103) : 291 tests OK, 4 sautés (Grammalecte absent) ; evidence/docker-psg-2026-12-15/.
- Historique Git réécrit le 15/12/2026 avec l'accord de l'utilisateur (données personnelles retirées) : identifiants changés à partir de bfd2b9c (13/12) ; la table de correspondance a été retirée du dépôt le 01/01/2027.
- Docker run-5da PASS (15/12/2026, utilisateur) sur 7ddc0ce : 5C PASS, empreintes 12/12, 124 inventaires de brochures et relevés 7/7 (dont N10 à N21 et N1c, en attente depuis N1-Q4), guides 12/12, stations inchangées ; technique seulement ; evidence/docker-5da-2026-12-15/.
- PSG-G104 (15/12/2026) : annexe 1 reliée automatiquement aux parcelles forestières d'après les contours ; zonages non interrogés repris de la réponse 3.3-1 ; 292 tests OK en local (PAS Docker).
- PSG-G105 (15/12/2026) : tarifs de cubage saisis par le gestionnaire (décision R-08 : Chaudé, saisie par lui), écran « Tarifs de cubage », volume/ha en 4.3 (BROUILLON, NON_EVALUABLE hors tarif) ; 298 tests OK en local (PAS Docker).
- PSG-G106 (15/12/2026) : tarif Chaudé du gestionnaire lu dans sa fiche Excel (hors Git), formule de sa fiche (25/25 arbres identiques), numéro et hauteur par unité ; 300 tests OK en local (PAS Docker).
- PSG-G107 (15/12/2026) : page « Mon PSG » (ex-Documents) simplifiée à sa demande ; 300 tests OK en local (PAS Docker).
- PSG-G108 (15/12/2026) : écran « Tarifs de cubage » refait à sa demande (carte par unité, enregistrement automatique) ; 300 tests OK en local (PAS Docker).
- PSG-G109 (15/12/2026) : habillage de l'écran « Tarifs de cubage » à sa demande ; 300 tests OK en local (PAS Docker).
- PSG-G110 (15/12/2026) : thème commun (celui des Tarifs) sur toute l'appli, à sa demande ; 300 tests OK en local (PAS Docker).
- PSG-G111 (15/12/2026) : PSG Word, volume par unité en 4.3, phrase des tarifs et en-tête des travaux 5.2 ; 300 tests OK en local (PAS Docker).
- Docker run-psg (15/12/2026, second passage) PASS sur a3eb465 : 300 tests, 4 sautés ; G104 à G111 validés sous Docker (preuve docker-psg-2026-12-15b).
- 2026-12-15 G112 (local, PAS Docker) : écrans Mes souhaits et Stations, justification des alertes SRGS reprise en 5.1, enregistrement automatique, avertissement Word ouvert, référence cadastrale des parcelles dessinées ; 305 tests OK.
- 2026-12-15 G113 (local, PAS Docker) : Coupes et Travaux en cartes par unité, écran Économie (prix saisis seulement), équipements dessinés sur la carte et listés en annexe 3 ; 308 tests OK.
- 2026-12-15 Docker run-psg PASS (utilisateur) sur 1742802, G112-G113, 308 tests (4 sautés) : preuve docker-psg-2026-12-15c ; main avancée.
- 2026-12-15 G114 (local, PAS Docker) : écran Relevé de terrain refait (unités en pastilles, ajout de plante en grand, cartes par plante, le reste replié) ; 308 tests OK.
- 2026-12-15 G115 (local, PAS Docker) : accueil « à faire » complété, itinéraires, placettes et sol en cartes ; 308 tests OK.
- 2026-12-15 G116 (local, PAS Docker) : rubriques par chapitre, peuplements en pastilles, plan des équipements en annexe 3 ; 309 tests OK.
- 2026-12-15 G117 (local, PAS Docker) : sondages de sol résumés en phrases dans le PSG (2.3), tableau dans les notes ; 309 tests OK.
- 2026-12-15 G118 (local, PAS Docker) : RTG / CBPS, reprise d'un PSG, rotation écrite, relecture des règles, enregistrement automatique, calendrier, formulaire du CNPF rempli ; 317 tests OK.
- 2026-12-15 Docker run-psg (Loumaye) sur c95c2e6 : 317 tests OK (6 sautés), PASS ; preuve docker-psg-2026-12-15d ; main avancée.
- 2026-12-15 G119 (local, PAS Docker) : interface RTG / CBPS refaite (page unique, une carte par parcelle avec son programme, le reste replié) ; 317 tests OK.
- 2026-12-16 Docker run-psg (Loumaye) sur 11f4c5c : 317 tests OK (6 sautés), PASS ; preuve docker-psg-2026-12-15e ; main avancée.
- 2026-12-16 G120 (local, PAS Docker) : écran « En application », suivi des coupes et travaux réalisés ; 320 tests OK.
- 2026-12-16 G121 (local, PAS Docker) : écran « En transition » (envoi, compléments, décision) ; 322 tests OK.
- 2026-12-16 G122 : PyMuPDF 2.2 ajouté à l'image du runner (couche séparée) ; image à reconstruire par Loumaye, puis run-psg.
- 2026-12-16 G123 (local, PAS Docker) : sauvegarde du dossier d'une forêt en .zip (Mon PSG) ; 323 tests OK.
- 2026-12-16 G124 (local, PAS Docker) : Mon PSG, changements de la fiche depuis un PSG déjà fait ; 324 tests OK.
- 2026-12-16 G125 (local, PAS Docker) : accueil, carte « Mon parcours » (étapes du PSG et leur état) ; 324 tests OK.
- 2026-12-16 G126 (local, PAS Docker) : transition et application en pages à part, hors du menu de rédaction ; 324 tests OK.
- 2026-12-16 G127 (local, PAS Docker) : transition et application commencent par la liste de tous les PSG ; 325 tests OK.
- 2026-12-16 G128 (local, PAS Docker) : transition et application redessinées (modèle RTG / CBPS) ; 325 tests OK.
- 2026-12-16 G129 (local, PAS Docker) : transition et application en pleine page (le cadre de rédaction apparaissait dessous) ; 325 tests OK.
- 2026-12-16 G130 (local, PAS Docker) : pôle « En application », onglets, ventes de bois, dépenses, prévu et réel ; 327 tests OK.
- 2026-12-16 G131 (local, PAS Docker) : pôle « En application », carnet de la forêt (observations, photos) ; 329 tests OK.
- 2026-12-16 G132 (local, PAS Docker) : pôle « En application », martelage et inventaire ; 331 tests OK.
- 2026-12-16 G133 (local, PAS Docker) : pages d'entrée En application et En transition refaites ; 333 tests OK.
- 2026-12-17 G134 (local, PAS Docker) : flore, clé des types de stations du catalogue de la Plaine de Saône pas à pas (lecture IA non vérifiée, hors Git) ; 335 tests OK ; module flore toujours non terminé.
- 2026-12-17 G135 (local, PAS Docker) : flore, relecture des lectures IA du guide page par page avec le livre (coches du rédacteur seulement), plantes à chercher par unité ; 336 tests OK ; module flore toujours non terminé.
- 2026-12-17 G136 (local, PAS Docker) : flore, chemin suivi dans la clé des stations (réponses du rédacteur) repris dans les notes du brouillon sous 2.4 ; 337 tests OK ; module flore toujours non terminé.
- 2026-12-29 Docker run-psg (Loumaye) sur 0f59d25 : 337 tests OK (5 sautés), PASS ; lots G120 à G136 ; preuve docker-psg-2026-12-16a ; main avancée. Le lot G137 (en cours) n'est pas couvert.
- 2026-12-29 G137 (local, PAS Docker) : pôle « En application », onglets Documents (classeur/, classeur.json, /api/classeur*) et Bilans (/api/bilan, additions de ce qui est déclaré, export tableur) ; 342 tests OK ; preuve local-psg-g137-2026-12-29.
- 2026-12-29 G138 (local, PAS Docker) : interface de « En application » refaite (bandeau vert, menu des rubriques à gauche, vue d'ensemble en grandes cartes, à faire, derniers mouvements) ; aucun calcul changé ; 342 tests OK ; preuve local-psg-g138-2026-12-29.
- 2026-12-29 G139 (local, PAS Docker) : « En transition » au même dessin que « En application » (bandeau vert, frise, menu des étapes à gauche) ; présentation seulement ; 342 tests OK ; preuve local-psg-g139-2026-12-29.
- 2026-12-29 G140 (local, PAS Docker) : rubrique « Carte » dans « En application » (unités colorées selon l'état du programme déclaré, fiche par unité) ; page seulement ; relecture croisée, 15 constats corrigés ; 342 tests OK ; preuve local-psg-g140-2026-12-29.
- 2026-12-29 G141 (local, PAS Docker) : fond de carte (photo aérienne par défaut, menu des fonds) sur la carte de la gestion, par la route /api/fond existante ; 342 tests OK ; preuve local-psg-g141-2026-12-29.
- 2026-12-29 G142 (local, PAS Docker) : zoom et déplacement sur la carte de la gestion (molette, glisser, boutons), cadre gardé entre les rendus ; 342 tests OK ; preuve local-psg-g142-2026-12-29.
- 2026-12-29 Docker run-psg (utilisateur, septième passage) : PASS sur d45fb89 (G137 à G141), 342 tests OK, 5 sautés ; G142 non compté (en cours d'écriture à la copie) ; preuve docker-psg-2026-12-29a ; main avancé sur d45fb89.
- 2026-12-29 G143 (local, PAS Docker) : carnet et martelage sur le téléphone (appli v18), repris sur le PC au choix du propriétaire (routes /api/gestion/telephone) ; relecture croisée, 8 constats corrigés ; 353 tests OK ; preuve local-psg-g143-2026-12-29.
- 2026-12-29 G144 (local, PAS Docker) : carte « Rappels de gestion » sur l accueil (retards, interventions de l année, devis en attente, reçus du téléphone), sans délai ni seuil ; 355 tests OK ; preuve local-psg-g144-2026-12-29.
- 2026-12-29 Docker run-psg (utilisateur, huitième passage) : PASS, 355 tests OK, 5 sautés ; code a9487c5 (G142, G143) plus G144 présent dans la copie (fichiers inchangés jusqu au commit d2c82b6) ; G145 non couvert ; preuve docker-psg-2026-12-29b ; main avancé sur d2c82b6.
- 2026-12-30 G145 (local, PAS Docker) : arbres verts ou secs au martelage et aux placettes (téléphone v19 et PC), bois sec compté à part sans volume, « Douglas sec » retiré et lu comme Douglas sec sur pied (décisions de Loumaye du 29/12) ; relecture croisée, 7 constats corrigés ; 361 tests OK ; preuve local-psg-g145-2026-12-30.
- 2026-12-30 Docker run-psg (utilisateur, neuvième passage) : PASS sur c51154f (G145), 361 tests OK, 5 sautés ; preuve docker-psg-2026-12-30a ; main avancé sur c51154f.
- 2026-12-30 G146 (local, PAS Docker) : boutons actifs lisibles, saisies du téléphone écartées reproposables, observations du carnet sur la carte du téléphone (v20), bois sec par unité dans les bilans et colonne dans le tableau 4.3 du Word ; relecture croisée, 9 constats corrigés ; 363 tests OK ; preuve local-psg-g146-2026-12-30.
- 2026-12-30 Docker run-psg (dixième passage, utilisateur) : PASS sur 9f6dbd2 (G146), 363 tests, 5 sautés ; preuve docker-psg-2026-12-30b ; main avancé sur 9f6dbd2.
- 2026-12-30 G147 (local, PAS Docker) : page d accueil refaite d après la maquette de Loumaye (menu vert, deux grandes cartes avec photos, outils, à venir), rien de perdu de l ancien accueil ; relecture croisée, 10 constats corrigés ; 363 tests OK ; preuve local-psg-g147-2026-12-30.
- 2026-12-30 Docker run-psg (onzième passage, utilisateur) : PASS sur ffe7934 (G147), 363 tests, 5 sautés ; preuve docker-psg-2026-12-30c ; main avancé sur ffe7934.
- 2026-12-30 G148 (local, PAS Docker) : le menu vert de l accueil remplace la colonne d icônes sur tous les écrans ; 363 tests OK ; preuve local-psg-g148-2026-12-30.
- 2026-12-30 G149 (local, PAS Docker) : cadre des autres écrans aligné sur l accueil (menu vert sur toute la hauteur, bande claire en haut) ; 363 tests OK ; preuve local-psg-g149-2026-12-30.
- 2026-12-30 G150 (local, PAS Docker) : même police dans le menu vert sur tous les écrans (taille et graisse imposées) ; 363 tests OK ; preuve local-psg-g150-2026-12-30.
- 2026-12-30 G151 (local, PAS Docker) : dernier décalage du menu entre l accueil et les autres écrans (icônes de 24 px, libellés sur une ligne) ; 42 mesures identiques à 1280, 1366 et 1920 px ; 363 tests OK ; preuve local-psg-g151-2026-12-30.
- 2026-12-30 Docker run-psg (douzième passage, utilisateur) : PASS sur ff7a65e (G148 à G151), 363 tests, 5 sautés ; preuve docker-psg-2026-12-30d ; main avancé sur ff7a65e.
- 2026-12-30 G152 (local, PAS Docker) : interface de l appli du téléphone refaite (version 21), même style que le PC, comptage commun placette et martelage ; aucune donnée ni envoi modifié ; 363 tests OK ; pas essayé sur un vrai iPhone ; preuve local-psg-g152-2026-12-30.
- 2026-12-30 Docker run-psg (treizième passage, utilisateur) : PASS sur d06da63 (G152), 363 tests, 5 sautés ; preuve docker-psg-2026-12-30e ; main avancé sur d06da63.
- 2026-12-30 G153 (local, PAS Docker) : écrans de rédaction du PSG (cadre, tableau de bord, rubriques) refaits dans le style de l accueil ; aucune donnée ni contrôle modifié ; 363 tests OK ; preuve local-psg-g153-2026-12-30.
- 2026-12-30 Docker run-psg (quatorzième passage, utilisateur) : PASS sur c8dc35f (G153), 363 tests, 5 sautés ; preuve docker-psg-2026-12-30f ; main avancé sur c8dc35f.
- 2026-12-30 Lot G154 (local, pas Docker) : bilan annuel de la forêt (une page par année, à imprimer) et calendrier de gestion sur la période du PSG, deux routes en lecture seule ; 385 tests locaux OK ; preuve local-psg-g154-2026-12-30.
- 2026-12-30 Docker run-psg (quinzième passage, utilisateur) : PASS sur 7ed2825 (G154), 385 tests, 5 sautés ; preuve docker-psg-2026-12-30g ; main avancé sur 7ed2825.
- 2026-12-30 Lot G155 (local, pas Docker) : écrans de rédaction reconstruits un par un (Peuplements, Stations, tableaux, Économie, Tarifs, Mes souhaits, Calendrier) et onglets Documents et Bilans de la gestion ; présentation seulement, saisie.py inchangé ; 387 tests locaux OK ; preuve local-psg-g155-2026-12-30.
- 2026-12-30 Docker run-psg (seizième passage, utilisateur) : PASS sur 8ee96d1 (G155), 387 tests, 5 sautés ; preuve docker-psg-2026-12-30h ; main avancé sur 8ee96d1.
- 2026-12-30 Lot G156 (local, pas Docker) : écran de découpage en unités guidé (géométrie et enregistrement inchangés) et écran « Flore : où en est-on » (module flore NON terminé, comptes seulement, route en lecture seule /api/flore-etat) ; 410 tests locaux OK ; preuve local-psg-g156-2026-12-30.
- 2026-12-30 Docker run-psg (dix-septième passage, utilisateur) : PASS sur 180fb88 (G156), 410 tests, 5 sautés ; preuve docker-psg-2026-12-30i ; main avancé sur 180fb88. Constat local joint : l application de l utilisateur devait être relancée pour les routes des lots G154 et G156 (fait, écrans vérifiés sur l application).
- 2026-12-31 Lot G157 (local, pas Docker) : relectures IA à l aveugle du guide montrées sous chaque élément de l écran de relecture (lecture seule, aucune coche, montrées seulement si elles portent sur le relevé du moment) ; relecture contradictoire faite, 22 fautes plantées sur 22 attrapées ; 421 tests locaux OK ; preuve local-psg-g157-2026-12-31.
- 2026-12-31 Docker run-psg (dix-huitième passage, utilisateur) : PASS sur ff17710 (G157), 421 tests, 5 sautés, test de la page sous node exécuté ; preuve docker-psg-2026-12-31a ; main avancé sur ff17710.
- 2026-12-31 Lot G158 (local, pas Docker) : impression du bilan annuel corrigée (9 défauts relevés au tirage : colonnes écrasées, total répété, notes orphelines, pas de numéro de page) ; seule l impression change, écrans identiques au pixel près ; 422 tests locaux OK ; preuve local-psg-g158-2026-12-31.
- 2026-12-31 Lot G159 (local, pas Docker) : impression du calendrier de gestion corrigée (14 défauts relevés au tirage) ; sur le papier la grille devient une vue d ensemble (signe puis C ou T) suivie du détail année par année ; forêt de 30 unités : 30 feuilles avant, 14 après ; écrans identiques au pixel près ; 423 tests locaux OK ; preuve local-psg-g159-2026-12-31.
- 2026-12-31 Lot G160 (local, pas Docker) : impression de l état de la flore corrigée (13 défauts relevés au tirage) : tableaux entiers, plus de barre de défilement imprimée, noms imprimés tels qu écrits, repère et rappel « module flore non terminé » au bas de chaque feuille ; écrans identiques au pixel près ; 424 tests locaux OK ; preuve local-psg-g160-2026-12-31. Fin de la vérification des impressions (G158, G159, G160).
- 2026-12-31 Lot G161 (local, pas Docker) : écran « Flore : où en est-on » : noms affichés tels qu écrits (plus en capitales), codes d unité tenus sur une ligne, tableaux sans défilement à partir de 1100 px ; impressions inchangées au pixel près ; 425 tests locaux OK ; preuve local-psg-g161-2026-12-31.
- 2026-12-31 Docker run-psg (dix-neuvième passage, utilisateur) : PASS sur eb7f459 (G158 à G161), 425 tests, 5 sautés, tests d impression et test de la page sous node exécutés ; preuve docker-psg-2026-12-31b ; main avancé sur eb7f459.
- 2026-12-31 Lot G162 (local, pas Docker) : visite des écrans sur ordinateur, 196 défauts confirmés ; 7 corrigés ici dont les 2 graves (faux « enregistré tout seul » après un échec, mention « lecture IA, non vérifiée » invisible) ; 430 tests locaux OK ; preuve local-psg-g162-2026-12-31.
- 2026-12-31 Lot G163 (local, pas Docker) : 36 défauts gênants de la visite des écrans repris (débordements, filtres, comptes, messages) ; tableaux Flore et Sol encore défilants ; 433 tests locaux OK ; preuve local-psg-g163-2026-12-31.
- 2026-12-31 Docker run-psg PASS de l utilisateur sur 87107b3 (lots G162 et G163) : 433 tests, 5 sautés ; preuve docker-psg-2026-12-31c ; main avancé sur 87107b3.
- 2026-12-31 Lot G164 (local, pas Docker) : petits défauts de la visite repris en bonne partie (accords, tirets, dates, mots) ; reste listé dans la preuve ; 435 tests locaux OK ; preuve local-psg-g164-2026-12-31.
- 2026-12-31 Docker run-psg FAIL de l utilisateur sur 6adc3ec (lot G164) : 241 tests, 14 erreurs, toutes la même faute de syntaxe de saisie.py refusée par Python 3.11 (guillemets doubles dans une f-string ; acceptés par le Python 3.13 des essais locaux) ; journal docker-psg-2026-12-31d gardé ; faute corrigée au commit suivant.
- 2026-12-31 Lot G165 (local, pas Docker) : forme des phrases du PSG Word (dates, tirets, accords, points doublés), fond inchangé ; brouillon d essai comparé avant et après ; 437 tests locaux OK ; syntaxe relue par le Python 3.11 du conteneur ; preuve local-psg-g165-2026-12-31.
- 2026-12-31 Docker run-psg PASS de l utilisateur sur d594555 (lots G164 et G165, faute de syntaxe corrigée) : 437 tests, 5 sautés ; preuve docker-psg-2026-12-31e ; main avancé sur d594555.
- 2026-12-31 Lot G166 (local, pas Docker) : restes de la visite et idées simples ; rubrique 2.4 du PSG : ordre des espèces stable et une unité comptée une fois ; 439 tests locaux OK ; syntaxe relue par le Python 3.11 du conteneur ; preuve local-psg-g166-2026-12-31.
- 2026-12-31 Docker run-psg PASS de l utilisateur sur e7cc8fd (lot G166) : 439 tests, 5 sautés ; preuve docker-psg-2026-12-31f ; main avancé sur e7cc8fd.
- 2026-12-31 Lot G167 (local, pas Docker) : sept améliorations choisies par le propriétaire (chapitres en bande, OLD dans les cartes de coupe, tuile Calendrier de gestion, zones vides, entrée « Mon PSG », flore en cartes, essence dans les ventes) ; 441 tests locaux OK ; syntaxe relue par le Python 3.11 du conteneur ; preuve local-psg-g167-2026-12-31.
- 2026-12-31 Docker run-psg PASS de l utilisateur sur 9e654f9 (lot G167) : 441 tests, 5 sautés ; preuve docker-psg-2026-12-31g ; main avancé sur 9e654f9.
- 01/01/2027 : lot G168 (LOCAL, pas Docker), recherche des boutons qui ne marchent pas : 36 écrans, 3 109 clics ; 3 défauts corrigés (« Valider cette proposition » qui plantait, « Ajouter » muet au découpage, bouton de relecture absent de Stations sans clé) et 1 message d erreur trompeur ; 445 tests locaux ; limites dans docs/step-5/evidence/local-psg-g168-2026-12-31/README.md ; validation Docker à faire.
- 01/01/2027 : lot G168, suite (LOCAL, pas Docker) : 36 écrans recliqués avec enregistrement permis sur copie jetable (2 601 clics, aucune erreur), 324 requêtes malformées et 455 valeurs absurdes ; 2 défauts de robustesse corrigés (corps non objet en « erreur interne », date inexistante acceptée) ; 447 tests locaux ; limites dans docs/step-5/evidence/local-psg-g168b-2027-01-01/README.md ; validation Docker à faire.
- 01/01/2027 : Docker run-psg PASS sur 12ef828 (447 tests, 5 sautés), lancé par Loumaye à 12h06 ; preuve docs/step-5/evidence/docker-psg-2027-01-01a ; main avancé sur 12ef828.
- 01/01/2027 : lot G170 (LOCAL, pas Docker), textes du PSG : essences à égalité rangées par nom (leur ordre, et l'essence objectif de 5.1, changeaient d'une production à l'autre) ; questions « À COMPLÉTER » sans les limites de l'application (dites dans les notes du rédacteur) ; unités sans itinéraire listées en 5.1 ; 458 tests locaux OK ; syntaxe relue par le Python 3.11 du conteneur ; preuve local-psg-g170-2027-01-01.
- 01/01/2027 : Docker run-psg PASS de l'utilisateur sur cbf36ca (lot G170) : 458 tests, 5 sautés ; preuve docker-psg-2027-01-01c ; main avancé sur cbf36ca.
- 01/01/2027 : lot G171 (flore) : l'écran « Flore : où en est-on » cite l'état du module daté du 1er janvier 2027 (docs/step-5/5D_B0G_ETAT_FLORE_2027-01-01.md) ; hors Git, candidats TAXREF 18.0 des 291 noms hors herbacées et liste des pages à photographier. Le module flore n'est pas terminé.
- 01/01/2027 : Docker run-psg PASS de l'utilisateur sur f71c9d1 (lot G171) : 458 tests, 5 sautés ; preuve docker-psg-2027-01-01d ; main avancé sur f71c9d1.
- 01/01/2027 : lot G172 (trois petits défauts d'écran de la visite du 31/12, commit 4a8af5e) ; Docker run-psg PASS de l'utilisateur sur 4a8af5e : 461 tests ; preuve docker-psg-2027-01-01e, commit 505d2e3 ; main avancé.
- 01/01/2027 : lot G173 (flore) : seconde lecture IA de l'écologie des 291 fiches hors herbacées, comparée à la première (159 écogrammes identiques, 109 écarts de bord, 22 écarts nets revus agrandis, 1 sans écogramme) ; l'application lit un jeu retenu hors Git (data/flore/ligneux-ecologie-retenue/, origine de chaque valeur, première lecture gardée à côté, repli sur la première lecture si le jeu est absent) ; 4 noms signalés « à vérifier » sans choix. Essai local seulement (docs/step-5/evidence/local-psg-g173-2027-01-01), pas Docker. Aucune validation botanique ; le module flore n'est pas terminé.
- 01/01/2027 : Docker run-psg PASS de l'utilisateur sur 97cf829 (lot G173) : 462 tests, 5 sautés ; preuve docker-psg-2027-01-01f ; main avancé sur 97cf829. Les données de flore, hors Git, ne sont pas dans le conteneur ; aucune validation botanique.
- 01/01/2027 : lot G174 (commit 68861da) : essais sur copie jetable de la sauvegarde, des suppressions, du découpage et du tracé à la main (tout marche ; Géorisques en maintenance) ; ajout du bouton « Restaurer » une sauvegarde (le dossier en place part à la corbeille, rien n'est effacé). Docker run-psg PASS de l'utilisateur sur 68861da : 466 tests, 5 sautés ; preuve docker-psg-2027-01-01g ; main avancé sur 68861da.

- 01/01/2027 : lot G175 (commit da52422) : PSG Word allégé sans perte de donnée (lignes identiques regroupées en 2.4 et 5.5, zonages sans périmètre en une phrase, tableau des strates unique, hauteurs LiDAR en deux blocs, observations longues en notes, mentions d'accord et risques Géorisques dans les notes du rédacteur) ; Combes 26 → 22 pages, V2 14 → 13, mesurés en local. Docker run-psg PASS de l'utilisateur sur da52422 : 470 tests, 5 sautés ; preuve docker-psg-2027-01-01h ; main avancé sur da52422.
- 01/01/2027 : lot G177 (commit 2df0b41) : propositions de coupes et travaux relues sur les Combes (fiche v50) et le bois d'entraînement (fiche v71) ; moteur corrigé sur six points (coupes de régénération de la fiche 1.1 sur leur propre tableau, 1re intervention annoncée au programme, coupes de natures différentes trop rapprochées, transformation sans surface terrière de qualité = NON ÉVALUABLE, fiche équivalente nommée, rotation souhaitée). Docker run-psg PASS de l'utilisateur sur 2df0b41 : 486 tests, 5 sautés ; preuve docker-psg-2027-01-01i ; main avancé sur 2df0b41. Aucune validation par un forestier.
- 01/01/2027 : lot G178 (commit a73effe) : la case « dernière coupe » accepte plusieurs coupes nommées (« grumes 1980 ; chauffage 2024 », NON ÉVALUABLE sans retard calculé) ; régénération naturelle engagée au programme : note de la fiche 1.1 au lieu d'éclaircies proposées ; travaux de renouvellement comptés depuis la première coupe progressive avant une coupe définitive. Docker run-psg PASS de l'utilisateur sur a73effe : 492 tests, 5 sautés ; preuve docker-psg-2027-01-01j ; main avancé sur a73effe. Aucune validation par un forestier.
- 01/01/2027 : lot G180 (RTG / CBPS) : essai de bout en bout sur une copie jetable (tooling/psg/test_g180.py, 7 tests, 502 au total en local) ; Natura 2000 repris des enjeux du PSG ; Word du RTG sans pièces inventées ; assiettes et type de peuplement lisibles dans le Word et le formulaire du CNPF. Détail : PSG_G78_RTG_CBPS.md. Docker run-psg PASS de l'utilisateur sur b666b54 (lots G179, commit 43bed0c, et G180) : 502 tests, 6 sautés ; preuve docker-psg-2027-01-01k ; main avancé sur b666b54. Aucune validation par un forestier ou le CNPF.
- 01/01/2027 : lot G181 : les CBPS et RTG apparaissent dans « En transition » et « En application » (section à la suite des PSG, page par dossier ; suivi gardé dans data/cbps/<dossier>/suivi.json, versions du dossier jamais modifiées ; CBPS : 10 ans à partir de la signature, programme suivi ligne par ligne ; RTG : fin du contrat notée par le propriétaire, aucune durée supposée). tooling/psg/test_g181.py, 10 tests, 512 au total en local. Détail : PSG_G78_RTG_CBPS.md. Docker run-psg PASS de l'utilisateur sur 00c35e4 : 512 tests, 6 sautés ; preuve docker-psg-2027-01-01l ; main avancé sur 00c35e4. Aucune validation par un forestier ou le CNPF.
- 01/01/2027 : historique Git réécrit une seconde fois à la demande de l'utilisateur (identité de l'auteur des commits, prénom et chemin du poste de travail retirés de tous les fichiers et journaux). Tous les identifiants de commits changent ; ceux cités dans les documents, les journaux et les messages ont été transposés, les empreintes SHA-256 citées recalculées. Détail : evidence/reecriture-historique-2027-01-01/README.md.
- 01/01/2027 : lot G182 : analyse des peuplements et rédaction. Coupes de régénération (ensemencement, secondaires, définitive) jugées sur la fiche 1.1 du SRGS (p. 76) et plus sur le maximum des éclaircies (fausse alerte « 50 % au-dessus de 30 % » retirée) ; rubrique 5.1 : récolte estimée de la première coupe (taux × volume mesuré × surface, seulement si la fiche compte le taux en volume) ; rubrique 4.3 : diamètre moyen quadratique des tiges de 10 cm et plus ; rubrique 5.5 : essences à favoriser et à introduire du gestionnaire de nouveau écrites quand une station est attribuée, et retrouvées dans les listes du guide dans les notes du rédacteur (essences_guide.py) ; seuil du PSG obligatoire (20 ha, îlots d'au moins 4 ha) d'après la page du CNPF, l'article L.312-1 n'ayant pas pu être relu sur Légifrance (seuils_psg.py), dans les contrôles CBPS/RTG et en note du rédacteur sous 10 ha ; CBPS/RTG repris d'un PSG : type par la classe SRGS, fiche par l'itinéraire quand c'est une fiche du CBPS pour ce type. tooling/psg/test_g182.py, 21 tests, 533 au total en local. Docker run-psg PASS de l'utilisateur sur 033191b : 533 tests, 6 sautés ; preuve docker-psg-2027-01-01m ; main avancé sur 033191b. Aucune validation par un forestier ou le CNPF.
- 01/01/2027 : lot G183 : relecture du PSG des Combes. Correcteur automatique (tooling/psg/correcteur.py) : un mot inconnu n'est corrigé que si la suggestion ne change que des accents ou une lettre doublée ; termes forestiers protégés (chalarose, balivables, stationnelles, jardinatoires, géotope… n'étaient plus reconnus et étaient déformés) ; rien entre guillemets « … » ni entre crochets (noms latins) ; un accord n'est corrigé que si le mot précédent le demande, jamais après « nom + préposition + nom ». Rubrique 4.3 : « composé d'essences », « Qualité : … » quand le texte est une phrase, « 560 tiges/ha ». Rubrique 1.1 : « Régime de propriété : … » au lieu de « Propriétaire non identifié : … » quand le rédacteur a donné l'identité dessous ; la page de garde et l'annexe 1 restent anonymes (demande de l'utilisateur du 11/12/2026). Variantes d'essences de l'inventaire écrites sous leur bon nom dans le PSG (Doulgas, Chataigner, Meurisier, BOULOT ; validé le 10/12/2026), saisies d'inventaire inchangées. tooling/psg/test_g183.py, 8 tests, 541 au total en local. Docker run-psg PASS de l'utilisateur sur 5916b2b : 541 tests, 8 sautés ; preuve docker-psg-2027-01-01n ; main avancé sur 5916b2b. Les Word des Combes produits avant ce lot gardent les mots déformés : à régénérer. Aucune validation par un forestier ou le CNPF.
- 01/01/2027 : lot G184 : relecture du PSG du V2 et demandes de l'utilisateur du 01/01/2027. Rubrique 5.2 : le tableau des coupes n'a plus que année, parcelle, nature, surface et taux ; la colonne OLD n'est imprimée que si une coupe est concernée ; les observations des coupes vont entières dans les notes du rédacteur ; le tableau des travaux ne garde en observation que les précisions utiles, l'historique des lignes (ancien PSG, ancien nom, déplacement, auteur et date, proposition de l'application, renvoi de règle) va dans les notes du rédacteur, colonne retirée si vide (split_history). Alerte du rédacteur quand la durée du plan n'est pas entre 10 et 20 ans (seuils_psg.PSG_DUREE, page du CNPF lue le 01/01/2027, sans article cité). Rubrique 3.3 : une réponse « aucune » n'est plus répétée après la phrase du tableau des zonages. Diamètre d'exploitation « 65 cm », annexe 1 « 1er janvier ». tooling/psg/test_g183.py, 10 tests, 543 au total en local. Docker run-psg PASS de l'utilisateur sur f072095 : 543 tests, 8 sautés ; preuve docker-psg-2027-01-01o ; main avancé sur f072095. Aucune validation par un forestier ou le CNPF.
- 01/01/2027 : lot G185 : essai d'un PSG complet pour une forêt fictive de pins maritimes des Landes (vraies parcelles cadastrales publiques, propriétaire et inventaire inventés). Hors de Bourgogne-Franche-Comté (tooling/psg/regions.py), aucune règle, fiche ni contrôle du SRGS de Bourgogne n'est appliqué : le Word et les écrans nomment le schéma applicable et disent que l'application n'a pas ses règles ; le traitement saisi est écrit en clair. Classement au risque d'incendie imprimé d'après l'arrêté du 6 février 2024. Services publics réparés : zonages sur de grandes parcelles (requête POST), Géorisques en panne sans perdre les autres zonages, hauteurs LiDAR par carreaux, fiches climatiques téléchargées pour le département, longitudes Ouest. Manquent hors Bourgogne : règles du SRGS de la région, guide de stations, région forestière IFN, carte géologique (à télécharger au BRGM). Les Word des Combes et du V2, produits avant et après le lot, ne diffèrent que d'une phrase d'une note du rédacteur. 553 tests en local (dont 10 dans test_g185.py). Pas de Docker.
- 02/01/2027 : lot G185, suite : « espace boisé classé » n'est plus nié quand le PLU l'écrit sans accents ; la région forestière IFN n'est plus redemandée quand la rubrique 2.1 est répondue ; des travaux d'une seule année s'écrivent « en 2031 » (test G84 mis à jour). Word des Combes et du V2 inchangés (hors date du jour). En local : 553 tests, 1 échec attendu sur l'ancienne formulation, corrigée puis les 92 tests concernés repassés sans échec. Pas encore de Docker : il sera groupé avec le prochain lot (docker-psg-2027-01-02b).
- 02/01/2027 : lot G186 : règles du SRGS d'Aquitaine (CRPF d'Aquitaine, 2005, approuvé par arrêté ministériel du 21 juin 2006) pour les départements 24, 33, 40, 47 et 64, et relevé des stations des Landes de Gascogne. Tout fichier tooling/psg/regles_srgs_<région>.json qui porte une clé « region » avec ses départements est trouvé seul par regions.py et choisi d'après le département de la forêt : ajouter une région, c'est ajouter un fichier (et, s'il existe, un relevé de stations nommé par « station_guide »). Les 14 règles d'Aquitaine (chacune avec sa page) ont le statut « lu_par_assistant » dans le fichier : elles sont appliquées, mais l'écran, la fiche et les notes du rédacteur du Word disent qu'elles ont été relevées par l'application et ne sont ni relues ni validées par le propriétaire. Contrôlé : rotation des éclaircies du pin maritime et des chênes, taux d'éclaircie du pin maritime (moins de 40 % du nombre de tiges, 50 % à la première), rotations du taillis, du mélange taillis-futaie et de la futaie irrégulière, reconstitution dans les 5 ans après coupe rase, délai de 2 hivers avant de reboiser en résineux ; les âges de première éclaircie et de récolte sont rappelés sans être contrôlés (l'application ne relève pas l'âge). Ce schéma ne donne ni matrice des itinéraires, ni surface maximale de coupe rase, ni seuil de surface terrière : rien n'est inventé, les notes du rédacteur le disent. Stations : aucun guide de stations propre aux Landes de Gascogne n'a été trouvé ; stations_landes_gascogne.json reprend les trois types de landes du SRGS et le tableau des lisières feuillues du CNPF (2022), est marqué « à titre indicatif » et n'est chargé seul que dans la sylvoécorégion F21. Région forestière de l'IFN : lue sur la carte des régions forestières départementales de l'IGN (données hors Git, data/reference/ign-regions-forestieres), rien d'écrit si la couche manque ; la rubrique 5.5 cite les essences que le schéma donne pour cette région. Toujours manquants pour les Landes : carte géologique du BRGM (InfoTerre fermé) et Géorisques (en maintenance), tableaux de coupes du modèle de PSG du massif landais. Ailleurs (par exemple la Corrèze), rien ne change : aucune règle appliquée. Word et manifeste des Combes (v55) et du V2 (v78) identiques avant et après ; forêt d'essai de Commensacq vérifiée sur une copie. En local : 574 tests (21 nouveaux, test_g186.py). Docker à faire, groupé avec 22ec35f (docker-psg-2027-01-02b).
