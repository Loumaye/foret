# Étape 5C — Rapport de contrôles, lot T2a (fiches 1.x à 3.x)

Date : 2026-10-04. Tests locaux : PostgreSQL 16 sans PostGIS, aucun accès réseau. Docker : exécuté par l'utilisateur (§ 10).
Statut : **T2a VALIDÉ pour le périmètre technique testé sous Docker le 4 octobre 2026.** Ce n'est pas une validation
juridique : les 12 règles restent DRAFT / candidate.

T2b (fiches 4.x à 6.x), 5D et 5E ne sont pas commencés. Aucune migration n'est ajoutée : T2a fonctionne avec le schéma
0001–0019. Les 12 règles T2a sont en DRAFT / candidate ; aucune n'est ACTIVE, et aucune validation n'est simulée.

## 1. Règles transcrites (12)

Tous les identifiants sont préfixés `FR-BFC.SRGS.2023.`. AVIS = `avis_defavorable_instructeur`, sourcé p. 74
(P-SRGS-050 : « Les fourchettes de taux de prélèvement et rotations de coupes indiquées dans les itinéraires sont à
considérer comme des limites… »).

| ID | Objet | Page | Effet | Ambiguïtés | Écart à l'inventaire (tracé) |
| --- | --- | --- | --- | --- | --- |
| R0301 | PSG : travaux de reconstitution inscrits (fiches 1.1, 1.2, 5.5.2) | 76 (+ 77, 92 en portée) | **NULL** (D2) | — | effet avis → NULL |
| R0304 | Ensemencement : 25 à 50 % de V ou G de futaie | 76 | AVIS | AMB-29 | — |
| R0306 | Coupe définitive : rotation 2 à 6 ans | 76 | AVIS | — | — |
| R0307 | Bandes successives : rotation 3 à 6 ans (**seule**) | 76 | AVIS | — | — |
| R0308 | Bandes alternes : rotation 3 à 10 ans (**seule**) | 76 | AVIS | — | — |
| **R0373** (nouveau) | Bandes successives : régénération de toute la surface < 20 ans | 76 | **NULL** (D3) | — | — |
| **R0374** (nouveau) | Bandes alternes : régénération de toute la surface < 10 ans | 76 | **NULL** (D3) | — | — |
| R0310 | Densités de tiges d'avenir selon la densité initiale, au stade de chaque classe | 77 | **NULL** (D2) | — | effet avis → NULL |
| R0316 | Conversion en futaie irrégulière : rotation 5 à 12 ans et prélèvement ≤ 25 % du volume | 78 | AVIS | — | — |
| R0318 | Visites diagnostic planifiées (fiches 1.3 et 3.1) | 78 (+ 83 en portée) | **NULL** (D2) | — | effet avis → NULL |
| R0323 | Futaie irrégulière : prélèvement dans le taillis ≤ 25 % en V ou G | 83 | AVIS | AMB-29 | — |
| R0326 | Populiculture : au moins 120 tiges/ha à 10 ans (densité seule, D7) | 80 | **NULL** (D2) | AMB-12 | effet avis → NULL |

**En chiffres** :

- 12 règles : 6 AVIS, 6 NULL. Évaluation : toutes partielles.
- 51 paramètres : 22 quantités et 29 catégories, tous cités.
- 22 citations nouvelles.
- 17 variables nouvelles, toutes manuelles.
- Réutilisés de T1, jamais réémis : 2 variables (`fiche_itineraire_retenue`, `contexte_document_gestion`) et
  2 citations (`c-fiche11`, `c-gibier-refus`).
- Relations : aucune. R0357 → R0356 relève de T2b.
- 4 écarts à l'inventaire, tous sur l'effet et tous justifiés (D2).

**Prévue mais non transcrite : R0327.**

- Son énoncé (« NB2… doit faire l'objet d'un argumentaire car il s'agit d'une régression ») est dans un encadré « NB »
  séparé, **hors** du bloc « Règles à respecter ». La vérification visuelle de la p. 81 l'a établi.
- La garde « énoncé dans un encadré Limites / bloc Règles à respecter » l'a refusée (auto-contrôle TA15).
- Il faut une décision humaine (AMB-01) avant toute transcription.

## 2. Application de tes décisions

### D1 — AMB-29 « base V ou G »

- **Ajout à l'inventaire** : fiche `AMB-29`, statut open, décision humaine tracée dans `meta.revisions`.
- **Rattachement** : aux 13 règles candidates dont un passage porte « V ou G » (R0304, R0305, R0311, R0312, R0323,
  R0342, R0343, R0345, R0351, R0353, R0354, R0355, R0359).
- Aucun identifiant n'est modifié.
- **Variable manuelle** : `base_calcul_prelevement`, de valeur « V » ou « G ».
  - Base inconnue → NOT_EVALUABLE.
  - La base entre dans l'applicabilité : même si les deux taux sont connus et hors fourchette, une base inconnue donne
    NOT_EVALUABLE, jamais NOT_SATISFIED (T2A-SEM018, T2A-SEM019 ; R0323 : T2A-SEM110).
- **Taux** : un taux V et un taux G, en variables distinctes.
  - La règle lit le taux de la base déclarée et ignore l'autre.
  - Aucune conversion V ↔ G : base V avec seul G connu → NOT_EVALUABLE, avec V restitué inconnu (cas T2A-SEM020,
    T2A-SEM021 ; R0323 : T2A-SEM111).
  - Seule la conversion d'unité d'une même grandeur (rapport → %) est faite (T2A-SEM022).

### D2 — effets non établis

- R0301, R0310, R0318 et R0326 ont `breach_effect = NULL`.
- Un résultat négatif donne `EFFECT_NOT_ESTABLISHED`. Des cas vérifient qu'aucun « avis » n'est produit (champ
  `forbidden`).
- L'effet p. 74 n'est appliqué par analogie à aucune de ces règles. Le refus est vérifié par l'auto-contrôle TA10
  (effet AVIS posé sur R0373 → refusé).

### D3 — atomisation de R0307 et R0308

**Principe** : une règle atomique ne donne pas à une contrainte un effet sourcé uniquement pour une autre. La p. 74
vise les fourchettes de prélèvement et de rotation, pas la durée de régénération de toute la surface.

**Découpage** :

| Règle | Contenu | Effet |
| --- | --- | --- |
| R0307 | rotation 3–6 ans (bandes successives) | AVIS p. 74 |
| R0308 | rotation 3–10 ans (bandes alternes) | AVIS p. 74 |
| **R0373** | durée de régénération de toute la surface < 20 ans (bandes successives) | NULL |
| **R0374** | durée de régénération de toute la surface < 10 ans (bandes alternes) | NULL |

**Identifiants** : R0373 et R0374 sont attribués en fin de registre (après R0372) et figés immédiatement dans
`fr-bfc-srgs-2023.ids.json`, avec leur origine (`atomisation de R0307 / R0308, décision D3`). Aucun renumérotage :
I70 passe.

**Inventaire** :

- les deux candidats R0307 et R0308 perdent la contrainte de durée ;
- les paramètres `f11_bandes_*_duree_max` sont rattachés aux nouvelles règles ;
- la révision est consignée dans `meta.revisions`.

**Indépendance vérifiée** :

- rotation dans la fourchette et durée dépassée → R0307 SATISFIED (T2A-SEM055) ;
- rotation hors fourchette et durée respectée → R0373 et R0374 SATISFIED (T2A-SEM063, T2A-SEM071).

**Bornes strictes** : « < 20 ans » donne 20 ans → NOT_SATISFIED / EFFECT_NOT_ESTABLISHED.

### D4 — R0317 et R0322 : reportées ensemble (AMB-31, depuis la correction finale ; AMB-13 auparavant)

R0316 reste NOT_SATISFIED pour une rotation de 3 ans, même justifiée. Cette limite est explicite dans sa note, et un cas
la vérifie (T2A-SEM094, sans EXCEPTION_APPLIES).

Point à anticiper : R0317 ne viserait que la rotation. Si elle est transcrite comme exception, R0316 devra d'abord être
atomisée (rotation / prélèvement), pour la même raison que R0342 (§ 4).

### D6 — lecture visuelle de la p. 77 (R0310)

Fichier verrouillé vérifié (SHA-256), page rendue puis examinée. Preuves archivées :
`docs/step-5/evidence/visual-checks/` (images, empreintes, constats dans `VISUAL_CHECKS.md`).

**Vérifié** :

- intitulés des colonnes ;
- 3 classes de densité, bornes 120 et 400 ;
- minima 300 / 100 / 55 ;
- **stade par classe** : « Fin de stade fourré - gaulis », « Fin de stade gaulis », « Fin de stade perchis ».

Le stade est démontré : R0310 est transcrite. Il est porté par trois variables, une par stade, sans substitution d'un
stade à un autre (T2A-SEM075).

**Lectures consignées** :

- « Entre 120 et 400 » est lu inclusif : c'est la seule lecture sans trou à 120 et à 400, les classes voisines étant
  strictes ;
- « (noyers, merisiers…) » est un exemple, pas un groupe d'essences ;
- densité initiale inconnue → NOT_EVALUABLE, même si tous les minima sont atteints (aucune classe supposée ; T2A-SEM082).

### D7 — R0326

Seule la densité « au moins 120 tiges/ha à 10 ans » est transcrite. Ne le sont pas : les cultivars autorisés (aucun
référentiel), « 156 à 240 tiges/ha généralement » (AMB-12, rattachée) ni les recommandations.

### D8 — R0356

Hors T2a. Aucune relation exécutable avec R0151–R0153 n'est prévue.

## 3. Points de transcription à valider

1. **Énoncés tirés de tableaux.**
   - **Problème** : les passages des tableaux (P-SRGS-063, 065, 066, 067, 069) n'ont pas « Règles à respecter » dans
     leur localisateur d'inventaire. La garde de bloc les aurait refusés.
   - **Ce que j'ai fait** : je n'ai ni modifié l'inventaire, ni affaibli la garde. Le manifeste porte une
     `block_evidence` par passage : bloc constaté, image archivée, SHA-256, note. `rules_5c.py` vérifie le fichier et
     son empreinte.
   - **Contrôles** : TA13 (empreinte altérée → refus), TA14 (preuve retirée → refus), C44 en base.
2. **R0301 et le sigle PSG.**
   - **Valeur catégorielle** : la condition réutilise la variable T1 `contexte_document_gestion` avec la valeur de T1
     « plan simple de gestion » (citation T1 p. 52).
   - **Équivalence** : « PSG » = « Plan simple de gestion » est sourcée par le préambule p. 11, en citation de
     définition.
   - **Portée** : la même phrase figure dans les Règles à respecter des fiches 1.1, 1.2 et 5.5.2, d'où des citations de
     portée p. 77 et p. 92.
   - **Non transcrit** : la partie « Hors PSG… ».
   - **Consolidation validée** : R0301 couvre déjà la fiche 5.5.2 (même obligation répétée). **T2b ne doit pas créer
     une seconde règle identique pour la fiche 5.5.2** ; ce n'est pas un démarrage de T2b.
3. **R0318.** La même exigence figure dans les fiches 1.3 et 3.1 : citation de portée p. 83. Le renvoi de la fiche 2.4
   (« selon configuration ») n'est pas transcrit.
4. **R0316.** La rotation et le prélèvement sont réunis dans une même règle, car la p. 74 source le même effet pour les
   deux. Voir D4 pour une atomisation future.

## 4. Avant T2b — R0342 / R0343 : AMB-30 ouverte, aucun découpage figé

État après la micro-révision de traçabilité, décision 129 :

- **AMB-30 ouverte.** Elle porte sur la portée de « prélèvement < 25 % de V ou G de la futaie et du taillis » (fiche 4.1)
  et est rattachée à R0342 et R0343. Deux lectures restent possibles :
  - 25 % pour chacun des deux compartiments ;
  - 25 % sur l'ensemble.
- **Lecture visuelle archivée de la p. 86.** Voir `evidence/visual-checks/VISUAL_CHECKS.md`. Elle **ne lève pas**
  l'ambiguïté :
  - la phrase est en prose, hors tableau ;
  - la fiche 4.2 voisine sépare explicitement la futaie et le taillis ;
  - l'exception de la première intervention ne vise que le taillis.
  Ces éléments sont des indices, pas une preuve.
- **Aucun identifiant attribué.**
  - R0375 (prélèvement du taillis) n'est **pas** figé, car l'hypothèse « 25 % par compartiment » n'est pas validée.
  - R0376 (rotation 6 à 15 ans, acceptable dans son principe) n'est pas attribué tant que T2b n'est pas autorisé.
- **R0343 ne sera jamais reliée à une R0342 composite.** Sa forme dépendra de la décision sur AMB-30.

## 5. Outillage multi-lots

| Outil | Changement |
| --- | --- |
| `rules_5c.py` | `depends_on` : les variables et citations d'un lot antérieur sont **résolues** (UUIDv5 de leur lot), jamais réémises. Elle refuse une réémission (TA01, TA02), une règle déjà transcrite (TA04) ou un préfixe d'identifiants déjà utilisé (TA03). Espaces `t2a-*` distincts. Nouvelles gardes : bornes contre la valeur telle qu'écrite (TA05–TA07), preuves de bloc (TA13, TA14). Rôle de citation `scope`. Cache des pages PDF pendant les auto-contrôles. |
| `check_5c.py` | Paramétré par lot (relations, audit et sonde RLS filtrés sur le lot ; citations comptées depuis l'état avant le lot). Nouveaux contrôles C39–C44. |
| `snapshot_5c.py` (nouveau) | Empreinte MD5 et nombre de lignes de chaque table du corpus restreinte aux objets T1 |
| `semantic_5c.ts` | Plusieurs manifestes et fichiers de cas, reconnus par leur schéma ; nouvelle assertion `unknown` (variables restituées inconnues) |
| `run-5c.sh` | T1 deux fois → empreinte des lignes T1 → T2a deux fois → empreinte des lignes T1 → contrôles T1 puis T2a |
| `inventory_5c.py` | Effet candidat NULL accepté ; section « Révisions explicites » ; registre « transcrit T1 / T2a » |

**T1 strictement identique.** La sortie de `prepare` pour T1 (`t1-load.sql`, `t1-resolved.json`,
`t1-hash-input.json`) est identique octet pour octet à celle d'avant la généralisation. Les empreintes sont figées dans
`sources/corpus/rules/fr-bfc-srgs-2023.t1.hashes.json` (9 versions, et les SHA-256 des trois sorties), et vérifiées à
chaque `run-5c` par :

| Contrôle | Vérifie |
| --- | --- |
| C39 | empreintes T1 en base après T2a = empreintes figées |
| C40 | sorties T1 régénérées = figées |
| C41 | lignes T1 inchangées par le chargement de T2a (8 tables) |
| C42 | variables et citations T1 réutilisées, une seule ligne chacune |
| C43 | aucun UUID partagé entre lots |
| C44 | preuves visuelles intactes |

## 6. Résultats locaux (exécutés le 2026-10-04)

| Contrôle | Avant | Maintenant |
| --- | --- | --- |
| Inventaire 5C (`inventory_5c.py check`) | 831 | **836 PASS, 0 FAIL**, 28 INFO (+2 règles, +3 ambiguïtés : AMB-29, AMB-30, AMB-31) |
| Auto-contrôle de l'inventaire | 14 | **14/14** |
| Auto-contrôle du manifeste T1 | 25 | **25/25** (inchangé) |
| Auto-contrôle du manifeste T2a | — | **19/19** (18 refus vérifiés sur leur motif, dont TA17–TA18 pour les exclusions, et 1 cas nominal) |
| Cas sémantiques | 47 | **169/169** : 47 T1 rejoués à l'identique et 122 T2a |
| `run-5c` local, contrôles T1 | 38 | **38/38** |
| `run-5c` local, contrôles T2a | — | **44/44** (dont C39–C44), 0 BLOCKED |
| Contrôles base (`test-db.sh`) | 452 | **452/452** (aucune migration) |
| Tests unitaires | 247 | **247/247** (238 tests node) |
| Combes de bout en bout / harnais / auto-contrôle 5B | 26 / 4 / 13 | **26/26, 4/4, 13/13** |
| TypeScript, pureté, ordre des migrations, lots 5B | — | OK (28 migrations) ; lint 0 erreur |
| Fichiers du corpus contre le verrou | 19 | 19/19 VERIFIED |

**Inchangés** (diff git vide) : `packages/` (migrations, code, tests), lots et verrou 5B, manifeste et cas T1,
`tooling/e2e`, `docker/`. Le fichier d'empreintes T1 de `docs/step-5/results/5c/hash-ts.jsonl` est identique.

## 7. Totaux attendus sous Docker (non exécuté)

| Commande | Attendu |
| --- | --- |
| `run-4d` | **502/502** (aucune migration), spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 |
| `run-5b` | **287/287**, 2 BLOCKED (SER), 23 INFO, auto-contrôle 13/13 |
| `run-5c` | inventaire **836 PASS / 0 FAIL / 28 INFO** ; auto-contrôles **14/14, 25/25, 19/19** ; 19/19 VERIFIED ; T1 9 règles / 22 paramètres / 14 citations / 13 variables ; T2a 12 règles / 51 paramètres / 22 citations / 17 variables ; cas sémantiques **169/169** ; contrôles 5C **T1 38/38 et T2a 44/44**, 0 BLOCKED, 0 INFO |

Pour conserver les sorties brutes de ce passage, utilise les commandes PowerShell de `docs/step-5/DOCKER_PREUVES.md`.

## 8. Micro-révision de traçabilité (avant Docker)

Aucune des 12 règles T2a n'est modifiée. Ne changent pas non plus : les hashes T1, les migrations, le code métier, ni
les conditions, paramètres ou citations de T2a.

1. **R0327 / AMB-01.**
   - R0327 est rattachée à AMB-01, et P-SRGS-078 est ajouté aux passages d'AMB-01. La révision est tracée dans
     `meta.revisions`, après contrôle visuel de la p. 81.
   - Force candidate, effet candidat et identifiant de R0327 : inchangés.
   - R0327 reste exclue du manifeste T2a, avec le même motif.
2. **Nouveau contrôle dans `rules_5c.py prepare`.** Toute exclusion dont le motif cite une ambiguïté `AMB-xx` doit
   viser une fiche existante, **rattachée** au candidat exclu dans l'inventaire.
   - Auto-contrôles TA17 (ambiguïté inexistante) et TA18 (ambiguïté non rattachée).
   - Le contrôle est appliqué aux manifestes T1 **et** T2a. Il a révélé trois exclusions déjà validées dont
     l'ambiguïté citée n'était pas rattachée : R0361 (T1, AMB-01), R0317 et R0322 (T2a, AMB-13, décision D4).
   - Les rattachements ont été ajoutés à l'inventaire comme révision tracée. Le manifeste T1 et ses sorties sont
     inchangés : les trois empreintes générées restent égales aux valeurs figées.
3. **Tableaux p. 76–77.** La méthode `block_evidence` est conservée telle quelle : captures, SHA-256, garde, TA13 et
   TA14.
4. **R0301 et la fiche 5.5.2.** La consolidation est documentée (§ 3).
5. **AMB-30.** Voir § 4.

**État T2a :**

- 12 règles DRAFT / candidate : 6 `avis_defavorable_instructeur`, 6 NULL ;
- R0327 non transcrite ;
- aucune migration ;
- T1 strictement identique ;
- T2b non commencé.

## 9. Correction finale de traçabilité (avant Docker)

Aucune règle transcrite T1 ou T2a n'est modifiée. Ne changent pas non plus : les hashes, les migrations ni le code
métier.

- **R0327 et R0361 → AMB-01** : rattachements validés et conservés. `P-SRGS-078` et `P-SRGS-101` restent dans les
  passages d'AMB-01.
- **AMB-31 « Nature de la dérogation de rotation justifiée »** :
  - passages `P-SRGS-073` et `P-SRGS-080` ; statut `open` ; décision humaine (juriste ou instructeur du CNPF BFC) ;
  - options : vraie exception objective à la règle de rotation ; procédure de dérogation argumentée nécessitant une
    validation humaine ; autre lecture à établir ;
  - impact : R0317 et R0322 restent candidates et reportées, et aucune relation `exception_of` exécutable n'est créée
    tant qu'AMB-31 n'est pas tranchée.
- **R0317 et R0322** : AMB-13 est retirée et AMB-31 ajoutée. Leurs autres champs candidats sont inchangés. Dans les
  exclusions T2a, AMB-31 remplace AMB-13 pour ces deux règles.
- **AMB-13** : `P-SRGS-073`, ajouté seulement pour satisfaire le contrôle des exclusions, est retiré. Les passages
  historiques sont conservés (`P-SRGS-072`, `P-SRGS-079`, `P-SRGS-080`), et le fond de la fiche est inchangé.
- **AMB-30** : validée telle quelle. R0342 et R0343 restent candidates, et aucun R0375 / R0376 n'est attribué.
- **Note de R0316, corrigée** : elle indique maintenant « report D4, à cause d'AMB-31 (nature de la dérogation de
  rotation justifiée) » au lieu de « AMB-13 ». Seule `interpretation_note` change ; condition, paramètres, effet,
  citations, statut, identifiant et classe d'évaluation sont inchangés.
  - La note n'entre pas dans le contenu haché (`rule-content-v2`) : les 12 empreintes T2a recalculées sont identiques
    aux précédentes, dont R0316 `5e804310…b92ea147e`.
  - Le SQL T2a généré change, car il porte le texte de la note.
  - Contrôles rejoués : préparation T2a ; auto-contrôle T2a 19/19 ; cas sémantiques 169/169, sortie identique octet
    pour octet ; sorties T1 égales aux empreintes figées.

**Contrôles rejoués (local)** :

| Contrôle | Résultat |
| --- | --- |
| Inventaire | **836 PASS** / 0 FAIL / 28 INFO ; 31 ambiguïtés |
| Auto-contrôle de l'inventaire | 14/14 |
| Auto-contrôle T1 | 25/25 |
| Auto-contrôle T2a | 19/19, contrôle des exclusions compris |
| Préparation nominale T1 | sorties égales aux empreintes figées |
| Préparation nominale T2a | `t2a-resolved.json` identique au précédent |
| Cas sémantiques | 169/169 inchangés |

`run-5c` n'a pas été rejoué : les fichiers de `docs/step-5/results/5c/` datent du passage précédent (inventaire 835).

## 10. Résultats Docker finaux (utilisateur, 2026-10-04) — clôture T2a

Dépôt `foret-5C_T2a_4.zip`, commit `63b494d`. Les sorties brutes sont archivées dans
`docs/step-5/evidence/docker-postgis-5c-t2a-2026-10-04/` (UTF-16 / CRLF, telles que produites par `Tee-Object`).
Leurs empreintes SHA-256 ont été vérifiées le 2026-10-04 et sont égales à celles transmises. Les blocs
`NativeCommandError` y sont conservés : ils signalent une écriture sur stderr, pas un échec.

| Commande | Résultat | Attendu (§ 7) | Écart |
| --- | --- | --- | --- |
| `run-4d` | base 502/502 ; spatial 21/21 ; search_path 18/18 ; spatial étape 4 7/7 ; Combes 26/26 ; harnais 4/4 | identique | aucun |
| `run-5b` | 287/287 ; 2 BLOCKED attendus ; 23 INFO ; auto-contrôle 13/13 | identique | aucun |
| `run-5c` | inventaire 836 / 0 / 28 ; auto-contrôles 14/14, 25/25, 19/19 ; 19/19 VERIFIED ; sémantique 169/169 ; contrôles T1 38/38 et T2a 44/44 ; 0 BLOCKED ; 0 INFO | identique | aucun |

**Verdict** : 5C / T2a est **VALIDÉ pour le périmètre technique testé sous Docker le 4 octobre 2026**.

- Ce n'est **pas** une validation juridique.
- T1 (9 règles) et T2a (12 règles) restent DRAFT / candidate, et aucune n'est ACTIVE.
- Suite : le plan T2b (`5C_PLAN_T2B.md`) est proposé et non codé.
