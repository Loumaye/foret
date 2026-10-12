# 5D-D2b.1 — Protocole de mesure étendu : clôture technique documentaire (2026-10-12)

**5D-D2b.1 — IMPLÉMENTATION TECHNIQUE TERMINÉE ; CAMPAGNE DOCKER PASS (4/4) ; CLÔTURE TECHNIQUE DOCUMENTÉE ;
ACTIVATION DES PROTOCOLES RÉELS SOUMISE AUX VALIDATIONS RESTANTES.**

Opération exclusivement documentaire, fondée sur les preuves existantes : aucune modification de code, de migration, de
test, de script Docker, de configuration, de données Combes, d'empreinte, de corpus SRGS / CNPF ou de document
pédologique / floristique ; Docker et les tests n'ont pas été relancés ; aucun commit (le dossier n'est pas un dépôt Git).

## A. Objet et périmètre

Lot 5D-D2b.1 (autorisation d'implémentation du 2026-10-11) : socle technique du protocole de mesure étendu de
l'inventaire — vocabulaires techniques, versions de méthode, référentiels de catégories de taille, profils de mesure
(seuils, instruments, règles de limite, facteur de surface terrière), détails et lectures de mesure par arbre, moteur de
calcul pur et exécutions de calcul explicites, constats (jamais de correction). Détail : `5D_D2B1_IMPLEMENTATION.md`
§ A à § H ; conception : `5D_D2_PEUPLEMENT_INVENTAIRE.md`.

Hors périmètre : D2b.2 à D2b.5, D3, station / sol / flore, toute activation d'un protocole ou référentiel réel.

## B. Livrables (inchangés par la clôture)

| Livrable | Contenu |
|---|---|
| `0034_inventory_measurement_reference.sql` (`ref`) | vocabulaires (8 sujets, 61 termes, TECHNICAL_ONLY), 4 versions de méthode, `size_category_referential` et définitions, `inventory_measurement_profile` + seuil / instrument / règle de limite / BAF, `measurement_threshold_inference`, `measurement_profile_finding`, branches additives de `ref.content_hash` |
| `0035_inventory_measurement_field.sql` (`inv`) | `tree_measurement_detail`, `tree_measurement_reading`, `measurement_calculation_run`, `measurement_calculated_value`, `tree_measurement_finding`, `inv.measurement_calc_input` |
| Sécurité | 17 tables, RLS forcée et audit ; 20 fonctions SECURITY INVOKER ; **aucune** fonction SECURITY DEFINER nouvelle |
| Moteur | paquet pur `@foret/measurement-engine` |
| Outillage | `tooling/inventory/run-measurement-calculation.ts`, `export-measurement.sql`, `fixture-measurement.sql`, `measurement-e2e.sh`, `selftest-measurement-engine-mutations.sh` |
| Tests | `packages/db/test/step5d_d2b1_measurement_profile.test.sql` (177 contrôles), `packages/db/scripts/selftest-d2b1-mutations.sh` |
| Modifications de l'existant (lot 1) | 3 lignes ajoutées à `docker/runner/run-db-tests.sh` ; compte de migrations PE21 (44 → 46) dans `tooling/pedo/slope-entry-e2e.sh` |

Migrations historiques 0001 → 0033 non modifiées (46 fichiers au total).

## C. Preuves Docker (exécution par l'utilisateur, vérifiée dans les journaux originaux)

Dossier : `evidence/docker-5d-d2b1-2026-10-11/` (`README.md`, `SHA256SUMS.txt` sur les quatre journaux, vérifié OK).

| Commande | Résultat lu dans le journal | Conforme au récapitulatif de l'utilisateur |
|---|---|---|
| `run-4d` | 46 migrations, 0034 / 0035 APPLIED, seconde passe idempotente ; base **1730/1730**, FAIL 0 ; préalable CA-24 PASS ; auto-contrôle D2b.1 **32/32** ; moteur **18/18** ; bout en bout mesure **12/12** ; tous les auto-contrôles historiques PASS ; spatiaux PASS ; **Combes 26/26** ; harnais 4/4 | oui |
| `run-5b` | **290/290 PASS** ; BLOCKED 2 (**B16, B34**, historiques) ; INFO 20 ; auto-contrôle 13/13 | oui |
| `run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 = **178/178** ; BLOCKED 0 ; INFO 0 ; **empreintes figées 12/12** | oui |
| `run-5da` | **5D-A1 10/10** ; inventaire **12/12** (632 entrées) ; **23/23** altérations détectées ; run-5c enchaîné PASS ; empreintes figées **12/12** après chargement ; aucune règle technique créée, aucune hors DRAFT | oui |

Points de méthode :

- Les échecs visibles dans les auto-contrôles sont ceux **provoqués** par les mutations (détectés = PASS) ; aucun témoin
  en échec.
- L'en-tête `NativeCommandError` de chaque journal est l'habillage PowerShell d'une ligne stderr de Docker, pas un échec.
- **Codes de sortie** : les journaux ne contiennent pas `CODE_SORTIE_DOCKER` ; les codes `0` sont **rapportés par
  l'utilisateur**.
- **Date d'exécution** : non établie par les journaux ; le nom du dossier (2026-10-11) n'est pas une preuve ; les
  fichiers portent des dates de modification au 2026-10-12 (07:47 → 08:11).

## D. Preuves locales antérieures (hors Docker)

`evidence/local-5d-d2b1-2026-10-11/` : typecheck OK (tsc 6.0.3, `@types/node` hors dépôt), pureté 57 fichiers,
unitaires 296/296, base 1730/1730 (PostGIS) et 1639/1639 (sans), 13 auto-contrôles SQL historiques PASS, D2b.1 32/32,
moteur 18/18, bout en bout 12/12, Combes 26/26 (`inputs_hash` golden), garde 5C sans violation. Le total unitaire
296/296 est un résultat **local** : il n'est pas affiché par les journaux Docker.

## E. Ce que la clôture établit, et ce qu'elle n'établit pas

| Validation | État |
|---|---|
| Validation **technique** du périmètre testé (schéma, RLS, audit, moteur, calcul explicite, non-régression) | **PASS** (Docker 4/4) |
| Validation **scientifique** des sources de protocole (IGN, AFI, PSDRF, CNPF…) et des choix V-01 → V-19 | **non acquise** |
| Validation des **droits** d'usage des sources et référentiels | **non acquise** |
| **Audit indépendant** du code | **non réalisé** |
| Fonctionnalités ultérieures (D2b.2 → D2b.5, D3, interface, API, intégration station / sol / flore) | **non développées** |

Aucun profil sourcé ni référentiel réel n'est chargé ; aucun profil Combes ; toutes les versions restent techniques,
sans activation réelle ; aucune validation humaine n'a été simulée.

## F. Limites et points ouverts (repris de `5D_D2B1_IMPLEMENTATION.md` § H)

1. V-01 → V-19 ouvertes ; aucun référentiel réel ni profil sourcé.
2. `PLOT_COMPARTMENT` : aucune attribution d'arbre à un compartiment → toujours `THRESHOLD_POPULATION_UNRESOLVED`
   (à cadrer avec D2b.2 / D2b.4).
3. Populations `LIVE_STEMS` / `DEAD_STANDING_STEMS` / `SPECIES_LIST` résolues seulement par interprétation CONFIRMÉE du
   libellé (0011).
4. Seuil exprimé en libellé de classe : toujours NE-09.
5. `ROUNDING_TIE_RULE_UNSPECIFIED` et la sémantique « valeur relevée » : choix d'implémentation à confirmer par François ;
   classement d'une valeur convertie (π) en double.
6. Fenêtre R-03 : version de protocole ACTIVE sans profil → tout détail refusé (RV-11) ; activation conjointe recommandée,
   non imposée.
7. `pnpm typecheck` exige `@types/node` dans `node_modules` (vérification locale faite hors dépôt).
8. Blocages d'autres lots inchangés : B16, B34 ; 5D-C2b2b EN COURS (D-19, Bruand 2004, RP 2008) ; risques résiduels
   5D-S1 ; corpus SRGS 5C DRAFT / candidate.

## G. Fichiers touchés par la clôture

| Fichier | Opération |
|---|---|
| `evidence/docker-5d-d2b1-2026-10-11/README.md` | créé |
| `evidence/docker-5d-d2b1-2026-10-11/SHA256SUMS.txt` | créé (4 journaux, non circulaire) |
| `5D_D2B1_CLOTURE.md` | créé (ce document) |
| `5D_D2B1_IMPLEMENTATION.md` | section « I. Validation Docker et clôture » ajoutée ; § A → § H conservés tels quels |
| `STATUS.md` | ligne de synthèse et section 5D-D2b.1 ajoutées ; statuts des autres lots inchangés |

Les quatre journaux `.log` sont inchangés (empreintes ci-dessus identiques à celles calculées avant toute écriture).

## H. Conclusion et suite

**5D-D2b.1 — IMPLÉMENTATION TECHNIQUE TERMINÉE ; CAMPAGNE DOCKER PASS (4/4) ; CLÔTURE TECHNIQUE DOCUMENTÉE ;
ACTIVATION DES PROTOCOLES RÉELS SOUMISE AUX VALIDATIONS RESTANTES.**

Suites possibles, **non commencées** et soumises à autorisation : D2b.2 → D2b.5 ; vérifications humaines V-01 → V-19 ;
choix et droits des sources de protocole ; travaux station / pédologie ; module flore (pilote incomplet, herbacées
absentes, rattachements TAXREF non validés : chantier majeur, qui ne se réduit pas aux référentiels réglementaires) ;
suites SRGS / CNPF (B16, B34, validation juridique).
