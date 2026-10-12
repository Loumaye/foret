# Étape 5C — Rapport du lot T2c (partie II, encadrés « Limites »)

Date : 2026-10-05 ; révision 2 du même jour après revue externe (§ 0). **Lot T2c VALIDÉ pour le périmètre technique sous Docker le 2026-10-05 ; non validé juridiquement.**

- 12 règles `regulatory`, toutes DRAFT / candidate. Aucune ACTIVE, aucune validation juridique simulée.
- Aucune migration ; aucun nouvel identifiant (les 12 identifiants déjà inventoriés) ; R0375 / R0376 restent
  never_assigned ; R0381 non consommé.
- Passage Docker final effectué le 2026-10-05. Preuves archivées dans `docs/step-5/evidence/docker-postgis-5c-t2c-2026-10-05/` ; `run-5c` termine avec **Statut 5C : PASS**. Les résultats locaux ci-dessous restent conservés comme non-régression complémentaire.
- Plan et décisions : `5C_PLAN_T2C.md` (révision 3, § 00).

## 0. Révision 2 — REVIEW_REQUIRED dérivé de l'effet persistant `attention_conseil`

**Blocage relevé par la revue externe.** La version 1 portait la sémantique de revue sur un drapeau `review_trigger`
présent seulement dans le manifeste : ni colonne de `corpus.rule_version`, ni champ de rule-content-v1 / v2, ni partie
de l'empreinte canonique. Deux versions de même contenu persistant et de même empreinte pouvaient donc se comporter
différemment. C'est incompatible avec la traçabilité et le rejeu.

**Correction (sans migration, sans changement de contenu).**

- `interpret.ts` : une règle dont `breachEffect === 'attention_conseil'` est un déclencheur de revue. Condition lue
  entièrement : vraie → REVIEW_REQUIRED + `attention_conseil` ; fausse → NOT_APPLICABLE ; inconnue → NOT_EVALUABLE.
  Jamais SATISFIED ni NOT_SATISFIED. Le champ `reviewTrigger` est **supprimé** d'`InterpretableRule`.
- Le comportement est ainsi entièrement déterminé par le contenu persistant et hashé : `breach_effect` est une colonne
  contrôlée par 0019, présente dans `BREACH_EFFECTS` et dans rule-content-v2, donc dans l'empreinte.
- Manifeste T2c : `review_trigger` retiré des 7 règles ; **aucune autre modification** (conditions, paramètres,
  citations, effets identiques). `t2c-load.sql`, `t2c-hash-input.json` et les 12 empreintes T2c sont identiques
  octet pour octet à la version 1 ; seul `t2c-resolved.json` perd le drapeau.
- `rules_5c.py` : tout champ `review_trigger` est refusé (TC19). Dans un lot `categorical_sourced_only`, l'effet
  `attention_conseil` doit coïncider avec celui de l'inventaire : aucune divergence vers ou depuis cet effet, même
  tracée (TC09, TC20).
- `semantic_5c.ts` : la règle transmise au noyau ne contient que code, condition, paramètres et effet ; le contrôle
  transversal porte sur `breach_effect === 'attention_conseil'`, y compris pour les règles vérifiées en `alsoExpect`.
- `check_5c.py` C48 : les règles qui produisent REVIEW_REQUIRED dans les cas sémantiques sont exactement les 7 règles
  `attention_conseil` en base ; aucune ne produit SATISFIED / NOT_SATISFIED ; aucun drapeau dans le manifeste ni dans
  `t2c-resolved.json`.
- Noyau, tests PR01–PR07 réécrits. L'ancien PR05 (« attention_conseil sans drapeau → NOT_SATISFIED ») est supprimé, car
  ce comportement est désormais interdit. PR04 prouve que l'effet seul suffit, et PR05 que les 8 autres effets et
  l'absence d'effet gardent exactement leur comportement antérieur.

**Aucun effet sur T1 / T2a / T2b.** Aucune de leurs règles n'utilise `attention_conseil`. Leurs empreintes, SQL
générés, sorties préparées et `hash-ts` sont identiques octet pour octet au passage Docker du 2026-10-04 ; leurs lignes
en base sont inchangées par le chargement de T2c (C39–C41).

**Provenance T2b corrigée.** La version 1 de ce rapport disait à tort que T2b n'avait pas passé Docker. T2b a été validé
sous Docker le 2026-10-04 : `docs/step-5/evidence/docker-postgis-5c-t2b-2026-10-04/` (`SHA256SUMS.txt`, quatre
journaux, SHA-256 vérifiés). Le champ `source` de `fr-bfc-srgs-2023.t2b.hashes.json` est corrigé ; les valeurs
d'empreinte, inchangées, sont identiques à `results/5c/hash-ts-t2b.jsonl` du passage Docker.

## 1. Règles transcrites (12)

| Règle | Effet | Classe | Évaluation | Condition (résumé) |
| --- | --- | --- | --- | --- |
| R0101 | avis_defavorable_instructeur | obligation, toujours applicable | human | production de bois ∈ {« présente »} ; une règle, six citations d'énoncé |
| R0103 | exclusion_document_gestion | interdiction | partial | finalité ∉ {« sapins de Noël », « vergers à truffes »} |
| R0104 | exclusion_document_gestion | interdiction | partial | itinéraire ∉ {« agroforesterie », « TTCR »} ; aucun seuil 15 ans ; indépendante de R0358 |
| R0105 | avis_defavorable_instructeur | obligation | human | SI installation ∈ {« installations d'accrobranches, cabanes perchées… »} ALORS démontabilité ∈ {« démontables »} (liste ouverte) |
| R0111 | attention_conseil | déclencheur de revue | human | OU(contexte ∈ {« hors contexte ACCA »}, zone ∈ {« zones où le sylvo-pastoralisme est pratiqué »}) |
| R0112 | avis_defavorable_instructeur | interdiction | partial | enclos ∉ {« enclos d'élevage »} |
| R0113 | attention_conseil | déclencheur de revue | human | `situation_cynegetique_parcelle` (T1, réutilisée) ∈ {« parcs et enclos de chasse »} |
| R0114 | attention_conseil | déclencheur de revue | human | peuplement ∈ {« âgés », « pauvres en réserves »} |
| R0121 | attention_conseil | déclencheur de revue | human | OU(milieux ∈ A, patrimoine ∈ A), A = {« destruction », « dégradation évidente »} |
| R0122 | attention_conseil | déclencheur de revue | human | reboisement ∈ {« projets de reboisement »} ET OU(essence « en limite de station », « problèmes sanitaires connus et identifiés ») |
| R0131 | attention_conseil | déclencheur de revue | human | patrimoine (variable partagée avec R0121) ∈ {« destruction », « dégradation évidente »} |
| R0142 | attention_conseil | déclencheur de revue | human | périmètre ∈ {« immédiat », « rapproché », « éloigné »} ; contenu des arrêtés non inventé |

Effets : 3 avis_defavorable_instructeur, 2 exclusion_document_gestion, 7 attention_conseil ; aucun non_conformite.

## 2. Paramètres : 16, tous catégoriels, tous cités

Aucun paramètre numérique. Chaque catégorie est un terme lu dans la citation du paramètre.

| Règle | Paramètre | Catégories (termes du texte) | Citation (page, section) |
| --- | --- | --- | --- |
| R0101 | `t2c_r0101_presente` | « présente » | `c-t2c-production-49` (p. 49, Partie II, § 2.4 Limites) |
| R0103 | `t2c_r0103_finalites` | « sapins de Noël » ; « vergers à truffes » | `c-t2c-sapins` (p. 49, Partie II, § 2.4 Limites) |
| R0104 | `t2c_r0104_natures` | « agroforesterie » ; « TTCR » | `c-t2c-agroforesterie` (p. 49, Partie II, § 2.4 Limites) |
| R0105 | `t2c_r0105_installations` | « installations d’accrobranches, cabanes perchées… » | `c-t2c-installations` (p. 49, Partie II, § 2.4 Limites) |
| R0105 | `t2c_r0105_demontables` | « démontables » | `c-t2c-installations` (p. 49, Partie II, § 2.4 Limites) |
| R0111 | `t2c_r0111_hors_acca` | « hors contexte ACCA » | `c-t2c-efforts` (p. 52, Partie II, § 3.3 Limites) |
| R0111 | `t2c_r0111_sylvopastoralisme` | « zones où le sylvo-pastoralisme est pratiqué » | `c-t2c-efforts` (p. 52, Partie II, § 3.3 Limites) |
| R0112 | `t2c_r0112_enclos` | « enclos d’élevage » | `c-t2c-enclos` (p. 52, Partie II, § 3.3 Limites) |
| R0113 | `t2c_r0113_parcs` | « parcs et enclos de chasse » | `c-t2c-parcs-analyse` (p. 52, Partie II, § 3.3 Limites) |
| R0114 | `t2c_r0114_peuplements` | « âgés » ; « pauvres en réserves » | `c-t2c-regeneration` (p. 52, Partie II, § 3.3 Limites) |
| R0121 | `t2c_r0121_atteintes` | « destruction » ; « dégradation évidente » | `c-t2c-milieux` (p. 57, Partie II, § 4.3 Limites) |
| R0122 | `t2c_r0122_reboisement` | « projets de reboisement » | `c-t2c-reboisement` (p. 57, Partie II, § 4.3 Limites) |
| R0122 | `t2c_r0122_limite_station` | « en limite de station » | `c-t2c-reboisement` (p. 57, Partie II, § 4.3 Limites) |
| R0122 | `t2c_r0122_sanitaire` | « problèmes sanitaires connus et identifiés » | `c-t2c-reboisement` (p. 57, Partie II, § 4.3 Limites) |
| R0131 | `t2c_r0131_atteintes` | « destruction » ; « dégradation évidente » | `c-t2c-patrimoine` (p. 59, Partie II, § 5.3 Limites) |
| R0142 | `t2c_r0142_perimetres` | « immédiat » ; « rapproché » ; « éloigné » | `c-t2c-captages` (p. 63, Partie II, § 6.3 Limites) |

Par règle : R0101 1, R0103 1, R0104 1, R0105 2, R0111 2, R0112 1, R0113 1, R0114 1, R0121 1, R0122 3, R0131 1,
R0142 1 (total 16).

**Règle non représentable proprement : aucune.** Les 12 règles sont transcrites ; aucune n'est bloquée.

Variables : 15 nouvelles (catégorielles, saisie manuelle), 1 réutilisée de T1 (`situation_cynegetique_parcelle`,
R0113 seulement). Citations : 17 nouvelles, 1 réutilisée de T1 (`c-limites-effet`, effet des 3 règles « avis »).

## 3. Écarts par rapport au plan

| # | Écart | Motif | Trace |
| --- | --- | --- | --- |
| E1 | Paramètres catégoriels (16) au lieu de « aucun paramètre » | la grammaire 0016 n'admet pas de constante ; option 1 « termes cités » choisie par l'utilisateur | plan § 00.1 ; `parameter_policy` |
| E2 | Noyau `interpret.ts` étendu : statut `REVIEW_REQUIRED`, dérivé de l'effet `attention_conseil` | le noyau existant produit SATISFIED / NOT_SATISFIED, interdit pour un déclencheur | plan § 00.4 ; PR01–PR07 |
| E3 | ~~Drapeau `review_trigger` dans le manifeste~~ : **supprimé** (révision 2) ; l'effet persisté et hashé porte seul la sémantique | traçabilité / rejeu | § 0 ; C48 ; TC19 |
| E4 | R0111 : nouvelle variable `contexte_acca_parcelle` au lieu de la variable T1 | la variable T1 ne qualifie pas l'ACCA ; T1 non modifié | plan § 00.3 ; TC01 |
| E5 | R0121 : OU(milieux, patrimoine), variable patrimoine partagée avec R0131 | correction de l'utilisateur | plan § 00.2 ; cas sémantiques |
| E6 | Inventaire : passages P-SRGS-121 à 125 (répétitions de la phrase R0101) | une citation par encadré, unique sur sa page | inventaire 863 / 0 / 28 |
| E7 | `fr-bfc-srgs-2023.t2b.hashes.json` créé | empreintes T2b figées pour la non-régression (comme T1, T2a) | C39–C40 du lot T2c |

## 4. Outillage (aucune migration)

| Outil | Évolution |
| --- | --- |
| `packages/rule-corpus/src/interpret.ts` | `REVIEW_REQUIRED` pour toute règle `attention_conseil` (aucun drapeau) |
| `packages/rule-corpus/test/review-trigger.test.ts` | **nouveau** : PR01–PR07 |
| `rules_5c.py` | `additional_statement_citations` (garde « Limites ») ; `review_trigger` refusé ; `parameter_policy` (`policy_errors`, dont attention_conseil ⇔ inventaire) ; auto-contrôle T2c (21 cas) |
| `semantic_5c.ts` | règle = contenu persistant seul ; `alsoExpect` (deux règles dans un même cas) ; une règle `attention_conseil` jamais SATISFIED / NOT_SATISFIED |
| `check_5c.py` | C45–C52, activés par `parameter_policy` (T1 / T2a / T2b non concernés) |
| `run-5c.sh` | T1 → T2a → T2b → T2c, chacun chargé deux fois ; lignes T1 + T2a + T2b avant / après T2c ; contrôles T2c avec trois lots antérieurs |

Les sorties `prepare` de T1, T2a et T2b sont identiques octet pour octet à celles d'avant T2c ; leurs empreintes
TypeScript aussi.

## 5. Tests ajoutés

**Auto-contrôle du manifeste T2c (21/21)** : réémission refusée d'objets T1 / T2b (TC01–TC03) ; paramètre numérique
(TC04) ; catégorie inventée (TC05, TC06) ; changement d'effet sans décision tracée (TC07, TC08) ; déclencheur converti
en avis, même avec décision tracée (TC09) ; drapeau `review_trigger` réintroduit (TC19) ; obligation R0101 convertie
en `attention_conseil`, même avec décision tracée (TC20) ; relation `refines` R0121 → R0131 (TC10) ; `is_true` (TC11) ; booléen en condition (TC12) ; citation
hors « Limites » (TC13) ; migration 0020 (TC14) ; doublon de R0358 (TC15) ; R0381 (TC16) ; R0375 (TC17) ; citation
R0101 non unique (TC18) ; nominal (TC00).

**Cas sémantiques T2c (64)**, dont :

- R0101 jamais NOT_APPLICABLE ;
- R0103 / R0104 en exclusion ; sylvitrufficulture ; aucun seuil 15 ans ; R0358 évaluée indépendamment ;
- R0111 : les 9 combinaisons TRUE / FALSE / UNKNOWN ; la variable T1 n'est pas lue ;
- R0121 / R0131 : patrimoine seul → les deux en revue ; milieu seul → R0121 seulement ;
- déclencheurs : jamais SATISFIED ni NOT_SATISFIED ; inconnu → NOT_EVALUABLE.

**Contrôles base T2c (C45–C52)** : paramètres catégoriels cités, sans borne ni unité (C45) ; effets = décision
(C46) ; `attention_conseil` sur les 7 déclencheurs seulement, dans toute la base (C47) ; REVIEW_REQUIRED ⇔ effet
persisté `attention_conseil`, jamais SATISFIED / NOT_SATISFIED, aucun drapeau (C48) ; aucune relation R0121 / R0131 ni issue de T2c (C49) ; aucune constante ni `is_true` (C50) ;
dernière migration 0019, en base et en fichiers (C51) ; R0101 à six citations d'énoncé (C52).

**Noyau (PR01–PR07)** : signal de revue (effet seul, sans drapeau) ; table du OU à trois valeurs ; inconnues
restituées ; l'effet `attention_conseil` seul impose la lecture « déclencheur » (même une condition de forme SI / ALORS
ne produit ni SATISFIED ni NOT_SATISFIED) ; les 8 autres effets et l'absence d'effet gardent leur comportement
antérieur ; exceptions sans effet ; aucun « non conforme ».

## 6. Résultats locaux (2026-10-05, cloud ; rejoués après la révision 2)

| Contrôle | Avant T2c (T2b, local) | Maintenant |
| --- | --- | --- |
| Inventaire 5C | 853 / 0 / 28 | **863 PASS, 0 FAIL, 28 INFO** (5 passages ajoutés, contrôles associés) |
| Auto-contrôles inventaire / T1 / T2a / T2b / T2c | 14 / 25 / 19 / 16 / — | **14/14, 25/25, 19/19, 16/16, 21/21** |
| Cas sémantiques | 296 | **360/360** (296 rejoués à l'identique + 64 T2c) |
| `run-5c` | T1 38, T2a 44, T2b 44 | **T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52**, 0 BLOCKED, 0 INFO ; 19/19 VERIFIED |
| Lignes T1 + T2a + T2b avant / après T2c | — | identiques |
| Empreintes, SQL et sorties préparées T1 / T2a / T2b | Docker 2026-10-04 | **identiques octet pour octet** (`hash-ts*.jsonl`, `t1/t2a/t2b-resolved.json`, `*-load.sql`) |
| T2c : SQL, entrée d'empreinte, 12 empreintes | version 1 | **identiques** (seul `t2c-resolved.json` perd `review_trigger`) |
| Contrôles base (`test:db`) | 502 | **502, 0 FAIL** (aucune migration) ; spatial étape 4 7/7 |
| Tests unitaires node | 238 | **245/245** (+7 PR) |
| Combes bout en bout / harnais | 26 / 4 | **26/26, 4/4** (concordance 23/23, 4C 33/33) |
| `run-5b` | 287 | **290/290 PASS**, 2 BLOCKED (SER), 20 INFO ; auto-contrôle 13/13 |
| TypeScript, pureté, ordre des migrations, lint 5B | OK | OK (41 fichiers purs, 28 migrations, 0 erreur) |

Base après T2c : 41 règles / versions (29 + 12), 144 paramètres (+16), 88 citations (+17), 54 variables (+15),
93 citations de règle (+29), 41 portées territoriales (+12).

**Environnement local (non Docker)** : PostGIS 3.4.2 (Docker : 3.4.3) ; `pdftotext` enveloppé dans le cloud pour
éviter un SIGPIPE de `pdftotext -v | head -1` (environnement seulement, aucun fichier du dépôt modifié). Les sorties de
ces exécutions ne sont **pas** versées dans `docs/` : `docs/phase-a/`, `step-4/` et `step-5/results/` restent celles
des passages précédents.

## 7. Résultats Docker finaux (2026-10-05)

| Commande | Attendu |
| --- | --- |
| `run-4d` | 502/502, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 |
| `run-5b` | **290/290 PASS**, 2 BLOCKED attendus, 20 INFO, auto-contrôle 13/13 |
| `run-5c` | inventaire **863 PASS / 0 FAIL / 28 INFO** ; auto-contrôles 14/14, 25/25, 19/19, 16/16, 21/21 ; 19/19 VERIFIED ; cas sémantiques 360/360 ; contrôles **T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52**, 0 BLOCKED, 0 INFO ; **Statut 5C : PASS** |

Passage Docker T2c archivé dans `docs/step-5/evidence/docker-postgis-5c-t2c-2026-10-05/` (`00-build-runner.txt`, `01-run-4d.txt`, `02-run-5b.txt`, `03-run-5c.txt`).

Le premier `run-5c` T2c a produit un faux échec C21 sur T2b : les comptages avant/après étaient strictement identiques mais `ref.territory` et `ref.territory_relation` étaient retournés dans un ordre différent par le `UNION ALL`. `tooling/corpus/counts-5c.sql` a été rendu déterministe avec une colonne `ord` et `ORDER BY ord`, sans modification des données ni des règles. Le second passage Docker donne C21 PASS et `Statut 5C : PASS`.
T2b, lui, a été validé sous Docker le 2026-10-04 (`docs/step-5/evidence/docker-postgis-5c-t2b-2026-10-04/`,
`SHA256SUMS.txt`). Ses empreintes figées sont identiques à `results/5c/hash-ts-t2b.jsonl` de ce passage.

## 8. Non commencé

T2d, 5D, 5E : NOT_STARTED. Questions CNPF : `5C_QUESTIONS_CNPF_RESTANTES.md` (inchangé).
