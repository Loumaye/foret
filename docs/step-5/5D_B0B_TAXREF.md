# 5D-B0b — TAXREF / taxonomie canonique du corpus flore

Dates : 2026-10-06 (phase 1) et 2026-10-07 (phase 2). Lot de conception, d'outillage et de pilote. Aucun SQL, aucune migration, aucune table, aucun import PostgreSQL, aucune modification de `ref.species`, aucun rattachement des ≈ 290 fiches.

## A. Statut et objet

> **Statut : 5D-B0b — RATTACHEMENT TAXONOMIQUE TAXREF STABILISÉ POUR L'EXTRACTION PROGRESSIVE SOUS CONDITIONS (décision B), NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT.** Référentiel officiel TAXREF 18.0 acquis et vérifié localement ; 21 fiches pilotes traitées ; 20 candidats uniques et 1 NOT_FOUND motivé ; **aucun MATCHED** (aucune revue humaine).

Objet : relier chaque fiche source (nom tel qu'imprimé) à un nom TAXREF versionné (`CD_NOM`) et à son taxon de référence (`CD_REF`), sans jamais réécrire le nom source ni présenter un candidat comme validé.

Chaîne : `source_name_as_written` → `canonical_match` → `CD_NOM` → `CD_REF`. C'est aussi la recommandation de la documentation TAXREF : conserver la chaîne exacte d'origine, le `CD_NOM`, le `CD_REF` et la version.

## B. Deux phases

| Phase | Date | Situation | Résultat |
|---|---|---|---|
| **1 — source inaccessible** | 2026-10-06 | réseau du projet refusé (data.gouv, INPN, TAXREF, IPT GBIF) ; page INPN en erreur 500 après l'attaque informatique du MNHN | `BLOCKED_SOURCE_ACCESS`, décision C ; 21 PENDING_REVIEW sans identifiant (fichier `eb88bc1c…`, remplacé) ; manifeste `taxref-manifest:18.0:candidate-1` (`edd421eb…`), conservé dans l'historique du manifeste |
| **2 — archive déposée et validée** | 2026-10-07 | l'utilisateur a déposé manuellement l'archive officielle `TAXREF_v18_2025.zip` (page de téléchargement temporaire PatriNat) | archive vérifiée, outil adapté à la structure réelle, 21 fiches traitées, tests 59/59, décision B |

Claude n'a récupéré aucune copie par un autre canal.

## C. Archive — vérification

- Présence : `data/flore/reference/taxonomy/taxref/18.0/TAXREF_v18_2025.zip`, 60 582 042 octets.
- Type : archive ZIP (deflate) ; **intégrité PASS** (`testzip` : aucune entrée corrompue).
- SHA-256 : `a6963ea1a3baec3220f0bf76b43eaa9b49d0c0eecd5ab72294b760adf78897a7`.
- Le nom du fichier n'a pas servi de preuve unique (section E).

## D. Contenu de l'archive

| Fichier | Taille | Format | Rôle | Utile | Extrait |
|---|---|---|---|---|---|
| `TAXREFv18.txt` | 317 Mo | TSV UTF-8, guillemets, CRLF | référentiel (table principale) | OUI | OUI |
| `TAXREF_CHANGES.txt` | 5,0 Mo | TSV UTF-8 | modifications 17.0 → 18.0 | OUI (version, suivi) | OUI |
| `CDNOM_DISPARUS.txt` | 1,3 Mo | TSV UTF-8 | CD_NOM retirés et remplacements | OUI (versions futures) | OUI |
| `rangs_note.csv` | 1,6 ko | CSV « ; », Windows-1252 | libellés des rangs | OUI | OUI |
| `statuts_note.csv` | 5,0 ko | CSV « ; », Windows-1252 | libellés des statuts | NON (information) | OUI |
| `habitats_note.csv` | 1,0 ko | CSV « ; », Windows-1252 | libellés des habitats | NON (information) | OUI |
| `TAXREFv18.pdf` | 2,5 Mo | PDF, 50 p. | documentation méthodologique (janvier 2025) | OUI | OUI |
| `TAXVERNv18.txt` | 9,8 Mo | TSV UTF-8 | noms vernaculaires toutes langues | NON | NON |
| `TAXREF_LIENS.txt` | 353 Mo | TSV UTF-8 | liens vers bases sources | NON | NON |

- Extraction contrôlée dans `…/18.0/extracted/` (hors git) ; empreintes de chaque fichier extrait dans le manifeste.
- Écart constaté : la documentation annonce les trois `*_note.csv` en UTF-8, ils sont en Windows-1252. Ils ne sont pas lus par l'outil.

## E. Version et date

| Élément | Source | Valeur |
|---|---|---|
| OFFICIAL_WEB_METADATA | taxref.mnhn.fr (2026-10-06) ; ressource GBIF IPT v4.17 | TAXREF v18.0, publiée le 09/01/2025 ; 708 685 enregistrements |
| LOCAL_ARCHIVE_METADATA | `TAXREF_CHANGES.txt` | 68 761 lignes, toutes 17.0 → **18.0** |
| | fichier principal | `TAXREFv18.txt`, **708 685 lignes** (= GBIF v18.0) |
| | entrées ZIP | 2025-01-09 pour les 8 fichiers de données ; 2025-11-06 pour le PDF (entrée ajoutée ou remplacée après publication) |
| | documentation | rapport PatriNat de **janvier 2025** (métadonnées PDF : 2025-01-10) |

**Confirmé :** `reference_name = TAXREF`, `version = 18.0`, `publication_date = 2025-01-09`.

Le fichier de données ne porte aucune colonne de version : la version est établie par le recoupement ci-dessus, pas par le nom de l'archive seul.

## F. Licence et droits

- **Dans l'archive** : aucun fichier de licence, README ou conditions d'utilisation. La documentation mentionne une publication « en libre accès » sur l'INPN et une référence de citation conseillée, **sans nommer de licence**.
- **Ailleurs** (autres distributions, non transposées) : Licence Ouverte 2.0 (data.gouv.fr), CC-BY 4.0 (archive Darwin Core GBIF).
- **`license_status = NEEDS_CONFIRMATION`** pour le fichier local (distribution PatriNat/INPN).
- Usage retenu : interne au projet, données hors git, attribution « TAXREF v18.0, référentiel taxonomique pour la France, PatriNat (OFB-CNRS-MNHN-IRD) ». Toute rediffusion attend confirmation de la licence.
- Ce document n'est pas une analyse juridique. Les données de la *Flore forestière française* restent `PROPRIETARY_PUBLICATION` / `RIGHTS_REVIEW_REQUIRED`.

## G. Manifeste

`docs/step-5/flore/5D_B0B_taxonomy_reference_manifest.json` — `manifest_id = taxref-manifest:18.0:1`.

- Contient : version, date, éditeur, mode d'acquisition (`MANUAL_USER_DEPOSIT`), `retrieved_at` (horodatage du dépôt), `source_file`, empreintes (archive et fichiers extraits), inventaire, métadonnées web et locales séparées, licence, champs présents et retenus, contrôles de structure.
- `history` conserve l'état `BLOCKED_SOURCE_ACCESS` du 2026-10-06 et l'empreinte de l'ancien manifeste.
- Aucune donnée TAXREF recopiée.

## H. Emplacements

| Contenu | Emplacement | Git |
|---|---|---|
| Archive + fichiers extraits | `data/flore/reference/taxonomy/taxref/18.0/` | hors git |
| Rattachements pilotes | `data/flore/matches/taxref-18.0/5D_B0B_pilote_matches.jsonl` | hors git |
| Outils, tests, résultats | `data/flore/validation/` | hors git |
| Manifeste, schéma, documentation | `docs/step-5/…` | versionnés |

## I. Structure réelle de TAXREFv18.txt

- 44 colonnes présentes : `REGNE`, `PHYLUM`, `CLASSE`, `ORDRE`, `FAMILLE`, `SOUS_FAMILLE`, `TRIBU`, `GROUP1_INPN`, `GROUP2_INPN`, `GROUP3_INPN`, `CD_NOM`, `CD_TAXSUP`, `CD_SUP`, `CD_REF`, `CD_BA`, `RANG`, `LB_NOM`, `LB_AUTEUR`, `NOMENCLATURAL_COMMENT`, `NOM_COMPLET`, `NOM_COMPLET_HTML`, `NOM_VALIDE`, `NOM_VERN`, `NOM_VERN_ENG`, `HABITAT`, 17 colonnes de statut territorial (`FR` … `CLI`), `URL`, `URL_INPN`.
- 708 685 lignes ; 708 685 `CD_NOM` uniques ; 408 308 synonymes (`CD_NOM ≠ CD_REF`).
- Tous les `CD_REF` désignent un `CD_NOM` existant et auto-référent ; `NOM_VALIDE` = `NOM_COMPLET` du `CD_REF` pour 100 % des lignes.
- Plantae : 188 917 lignes — Angiospermes 152 942, Ptéridophytes 7 876, Mousses 7 339, Hépatiques et Anthocérotes 4 941, Gymnospermes 1 257, algues.
- Les autorités portent l'année (« L., 1753 ») : la clé `EXACT_NAME` échoue donc presque toujours sur les noms de l'ouvrage, sans année ; `NAME_WITHOUT_AUTHOR` + contrôle d'autorité est la voie principale.
- Nouveauté v18 : `NOMENCLATURAL_COMMENT` est séparé de `LB_AUTEUR`.

## J. Champs retenus

| Champ | Type | Rôle | Usage dans `canonical_match` |
|---|---|---|---|
| `CD_NOM` | entier | identifiant unique et pérenne d'un nom | `canonical_taxon_identifier` |
| `CD_REF` | entier | `CD_NOM` du nom retenu (= `CD_NOM` si nom retenu) | `canonical_reference_identifier` |
| `LB_NOM` | texte | nom sans autorité ; hybrides avec « x » | clés sans auteur |
| `LB_AUTEUR` | texte | autorité avec année ; « auct. non … » pour les mésapplications | `author_check`, filtre des homonymes |
| `NOMENCLATURAL_COMMENT` | texte | nom. illeg., ison., … | information du candidat |
| `NOM_COMPLET` | texte | `LB_NOM` + `LB_AUTEUR` | clés exactes ; `canonical_taxon_name` |
| `NOM_VALIDE` | texte | nom complet du `CD_REF` | `canonical_reference_name` |
| `RANG` | code | ES, SSES, VAR, FO, AGES (agrégat)… | `canonical_rank`, `canonical_reference_rank` |
| `REGNE` | texte | règne | filtre Plantae |
| `FAMILLE` | texte | famille | comparaison en revue avec `family_as_written` |
| `GROUP1_INPN` / `GROUP2_INPN` | texte | groupe utile | candidat |

Les autres colonnes (statuts territoriaux, vernaculaires, URL, HTML, classification détaillée) ne sont pas exportées.

## K. Modèle `canonical_match` — compléments 1.1 (phase 2)

Ajouts **additifs** au schéma `5D_B0A_flora_source_record.v1_1.schema.json`. Aucune donnée existante n'est invalidée ; pilote 1.0 et Fig. 4 1.1 revalidés.

- `query_keys[].transforms` et `author_as_written` : traçabilité des transformations de recherche.
- `canonical_reference_rank`, `canonical_reference_name`.
- `source_name_status_in_reference` : `ACCEPTED_NAME` / `SYNONYM` / `ABSENT` / `HOMONYMS_UNRESOLVED` / `NOT_EVALUATED`.
- `author_check` : `EXACT` / `COMPATIBLE` / `PARTIAL` / `CONFLICT` / `NOT_APPLICABLE` / `NOT_EVALUATED`.
- `synonym_checks[]` : résultat de chaque synonyme imprimé.
- Raisons de blocage ajoutées : `SYNONYM_CONFLICT`, `NO_AGGREGATE_CONCEPT_IN_REFERENCE`, `AUTHOR_MISMATCH`, `RANK_DIFFERS_IN_REFERENCE`, `SOURCE_NAME_IS_SYNONYM_IN_REFERENCE`, `CONCEPT_BROADER_THAN_REFERENCE`.

Règles inchangées :

- `MATCHED` exige un identifiant, un relecteur humain (jamais `ai:`), une date et une passe `HUMAN_PASS` tracée ;
- `FUZZY_CANDIDATE` ne donne jamais `MATCHED` ;
- `AMBIGUOUS` exige au moins deux candidats.

## L. Stratégie de recherche (outil v2)

1. `EXACT_NAME` — `NOM_COMPLET` égal au nom imprimé.
2. `EXACT_NAME_NORMALIZED_TYPOGRAPHY` — après normalisation typographique, `×` → `x`.
3. `NAME_WITHOUT_AUTHOR` — `LB_NOM`, puis filtre d'autorité et garde-fou de rang (le rang TAXREF du nom retenu doit égaler le rang source : hybride, infra-taxon, agrégat).
4. `SYNONYM` / `SYNONYM_WITHOUT_AUTHOR` — synonymes imprimés : **clés de recherche et de corroboration**, utilisés comme voie principale seulement si le nom source est introuvable.
5. `MANUAL_CANDIDATE` — réservé à la revue.
6. `FUZZY_CANDIDATE` — non mis en œuvre ; jamais MATCHED.

Arrêt au premier palier fructueux. Filtre d'autorité :

- année et espaces après les points ignorés ;
- `PARTIAL` si le dernier auteur concorde ou en présence de « et al. » ;
- les entrées « auct. » ne sont retenues que pour une source « auct. », et inversement.

Résultat :

- un `CD_REF` → `PENDING_REVIEW` avec identifiants ;
- plusieurs `CD_REF` → `AMBIGUOUS` ;
- aucun → `NOT_FOUND`.

L'outil s'arrête (**fail closed**) sur :

- empreinte différente du manifeste ;
- nom de fichier incohérent avec la version ;
- colonne essentielle absente ;
- UTF-8 invalide ;
- `CD_NOM` dupliqué ou non entier ;
- `CD_REF` orphelin ou non auto-référent ;
- `NOM_VALIDE` incohérent.

## M. Normalisation typographique

Recherche seulement : NFC, espaces (dont insécables), apostrophes, ponctuation d'espacement autour de `×`.

**× / x vérifié** : aucun `LB_NOM` de TAXREF 18.0 ne contient `×` ; 5 618 contiennent « x » entre espaces (ex. « Populus x canadensis »). La recherche convertit `×` en « x » (transformation `HYBRID_SIGN_TO_TAXREF_X`). Le nom source garde `×`.

## N. Synonymes, auct., genres abrégés

- Synonymes imprimés : jamais une vérité TAXREF. Pour chacun, `synonym_checks` indique `SAME_REFERENCE_TAXON`, `DIFFERENT_REFERENCE_TAXON`, `NOT_FOUND` ou `MULTIPLE_REFERENCE_TAXA`.
- Un désaccord déclenche `SYNONYM_CONFLICT`, sans changer le candidat principal.
- `auct.` / `p.p.` : conservés dans la donnée source. La clé sans auteur est une **clé de recherche**, filtrée par le marqueur (transformation `AUCT_PP_MARKER_KEPT_FOR_FILTER`). Exemple : « E. maximum auct. » est rattaché à l'entrée « Equisetum maximum auct. non Lam. » (619337), pas à *E. maximum* Lam. (96529, synonyme d'*E. fluviatile*).
- Genre abrégé : développé **uniquement** si l'initiale égale celle du genre de la fiche (transformation `ABBREVIATED_GENUS_EXPANDED_FROM_SHEET_GENUS`) ; sinon inutilisé. Utilisé seulement pour la corroboration.

## O. Résultats du pilote (21 fiches)

| Folio | Statut | CD_NOM → CD_REF | Rang | Nom source dans TAXREF | Autorité | Points de revue |
|---|---|---|---|---|---|---|
| 81 | PENDING_REVIEW | 5179 → 930612 | ES | **synonyme** (réf. *Pseudanomodon attenuatus*) | COMPATIBLE | famille Neckeraceae vs ANOMODONTACÉES imprimé |
| 89 | PENDING_REVIEW | 6611 | ES | accepté | COMPATIBLE | 2 synonymes concordants |
| 95 | PENDING_REVIEW | 3885 | ES | accepté | EXACT | synonyme « B. aphylla var. viridis » absent de TAXREF |
| 99 | PENDING_REVIEW | 434377 | ES | accepté | COMPATIBLE | synonyme concordant |
| 205 | PENDING_REVIEW | 6747 | ES | accepté | COMPATIBLE | — |
| 277 | PENDING_REVIEW | 96508 | ES | accepté | COMPATIBLE | — |
| 283 | PENDING_REVIEW | 788971 | SSES | accepté | COMPATIBLE | « E. maximum auct. » → espèce 96546 : `SYNONYM_CONFLICT` (rang) |
| 285 | PENDING_REVIEW | 100636 | ES | accepté | COMPATIBLE | 3 synonymes concordants |
| 309 | PENDING_REVIEW | 116265 | ES | accepté | COMPATIBLE | — |
| 311 | PENDING_REVIEW | 126276 | ES | accepté | COMPATIBLE | — |
| 377 | PENDING_REVIEW | 138781 → 113432 | SSES → ES | **synonyme** : TAXREF rattache *P. abies* subsp. *abies* à l'espèce | COMPATIBLE | `RANK_DIFFERS_IN_REFERENCE` ; coquille conservée |
| 403 | PENDING_REVIEW | 162475 | VAR | accepté | COMPATIBLE | 2 synonymes concordants (au rang variété) |
| 481 | PENDING_REVIEW | 80155 | ES | accepté | COMPATIBLE | homonyme « auct. » écarté |
| 537 | PENDING_REVIEW | 92667 | ES | accepté | COMPATIBLE | s.l. : `CONCEPT_BROADER_THAN_REFERENCE` (pas de concept s. l. dans TAXREF) |
| 555 | PENDING_REVIEW | 94145 | ES | accepté | PARTIAL (« et al. ») | *Genista purgans* L. → *G. scorpius* : `SYNONYM_CONFLICT` |
| 579 | PENDING_REVIEW | 96698 | ES | accepté | COMPATIBLE | — |
| 673 | PENDING_REVIEW | 115167 | ES | accepté (*Populus x canadensis*) | COMPATIBLE | hybride conservé ; synonyme concordant, autorité divergente (Piccarolo / Piccaroli) |
| 691 | PENDING_REVIEW | 116043 | ES | accepté | PARTIAL (« L. » / « (L.) L. ») | capture dégradée : confiance LOW, synonyme tronqué non utilisé |
| 723 | PENDING_REVIEW | 116740 | ES | accepté | COMPATIBLE | homonyme « auct. non Münchh. » (→ *Q. rubra*) écarté |
| 725 | PENDING_REVIEW | 521658 | ES | accepté | PARTIAL (Mattuschka / Matt.) | synonymes → subsp. *petraea* (139584) : `SYNONYM_CONFLICT` |
| 769 | **NOT_FOUND** | — | — | absent | — | aucun concept d'agrégat (AGES) ; 5 espèces incluses présentes séparément, `INFORMATION_ONLY_NOT_A_MATCH` |

Totaux :

- statuts : 20 PENDING_REVIEW, 0 AMBIGUOUS, 1 NOT_FOUND, 0 NOT_APPLICABLE, **0 MATCHED** ;
- méthodes : 19 NAME_WITHOUT_AUTHOR, 1 EXACT_NAME, 0 voie synonyme, 0 MANUAL_CANDIDATE, 0 FUZZY_CANDIDATE ;
- confiance : 11 HIGH, 8 MEDIUM, 1 LOW (folio 691), et 1 LOW pour le NOT_FOUND (769).

## P. Groupes

- Bryophytes (81, 89, 95, 99, 205) : 5/5 candidats ; 1 nom source synonyme (81).
- Ptéridophytes (277, 283, 285, 309, 311) : 5/5 ; 1 infra-taxon (283).
- Gymnospermes (377, 403) : 2/2 ; rangs infra conservés.
- Ligneux (481, 537, 555, 579, 673, 691, 723, 725, 769) : 8 candidats + 1 NOT_FOUND (agrégat).
- Herbacées futures : TAXREF couvre les familles herbacées (espèces retenues présentes en France hexagonale, par exemple Asteraceae 1 368, Poaceae 530, Cyperaceae 197, Juncaceae 65). Aucune fiche herbacée n'a été créée ; le vrai test reste à faire sur 10 à 20 fiches réelles.

## Q. Taxon flore ≠ essence sylvicole

Le taxon canonique (TAXREF) reste distinct de `ref.species` (table applicative des essences). `ref.species` n'est ni modifié ni utilisé. Un futur lien éventuel relèvera d'un lot ultérieur.

## R. Versions multiples

- `match_id` = `match:<fiche>:taxref-<version>` ; la version est portée par chaque enregistrement.
- Une v19/v20 crée `data/flore/matches/taxref-<version>/` avec `supersedes_match_id`, sans écraser 18.0.
- `TAXREF_CHANGES.txt` et `CDNOM_DISPARUS.txt` sont conservés pour suivre les changements.

## S. Outil

`data/flore/validation/5D_B0B_taxref_match.py <racine> <fiches.jsonl> <manifeste.json> <sortie.jsonl> [TAXREFvXX.txt]` — outil v2, adapté et non réécrit :

- mêmes interface, plan et mode bloqué ;
- ajouts : contrôles fail closed, filtre d'autorité, garde-fou de rang, corroboration des synonymes, × → x, traçabilité des transformations.

Exécution : ≈ 12 s ; sortie déterministe.

## T. Tests

`data/flore/validation/5D_B0B_tests.py` → `5D_B0B_tests_result.json` : **59/59 PASS**.

- §60 (règles, mutations) : 25/25.
- **TAXREF réel** : 20/20 — `CD_NOM` uniques ; `CD_REF` valides ; rangs ; synonymie ; hybride ; infra-taxons ; agrégat ; nom absent ; identifiants pilotes exacts ; aucune passe humaine ; noms sources inchangés ; empreinte ; filtres « auct. » et homonymes ; conflit de synonyme ; coquille ; déterminisme ; fail closed sur empreinte.
- Synthétiques (tests unitaires seulement, identifiants fictifs 9000000xx) : 14/14 — AMBIGUOUS, NOT_FOUND, hybride non réduit, infra conservé, agrégat non réduit, fail closed (colonne, doublon, `CD_REF` orphelin, encodage, version).

## U. Revue humaine attendue

Pour chacune des 20 fiches candidates :

- confirmer `CD_NOM` / `CD_REF` ;
- traiter les points de la section O ;
- signer `reviewed_by` / `reviewed_at` ;
- ajouter `HUMAN_PASS` ;
- passer en `MATCHED`.

Pour le folio 769, décider du traitement de l'agrégat.

Aucune revue n'est simulée.

## V. Non-régression

- Pilote B0a inchangé (21 fiches, 21 dérivés, 1 008 cellules, empreintes identiques).
- Contrôles 1.0 / 1.1 : 20/20 ; contrôles B0c : 0 erreur, 22/22.

## W. Décision

**B — OUI SOUS CONDITIONS.**

Acquis :

- référentiel officiel acquis et vérifié ;
- structure conforme ;
- 21 cas traités ;
- candidats fiables et vérifiés sur le fichier ;
- cas complexes conservés (agrégat, s.l., hybride, infra, auct., coquille) ;
- aucune perte source.

Conditions restantes :

1. revue humaine des 20 candidats et du NOT_FOUND (aucun MATCHED) ;
2. licence du fichier local à confirmer (`NEEDS_CONFIRMATION`) ;
3. traitement de l'agrégat *Rosa canina* et des concepts s.l. à arrêter ;
4. conflits de synonymes (283, 555, 725) à examiner ;
5. test sur 10 à 20 fiches herbacées réelles.

Pourquoi pas A : revue humaine absente, licence non confirmée, herbacées non testées. Pourquoi pas C : aucune incompatibilité structurelle, aucune donnée nécessaire absente, aucun obstacle technique.

## X. Suite

- 5D-B0d et 5D-B0e peuvent commencer : le rattachement taxonomique est disponible au niveau candidat.
- 5D-C et 5D-D2 peuvent commencer en parallèle.
- Aucun n'est commencé dans ce lot.
- Extraction massive toujours interdite avant le pilote herbacé.

**STOP — aucun autre lot commencé.**
