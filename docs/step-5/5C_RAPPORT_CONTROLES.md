# Étape 5C — Rapport de contrôles, lot pilote T1 (validé)

Date : 2026-10-04 (révision 3 : applicabilité « coupe rase » de R0154, compteur des effets). Tests locaux : PostgreSQL 16 sans PostGIS, aucun accès réseau. Docker : exécuté par l'utilisateur (§ 7).
Statut : **T1 VALIDÉ pour le périmètre testé** (passage Docker final de l'utilisateur, 2026-10-04, commit 02a1602).

**Suite** : le lot T2a est décrit dans `5C_RAPPORT_T2A.md`. Depuis T2a, `run-5c` charge T1 puis T2a et vérifie que T1 reste
strictement identique (empreintes figées, contrôles C39–C44 du lot T2a).

Aucune règle réelle n'est validée juridiquement. Les 9 règles T1 sont en DRAFT / candidate. Aucune n'est ACTIVE.
Aucun second relecteur ni validateur n'est simulé.

## 1. Lot pilote T1 transcrit

| ID | Force | Type | Effet (M1) | Évaluation | Ambiguïtés | Relations | Spec |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R0151 — coupe rase en forte pente | interdiction | seuil | avis_defavorable_instructeur | partielle | AMB-04, AMB-02, AMB-24 | — | v2 |
| R0152 — coupe rase en pente modérée | interdiction | seuil | avis_defavorable_instructeur | partielle | AMB-04, AMB-02, AMB-24 | — | v2 |
| R0153 — plafond de 10 ha d'un seul tenant | interdiction | seuil | avis_defavorable_instructeur | partielle | AMB-04, AMB-02, AMB-24 | — | v2 |
| R0154 — demande argumentée au-delà des limites | obligation | exigence documentaire | argumentaire_requis | humaine | AMB-24 | `refines` R0151, R0152, R0153 (documentaires) | v2 |
| R0303 — tiges d'avenir, fiche 1.1 | obligation | seuil | **NULL (non établi)** | partielle | — | — | v1 |
| R0358 — taillis à courte révolution exclus | interdiction | éligibilité | **exclusion_document_gestion** | partielle | — | — | v2 |
| R0118 — moindre intervention exclue des parcs et enclos | interdiction | éligibilité | avis_defavorable_instructeur | partielle | — | — | v2 |
| R0116 — refus d'agrément pour pression du gibier | condition | autre | refus_agrement_possible | humaine | AMB-02 | levée par R0117 | v2 |
| R0117 — demandes de bracelets non satisfaites | condition | autre | **NULL (non établi)** | humaine | — | `exception_of` R0116 | v1 |

Tous les identifiants sont préfixés `FR-BFC.SRGS.2023.`.

En chiffres :

- **9 règles** : 5 interdictions, 2 obligations (R0154, R0303), 2 conditions de conformité (R0116, R0117).
- **22 paramètres** :
  - 8 quantités, en `slope_pct`, `ha`, `stems_ha` et `year` ;
  - 14 catégories, chacune telle qu'écrite et citée (`srgs_type_coupe_rase` est portée par R0151, R0152, R0153 et
    R0154, les paramètres étant propres à chaque version).
- **14 citations** : 13 sur la page unique du fichier ; 1 sur la page 44, sans numéro imprimé. Nouvelle :
  `c-def-coupe-rase` (p. 64).
- **13 variables**, toutes manuelles. Une variable inconnue rend la règle NOT_EVALUABLE.
- **Relations** : 1 `exception_of` (R0117 → R0116), contre 4 avant ; 3 `refines` documentaires (R0154 → R0151–R0153).
- **Classes d'évaluation** : 0 automatique, 6 partielles, 3 humaines.
- **Effets** :
  - 7 renseignés et sourcés (citation `effect`) : R0151, R0152, R0153, R0154, R0358, R0118, R0116 ;
  - 2 NULL (R0303, R0117), restitués `EFFECT_NOT_ESTABLISHED`.
- **Territoire et période** : inchangés (région 27, à partir du 2024-04-15).

Candidates retirées du pilote, inchangé : R0115, R0155, R0361, R0302 (motifs dans le manifeste).

## 2. Corrections de cette révision

### R0154 : n'est plus une exception automatique

- **Avant** : R0154 était `exception_of` R0151, R0152 et R0153. Une demande argumentée levait donc la limite
  (`EXCEPTION_APPLIES`).
- **Pourquoi c'était faux** : selon le SRGS, l'argumentaire rend la demande **examinable**. C'est le Conseil de Centre
  qui décide, et cette décision humaine externe sera modélisée plus tard. L'argumentaire ne lève pas la limite.
- **Maintenant** :
  - les trois relations `exception_of` sont supprimées. R0154 est une règle procédurale distincte : obligation,
    exigence documentaire, effet `argumentaire_requis` ;
  - **Applicabilité** (explicite, comme R0151–R0153) : `type_intervention` ∈ « coupe rase » (paramètre
    `srgs_type_coupe_rase`, définition p. 64, AMB-24) **ET** `cr_position_par_rapport_aux_limites` ∈ « au-delà de ces
    limites » (citation `c-cr-argumentee`, AMB-04). La condition ne repose plus sur le préfixe `cr_` des variables ;
  - **Exigence** : `cr_statut_demande_depassement` ∈ « argumentée ».
- **Résultats** (SEM39–SEM42, SEM46, SEM47) :

  | Situation | Résultat | Cas |
  | --- | --- | --- |
  | autre intervention | NOT_APPLICABLE | SEM46 |
  | type d'intervention inconnu | NOT_EVALUABLE | SEM47 |
  | coupe rase, position inconnue | NOT_EVALUABLE | SEM39 |
  | coupe rase, pas au-delà | NOT_APPLICABLE | SEM40 |
  | coupe rase, au-delà, non argumentée | NOT_SATISFIED / `argumentaire_requis` | SEM41 |
  | coupe rase, au-delà, argumentée | SATISFIED | SEM42 |

- **Sens de SATISFIED** : l'exigence d'argumentation est remplie, **jamais** que le Conseil de Centre a validé la
  demande (note d'interprétation).
- **Lien avec R0151–R0153** : 3 relations documentaires `refines`, avec la note « procédure applicable en cas de
  dépassement ; ne neutralise pas automatiquement la limite ». Elles ne sont pas exécutables : l'interpréteur et
  `semantic_5c.ts` n'utilisent que `exception_of`.
- **Vérifié** : une demande argumentée ne change jamais le résultat de R0151–R0153 en `EXCEPTION_APPLIES`. Ces règles
  restent NOT_SATISFIED / avis défavorable (SEM14, SEM43, SEM44, avec `forbidden: EXCEPTION_APPLIES`).

### R0358 : nouvel effet `exclusion_document_gestion`

- La source dit « exclus du document de gestion », pas « non conforme ».
- **Ce qui a changé** :
  - effet générique ajouté à la contrainte SQL (9 valeurs), à `BREACH_EFFECTS` (TypeScript) et au contenu v2 ;
  - vecteur figé `b99d7b5d…5329ef7` (PE06 en TypeScript, QE20 en base) ;
  - restitution testée (PE15) ;
  - effet de R0358 sourcé par sa citation d'énoncé (`c-tcr`, rôle `effect`).
- `non_conformite` reste réservé aux vraies non-conformités : aucune règle T1 ne l'utilise.

### R0151–R0154 : applicabilité « coupe rase » explicite

- **Variable** : catégorielle manuelle `type_intervention`.
- **Paramètre** : `srgs_type_coupe_rase`, valeur « coupe rase », sourcé sur la définition du SRGS p. 64 (« la coupe
  rase, lorsque l'intégralité du peuplement est récoltée »).
- **Conditions** (aucune valeur numérique dans l'AST, seulement des paramètres) :

  | Règle | Applicabilité | Exigence |
  | --- | --- | --- |
  | R0151 | coupe rase ET pente > seuil fort | surface ≤ 2 ha |
  | R0152 | coupe rase ET pente dans la fourchette transcrite | surface ≤ 4 ha |
  | R0153 | coupe rase | surface d'un seul tenant ≤ 10 ha |
  | R0154 | coupe rase ET au-delà de ces limites | demande argumentée |

- **Résultats** :
  - autre type d'intervention → NOT_APPLICABLE (SEM33, SEM35, SEM37, SEM46) ;
  - type inconnu → NOT_EVALUABLE (SEM34, SEM36, SEM38, SEM47).
- AMB-04 (méthode de mesure de la pente) reste ouverte ; AMB-24 (définition de la coupe rase) est rattachée.

### R0303 et R0117 : effet NULL

- **R0303** : sous 300 tiges/ha → NOT_SATISFIED / `EFFECT_NOT_ESTABLISHED` (SEM17). La p. 74 ne qualifie de limites
  que les fourchettes de prélèvement et de rotation.
- **R0117** reste l'exception de R0116 :
  - vraie → R0116 non appliquée (`EXCEPTION_APPLIES`, SEM29, SEM45) ;
  - fausse → R0116 garde son résultat (SEM28) ;
  - inconnue → NOT_EVALUABLE / `EXCEPTION_UNKNOWN` (SEM30).

### Effet NULL : décision finale

- L'effet n'est obligatoire ni en base ni à l'activation. QP06 de 5A est inchangé.
- **Règle** :
  - effet connu → sourcé : une citation `effect` est exigée à l'activation ;
  - effet inconnu ou non établi → NULL, restitué `EFFECT_NOT_ESTABLISHED` ;
  - aucune conséquence implicite.
- Aucun outillage 5C n'exige un effet. La version précédente de ce rapport disait le contraire ; c'est corrigé, ainsi
  que la décision 113.

### M4 : revérification des relations entrantes à l'activation

- L'activation d'une version revérifie toutes les relations `exception_of` où elle figure :
  - **sortantes** (`from_version_id` : elle est l'exception) ;
  - **entrantes** (`to_version_id` : elle est la règle de base).
- **Tests** :
  - QX20 : activation d'exceptions, relations sortantes revérifiées ;
  - QX21 : règle de base restreinte après la pose de la relation → son activation est refusée (23514) ;
  - QX22 : cas inverse valide → ACTIVE ;
  - QX23 : relation `refines` acceptée sans contrôle de portée.
- **Limites documentées** (`5C_MAPPING_MODELE.md`, M4) :
  - aucune preuve d'inclusion logique entre conditions ;
  - `evaluateWithExceptions` n'évalue une exception qu'après un NOT_SATISFIED de la règle de base.

### Inventaire (candidats) → manifeste (transcription) : divergences tracées

- **Deux niveaux** :
  - l'inventaire porte l'analyse et les candidats, et n'est pas modifié (empreinte inchangée) ;
  - les manifestes de lot portent la transcription retenue.
- **Contrôle dans `rules_5c.py prepare`** : il compare `breach_effect`, `normative_force`, `rule_kind`, `evaluation`,
  `exception_of` et les ambiguïtés retirées.
  - Une divergence est refusée sauf entrée `transcription_decisions` : champ, valeur de l'inventaire, valeur transcrite
    et justification non vide, avec des valeurs exactes.
  - Une décision sans divergence (périmée) est refusée.
- **Auto-contrôles** :
  - SC08 : ambiguïté retirée ;
  - SC20 : effet non justifié ;
  - SC21 : exception retirée non justifiée ;
  - SC22 : décision périmée ;
  - SC23 : relation « documentaire » exécutable ;
  - SC24 : divergence justifiée acceptée.
- **C38** recalcule les divergences contre l'inventaire, en base.
- **9 divergences tracées dans T1** :
  - évaluation : R0151, R0152, R0153 (auto → partielle) ;
  - R0154 : force, type et exception_of ;
  - effet : R0303, R0358, R0117.
- **Registre** (`5C_REGISTRE_REGLES.md`, généré) : colonne Statut « candidat » ou « **transcrit T1** — divergences
  tracées : … », et nouvelle section « Transcriptions retenues et divergences justifiées ».

## 3. Empreintes

| Vecteur | Valeur |
| --- | --- |
| Ancien contenu (5A, sans effet), TS et SQL | `cde07f97…1088120`, **inchangé** (PC11 / QH05 / PE01 / QE02) |
| Avec `avis_defavorable_instructeur` (v2) | `8b6a7929…088c3a6d` (PE02 / QE05) |
| Avec `avis_externe_requis` (v2) | `1dc2d02d…23ebf457` (PE03 / QE06) |
| Avec `exclusion_document_gestion` (v2) | `b99d7b5d…5329ef7` (PE06 / QE20) — **nouveau** |
| Retour à aucun effet | `cde07f97…` de nouveau (QE07) ; changer l'effet change l'empreinte |
| T1 : empreinte SQL = empreinte TypeScript, pour les 9 versions | C19 PASS ; spec v2 ⇔ effet renseigné (C20) |

Aucune empreinte 5A n'est modifiée (QH05, QP06 PASS).

## 4. Résultats locaux (exécutés le 2026-10-04)

| Contrôle | T1 initial | Correction | Maintenant |
| --- | --- | --- | --- |
| Contrôles base locaux (`test-db.sh`) | 447 | +5 (QE20, QX20–QX23) | **452/452 PASS** |
| Tests unitaires (enregistrements) | 245 | +2 (PE06, PE15) | **247/247 PASS** (238 tests node) |
| Inventaire 5C (`inventory_5c.py check`) | 831 | 0 | **831 PASS, 0 FAIL**, 28 INFO (registre régénéré) |
| Auto-contrôle de l'inventaire | 14 | 0 | **14/14 PASS** |
| Auto-contrôle du manifeste T1 (`rules_5c.py selftest`) | 20 | +5 (SC20–SC24) | **25/25 PASS** |
| Cas sémantiques synthétiques T1 | 32 | +15 (SEM33–SEM47) ; SEM14, SEM15, SEM20 modifiés ; SEM39–SEM42 avec « coupe rase » | **47/47 PASS** |
| `run-5c` local (base Combes reconstruite, 5B rechargé, T1 chargé deux fois) | 36 | +2 (C37, C38) | **38/38 PASS**, 0 BLOCKED |
| Combes de bout en bout | 26 | 0 | **26/26 PASS** |
| Harnais | 4 | 0 | **4/4 PASS** |
| Auto-contrôle 5B | 13 | 0 | **13/13 PASS** |
| TypeScript, pureté, ordre des migrations | — | — | OK (41 fichiers purs ; 28 migrations) |
| Lots 5B (`corpus_lot.py lint`) | — | — | 0 erreur |
| `run-5b` réel | 287 | 0 | non rejoué ici ; corpus 5B inchangé (C23) |

**Inchangés** (diff git vide) :

- 5A : migrations 0001–0018 (seule 0019, propre à 5C, change) ;
- 5B : lots, verrou, sources ;
- Combes : `tooling/e2e`, empreintes C22 ;
- inventaire JSON validé.

## 5. Contrôles de `run-5c` (`tooling/corpus/check_5c.py`, 38)

| Contrôle | Objet |
| --- | --- |
| C01–C04 | 9 versions ; regulatory, DRAFT / candidate, compte pilote seul ; aucun objet réel ACTIVE ; aucun événement de relecture |
| C05–C08 | citations (page unique, page imprimée, extrait) ; paramètres complets ; aucune valeur dans les conditions ; conditions = manifeste |
| C09–C13 | variables manuelles sans valeur par défaut ; pas de règle « auto » sur une variable manuelle ; territoire du document ; période du document ; aucun groupe d'essences |
| C14–C16 | effet = manifeste ; citation `effect` ⇔ effet renseigné ; NULL jamais converti ; vocabulaire identique en base et en TypeScript (9) |
| C17 | 1 relation `exception_of` (R0117 → R0116), note présente |
| C37 | 3 relations `refines` R0154 → R0151–R0153, note « ne neutralise pas automatiquement la limite » |
| C38 | aucune divergence inventaire → manifeste sans décision justifiée |
| C18 | notes : ambiguïtés ouvertes, classe d'évaluation, « NON validée juridiquement » |
| C19–C20 | empreinte SQL = TypeScript ; spec v1 / v2 |
| C21–C25 | idempotence ; Combes et référentiels inchangés ; corpus 5B inchangé ; citations ajoutées = T1 seulement ; Combes présent |
| C26–C34 | RLS ; circuit (pas d'ACTIVE direct, pas de vérification par le transcripteur, pas d'activation) ; effet inventé refusé ; exception sans portée refusée ; audit |
| C35–C36 | cas sémantiques ; identifiants figés |

## 6. Commandes Docker

```
docker compose build runner
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
```

### Totaux attendus sous Docker (avant exécution)

| Commande | Attendu |
| --- | --- |
| `run-4d` | base **502/502** (459 + 43), spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 |
| `run-5b` | **287/287**, 2 BLOCKED (SER), 23 INFO, auto-contrôle 13/13 |
| `run-5c` | inventaire 831 PASS / 0 FAIL / 28 INFO ; auto-contrôles 14/14 et 25/25 ; cas sémantiques 47/47 ; **contrôles 5C 38/38**, 0 BLOCKED (sans les sources Combes, C25 est BLOCKED) |

## 7. Résultats Docker finaux (utilisateur, 2026-10-04)

Dépôt `foret-5C_4.zip`, commit `02a1602` (révision 3). Résultats déclarés par l'utilisateur ; fichiers bruts non
transmis (`docs/step-5/evidence/docker-postgis-5c-t1-2026-10-04/MANIFEST.md`).

| Commande | Résultat | Attendu | Écart |
| --- | --- | --- | --- |
| `run-4d` | base 502/502 PASS, 0 FAIL ; spatial 21/21 ; search_path 18/18 ; spatial étape 4 7/7 ; Combes 26/26 ; harnais 4/4 | identique | aucun |
| `run-5b` | 287/287 PASS ; 2 BLOCKED attendus (SER ↔ communes) ; 23 INFO ; auto-contrôle 13/13 | identique | aucun |
| `run-5c` | inventaire 831 PASS / 0 FAIL ; auto-contrôle inventaire 14/14 ; manifeste 25/25 ; fichiers 5B 19/19 VERIFIED ; T1 : 9 règles, 22 paramètres, 14 citations, 13 variables ; cas sémantiques 47/47 ; contrôles 5C 38/38, 0 BLOCKED, 0 INFO | identique | aucun |

- **État du corpus** : les 9 règles réelles restent DRAFT / candidate ; aucune n'est ACTIVE ; aucune validation
  juridique humaine n'est simulée.
- **Verdict** : pilote 5C / T1 **VALIDÉ pour le périmètre testé**.
- **Prochaine étape** : plan T2 (`5C_PLAN_T2.md`), proposé et non implémenté.
