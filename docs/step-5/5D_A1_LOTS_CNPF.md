# Étape 5D-A1 — Lots documentaires CNPF : Douglas et chênes blancs

Date : 2026-10-05. **Réception et verrouillage documentaires.** Aucune règle, aucune recommandation, aucun seuil n'est
transcrit ; aucune migration.

**Statut (mise à jour du 2026-10-05) : 5D-A1 / 5D-A2 VALIDÉ pour le périmètre technique testé sous Docker le
2026-10-05 ; non validé juridiquement.** Résultats Docker : § 8 ; clôture : `5D_A_CLOTURE.md`. Les § 6 et 7 sont
conservés comme historique (passage local, puis consignes du passage Docker).

## 1. Découpage des lots (décision de l'utilisateur)

« Un lot = une portée technique cohérente telle que définie par le document source, pas forcément une seule espèce
botanique. »

| Lot | Libellé (utilisateur) | Portée écrite dans le fichier | Fichier |
| --- | --- | --- | --- |
| `fr-cnpf-douglas-2020` | Lot Douglas | « Pseudotsuga menziesii », « Douglas », « France entière » ; 3 itinéraires (I1, I2, I12) | `douglas_compressed.pdf` (6 p.) |
| `fr-cnpf-chenes-blancs-2020` | Lot Chênes blancs | « Quercus petraea, robur et pubescens », « Chênes sessile, pédonculé et pubescent » ; 15 itinéraires, dont 4 limités à « Quercus pubescens » en « Zone méditerranéenne » ; territoires écrits : « France entière », « France hors zone méditerranéenne », « Zone méditerranéenne » | `chenes_blancs_compressed.pdf` (30 p.) |

Le chêne rouge (`chene_rouge_compressed.pdf`) fera l'objet d'un lot distinct, plus tard. Les 16 autres PDF du
dossier « CNPF ESSENCE » ne sont ni verrouillés ni lus.

## 2. Provenance : ce qui est connu, ce qui ne l'est pas

Consigne : « utilise seulement les métadonnées effectivement présentes dans les PDF et n'invente pas leur provenance
web ».

| | Douglas | Chênes blancs |
| --- | --- | --- |
| SHA-256 (octets reçus) | `a3e52fc655b73e007c9dc068e912df9b244a6defc0ab68bfcc5735d68e4de84f` | `6aa468ea73bc352d2e320fef11db10eadeb044ec6082c92dab3983d27104a577` |
| Taille | 3 888 495 octets | 4 461 273 octets |
| Pages | 6 (A4 paysage) | 30 (A4 paysage) |
| Métadonnées PDF | Creator « PDFsam Basic v4.2.1 », Producer « iLovePDF », ModDate 2020-12-11T13:53:58Z | Creator « PDFsam Basic v4.2.1 », Producer « iLovePDF », ModDate 2020-12-10T08:51:04Z |
| Titre, auteur, date de création (métadonnées) | absents | absents |
| Émetteur écrit | « Centre National de la Propriété Forestière » (p. 1) | idem (p. 1) |
| Édition écrite | « Avril 2020 » (pied de page de chaque fiche) | idem ; absent des p. 25-26 |
| URL d'origine, date de téléchargement | **inconnues — non renseignées** | **inconnues — non renseignées** |

- Les métadonnées montrent des **copies retraitées** (assemblage PDFsam, compression iLovePDF) : leur identité avec
  une publication originale du CNPF n'est pas vérifiée.
- Vérification de la source : `unknown`, avec une note obligatoire qui dit tout cela. Statut juridique : `unknown`.
  Date de publication : vide (seuls le mois et l'année sont écrits).
- Si un jour un fichier téléchargé sur le site du CNPF a la même empreinte, la provenance officielle sera établie par
  une nouvelle observation du verrou ; sinon ces fichiers restent « fournis par l'utilisateur ».

## 3. Ce qui a été écrit

| Fichier | Contenu |
| --- | --- |
| `sources/corpus/lots/fr-cnpf-douglas-2020.json` | 1 fichier (`origin: user_supplied`, réception 2026-10-05, aucune URL), 1 document `cnpf_technical` / `guide_sylvicole`, 6 citations de métadonnées |
| `sources/corpus/lots/fr-cnpf-chenes-blancs-2020.json` | idem, 9 citations de métadonnées (dont portée méditerranéenne et hors zone méditerranéenne) |
| `sources/corpus/sources.lock.json` | 2 entrées **ajoutées** (aucune autre modifiée) : `observed`, observation `user_supplied` du 2026-10-05, jamais `validated` |
| `tooling/corpus/corpus_lot.py` | ajouts : origine `user_supplied`, citation à page déclarée (`file_page`) |
| `tooling/corpus/check_5da.py`, `tooling/corpus/run-5da.sh`, `docker/runner/run-5da.sh` | contrôles et chaîne 5D-A |

Champs propres à 5D-A, **non chargés en base** (aucune colonne, aucune migration) : `scope_as_written` (taxons,
noms, territoires, itinéraires tels qu'écrits) et `document_type_note`.

**Confirmé par l'utilisateur (2026-10-05)** :

1. `document_type` : `guide_sylvicole`, volontairement : chaque PDF contient plusieurs itinéraires et ne se réduit pas
   à une fiche essence.
2. Codes `FR.CNPF.ITINERAIRES.DOUGLAS.2020-04` et `FR.CNPF.ITINERAIRES.CHENES-BLANCS.2020-04` : codes **internes à
   l'application**, jamais des identifiants officiels du CNPF.

**Titres internes (conservés pour l'instant, décision de l'utilisateur du 2026-10-05)** : ce ne sont pas des titres
CNPF vérifiés ; le titre bibliographique officiel complet n'est pas établi.

3. Titre interne construit à partir de l'en-tête des fiches (le fichier n'a pas de page de titre) :
   « Itinéraires techniques de Pseudotsuga menziesii — Douglas » et « Itinéraires techniques de Quercus petraea, robur et
   pubescens — Chênes sessile, pédonculé et pubescent ».

## 4. Outillage : changements additifs

`corpus_lot.py` (lots 5B inchangés octet pour octet : `load.sql` `e5a8c775…`, `resolved.json` `a050f7c8…`, identiques
avant et après la modification) :

- **Fichier fourni** (`origin: "user_supplied"`) : aucune URL ni page d'accueil admise (lint) ; réception
  (`received.at`, `received.by`) et note obligatoires ; `fetch` ne télécharge jamais et signale l'état (`VERIFIED`,
  `MISSING` → code 3, `MISMATCH` → code 1) ; en base, URL et date de récupération restent vides ; légende de la pièce
  jointe : « Copie fournie par l'utilisateur (provenance web non vérifiée) ».
- **Vérification `unknown`** admise pour un document réel **seulement** s'il repose sur un fichier fourni et porte une
  note ; un tel document ne peut jamais être `regulatory`.
- **Citation à page déclarée** (`file_page`) : pour un texte répété (en-tête, pied de page), le texte doit figurer sur
  la page déclarée ; les autres pages où il figure sont relevées (`also_on_pages`). Sans `file_page`, la règle 5B
  (page unique) s'applique toujours.

## 5. Chargement documentaire (local)

`run-5da.sh` enchaîne : lint, vérification des fichiers, inventaire 5D-A2 et son auto-contrôle, **run-5c complet**
(base conservée), préparation, chargement deux fois, contrôles A01–A10 :

| Contrôle | Objet |
| --- | --- |
| A01 | 2 documents : `cnpf_technical`, `guide_sylvicole`, `unknown` (note), aucune URL ni date de récupération, empreinte = verrou, DRAFT / candidate |
| A02 | 15 citations de métadonnées sur leur page déclarée, extrait exact |
| A03 | aucune règle, aucun territoire, aucun lien documentaire, jamais réglementaire |
| A04 | premier chargement : +2 pièces jointes, +2 documents, +15 citations, rien d'autre |
| A05 | second chargement idempotent |
| A06 | aucune donnée Combes ni référentiel modifié |
| A07 | lignes T1, T2a, T2b, T2c inchangées (toutes colonnes) |
| A08 | empreintes figées 12/12 après le chargement 5D-A |
| A09 | inventaire 5D-A2 : tous les contrôles PASS |
| A10 | aucune règle technique, aucune règle hors DRAFT |

Territoires : aucun rattachement. « France entière » n'a pas de ligne dans le COG chargé, et « zone méditerranéenne »
n'a pas de définition dans la source (DA-09). Rien n'est déduit.

## 6. Résultats locaux (historique : cloud, PostgreSQL 16 + PostGIS, poppler 24.02)

Sorties : `docs/step-5/results/5da-local/` (passage local, **pas une preuve Docker**).

- Lint 0 erreur ; fichiers `VERIFIED`, jamais téléchargés.
- Inventaire 5D-A2 : D01–D12 12/12 PASS (632 relevés) ; auto-contrôle 23/23 altérations détectées.
- `run-5c` enchaîné : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes figées 12/12.
- Préparation : 2 documents, 15 citations, aucun territoire ; `load.sql` déterministe (`load-5da.sha256`).
- Contrôles A01–A10 : 10/10 PASS ; empreintes figées après chargement : 12/12 PASS.
- Vérification croisée avec poppler 22.02 (la version de l'image Docker), dans le dossier livré, sans base : lint 0 erreur,
  inventaire 12/12 PASS, auto-contrôle 23/23, `load.sql` identique (`c9343cc7…`). Ce n'est pas un passage Docker.
- `run-5b` local (historique) : 287/287, 2 BLOCKED, 23 INFO — mêmes verdicts qu'avant la modification de
  `corpus_lot.py`. Les 3 INFO en plus (B01 des fichiers COG) venaient de l'absence d'observation indépendante des
  fichiers COG dans ce passage, pas d'un changement de code. Résultat final sous Docker : § 8.

## 7. Passage Docker (consignes, historique)

1. Copier (sans déplacer) les deux PDF dans le dépôt :
   `data/corpus/fr-cnpf-douglas-2020/douglas_compressed.pdf` et
   `data/corpus/fr-cnpf-chenes-blancs-2020/chenes_blancs_compressed.pdf` (déjà fait dans le dossier livré).
2. `docker compose run --rm runner bash /src/docker/runner/run-5da.sh` (ou `run-5da` après `docker compose build runner`).
3. Facultatif mais conseillé, puisque `corpus_lot.py` a changé : `run-5b` (attendu inchangé : 290/290, 2 BLOCKED, 20
   INFO ; le verrou recopié dans les résultats contient les 2 nouvelles entrées).

Résultats attendus : `DOCKER_PREUVES.md`, section « 5D-A1 / 5D-A2 ».

## 8. Résultats Docker finaux (utilisateur, 2026-10-05)

Preuves : `docs/step-5/evidence/docker-postgis-5da-2026-10-05/` (copies non modifiées de `results/5b`, `results/5c`,
`results/5da` ; `MANIFEST.md` ; `SHA256SUMS.txt`).

- `run-5da` : lint 0 erreur sur 2 lots ; `fr-cnpf-douglas-2020` et `fr-cnpf-chenes-blancs-2020` VERIFIED, origine
  `user_supplied`, aucun téléchargement, aucune URL ni date de récupération ; inventaire 5D-A 12/12 PASS, 632 relevés,
  0 BLOCKED ; auto-contrôle 23/23 ; `run-5c` enchaîné PASS (T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, 0 BLOCKED,
  0 INFO, empreintes figées 12/12) ; 2 documents, 15 citations, aucun territoire ; chargement deux fois, idempotent ;
  contrôles 5D-A1 10/10 PASS ; empreintes figées après chargement 12/12 PASS.
- `run-5b` : 290/290 PASS ; 2 BLOCKED (B16, B34, connus) ; 20 INFO ; auto-contrôle 13/13. Les trois fichiers COG ont
  été réellement retéléchargés et trouvés identiques : observation indépendante `chain_fetch` (copie du verrou en
  résultat), B01 PASS. Ce n'est pas une validation humaine. Cette observation a ensuite été reportée dans le verrou canonique
  (entrées COG seulement, statut `observed` inchangé ; voir `5D_A_CLOTURE.md` § 9).
- `load.sql` des lots CNPF identique au passage local (`c9343cc7…`).
