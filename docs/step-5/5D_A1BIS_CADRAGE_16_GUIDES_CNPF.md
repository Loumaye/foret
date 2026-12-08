# Étape 5D-A1 bis — Cadrage : lots documentaires des 16 autres guides CNPF

Date : 2026-12-08. **Statut : étape A (verrouillage) COMMITÉE ; CONTRÔLES LOCAUX PASS ; DOCKER DE L'UTILISATEUR PASS (2026-12-08).**
Q1 à Q3 acceptées par François le 2026-12-08 (« 1 oui 2 oui 3 oui ») ; étape B (inventaire) non commencée. Aucune
valeur transcrite. Le cadrage (§ 1 à 6) est conservé tel qu'écrit avant l'accord ; résultats : § 7.

## 1. Point de départ

- Le dossier « CNPF ESSENCE » (`C:\Users\franc\Desktop\Psg données\CNPF ESSENCE`) contient 18 PDF « Itinéraires
  techniques » du CNPF. Deux sont déjà traités par la chaîne 5D-A : Douglas et chênes blancs (`5D_A1_LOTS_CNPF.md`,
  inventaire `5D_A_INVENTAIRE_DOUGLAS_CHENES.md`, validés sous Docker le 2026-10-05, non validés juridiquement).
- Les 16 autres n'ont servi qu'au contrôle de généralité du document maître (§ 11.4 : besoins N1–N9, précautions
  C1–C4). Ils sont **non verrouillés, non inventoriés**, et aucune valeur n'en est transcrite
  (`5D_GAPS_SOURCES.md`).
- Le chêne rouge avait été annoncé comme « lot distinct, plus tard » : il fait partie des 16.

## 2. Les 16 fichiers (relevé du 2026-12-08, sans verrouillage)

Pages comptées par sauts de page de la couche texte (`pdftotext`). Le verrouillage refera ce comptage avec `pdfinfo`
dans le conteneur. Les itinéraires sont les codes « In » trouvés dans le texte, à titre indicatif seulement.
L'édition « Avril 2020 » figure en pied de page de chaque fichier.

| Fichier | Taille (octets) | Pages | SHA-256 (début) | Itinéraires relevés |
| --- | ---: | ---: | --- | --- |
| `cedre_compressed.pdf` | 742 599 | 5 | `7d0d783e8dd5` | I1, I2, I12 |
| `chataignier_compressed.pdf` | 1 922 062 | 16 | `dc96fda33eb4` | I1, I2, I3, I5, I6, I7, I12 |
| `chene_rouge_compressed.pdf` | 1 316 708 | 10 | `83101540e643` | I1, I2, I9, I10, I12 |
| `epicea_commun_compressed.pdf` | 4 496 023 | 6 | `58a9cea5f061` | I1, I2, I3 |
| `epicea_de_sitka_compressed.pdf` | 608 009 | 2 | `c9d092346194` | I1 |
| `feuillus_precieux_compressed.pdf` | 1 429 893 | 10 | `0d90cc1e8ed7` | I1, I3, I9, I10, I12 |
| `hetre.pdf` | 6 806 824 | 34 | `211a9b9e3078` | I1, I2, I3, I5–I10, I12, I13 |
| `meleze_compressed.pdf` | 19 577 725 | 6 | `60227852a7f8` | I1, I12 |
| `noyers_compressed.pdf` | 645 557 | 4 | `fcd7a9cd7d80` | I1, I12 |
| `peuplier_compressed.pdf` | 318 358 | 2 | `426100535829` | I1 |
| `pin_d_alep_compressed.pdf` | 565 667 | 4 | `cbaa2f65357d` | I1, I3 |
| `pin_maritime_compressed.pdf` | 300 542 | 2 | `cae7b7da575d` | I1 |
| `pin_sylvestre_1.pdf` | 3 979 139 | 10 | `fb983eee4c3e` | I1, I2, I12 |
| `pins_noirs_compressed_1.pdf` | 2 130 931 | 8 | `168342c63b47` | I1, I2, I12 |
| `robiniers_compressed.pdf` | 636 945 | 7 | `5b8d136c7b74` | I1, I5, I8 |
| `sapin_pectine_compressed.pdf` | 1 855 043 | 4 | `661d98cdea6d` | I1, I3 |

Total : environ 130 pages (Douglas 6 et chênes blancs 30 en plus).

## 3. Ce que le lot ferait (reprise exacte de la méthode 5D-A1, sans rien de nouveau)

**Étape A — verrouillage documentaire (comme 5D-A1)**, pour chaque fichier :

- `sources/corpus/lots/fr-cnpf-<essence>-2020.json` : 1 fichier `origin: user_supplied` (réception 2026-12-08, aucune
  URL, aucune date de téléchargement), 1 document `cnpf_technical` / `guide_sylvicole`, statut juridique et
  vérification `unknown` avec la note obligatoire, citations de métadonnées sur page déclarée (émetteur, édition,
  intitulé, taxons, portée territoriale telle qu'écrite) ;
- `sources.lock.json` : 16 entrées **ajoutées** (`observed`, jamais `validated`), aucune autre modifiée ;
- fichiers copiés dans `data/corpus/fr-cnpf-<essence>-2020/` (hors Git), jamais téléchargés ;
- codes internes à l'application sur le modèle `FR.CNPF.ITINERAIRES.<ESSENCE>.2020-04`, jamais présentés comme des
  identifiants officiels du CNPF ; titre interne construit depuis l'en-tête des fiches ;
- chaîne `run-5da` étendue : contrôles A01–A10 généralisés aux 18 documents (comptages attendus recalculés), aucun
  autre changement ; 5B, 5C, empreintes figées et Combes inchangés.

**Étape B — inventaire documentaire (comme 5D-A2)**, guide par guide : relevés par itinéraire, phase et ligne
(objectifs, valeurs, enjeux, gestion, attentions), avec page et extrait exact. Ce n'est pas une transcription de
règles : aucun seuil, aucune recommandation, aucune règle n'est créé, rien n'est chargé comme règle, et
« valeurs » garde le statut ouvert de DA-02.

Hors du lot : 5D-A3a et 5D-A3b (références en base), le rattachement TAXREF, la résolution des territoires, et les
besoins N1–N9 (lots de données distincts).

## 4. Interdits rappelés

- Aucune provenance web inventée : ces copies retraitées restent « fournies par l'utilisateur ».
- Aucune valeur propre à une essence n'est généralisée. Les catégories de grosseur restent par source (C1). Aucune
  conversion stère ↔ m³ n'est faite (C2).
- Les territoires écrits (« France entière », zones nommées) ne sont pas résolus dans le COG (DA-09) : rien n'est
  déduit.
- Aucune validation juridique, botanique ou sylvicole n'est simulée. Tout reste DRAFT / candidate.

## 5. Questions à trancher par François (une seule fois, avec recommandation)

| # | Question | Recommandation |
| --- | --- | --- |
| Q1 | Découpage : un lot par fichier (16 lots), suivant la règle du 2026-10-05 « un lot = une portée technique cohérente telle que définie par le document source » ? Les fichiers « feuillus précieux », « noyers », « pins noirs », « mélèzes » et « robiniers » regroupent déjà plusieurs taxons. | **Oui, un lot par fichier**, sans regrouper ni scinder. |
| Q2 | Périmètre de ce lot : étape A seule (verrouillage, rapide et sûr), ou A puis B (inventaire des 16 guides, environ 130 pages, bien plus long) ? | **A d'abord, en un lot validé sous Docker ; B ensuite**, guide par guide, en commençant par le hêtre (le plus gros). |
| Q3 | `document_type` : garder `guide_sylvicole` pour les 16, comme pour Douglas et chênes blancs ? | **Oui**, par cohérence (chaque fichier contient plusieurs itinéraires). |

## 6. Ce qui sera livré à l'étape A (si Q1 à Q3 sont acceptées)

16 manifestes de lot, 16 entrées de verrou, la chaîne `run-5da` étendue et ses contrôles, une campagne locale complète
(4d, 5B, 5C, 5D-A), puis les commandes Docker à lancer une par une. Le lot ne sera fusionné sur `main` qu'après une
validation Docker par François.

## 7. Étape A réalisée (2026-12-08)

- 16 manifestes `sources/corpus/lots/fr-cnpf-<essence>-2020.json` (slugs : cedre, chataignier, chene-rouge,
  epicea-commun, epicea-sitka, feuillus-precieux, hetre, meleze, noyers, peuplier, pin-alep, pin-maritime,
  pin-sylvestre, pins-noirs, robiniers, sapin-pectine) ; 1 fichier `user_supplied` reçu le 2026-12-08, 1 document
  `cnpf_technical` / `guide_sylvicole` (`unknown`, note obligatoire), **83 citations de métadonnées** sur la page 1
  (émetteur quand il est écrit en entier dans le bon ordre dans la couche texte, édition « Avril 2020 », intitulé,
  taxons, territoire, titre de l'itinéraire de la page 1), toutes vérifiées avec la normalisation de `corpus_lot.py`.
- Métadonnées PDF relevées avec `pdfinfo -isodates` dans l'image du runner (poppler du conteneur) ; elles figurent dans
  la note de chaque fichier. Le hêtre est la seule copie assemblée par SAMBox (2021-03-02) ; épicéa de Sitka, peuplier
  et pin maritime portent des dates de création InDesign d'octobre 2020.
- « Castenea sativa » (châtaignier) est recopié tel qu'écrit dans le fichier.
- `sources.lock.json` : 16 entrées **ajoutées** (`observed`, observation `user_supplied` du 2026-12-08), aucune autre
  modifiée. PDF copiés dans `data/corpus/<lot>/` (hors Git).
- `run-5da.sh` : liste des lots étendue aux 18. `check_5da.py` : A01 compare désormais les deux listes triées en Python
  (le premier passage local a échoué sur l'ordre seul : collation de la base ; journal conservé). Aucun autre outil
  modifié ; inventaire 5D-A2 (632 relevés Douglas et chênes blancs) inchangé.

| Campagne | Résultat |
|---|---|
| Locale (assistant, conteneur du dépôt) | run-4d base **2037/2037**, **Combes 26/26**, harnais 4/4 ; run-5b 290/290 (B16, B34 BLOCKED préexistants), 13/13 ; run-5da après correctif : run-5c PASS, empreintes figées **12/12**, 5D-A1 **10/10** (18 documents, 98 citations), inventaire 12/12, auto-contrôle 23/23 — `evidence/local-5da-a1bis-docker-2026-12-08/` |
| Docker de François (2026-12-08, `2dd5607`) | **PASS** : run-5da (18 documents, 98 citations, 5D-A1 10/10, 12/12, 23/23, empreintes figées 12/12) ; run-5b 290/290, 13/13 ; run-4d non relancé — `evidence/docker-5da-a1bis-2026-12-08/` |
