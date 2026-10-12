# Étape 5C — Rapport de contrôles, lot T2b (fiches 4.x à 6.x)

Date : 2026-10-04. Tests locaux : PostgreSQL 16 sans PostGIS, aucun accès réseau. **Docker non exécuté.**
Statut : **T2b implémenté et testé en local ; en attente de revue et du passage Docker.**

- 8 règles en DRAFT / candidate : aucune n'est ACTIVE, aucune n'est validée juridiquement, aucune vérification ni
  validation n'est simulée.
- **Aucune migration** : T2b fonctionne avec le schéma 0001–0019.
- 5D et 5E : NOT_STARTED.

## 1. Règles transcrites (8)

Tous les identifiants sont préfixés `FR-BFC.SRGS.2023.`. AVIS = `avis_defavorable_instructeur`, sourcé p. 74 par la
citation T2a `c-limites-fourchettes`, réutilisée sans réémission.

| ID | Fiche (page) | Contraintes (une règle) | Effet | Ambiguïtés | Relation |
| --- | --- | --- | --- | --- | --- |
| R0345 | 4.2 (86) | futaie < 25 % ; rotation 6–15 ans (ligne futaie) ; taillis : 1re intervention ≤ 50 %, suivantes < 25 % | AVIS | AMB-29 | — |
| R0353 | 5.1 (89) | total < 30 % (< 50 % « avec cloisonnements ») ; rotation 4–15 ans | AVIS | AMB-29, AMB-32 | — |
| R0354 | 5.3 (90) | 1re intervention ≤ 50 %, suivantes < 25 % ; rotation 4–15 ans | AVIS | AMB-29 | — |
| R0355 | 5.5.1 (91) | < 50 % ; rotation 20–50 ans | AVIS | AMB-29 | — |
| R0356 | 5.5.2 (92) | rotation des coupes rases 20–50 ans | AVIS | AMB-24 | — |
| R0357 | 5.5.2 (92) | première coupe d'une plantation destinée au taillis, 6 ≤ âge < 20 ans, avance admise « selon l'essence » | **NULL** | AMB-33, AMB-34 | `exception_of` **R0356** |
| R0359 | 6.2 (94) | total < 20 % (< 30 % « avec cloisonnements ») ; rotation 4–15 ans | AVIS | AMB-29, AMB-32 | — |
| R0360 | 6.5 (95) | rotation 20–50 ans | AVIS | — | — |

**En chiffres** :

- 7 règles AVIS et 1 règle NULL (R0357).
- 55 paramètres : 26 quantités et 29 catégories, tous cités tels qu'écrits.
- 14 citations nouvelles.
- 9 variables nouvelles, toutes manuelles.
- Évaluation : toutes partielles.
- **Objets réutilisés, jamais réémis** :
  - T1 : `fiche_itineraire_retenue` ;
  - T2a : `base_calcul_prelevement`, `taux_prelevement_futaie_v/g`, `taux_prelevement_taillis_v/g`,
    `rotation_coupe_prevue`, ainsi que les citations `c-limites-fourchettes` et `c-fiche552`.
- **Écart à l'inventaire tracé** : 1, l'effet de R0357 (renvoi → NULL).

## 2. Application des décisions

### DB-1 — R0342 et R0343 reportées

- Elles sont exclues du manifeste, avec AMB-30 comme motif rattaché.
- Aucun R0375 ni R0376 n'est attribué ni utilisé, et aucune relation n'est créée.
- L'auto-contrôle TB05 refuse R0342 si on la transcrit ; TB06 refuse une exception R0357 → R0342.

### DB-2 — AMB-32 « avec cloisonnements »

- La fiche est créée et rattachée à R0353 et R0359.
- La qualification est manuelle (`coupe_avec_cloisonnements`, terme de la source « avec cloisonnements ») ; l'outil ne
  la déduit jamais.
- **Qualification inconnue → NOT_EVALUABLE**, même si le taux dépasse les deux plafonds. L'applicabilité contient
  `in(x, p) OU NON in(x, p)` : l'expression est vraie si la qualification est connue, inconnue sinon.

### DB-3 — R0357, vraie exception de la seule rotation de R0356

- **Deux fiches distinctes** :
  - AMB-33, applicabilité de « selon l'essence » ;
  - AMB-34, statut normatif de la phrase en italique sous « Travaux ».
- **Variable `avance_admise_selon_essence`** : qualification humaine, **aucune liste d'essences** ; inconnue →
  EXCEPTION_UNKNOWN.
- **Fenêtre d'âge (correction majeure)** : `age_premiere_coupe_plantation >= f552_avance_age_min` (« à partir de
  6 ans », inclus) **ET** `age_premiere_coupe_plantation < f552_rotation_normale_min` (paramètre « 20 à 50 ans » cité
  p. 92, borne normale 20). Aucun littéral dans la condition. Une première coupe à 60 ans n'est **jamais** couverte.
- **Tests obligatoires (tous PASS)** :

  | Âge | Résultat | Cas |
  | --- | --- | --- |
  | 5,9 | R0356 NOT_SATISFIED, exception fausse | T2B-SEM100 |
  | 6 | EXCEPTION_APPLIES | T2B-SEM101 |
  | 19,9 | EXCEPTION_APPLIES | T2B-SEM102 |
  | 20 | SATISFIED, exception non examinée | T2B-SEM103 |
  | 50 | SATISFIED | T2B-SEM104 |
  | 50,1 | NOT_SATISFIED, exception fausse | T2B-SEM105 |
  | 60 | NOT_SATISFIED, exception fausse | T2B-SEM106 |
  | essence inconnue (10 ans) | NOT_EVALUABLE / EXCEPTION_UNKNOWN | T2B-SEM107 |
  | essence inconnue mais 60 ans | NOT_SATISFIED : la fenêtre d'âge suffit à rendre l'exception fausse | T2B-SEM108 |

  Autres cas : avance non admise, coupe suivante, taillis existant, destination ou âge inconnus (T2B-SEM109 à 113).
- **AMB-34, hypothèse de transcription candidate** : si la phrase en italique est normative, l'exception peut produire
  EXCEPTION_APPLIES, avec un effet non établi et jamais SATISFIED (cas T2B-SEM118, `forbidden` : SATISFIED et AVIS).
  AMB-34 reste **ouverte**. Aucune validation juridique n'est revendiquée, et R0357 reste DRAFT / candidate. AMB-34
  n'est pas une variable de saisie : c'est une ambiguïté du corpus, pas une caractéristique du PSG.
- **Correction du 2026-10-04 (voir § 7)** : la fenêtre 6 ≤ x < 20 est exigée **à la fois** sur
  `age_premiere_coupe_plantation` et sur `rotation_coupe_prevue`.
- **Non-neutralisation vérifiée** :
  - R0358 (T1) reste NOT_SATISFIED / `exclusion_document_gestion` pour une révolution déclarée de 10 ans
    (T2B-SEM119) ;
  - R0301 (T2a) reste NOT_SATISFIED en fiche 5.5.2 (T2B-SEM121) ;
  - R0153 (T1) reste NOT_SATISFIED pour 12 ha d'un seul tenant (T2B-SEM122), alors que R0356 est satisfaite pour la
    même coupe (T2B-SEM123), sans aucune relation (D8).

### DB-4 — R0318 non dupliquée, traçabilité

- **Inventaire** : nouveau passage `P-SRGS-116` (fiche 5.3, p. 90), ajouté comme source supplémentaire de R0318.
  `source_note` de R0318 indique :
  - source supplémentaire en fiche 5.3 ;
  - portée exécutable T2a **non élargie** (fiches 1.3 et 3.1) ;
  - extension reportée à une nouvelle version de R0318.
- Le manifeste T2a et la version gelée de R0318 sont inchangés (C39–C41).
- Un doublon de R0318 est refusé (TB04), comme un doublon de R0301 (TB03).

### DB-5 — obligation qualitative « couple prélèvement - rotation »

- **Occurrences exactes** : p. 86 (4.1), 89 (5.1), 90 (5.3), 94 (6.2), et aucune autre dans le document.
- **Passages** `P-SRGS-117` à `120` : leur extrait inclut la phrase précédente, pour qu'il soit unique.
- **Une identité par fiche**, sans fusion, car les itinéraires et donc les couples prélèvement - rotation diffèrent :

  | Candidat | Fiche |
  | --- | --- |
  | R0377 | 4.1 |
  | R0378 | 5.1 |
  | R0379 | 5.3 |
  | R0380 | 6.2 |

- **Caractéristiques** : obligation, évaluation **humaine**, effet NULL, non transcrites, exclues du manifeste avec leur
  motif.
- **Choix des numéros** :
  - R0375 et R0376 ont été évoqués pour un découpage hypothétique de R0342, et DB-1 précise qu'ils ne sont pas
    attribués. Ils ne sont donc pas utilisés.
  - Les quatre candidats prennent R0377 à R0380, en fin de registre, et ce choix est documenté dans le registre.
  - R0375 et R0376 sont inscrits dans le registre sous never_assigned : ils n'ont jamais été attribués et sont
    définitivement inutilisés. Aucun backfill n'est autorisé. Le prochain identifiant métier disponible est R0381 ou
    suivant.

### DB-6 — R0345, une seule règle

La note d'interprétation précise :

- la rotation 6–15 ans est écrite dans la ligne « futaie » ;
- le texte ne fixe **pas** de rotation séparée pour le taillis.

Conjonction : prélèvement futaie, rotation associée à la composante futaie, et branche taillis (1re intervention ou
suivantes).

### DB-7 — `age_premiere_coupe_plantation`

C'est une variable manuelle distincte, et `rotation_coupe_prevue` n'est pas réutilisée avec un autre sens. R0356 lit la
rotation ; pour une première coupe, la rotation déclarée est le délai depuis la plantation, ce que dit la note de R0356.

### AMB-29

La logique T2a est inchangée sur R0345, R0353, R0354, R0355 et R0359 :

- choix manuel V ou G ;
- aucune conversion ;
- base inconnue → NOT_EVALUABLE, même si les taux sont hors plage.

## 3. Outillage (aucune migration)

| Outil | Évolution |
| --- | --- |
| `rules_5c.py` | marqueur « à partir de » (borne large) dans la garde des bornes ; garde de portée d'exception déclarée (`exception_scope_guard`) ; auto-contrôle T2b (16 cas) |
| `check_5c.py` | `--frozen` répétable : C39 et C40 couvrent T1 **et** T2a ; C41 couvre les lignes T1 + T2a ; titre de C42 généralisé aux « lots antérieurs » |
| `snapshot_5c.py` | plusieurs `--resolved`, une série de lignes par lot |
| `run-5c.sh` | T1 → T2a → T2b, chacun chargé deux fois ; empreintes des lignes T1 + T2a avant et après T2b ; contrôles T1, T2a et T2b |
| `fr-bfc-srgs-2023.t2a.hashes.json` | **nouveau** : 12 empreintes T2a, identiques au passage Docker, et SHA-256 des trois sorties T2a |

## 4. Résultats locaux (exécutés le 2026-10-04)

| Contrôle | Avant T2b | Maintenant |
| --- | --- | --- |
| Inventaire 5C | 836 PASS / 0 / 28 INFO | **853 PASS, 0 FAIL, 28 INFO** (+3 ambiguïtés, +5 passages, +4 candidats) |
| Ambiguïtés | 31 | **34** (AMB-32, 33, 34) |
| Auto-contrôles inventaire / T1 / T2a / T2b | 14 / 25 / 19 / — | **14/14, 25/25, 19/19, 16/16** |
| Cas sémantiques | 169 | **296/296** (169 T1 + T2a rejoués à l'identique, 127 T2b) |
| `run-5c` local | T1 38/38, T2a 44/44 | **T1 38/38, T2a 44/44, T2b 44/44**, 0 BLOCKED, 0 INFO |
| Contrôles base | 452/452 | **452/452** (aucune migration) |
| Tests unitaires | 247 | **247/247** (238 tests node) |
| Combes / harnais / 5B / lint | 26 / 4 / 13 / 0 | **26/26, 4/4, 13/13, 0 erreur** |
| TypeScript, pureté, ordre des migrations | OK | OK (28 migrations) |

**Non-régression T1 / T2a**, contrôles du lot T2b :

| Contrôle | Vérifie |
| --- | --- |
| C39 | 9 + 12 empreintes = figées |
| C40 | sorties T1 et T2a régénérées identiques octet pour octet |
| C41 | lignes T1 + T2a inchangées par T2b |
| C42 | objets réutilisés, une seule ligne chacun |
| C43 | aucun UUID partagé |

**Inchangés** (diff git vide) :

- `packages/` ;
- lots et verrou 5B ;
- manifestes et cas T1 / T2a ;
- `tooling/e2e`, `docker/`.

Les fichiers de résultats `docs/phase-a/`, `step-4/` et `step-5/results/5b/` restent ceux du passage Docker T2a.
`docs/step-5/results/5c/` contient le passage local T2b.

## 5. Totaux attendus sous Docker (non exécuté)

| Commande | Attendu |
| --- | --- |
| `run-4d` | **502/502**, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 (aucune migration) |
| `run-5b` | **287/287**, 2 BLOCKED attendus, 23 INFO, auto-contrôle 13/13 |
| `run-5c` | inventaire **853 / 0 / 28** ; auto-contrôles **14/14, 25/25, 19/19, 16/16** ; 19/19 VERIFIED ; T2b 8 règles / 55 paramètres / 14 citations / 9 variables ; cas sémantiques **296/296** ; contrôles **T1 38/38, T2a 44/44, T2b 44/44**, 0 BLOCKED, 0 INFO |

Pour conserver les sorties brutes : `docs/step-5/DOCKER_PREUVES.md`.

## 6. Reporté

| Règles | Motif |
| --- | --- |
| R0342, R0343 | AMB-30 |
| R0347 | AMB-10 |
| R0348, R0351 | AMB-12 |
| R0317, R0322 | AMB-31 |
| R0377–R0380 | obligations qualitatives, évaluation humaine (DB-5) |
| R0318, fiche 5.3 | extension par une nouvelle version, plus tard (DB-4) |
| Renvois des fiches 5.2, 5.4, 5.6, 6.3, 6.4, 6.6 | renvois, non transcrits |

## 7. Correction R0357 — l'exception ne lève jamais la borne haute de R0356 (2026-10-04)

**Défaut corrigé.** R0356 lit `rotation_coupe_prevue`, alors que R0357 ne vérifiait sa fenêtre que sur
`age_premiere_coupe_plantation`.

- Avec une rotation de 60 ans et un âge de 10 ans, R0356 était NOT_SATISFIED à cause de la borne haute (> 50 ans).
- R0357 était pourtant vraie, et le résultat aurait été EXCEPTION_APPLIES. C'est interdit.

**Correction.** La condition de R0357 exige maintenant **à la fois** :

- `f552_avance_age_min ≤ age_premiere_coupe_plantation < f552_rotation_normale_min` ;
- `f552_avance_age_min ≤ rotation_coupe_prevue < f552_rotation_normale_min`.

Les valeurs 6 et 20 restent des paramètres sourcés p. 92, sans littéral dans l'AST.

- **Redondance volontaire** : l'âge dédié confirme le cas de première coupe, et la rotation garantit que l'exception ne
  lève que la violation de la **borne basse** de R0356.
- La définition T2a de `rotation_coupe_prevue` est inchangée.
- Seules la condition, le champ SI et la note de R0357 changent. Les 7 autres règles T2b, les citations, les variables
  et les exclusions sont identiques (diff vérifié).

**Garde outillée.** R0357 déclare `exception_scope_guard` (variable `rotation_coupe_prevue`, avec une note).
`rules_5c.py prepare` refuse une exception déclarée si une variable gardée manque dans sa condition ou n'est pas lue par
la règle de base. Auto-contrôle **TB15** : R0357 sans fenêtre sur la rotation → refusée. TB09 vérifie l'absence de
borne haute.

**Nouveaux cas sémantiques (tous PASS)** :

| Rotation | Âge | Résultat | Cas |
| --- | --- | --- | --- |
| 60 | 10 | R0356 NOT_SATISFIED / AVIS, jamais EXCEPTION_APPLIES | T2B-SEM124 |
| 5,9 | 10 | NOT_SATISFIED, jamais EXCEPTION_APPLIES | T2B-SEM125 |
| 10 | 60 | NOT_SATISFIED, jamais EXCEPTION_APPLIES | T2B-SEM126 |
| 10 | 10 (conditions vraies) | EXCEPTION_APPLIES / EFFECT_NOT_ESTABLISHED | T2B-SEM127 |

Les cas 6, 19,9, 20, 50, 50,1 et 60 (T2B-SEM100 à 106) sont conservés et passent.

**Identifiants.**

- R0377–R0380 sont **définitifs**.
- R0375 et R0376 sont inscrits au registre sous `never_assigned` : jamais attribués, définitivement inutilisés, **sans
  backfill**.
- `next_free_min` vaut R0381.
- Le contrôle I70 échoue si un numéro « never_assigned » est utilisé ; c'est vérifié par une mutation.

**Non-régression.**

- 9 empreintes T1 et 12 empreintes T2a inchangées, sorties T1 / T2a identiques (C39–C41).
- Aucune migration ; R0342 et R0343 reportées.
- Inventaire 853 / 0 / 28 ; auto-contrôles 14/14, 25/25, 19/19, 16/16 ; cas sémantiques 296/296 ; `run-5c` local T1
  38/38, T2a 44/44, T2b 44/44.

## 8. Addendum (2026-10-05) — passage Docker du lot T2b

Les mentions « Docker non exécuté » et « en attente du passage Docker » ci-dessus datent de la livraison locale du
2026-10-04. Elles sont dépassées : **T2b a été validé pour le périmètre technique testé sous Docker le 2026-10-04**
(PostgreSQL 16 + PostGIS).

- Sorties brutes : `docs/step-5/evidence/docker-postgis-5c-t2b-2026-10-04/` (`00-build-runner.txt`, `01-run-4d.txt`,
  `02-run-5b.txt`, `03-run-5c.txt`), avec `SHA256SUMS.txt` ; les quatre empreintes ont été vérifiées.
- `run-4d` : base 502/502, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4.
- `run-5b` : 287/287, 2 BLOCKED (SER), 23 INFO ; auto-contrôle 13/13.
- `run-5c` : inventaire 853/0/28 ; auto-contrôles 14/14, 25/25, 19/19, 16/16 ; 19/19 VERIFIED ; cas sémantiques
  296/296 ; contrôles T1 38/38, T2a 44/44, T2b 44/44 ; 0 BLOCKED, 0 INFO.
- Les empreintes T2b figées au lot T2c (`fr-bfc-srgs-2023.t2b.hashes.json`) sont identiques à
  `results/5c/hash-ts-t2b.jsonl` de ce passage.

Validation technique seulement : les 8 règles restent DRAFT / candidate, aucune n'est ACTIVE ni validée juridiquement.
