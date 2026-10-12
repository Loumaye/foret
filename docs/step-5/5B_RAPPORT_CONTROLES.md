# Étape 5B — Rapport de contrôles (révision 4, après le premier passage Docker `run-5b`)

**DERNIÈRE NON-RÉGRESSION DOCKER (2026-10-05)** : run-5b **290/290 PASS ; 2 BLOCKED (B16, B34 : communes ↔ SER, connus et inchangés) ; 20 INFO ; auto-contrôle 13/13**. Écart avec 2026-10-04 (287/287, 23 INFO) : les trois fichiers du COG 2026 ont été réellement retéléchargés et trouvés identiques, ce qui donne une observation indépendante concordante (`chain_fetch`) et fait passer leurs B01 de INFO à PASS. Ce n'est pas une validation humaine : les empreintes restent `observed`. Preuves : `docs/step-5/evidence/docker-postgis-5da-2026-10-05/5b/`. La ligne suivante est l'historique du 2026-10-04.

**VALIDATION DOCKER (historique, 2026-10-04)** : run-4d 459/459, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 ; run-5b 287/287 PASS, 2 BLOCKED (communes ↔ SER), 23 INFO, auto-contrôle 13/13 ; 19 fichiers VERIFIED, réutilisés sans retéléchargement. 5B est VALIDÉE pour le périmètre testé. Preuves : `docs/step-5/evidence/docker-postgis-5b-2026-10-04/`. Empreintes toujours `observed`.

Date : 2026-10-04. Environnement local : PostgreSQL 16 sans PostGIS, sans accès réseau aux sources officielles.
*(Historique, 2026-10-04, avant le retour des résultats Docker : « 5B n'est pas validée tant que les résultats Docker ne sont pas revenus ». Caduc : 5B a été validée sous Docker le 2026-10-04 ; état courant au 2026-10-05 : run-5b 290/290 PASS, 2 BLOCKED connus, 20 INFO, auto-contrôle 13/13, voir l'en-tête.)*

## 1. Décompte des tests base

| | Nombre |
| --- | --- |
| Total Docker validé de 5A | 433 |
| 5B révision 1 : QK01–QK11, QS01–QS07 | +18 (total annoncé 451) |
| 5B révision 2 : QK12–QK15 (statut de vérification de la source) | +4 (total 455) |
| 5B révision 3 : QK16–QK19 (notice officielle sans fichier, URL de notice, copie d'un original) | +4 |
| **Nouveau total Docker attendu** | **459** |
| Total local (sans les 50 contrôles spatiaux PostGIS) | 409 = 383 + 26 |

## 2. Résultats locaux (exécutés le 2026-10-04)

| Contrôle | Résultat |
| --- | --- |
| Contrôles base (`test-db.sh`) | **409/409 PASS** |
| Tests unitaires | **229/229 PASS** |
| TypeScript, pureté, ordre des migrations | OK (27 fichiers) |
| Combes de bout en bout | **26/26 PASS** |
| Auto-contrôle du harnais 4D | **4/4 PASS** |
| `corpus_lot.py lint` sur les 3 lots réels | 0 erreur |
| Chaîne 5B, jeu synthétique (avec notice officielle sans fichier, copie, annexe en projet), au-dessus d'une reconstruction Combes complète | 95/95 PASS ; BLOCKED 2 (SER) ; INFO 8 (empreintes observées non validées, épinglage au premier téléchargement) |
| Auto-contrôle de la chaîne 5B (SB01–SB13) | **13/13 PASS** |
| Chaîne 5B **réelle**, exécutée en local sur les 19 fichiers téléchargés par ton passage Docker (tous VERIFIED contre le verrou), au-dessus d'une reconstruction Combes complète | **PASS 287/287** (historique, 2026-10-04 ; état courant : 290/290, 20 INFO) ; BLOCKED 2 (B16, B34 : SER) ; INFO 23 (empreintes non validées, COG sans observation indépendante, scénario) |

Détail de l'auto-contrôle SB01–SB09 :

| Test | Cas | Résultat attendu et obtenu |
| --- | --- | --- |
| SB01 | jeu nominal | PASS |
| SB02 | fichier publié altéré | FAIL au téléchargement |
| SB03 | fichier introuvable | BLOCKED, jamais PASS |
| SB04 | citation absente du fichier | FAIL |
| SB05 | citation présente sur deux pages | FAIL |
| SB06 | territoire introuvable dans le COG | FAIL |
| SB07 | première observation d'une empreinte | reste `observed`, jamais `validated` |
| SB08 | observation concordante | ajoutée, statut inchangé |
| SB09 | fichier local modifié après téléchargement | FAIL à la préparation (SHA-256) |
| SB10 | notice officielle déclarée avec un fichier | FAIL (aucun faux fichier ni faux SHA-256) |
| SB11 | annexe en cours d'approbation reliée à un acte d'approbation | FAIL |
| SB12 | citation trouvée sur une page non citable (p. 2 d'une copie limitée à la p. 1) | FAIL |
| SB13 | citation de notice sans fichier portant un extrait | FAIL |

Chaque refus a été vérifié sur son motif. C'est le cas des tests base QK (message d'erreur) et des cas SB.

## 3. Vérifications sur les vrais fichiers, hors chaîne (navigateur du poste utilisateur, pdf.js)

- **Empreintes :** 16 SHA-256 et tailles. Le SRGS et le recueil des actes administratifs n° 127 ont été téléchargés deux
  fois, avec des empreintes identiques.
- **Citations :** les citations sur fichier du lot sont chacune sur une page unique. Pour les 4 citations du recueil n° 127 et les
  2 citations de l'annexe 11, la page imprimée (« 203 », « 25 ») figure sur la page résolue.
- **Arrêté préfectoral N° DRAAF/SREAF-2026-11 :** texte signé lu p. 203 du recueil n° 127.
- **SER G23 :** p. 5 de la publication IGN.

La chaîne lit les PDF avec pdftotext en ordre de lecture (option `-layout` retirée). Si une citation n'est pas retrouvée
sous Docker, c'est un **FAIL B12 ou un échec de préparation**. Ce n'est pas une donnée erronée : il faudra ajuster le
texte attendu, jamais la page.

## 4. Contrôles de la chaîne réelle (`tooling/corpus/check_5b.py`)

| Contrôle | Objet |
| --- | --- |
| B00, B01 | téléchargement et SHA-256 contre le verrou (PASS si une observation indépendante concorde ; INFO pour une première observation) |
| B01R | statut de référence de chaque empreinte : INFO tant qu'elle est `observed` ; PASS seulement si un humain l'a passée en `validated` |
| B02–B08 | document chargé, pièce jointe, territoire, document principal, liens, DRAFT / candidate, provenance |
| B08V | statut de vérification de la source conforme au manifeste et justifié |
| B12N | citations de notice officielle : localisateur seul, sans page, sans extrait ; notice sans fichier ni empreinte |
| B12P | citations sur fichier : uniquement sur les pages déclarées citables du document |
| B50 | notice officielle sans fichier : URL de la notice (Légifrance) = manifeste ; aucune pièce jointe ; aucun SHA-256 |
| B51 | documents en cours d'approbation (annexe 2) : aucune date d'approbation, aucun lien `approved_by` |
| B09 | acte d'approbation : type, date d'approbation = date de signature de l'acte, chronologie |
| B10, B11 | versions remplacées ; dates internes |
| B12 | chaque citation sur sa page unique, avec sa page imprimée |
| B13–B16 | territoires et provenance ; inclusions COG ; relations SER BLOCKED |
| B17–B22 | aucune règle, version, paramètre ni variable ; aucune donnée réelle au-delà de DRAFT / candidate ; aucun terme ; aucun événement de relecture ; habilitation de transcription seule ; aucune donnée personnelle ; pièces publiques |
| B23–B25 | données existantes inchangées (dont Combes), données Combes présentes, idempotence |
| B30–B35 | cas pilote : communes du COG ; SRGS candidat dans le **scénario** de dépôt en juin 2026 (au 01/06 et au 30/06) ; documents compagnons par statut juridique (17 en vigueur, 1 projet) ; SER G23 présente ; appartenance à la SER BLOCKED ; rappel du statut historique (non déposé) |
| B40, B41 | RLS et audit |

## 5. Commandes Docker

```
docker compose build runner
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
```

### Attendu de `run-4d`

Base **459/459**, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4.

### Attendu de `run-5b` (réseau requis)

- Statut PASS, sans aucun FAIL.
- **BLOCKED** : B16 et B34 (SER).
- **INFO** :
  - B01R pour chaque fichier (empreintes non validées) ;
  - B00 et B01 pour les 3 fichiers du COG (première observation) ;
  - B35 (rappel du scénario).
- Auto-contrôle SB **13/13**.
- Fichiers produits :
  - fichiers officiels téléchargés dans `data/corpus/` (hors git) ;
  - résultats dans `docs/step-5/results/5b/` ;
  - `sources.lock.after-fetch.json` : empreintes du COG à relire. Ensuite, si tu les acceptes, passe-les en
    `validated` à la main dans `sources/corpus/sources.lock.json`.

Un fichier officiel modifié depuis le 2026-10-04 donne un FAIL B00/B01 attendu. Cela concerne surtout la « Version Web »
du SRGS et les annexes rediffusées. Ce n'est pas une erreur de la chaîne : c'est une nouvelle édition à enregistrer.

## 6. Corpus du lot `fr-bfc-srgs-2023` (révision 4)

| | Nombre |
| --- | --- |
| Documents | 21, dont 4 notices Légifrance sans fichier et 2 anciens SRGS en métadonnées seules |
| Fichiers (pièces jointes) | 15 |
| Citations | 21 : 19 sur fichier (page unique), 2 sur la notice Légifrance de l'arrêté de 2023 (localisateur seul) |
| Liens entre documents | 9 : 5 `approved_by` vers les actes d'annexes (annexes 3 à 7), 1 `approved_by` du SRGS, 1 `copy_of`, 2 `supersedes` (l'ancien rapport indiquait 8 par erreur de décompte) |
| Fichiers des autres lots | IGN 1 ; COG 3 (observés au premier passage Docker) |
| Entrées du verrou | 19, toutes `observed` |
| Règles, seuils, termes | 0 |

## 7. Premier passage Docker `run-5b` (2026-10-04, chez l'utilisateur) et correction

- **Téléchargement** :
  - 16 fichiers VERIFIED contre le verrou ;
  - 3 fichiers COG épinglés au premier téléchargement ;
  - auto-contrôle 11/11.
- **Échec à la préparation** :
  - citation `arrete-abrogation` introuvable dans la copie CNPF de l'arrêté de 2023 ;
  - cause : coupure à trait d'union « Franche-/Comté » de la p. 1, recollée sans trait d'union par pdftotext (§ 3 de
    `5B_DOCUMENTS_REELS.md`).
- **Correction**, sans rendre la recherche plus tolérante :
  - citation sur fichier supprimée ;
  - entrée en vigueur et abrogation citées sur la notice Légifrance (localisateur seul) ;
  - pages citables de la copie limitées à la p. 1 ;
  - nouveaux contrôles B12N, B12P, SB12, SB13.
- **Vérification de la correction** :
  - la chaîne réelle a été rejouée en local sur les fichiers de ce passage : PASS 287/287 (historique, 2026-10-04) ;
  - le prochain `run-5b` réutilisera les fichiers de `data/corpus/` s'ils correspondent au verrou (aucun
    retéléchargement), sinon il les téléchargera et les revérifiera.
