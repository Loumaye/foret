# 5D-S1 — Sécurité transversale des accès inter-organisations

Date : 2026-10-09. Lot distinct de 5D-C2e (saisie et correction des observations de pente), ouvert à la suite de
l'inventaire statique du correctif 0029 (`5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § K.6). Migrations **0030, 0031, 0032**,
puis **0033** (décision 1 : références directes à `core.attachment`, § J) ; 0001 → 0029 inchangées (**44 migrations**).
Preuves locales : `docs/step-5/evidence/local-5d-s1-2026-10-09/` (0030 → 0032) et
`docs/step-5/evidence/local-5d-s1-refs-2026-10-09/` (0033 et seconde exécution complète).

## 0. Statut

**5D-S1 : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER — NE VAUT NI AUDIT DE SÉCURITÉ COMPLET, NI VALIDATION JURIDIQUE OU RÉGLEMENTAIRE (clôture technique 2026-10-10, § L).**

Statut antérieur (2026-10-09 → 2026-10-10) : EN COURS — VALIDATION DOCKER EN ATTENTE.

- Validation locale exécutée (PostgreSQL 16.15, sans puis avec PostGIS, environnement de l'assistant) : ce n'est **pas**
  une validation Docker. Les validations Docker ont ensuite été exécutées par l'utilisateur et archivées (§ L).
- 5D-C2e : clôturé techniquement le même jour (`5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § L). Séparation : 5D-C2e = saisie et correction des
  observations de pente (avec ses correctifs 0027 → 0029) ; 5D-S1 = sécurité transversale des accès à la base.
- Aucune donnée métier, aucune règle SRGS, aucun corpus scientifique, aucune empreinte figée modifiés ; aucune méthode
  pédologique rendue exécutable (exécutables inchangées : `slope_unit_conversion`, `wetland_soil_criterion_arrete_2008`).
- La création non idempotente des observations de pente reste inchangée (5D-C2e § I).

## A. Méthode

1. Reproduction AVANT correctif, sous les droits applicatifs réels (`foret_app`, contexte `app.set_context_for_subject`,
   RLS) : utilisateurs de `rls_audit.test.sql` — Alice (A, gestionnaire), Carol (A, collaboratrice, écriture sur PA1
   seulement), Dave (A, lecture seule, lecture sur PA2), Bob (B, gestionnaire) ; pièces 10000000-…-a1 (A, publique),
   …-a2 (A, confidentielle), …-b1 (B). Chaque cas compare un identifiant **inexistant**, **d'une autre organisation**,
   **d'une propriété non autorisée** ou **invisible** (confidentiel, brouillon) et un cas **accessible**.
2. Distinction systématique entre **différence de réponse** (oracle d'existence, d'état) et **lecture effective** de
   données (contenu, métadonnées, empreinte).
3. Correctif minimal par mécanisme, sans contournement (aucune fonction SECURITY DEFINER ajoutée : 58 → **39** sans PostGIS ; 59 → 40 avec PostGIS, la 40e étant la fonction spatiale applicative `core.check_mu_version_geo_feature`, § K), puis
   tests, mutations ciblées, concurrence à deux sessions, non-régressions.

Exploitabilité : les identifiants sont des UUID aléatoires ; un oracle d'existence exige de connaître ou de deviner
l'identifiant visé (copie d'écran, export, journal, lien partagé). La lecture de contenu, elle, est directe dès que
l'identifiant est connu.

## B. Vulnérabilités confirmées (avant 5D-S1)

| # | Mécanisme | Constat reproduit | Nature | Gravité |
|---|---|---|---|---|
| V1 | `corpus.content_document / content_citation / content_term / content_variable / content_species_group / content_rule_version`, `corpus.document_key`, `corpus.citation_key` (SECURITY DEFINER, EXECUTE ouvert à `foret_app`) | Dave (A, sans habilitation) lit le code, l'émetteur, l'édition, le **titre**, l'**extrait**, l'**énoncé**, les paramètres et l'**empreinte du fichier** d'un document privé de B, de ses brouillons, des brouillons communs et des brouillons de A qu'il ne voit pas (RLS = 0 ligne) | **lecture effective de contenu** | **Élevée** |
| V2 | `corpus.activation_check_*`, `policy_for`, `condition_operand`, `check_condition`, `rule_territory_applies`, `check_exception_scope` | métadonnées d'une autre organisation : présence d'un fichier source, politique de relecture (3 contre 2), existence et type d'un paramètre, existence d'une variable, territoire d'application, famille d'une version | lecture de métadonnées / oracle | Moyenne |
| V3 | `corpus.review` | B actif / brouillon : 42501 « Objet d'une autre organisation » ; inexistant : 23503 « absent » ; brouillon commun invisible : état de relecture révélé (« check depuis candidate ») ; **verrou FOR UPDATE posé avant le contrôle** : Carol attend la transaction de B (55P03) | oracle + attente sur un objet d'autrui | Moyenne |
| V4 | `corpus.check_citation` | document de B : 23514 « portées différentes » ; inexistant : 23503 « absent » | oracle d'existence | Faible |
| V5 | `corpus.document_attachment` | Carol (transcriptrice, non gestionnaire) cite la pièce **confidentielle** qu'elle ne voit pas : acceptée, **empreinte SHA-256 recopiée** dans son document et lisible par elle ; inexistante : 42501 | lecture de métadonnée confidentielle + oracle | Moyenne |
| V6 | `inv.before_stand_record` (SECURITY DEFINER, avant la RLS) | état cité : inexistant 23514 / actif ailleurs 23503 ; correction : 23503 / 23514 « même propriété » / 23514 « déjà remplacé » (**FOR UPDATE hors portée** : attente du verrou de B) ; libellé d'espèce de B comparé au texte fourni ; organisation déclarée étrangère : RLS contre message du trigger ; pièce source confidentielle acceptée | oracles + attente + référence confidentielle | Moyenne |
| V7 | `core.before_soil_record` (0027) — `soil_observation`, `soil_measurement`, `site_topography_observation` | pièce source confidentielle invisible acceptée pour un collaborateur ; inexistante / de B : 42501 | oracle + référence confidentielle | Faible |
| V8 | `core.before_mu_version` (SECURITY DEFINER) | version remplacée ailleurs (B ou PA2) : 23514 « déjà remplacé » ; inexistante / active ailleurs : 23503 (clé composite) ; **FOR UPDATE puis clôture** de la version d'autrui avant l'échec (annulée) : attente du verrou de B ; organisation déclarée étrangère : RLS. Après une première correction : l'**index unique** `supersedes_version_id` répondait 23505 pour une version déjà remplacée ailleurs | oracle + attente + écriture transitoire annulée | Moyenne |
| V9 | `core.attachment_link`, politique `tenant_read` (0005) | Carol lit les liens vers la pièce confidentielle (identifiant de la pièce, objet lié) et les liens vers les objets de PA2 ; Dave lit les liens de PA1 et de la pièce confidentielle | lecture de métadonnées | Moyenne |

Preuves : `00-reproduction-before-s1.txt` (27 contrôles en échec sur 42, dont 23 de fuite), `00b-concurrency-before-s1.txt`
(K1 à K3 : 55P03), `16-probe-corpus-before.txt`, `16c-probe-core-before.txt` (après : `16b`, `16d`).

## C. Corrections

### C.1 `0030_corpus_access_scope.sql` (corpus)

1. 19 fonctions de lecture passent en **SECURITY INVOKER** : appelées par l'application, elles lisent sous la RLS de
   l'appelant (corpus commun publié, objets de son organisation, portée de relecture) ; appelées depuis `corpus.review`,
   `corpus.record_manager_decision`, `corpus.promote` (SECURITY DEFINER, propriétaire), elles gardent leur comportement :
   empreintes de contenu inchangées (empreintes figées 5C 12/12).
2. `corpus.review` : l'objet n'est lu **et verrouillé** que s'il est lisible selon les règles du corpus (ACTIVE commun ou
   de l'organisation du contexte, ou portée de relecture) ; sinon une seule réponse : 42501 « Relecture : objet absent ou
   hors de la portée de l'utilisateur ». Circuit inchangé au-delà.
3. Gardes SECURITY INVOKER (rôle applicatif) : `citation_a_access` (document visible sous la RLS, sinon la réponse
   « absent » du contrôle historique) ; `source_document_a_access` (pièce visible sous la RLS, sinon « Pièce jointe d'une
   autre organisation »).

**Garde-fou 5C révisé (décision de l'utilisateur, option 1)** : `tooling/corpus/rules_5c.py` refusait toute migration
> 0019 touchant le schéma corpus. Exception **strictement nominative** `PERIMETER_5C_EXCEPTIONS` = `0030_corpus_access_scope.sql`
épinglée par son SHA-256 (`eb88c4b2…`). Toute modification du contenu invalide l'exception (refus « exception 5D-S1
invalidée ») ; le même contenu sous un autre nom est refusé ; toute autre migration touchant le corpus reste refusée.
Auto-contrôles ajoutés : TC14h (contenu de 0030 sous un autre nom → refusé), TC14i (exception épinglée puis contenu
modifié → refusé), TC14j (exception épinglée, contenu identique → accepté) ; TC14a–g et TC00 inchangés. Contre-épreuve
locale (`17-guard-5c-counterproof.txt`) : 0030 modifiée d'une ligne et copie sous un autre nom → deux refus. Motif de
l'exception : correction de sécurité V1–V5, sans modification de données, de règles, de politiques ni d'empreintes figées.

### C.2 `0031_record_access_scope.sql` (inventaire, pièces sources C1, versions d'UG)

1. Gardes SECURITY INVOKER `inv.guard_stand_write_scope` (`<table>_a_access` sur les 8 tables d'inventaire) et
   `core.guard_mu_write_scope` (`management_unit_version_a_access`) : organisation du contexte et propriété accessible en
   écriture, sinon 42501 à message fixe, sans lecture.
2. Garde SECURITY INVOKER `core.guard_source_attachment` (`<table>_a_source` sur `inv.stand_state`, `core.soil_observation`,
   `core.soil_measurement`, `core.site_topography_observation`) : appelant non gestionnaire → pièce source visible sous sa
   RLS (confidentialité), sinon la réponse historique « pièce source hors de l'organisation » (42501). Gestionnaire : la
   RLS se réduit à l'organisation, déjà vérifiée par le contrôle historique (protections 0027 conservées).
3. `inv.before_stand_record` et `core.before_mu_version` remplacées à l'identique sauf : état cité, libellé d'espèce et
   enregistrement remplacé cherchés dans l'organisation et la propriété de la ligne ; état cité absent → 23503 (message
   fixe), remplacé → 23514 (historique) ; version d'UG remplacée absente de la portée → 23503 (message fixe) **avant**
   l'index unique ; auto-supersession → CHECK historique (23514). Verrous FOR UPDATE conservés, sur la portée seulement.

### C.3 `0032_attachment_link_visibility.sql` (lecture des liens)

Politique `tenant_read` de `core.attachment_link` : organisation **et** pièce visible sous la RLS de l'appelant **et**,
pour les 23 types vérifiés par `check_attachment_link_org` / garde 0029, objet lié visible (fonction SECURITY INVOKER
`core.attachment_link_entity_visible`). Gestionnaires : accès inchangés. Écriture, gardes 0029, clés 0025, audit : inchangés.

## D. Risques examinés sans faille confirmée, ou non confirmés

| Point | Résultat de la sonde | Conclusion |
|---|---|---|
| `core.after_mu_succession` | inexistante / de B / de PA2 : même réponse 23503 (clé étrangère `(supersedes_succession_id, property_id)`, vérifiée avant le trigger AFTER) | aucune différence observée ; pas de correctif |
| `corpus.check_term`, `check_rule_version`, `check_document_link` | réponses identiques (23514) pour B, inexistant, commun | aucune fuite observée |
| `corpus.platform_counterpart`, `check_promotion_target` | même réponse pour B et inexistant ; réponse vide sans promotion | aucune fuite observée (non exécutable utilement sans habilitation plateforme) |
| Types de liens `property`, `management_unit` (non vérifiés depuis 0005) | toujours acceptés (inexistant, B, PA2) ; liens posés dans A jamais visibles par B | **aucune divulgation** (réponse identique), mais **intégrité** : un lien peut viser un objet inexistant ou d'une autre organisation ; comportement historique (UV57j) conservé — décision ouverte |
| `corpus.open_conflict`, `close_conflicts_*` | non sondés (déclencheurs sur des lignes de l'organisation) | non confirmé |

## E. Tests et mutations

- `packages/db/test/step5d_s1_access_scope.test.sql` (lancé par `test-db.sh`) : **42 contrôles S1** — S01 à S04
  structure ; C01 à C09 lecture du corpus (dont C02 et C09 : accès légitimes au corpus commun et à la portée de
  relecture) ; R01 à R03 relecture ; W01 à W04 écriture du corpus ; I01 à I07 inventaire ; SA01, SA02 pièces sources C1 ;
  U01 à U03 versions d'UG ; L01 à L06b lecture des liens ; N01 aucune modification ; X01 gardes 0027 / 0028 / 0029 ; 99.
- `packages/db/test/step5d_s1_concurrency.sh` : K1 (inventaire), K2 (versions d'UG), K3 (relecture) — aucune attente sur
  un verrou hors portée ; K4 témoin (attente légitime, 55P03) ; K5 aucune écriture persistante.
- `packages/db/scripts/selftest-s1-access-scope-mutations.sh` (ajouté à `run-db-tests.sh`) : **21 mutations** — 9 fonctions
  du corpus remises en SECURITY DEFINER, réintroduction exacte de `corpus.review` (0015), `inv.before_stand_record` (0021),
  `core.before_mu_version` (0020), gardes supprimées / en SECURITY DEFINER / affaiblies, politique de lecture des liens
  ramenée à l'organisation, visibilité de l'objet lié neutralisée ; puis la concurrence.
- Garde-fou 5C : TC14h, TC14i, TC14j (`rules-selftest-t2c` : 30 contrôles au lieu de 27).
- Décision 1 (0033) : `step5d_s1_attachment_refs.test.sql` (89 contrôles S1R) et
  `selftest-s1-attachment-refs-mutations.sh` (14 cas, ajouté à `run-db-tests.sh`) — détail au § J.4.

Tests historiques ajustés (conséquences directes et documentées) :

| Fichier | Contrôle | Avant | Après | Motif |
|---|---|---|---|---|
| `step5c_effect_exception.test.sql` | QX14 (relation vers une règle de B) | 42501 | 23503 | l'attendu codait l'oracle : QX11 (règle inexistante) attend 23503 ; la réponse est désormais identique |
| `step5d_c2e_attachment_scope.test.sql` | C2EA-L02b | pièce du lien lue par Dave | « invisible » | 0032 : Dave (lecture sur PA2) ne voit plus le lien d'un objet de PA1 ; l'absence de modification reste prouvée par C2EA-N01 |
| `tooling/pedo/slope-entry-e2e.sh` | PE21 | 40 migrations | 44 (43 avant 0033) | décompte |

## F. Résultats locaux (pas une validation Docker)

Seconde exécution complète, après 0033 (`local-5d-s1-refs-2026-10-09/`) ; les chiffres non mentionnés comme modifiés
sont identiques à la première exécution (`local-5d-s1-2026-10-09/`).

| Chaîne | Résultat local |
|---|---|
| Reproduction sans 5D-S1 (base après 0029) | 27 contrôles S1 en échec sur 42 (23 de fuite + 4 de structure) ; concurrence K1 à K3 en échec (55P03) |
| tsc ; pureté | 0 erreur ; aucune violation |
| Ordre des migrations | OK (**44** fichiers ; 43 avant 0033) |
| `test-db.sh` | base **1462/1462** (sans PostGIS) : 1331 + 42 S1 + 89 S1R (1373 avant 0033) |
| Tests unitaires | 277/277 |
| Auto-contrôle 5D-S1 (0030 → 0032) | **PASS, 21/21 mutations détectées ; concurrence 5/5** (inchangé avec 0033) ; **25/25** après le correctif S1-S02 (§ K) |
| Auto-contrôle 5D-S1 références aux pièces (0033) | **PASS, 14/14** (contre-épreuve Z00 comprise) ; contre-épreuve directe sans 0033 : 30 contrôles S1R en échec sur 89 |
| Exception 0030 du garde-fou 5C | 5/5 (P1, N1 à N4, § J.6) ; TC14h, TC14i, TC14j dans T2c 30/30 |
| Auto-contrôles 5D-C2e 0029 ; 0028 ; 0027 | 10/10 et 3/3 ; 12/12 et 6/6 ; 8/8 |
| Auto-contrôles D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b | 10/10, 12/12, 15/15, 24/24, 19/19, 22/22, 16/16 |
| 5D-C2e bout en bout ; mutations saisie | 24/24 ; 14/14 |
| 5D-C2d ; 5D-C2c | 21/21 et 12/12 ; 20/20 et 14/14 |
| 5B (`run-5b.sh`, `selftest-5b.sh`) | Statut 5B : PASS — 290/290 ; BLOCKED 2 ; INFO 20 (identique au résultat archivé) ; auto-contrôle 13/13 |
| 5C (`run-5c.sh`) | Statut 5C : PASS — T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; **empreintes figées 12/12** ; auto-contrôle T2c 30/30 (27 + TC14h, TC14i, TC14j) |
| 5D-A (`run-5da.sh`) | Statut 5D-A : PASS — run-5c PASS ; 10/10 ; inventaire 12/12 ; 23/23 altérations détectées ; empreintes figées 12/12 |
| Combes | 26/26 |
| Méthodes ; SECURITY DEFINER | 2 exécutables inchangées, autres METADATA_ONLY ; 58 → **39** sans PostGIS, 59 → 40 avec PostGIS (§ K) ; inchangé par 0033 |

Sans l'exception du garde-fou (première exécution locale) : `run-5c.sh` en échec sur TC00 et TC14g (« migration
postérieure à 0019 touchant le périmètre figé 5C : 0030 ») ; c'est ce constat qui a conduit à la décision du § C.1.

## G. Validation Docker attendue (poste de l'utilisateur, une commande à la fois)

**Exécutée par l'utilisateur (2026-10-09 / 2026-10-10) : résultats au § L.** Le texte ci-dessous est conservé tel qu'écrit
avant l'exécution (attendus). Les journaux ont finalement été enregistrés dans le dossier commun
`docs/step-5/evidence/docker-5d-c2e-2026-10-08/` (le dossier suggéré ci-après n'a pas été créé).

Dossier de preuves suggéré : `docs/step-5/evidence/docker-5d-s1-2026-10-09/`. Commandes (une à la fois, après lecture du
résultat précédent) :

```powershell
docker compose run --rm runner run-4d 2>&1 | Tee-Object -FilePath "docs/step-5/evidence/docker-5d-s1-2026-10-09/run-4d.log"
```

Attendus de `run-4d` (aucun n'est acquis) : **44 migrations** ; base **1553/1553** (1422 attendus après 0029, + 42
contrôles S1, + 89 contrôles S1R ; 91 contrôles spatiaux sous PostGIS non exécutés localement) ; auto-contrôles historiques inchangés (D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22,
C2b2b 16/16) ; 5D-C2c 20/20 et 14/14 ; 5D-C2d 21/21 et 12/12 ; 5D-C2e 24/24 et 14/14 ; 0027 8/8 ; 0028 12/12 et 6/6 ;
0029 10/10 et 3/3 ; dernière ligne : **Concurrence 5D-S1 : 5/5 PASS** puis
**AUTO-CONTRÔLE 5D-S1 (0030 → 0032) : PASS (témoin 100 % PASS, 25/25 mutations détectées ; concurrence 5/5)** (25 depuis
le correctif S1-S02 du § K ; 21 lors de la première exécution Docker), puis en
dernière ligne **AUTO-CONTRÔLE 5D-S1 RÉFÉRENCES AUX PIÈCES (0033) : PASS (témoin 100 % PASS, 14/14 mutations détectées,
contre-épreuve Z00 comprise)**. Un écart sur le décompte de la base (1553) sera à analyser avant toute conclusion.

Ensuite `run-5b` (Statut 5B : PASS — 290/290 ; BLOCKED 2 ; INFO 20 ; auto-contrôle 13/13), `run-5c` (Statut 5C : PASS ;
T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 ; `rules-selftest-t2c.jsonl` 30/30), `run-5da`
(Statut 5D-A : PASS), selon l'ordre habituel. Attendus à confirmer sous Docker.

## H. Risques ouverts et décisions humaines

1. **Références à `core.attachment` hors du périmètre corrigé** : **traité par 0033** (décision 1, § J) pour le
   rattachement et la révélation d'existence sur huit tables ; `gov.data_export` sans défaut confirmé. **Reste ouvert** :
   lecture de l'identifiant d'une pièce confidentielle dans les lignes lisibles (§ J.5, refonte, décision demandée).
2. **Types de liens non vérifiés** (`property`, `management_unit`, …) : intégrité seulement (§ D) — **reporté à un lot
   dédié** (décision 2) ; comportement historique et UV57j inchangés ; problème **non résolu**.
3. **Oracles par nom de contrainte ou par index unique** en général : 5D-S1 les traite pour les chemins corrigés ;
   une revue systématique des clés simples doublées d'une clé composite n'est pas faite (refonte exclue).
4. `corpus.open_conflict` et les déclencheurs de clôture de conflits : non sondés.
5. Fonctions SECURITY DEFINER restantes (39 hors spatial ; + `core.check_mu_version_geo_feature` avec PostGIS, § K) : non refondues ; celles du § B sont corrigées, les autres ont été classées
   dans l'inventaire de 5D-C2e § K.6.

## I. Limites de la vérification

- Exécutions locales sans PostGIS (contrôles spatiaux non exécutés) ; PostgreSQL 16.15 ; aucune exécution Docker.
- Sondes et tests sur données SYNTHÉTIQUES ; les messages comparés sont ceux de PostgreSQL 16 (langue anglaise pour les
  erreurs internes).
- Concurrence : délais fixes (1 s de `lock_timeout`, 3 s de transaction ouverte) ; un environnement très chargé pourrait
  fausser K4 (témoin) sans affecter la sécurité.
- L'analyse du garde-fou 5C reste textuelle (comme avant) ; l'exception repose sur l'empreinte exacte du fichier.

## J. Décision 1 — références directes à `core.attachment` (migration 0033)

Décisions de l'utilisateur (2026-10-09) : (1) sécuriser dans 5D-S1 les neuf références à `core.attachment` signalées au
§ H.1, sans étendre l'intervention à d'autres domaines ; (2) liens `property` / `management_unit` reportés à un lot dédié,
**risque ouvert** (UV57j inchangé, problème **non résolu**) ; (3) exception du garde-fou 5C limitée à 0030 (§ J.6).

### J.1 Méthode

Sonde `sondes/probe-refs.sql` (+ `fixture-refs.sql`) sur une copie de la base de test **avant** 0033 (0001 → 0032), puis
après. Chemin applicatif réel (`foret_app`, contexte, RLS). Pour chaque table : Carol (collaboratrice, écriture sur PA1
seulement, ne voit pas la pièce confidentielle a2), Dave (lecture seule, lecture sur PA2), Bob (gestionnaire de B
écrivant dans A), Alice (gestionnaire de A). Pièces : a1 (A, publique), a2 (A, confidentielle), b1 (B), ff (inexistante).
Politiques effectives relevées dans `pg_policies` (et non présumées) :

| # | Table . colonne | Écriture (RLS) | Gardes BEFORE existantes |
|---|---|---|---|
| 1 | `core.geo_import.original_attachment_id` | organisation + `app.can_write()` (pas de propriété) | — |
| 2 | `core.property_commitment.attachment_id` | organisation + écriture sur la propriété | — |
| 3 | `core.data_provenance.source_attachment_id` | idem | — |
| 4 | `core.reconstruction_finding.source_attachment_id` | idem | — |
| 5 | `core.declared_stand_description.source_attachment_id` (NOT NULL ; UNIQUE propriété + pièce + type) | idem | — |
| 6 | `inv.inventory_campaign.source_attachment_id` | idem | `inventory_campaign_protocol` |
| 7 | `inv.import_batch.source_attachment_id` | idem | `import_batch_guard` (mise à jour : validation seulement, 42501) |
| 8 | `inv.plot_revision.source_attachment_id` | idem | `plot_revision_check`, `plot_revision_immutable` (42501) |
| 9 | `gov.data_export.attachment_id` | organisation + `app.can_manage()` (gestionnaires) | — |

### J.2 Comportement avant / après (sondes `probe-refs-before.txt`, `probe-refs-after.txt`)

| Cas | Avant 0033 (tables 1 à 8) | Après 0033 (tables 1 à 8) |
|---|---|---|
| Pièce accessible (a1) | acceptée | acceptée (inchangé) |
| Pièce confidentielle non visible (a2), collaboratrice | **acceptée** (rattachement d'une pièce invisible) | 23503 « <table> : pièce jointe absente ou hors de la portée de l'utilisateur » |
| Pièce de B (b1) | 23503, clé `…_same_org_fkey` | même 23503, même message fixe |
| Pièce inexistante (ff) | 23503, clé `…_id_fkey` (**le nom de la clé distinguait « autre organisation » de « inexistante »**) | même 23503, même message fixe |
| Mise à jour vers a2 / b1 / ff (tables 1 à 6) | a2 **acceptée** ; b1 et ff distingués par le nom de la clé | refus identique (23503, message fixe) |
| Mise à jour (tables 7, 8) | 42501 garde du lot / immuabilité | inchangé (garde 0033 nommée pour s'exécuter après) |
| Propriété non autorisée (PA2), tables 2 à 8 | 42501 RLS (8 : 23514 « Lot d'import … validé ou inexistant ») | inchangé, identique quelle que soit la pièce |
| Lecture seule (Dave) | 42501 RLS | inchangé |
| Bob écrivant dans A | 42501 RLS (6 : 23503 protocole ; 8 : 23514 lot) | inchangé |
| Gestionnaire (Alice) : a2 | acceptée (légitime) | acceptée (inchangé) |
| Gestionnaire : b1 / ff | distingués par le nom de la clé | refus identique (23503, message fixe) |
| Collaboratrice corrigeant une ligne qui cite a2 (posée par un gestionnaire), pièce inchangée | acceptée | acceptée (inchangé : valeur non modifiée non contrôlée) |
| `geo_import` (1) hors propriété | org + `can_write` : Carol peut importer sans propriété | inchangé (règle de la table conservée) |

`gov.data_export` (9) : écriture réservée aux gestionnaires (Carol : 42501 RLS) ; la colonne n'a **que** la clé composite :
pièce de B et pièce inexistante donnent la même réponse (`data_export_attachment_same_org_fkey`) ; les gestionnaires
voient les pièces confidentielles de leur organisation. **Aucun défaut confirmé : table non modifiée** (contrôles S1R-E1,
S1R-E2 du comportement historique).

### J.3 Correction (`0033_attachment_reference_scope.sql`)

Une fonction SECURITY INVOKER `core.guard_attachment_reference()` paramétrée par table (`TG_ARGV` : colonne, portée), et
non une garde unique présumée valable partout : la portée reproduit la politique d'écriture **effective** de chaque table
(`org_write` pour `geo_import`, `property_write` pour les sept autres). Déclencheurs `<table>_zz_attachment_scope`
BEFORE INSERT OR UPDATE OF `<colonne>`, nommés pour s'exécuter **après** les gardes BEFORE existantes. Pour `foret_app` :
si la ligne ne satisfait pas la politique d'écriture, la garde se tait (la RLS refuse ensuite, réponse historique) ; sinon
une pièce non NULL, **nouvelle ou modifiée**, doit être visible sous la RLS de l'appelant, faute de quoi 23503 avec un
message fixe. Inchangés : migrations 0001 → 0032 (0030 épinglée), RLS, droits, clés (14 simples, 14 composites, D116-S03),
immuabilité, audit, données ; nombre de fonctions SECURITY DEFINER inchangé (39 hors spatial, 40 avec PostGIS, § K). Pas de verrou pris : pas de contrôle de
concurrence dédié.

### J.4 Tests, contre-épreuve et mutations

- `packages/db/test/step5d_s1_attachment_refs.test.sql` (lancé par `test-db.sh`) : **89 contrôles S1R** — S01 à S03
  structure ; V01 visibilité ; I1 (accessible), I2 (confidentielle / autre organisation / inexistante : réponse
  identique), I3 (propriété non autorisée), U1, U2 (mises à jour), K1 (correction légitime d'une ligne citant une pièce
  confidentielle) ; D1 (lecture seule) ; B1 (autre organisation) ; M1 à M3 (gestionnaire) ; E1, E2 (`gov.data_export`) ;
  N01 (aucune modification sur refus) ; 99. Aucune dépendance aux fonctions `th.d1_*`.
- Contre-épreuve (base 0001 → 0032, sans 0033) : **30 contrôles en échec sur 89** — S01, S02, I2-1 à I2-8, U1-1 à U1-6,
  M2-1 à M2-8, M3-1 à M3-6 ; les 59 autres (comportements à conserver) passent avant comme après.
- `packages/db/scripts/selftest-s1-attachment-refs-mutations.sh` (ajouté à la fin de `run-db-tests.sh`) : **14 cas**
  — Z00 contre-épreuve (0033 retirée), Z01 gestionnaires exemptés, Z02 portée ignorée, Z03 `can_write` omis, Z04 droit
  sur la propriété omis, Z05 valeur inchangée contrôlée, Z06 SECURITY DEFINER, Z07 code 42501, Z08 garde avant la garde
  du lot, Z09 INSERT seulement, Z10 garde supprimée (révision de placette), Z11 portée de `geo_import` erronée, Z12 garde
  désactivée, Z13 mauvaise colonne. Bases jetables `foret_s1r_mut_*`.
- Non-régression D1-16 : les attendus R0x (23503 pour une pièce de B ou inexistante, 42501 de la garde du lot et de
  l'immuabilité, 42501 RLS pour R04-L2, 23503 pour R04-L3, 23503 pour R15) sont inchangés ; auto-contrôle D1-16 22/22.

### J.5 Risques ouverts liés (non corrigés, décision humaine)

1. **Lecture de l'identifiant d'une pièce confidentielle** : un collaborateur qui lit une ligne (provenance, engagement,
   campagne, révision, export…) citant une pièce confidentielle voit son identifiant (pas son contenu : la pièce
   elle-même reste invisible sous la RLS). Le corriger suppose un masquage de colonnes ou des vues dédiées sur ces neuf
   tables : **refonte**, non entreprise — **décision demandée**.
2. Liens `property` / `management_unit` : **reportés** (décision 2), comportement historique et UV57j inchangés,
   problème **non résolu**.
3. Le message fixe de 0033 n'est pas celui des autres gardes (« pièce source hors de l'organisation », 42501 en 0031) :
   chaque table garde une réponse unique ; harmonisation non entreprise.

### J.6 Exception du garde-fou 5C (décision 3) — dérogation contrôlée du lot 5D-S1

L'exception reste **limitée au fichier `0030_corpus_access_scope.sql`**, épinglée par son SHA-256
(`eb88c4b277148743aabcbf394d21efa3d9de8361355e76d7834c0b6b6965b5ea`) ; elle devient invalide si le fichier change ou si le
même contenu apparaît sous un autre nom ; les 12 empreintes figées 5C sont intactes ; le garde-fou n'est **jamais**
désactivé globalement. 0033 ne touche pas le périmètre 5C et ne bénéficie d'aucune exception. Contrôles locaux
(`exception-0030.txt`) : P1 dépôt réel sans violation ; N1 0030 modifiée d'un octet → refusée (exception invalidée) ;
N2 contenu exact sous `0034_copie.sql` → refusé ; N3 0030 renommée → refusée ; N4 nouvelle migration corpus → refusée ;
plus TC14h, TC14i, TC14j dans `rules-selftest-t2c` (30/30).

## K. Première exécution Docker (`run-4d`) : échec de S1-S02 — analyse et correctif du contrôle

Résultat réel rapporté par l'utilisateur (journal Docker non modifié ici) : 44 migrations appliquées, second passage
correct, base **1552/1553**, un seul échec, `run-4d` arrêté avec le code 1 :
`FAIL S1-S02 … attendu 19/19|true,true,true|39, obtenu 19/19|true,true,true|40`.

### K.1 Cause exacte

- L'ancien S1-S02 comptait **toutes** les fonctions SECURITY DEFINER de la base (`SELECT count(*) FROM pg_proc WHERE
  prosecdef`). L'attendu 39 (et le « 58 → 39 » de la documentation) provenait des exécutions locales **sans PostGIS**.
- Avec PostGIS, `migrate.sh` applique en plus les migrations spatiales `NNNNs_*.sql`. L'une d'elles,
  `0020s_mu_versions_spatial.sql` (5D-D1b, historique, non modifiée), crée une fonction applicative SECURITY DEFINER.
- Reproduction locale avec PostGIS 3.4.2 installé dans l'environnement de l'assistant (image Docker du projet :
  `postgis/postgis:16-3.4`) : `test-db.sh` → **1553 contrôles, 1552 PASS, 1 FAIL : S1-S02, même message** que sous Docker
  (`evidence/local-5d-s1-docker-s02-2026-10-09/00-test-db-postgis-before.txt`).
- Différence des inventaires (avec PostGIS / sans PostGIS, même dépôt 0001 → 0033) : **une seule fonction en plus,
  `core.check_mu_version_geo_feature()`**. Avant 5D-S1 (0001 → 0029) sous PostGIS : 59 fonctions ; après : 40
  (59 − 19). Sans PostGIS : 58 → 39. Les 39 autres fonctions sont strictement identiques dans les deux cas (même
  empreinte de liste).
- **Aucune fonction d'extension n'est en cause** : PostGIS 3.4.2, pgcrypto, citext, btree_gist et plpgsql n'ont aucune
  fonction SECURITY DEFINER (0 membre d'extension parmi les 40).

### K.2 Fonction identifiée

| Élément | Valeur |
|---|---|
| Schéma, nom, signature | `core.check_mu_version_geo_feature()` RETURNS trigger, plpgsql |
| Origine | migration applicative `0020s_mu_versions_spatial.sql` (5D-D1b) ; appliquée seulement si PostGIS est présent ; documentée dans `5D_D1_IMPLEMENTATION.md` |
| Privilèges | SECURITY DEFINER, propriétaire `foret_owner`, `search_path = pg_catalog, pg_temp` ; EXECUTE accordé à PUBLIC par défaut (fonction de déclencheur, non appelable directement) |
| Usage | déclencheur `management_unit_version_c_geo_feature` BEFORE INSERT sur `core.management_unit_version` : l'entité SIG citée (`geo_import_feature_id`) doit appartenir à l'organisation de la ligne, sinon 23503 « entité SIG … introuvable dans l'organisation » |
| Pourquoi DEFINER | contrôle d'organisation écrit en 5D-D1b sur le modèle des autres déclencheurs de l'époque |

Risque (sonde `probe-geo-feature.txt`, chemin applicatif réel, PostGIS) : la fonction ne lit qu'avec le filtre
`organization_id = NEW.organization_id` ; la garde INVOKER `management_unit_version_a_access` (0031), qui s'exécute avant,
impose l'organisation du contexte ; la RLS de lecture de `core.geo_import_feature` pour `foret_app` se réduit à
l'organisation. La lecture privilégiée voit donc exactement ce que l'appelant voit. Constaté : entité de B et entité
inexistante → **réponse identique** (23503, même message) pour un gestionnaire et pour une collaboratrice ; Bob
écrivant dans A → 42501 de la garde, identique quelle que soit l'entité. **Aucune fuite ni oracle constaté.** Aucune
modification de la fonction n'est nécessaire pour la sécurité ; la passer en SECURITY INVOKER serait possible par une
nouvelle migration spatiale, mais n'est pas entreprise (hors périmètre, décision humaine si souhaité).

### K.3 Correctif (contrôle seulement ; aucune migration modifiée ou ajoutée)

`step5d_s1_access_scope.test.sql`, S1-S02 : l'attendu 39 est **conservé** pour l'inventaire applicatif hors spatial, et
le contrôle devient précis :

1. Périmètre : toute fonction SECURITY DEFINER, sauf les membres d'une extension situés **dans le schéma de cette
   extension** (une fonction d'un schéma applicatif rattachée à une extension reste comptée).
2. Hors spatial : **exactement 39 fonctions**, liste figée par son empreinte md5 (`127341cf…`, liste en commentaire dans le
   test) — identique avec et sans PostGIS ; une fonction privilégiée ajoutée, ou un échange DEFINER / INVOKER à nombre
   constant, est détecté.
3. Spatial : `core.check_mu_version_geo_feature()` présente et SECURITY DEFINER **si et seulement si** 0020s est
   appliquée (`meta.schema_migration`).

Attendu constant : `19/19|true,true,true|39:127341cfc2db147c3c3642c04a1fad2c|spatial conforme`.

Régressions ajoutées à `selftest-s1-access-scope-mutations.sh` (21 → **25** mutations) : Z22 nouvelle fonction
SECURITY DEFINER applicative ; Z23 échange DEFINER / INVOKER à nombre constant ; Z24 inventaire spatial incohérent
(avec PostGIS : la fonction spatiale perd DEFINER ; sans PostGIS : une fonction privilégiée de ce nom apparaît) ; Z25
fonction privilégiée d'un schéma applicatif rattachée à l'extension citext (tentative de masquage). Toutes ciblent
S1-S02 et doivent être détectées avec et sans PostGIS.

### K.4 Résultats locaux après correctif (pas une validation Docker)

PostGIS 3.4.2 installé dans l'environnement de l'assistant (PostgreSQL 16.15 ; Docker : 16.4 avec l'image
`postgis/postgis:16-3.4`). Preuves : `evidence/local-5d-s1-docker-s02-2026-10-09/`.

| Chaîne | Avec PostGIS | Sans PostGIS |
|---|---|---|
| Base (`test-db.sh`) | **1553/1553** (avant correctif : 1552/1553, S1-S02 seul en échec, comme sous Docker) | **1462/1462** |
| S1-S02 obtenu | `19/19\|true,true,true\|39:127341cf…\|spatial conforme` | identique |
| Auto-contrôle 5D-S1 (0030 → 0032) | **25/25**, concurrence 5/5 | **25/25**, concurrence 5/5 |
| Auto-contrôle 0033 | 14/14 | 14/14 |
| Autres chaînes (tsc, unitaires 277/277, 0027–0029, D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b, C2c, C2d, C2e, 5B, 5C T2c 30/30 et empreintes 12/12, 5D-A, Combes, exception 0030 5/5) | PASS (exécution complète) | non relancées (inchangées depuis la seconde exécution complète, § F) |

Migrations : 44 fichiers, aucun modifié ni ajouté par ce correctif ; 0030 toujours `eb88c4b2…`.

### K.5 Relance Docker (à l'initiative de l'utilisateur ; exécutée ensuite : `run-4d-2.log`, § L)

Le premier journal (`evidence/docker-5d-c2e-2026-10-08/run-4d.log`, SHA-256 `3905ce0e…`) n'est pas modifié. La
relance écrit dans un **nouveau fichier** (`run-4d-2.log`). Attendus : 44 migrations ; base **1553/1553** ; S1-S02 PASS ;
**AUTO-CONTRÔLE 5D-S1 (0030 → 0032) : PASS (… 25/25 mutations détectées ; concurrence 5/5)** ; dernière ligne
**AUTO-CONTRÔLE 5D-S1 RÉFÉRENCES AUX PIÈCES (0033) : PASS (… 14/14 …)**.

## L. Clôture technique (2026-10-10) — résultats Docker constatés

Preuves Docker communes à 5D-C2e et 5D-S1 : `docs/step-5/evidence/docker-5d-c2e-2026-10-08/`, `MANIFEST.md` et
`SHA256SUMS.txt` (journaux non modifiés, non déplacés, non dupliqués ; vérifiés en lecture seule). Serveur Docker :
PostgreSQL 16.4 + PostGIS (`postgis/postgis:16-3.4`). Seuls les résultats lus dans les journaux sont repris ici.

| Journal | SHA-256 | Résultat constaté |
|---|---|---|
| `run-4d.log` (1er essai, **conservé**) | `3905ce0e18a710f23c76896d5393f0585eb09654a0d9834596ed62daf56c6b82` | **FAIL**, code 1 : 44 migrations ; base 1552/1553 ; seul échec **S1-S02** (attendu `…\|39`, obtenu `…\|40`) ; analyse et correctif du contrôle au § K |
| `run-4d-2.log` (2e essai) | `ba30794ab187b6bb6b003bd6600ca2547a05a893f0d512f70ce461ec1924012b` | **PASS** : 44 migrations (0030 → 0033 et spatiales appliquées, second passage idempotent) ; base **1553/1553** (dont S1 42/42 et S1R 89/89 ; S1-S02 PASS) ; **Concurrence 5D-S1 5/5** ; **AUTO-CONTRÔLE 5D-S1 (0030 → 0032) 25/25** (Z01 → Z21, et Z22 → Z25 ciblant S1-S02) ; **AUTO-CONTRÔLE 5D-S1 RÉFÉRENCES AUX PIÈCES (0033) 14/14**, contre-épreuve Z00 comprise ; 0027 8/8, 0028 12/12 et 6/6, 0029 10/10 et 3/3 ; D1, D2a, C1, C2a, C2b2a, D1-16, C2b2b, C2c, C2d, C2e PASS ; Combes 26/26 ; harnais 4/4 |
| `run-5b.log` | `2cff817a427ed42490cb76a4e1dc1f8079e90d8e67ea7a5cc537f31272189248` | **PASS** : 290/290 ; BLOCKED 2 (B16, B34) ; INFO 20 ; 13/13 |
| `run-5c.log` | `771cb184b8deb9073f355d7d195eb6aa845fdbd3fc755f1296244e5b1593b9d8` | **PASS** : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; **empreintes figées 12/12** ; auto-contrôle T2c **30/30** (TC14h, TC14i, TC14j : exception nominative de 0030) ; C51 PASS |
| `run-5da.log` | `b09e2be0ea921d80e2c974c494b1ad3dfeb1e7b1a5370f865c03a53c9b6c3e7b` | **PASS** : inventaire 12/12 (632 entrées) ; 23/23 ; 5D-A1 10/10 ; non-régression 5C ; empreintes 12/12 |

Codes de sortie 0 des quatre exécutions réussies : rapportés par l'utilisateur ; seul le code 1 du premier essai est
inscrit dans un journal.

### L.1 Ce qui est démontré (périmètre technique testé)

| Élément | Preuve |
|---|---|
| Migrations 0030 → 0033 appliquées et idempotentes ; 0001 → 0029 inchangées ; 0030 inchangée (`eb88c4b2…`) | `run-4d-2.log` (ordre 44 fichiers, second passage) ; S1-S01, S1R-S01 |
| Corrections V1 → V9 (corpus, relecture, inventaire, pièces sources, versions d'UG, lecture des liens) | S1 42/42 ; 21 mutations Z01 → Z21 ; concurrence 5/5 (§ B, § C, § E) |
| Références directes à `core.attachment` (8 tables gardées, `gov.data_export` sans défaut confirmé) | S1R 89/89 ; 14/14 avec contre-épreuve (§ J) |
| Correction de S1-S02 : inventaire figé des 39 fonctions SECURITY DEFINER applicatives hors spatial, règle spatiale (`core.check_mu_version_geo_feature`, 0020s, présente si et seulement si 0020s est appliquée), fonctions d'extension exclues seulement dans leur propre schéma | S1-S02 PASS sous Docker (PostGIS) ; mutations Z22 → Z25 détectées ; PASS local sans PostGIS (§ K.4) |
| Garde-fou 5C : exception strictement nominative de 0030 épinglée par SHA-256 ; 12 empreintes figées intactes | `run-5c.log` (T2c 30/30, C51, empreintes 12/12) ; `run-5da.log` |
| Non-régression 4D, 5B, 5C, 5D-A | les quatre journaux |

### L.2 Inventaire des fonctions privilégiées après 5D-S1

- 39 fonctions SECURITY DEFINER applicatives hors spatial (liste en commentaire de S1-S02, empreinte
  `127341cfc2db147c3c3642c04a1fad2c`), plus `core.check_mu_version_geo_feature()` quand 0020s est appliquée (40 sous
  Docker). Avant 5D-S1 : 58 sans PostGIS, 59 avec. Aucune fonction d'extension SECURITY DEFINER constatée.
- Ces fonctions n'ont pas été refondues : seules celles du § B l'ont été. La fonction spatiale a été sondée (§ K.2) :
  aucune fuite constatée ; son passage en SECURITY INVOKER n'est pas engagé (décision humaine).

### L.3 Limites et risques résiduels (documentés, non traités, aucun nouvel audit ouvert)

1. **Identifiant d'une pièce confidentielle visible** dans les lignes lisibles qui la référencent (provenance,
   engagement, campagne, révision, export…) ; le contenu de la pièce reste invisible. Correction = masquage de colonnes,
   refonte (§ J.5) — décision humaine.
2. **Intégrité de certains types de liens de pièces jointes** (`property`, `management_unit`, …, non vérifiés depuis
   0005) : reporté à un lot dédié (décision 2), UV57j inchangé, **non résolu**.
3. **`app.can_access_property`** renvoie vrai pour un gestionnaire quelle que soit la propriété demandée (y compris d'une
   autre organisation ou inexistante) ; la contrainte d'organisation de la ligne et les clés composites referment le
   passage avec une réponse identique (constat de § K, aucun oracle relevé) ; comportement non modifié.
4. Oracles par nom de contrainte ou par index unique : traités pour les chemins corrigés seulement (§ H.3) ;
   `corpus.open_conflict` et les déclencheurs de clôture de conflits non sondés (§ H.4).
5. Messages de refus non harmonisés entre gardes (§ J.5.3).
6. Réussite technique ≠ validation scientifique, juridique ou réglementaire ; corpus SRGS 5C toujours DRAFT /
   candidate, aucune approbation humaine simulée ; B16 et B34 toujours BLOCKED ; aucune méthode pédologique nouvelle
   exécutable, paramètres Bruand non acquis.
7. **Aucune affirmation de sécurité complète, de mise en production ni de conformité réglementaire.** Les tests portent
   sur des données synthétiques et les chemins applicatifs exercés.

### Ajout du 2026-12-11 : seconde exception nominative (décision N1-Q4)

Sur décision de l'utilisateur (11/12, 9 h 03 Paris), `PERIMETER_5C_EXCEPTIONS` contient aussi
`0045_species_combes_additions.sql` (lot 4C-D6), épinglée par son SHA-256 (`e25fd2fb…`). Motif : faux positif du motif
P2 « ref.species_group », atteint seulement par le nom de colonne `species_group` dans l'INSERT de `ref.species` ; la
migration n'écrit que dans `ref.species` et `ref.species_name`. Mêmes conditions que pour 0030 (nom exact, contenu
exact). Contrôles : `evidence/local-5d-n1q4-2026-12-11/controles.txt` (assistant, PAS une validation Docker).
