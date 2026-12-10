# Étape 5D-C3a — Cadrage : guides de stations et de choix des essences (dossier « CNPF BFC MIX DOC »)

Date : 2026-12-09. **Statut : étape A (verrouillage des 14 guides fournis) validée pour le périmètre technique testé sous Docker le 2026-12-09 ; rien d'inventorié ;
Q1 à Q5 = recommandations appliquées (« 1-2-3 », « vasy go » de François).**

## 1. Point de départ

- Le 2026-12-09, François a choisi l'option 1 de la proposition de l'assistant (« vasy ») : commencer, après les 15 guides
  CNPF, par les guides de stations et de choix des essences, en premier ceux qui couvrent les Combes.
- Les Combes (Saône-et-Loire) sont dans la sylvoécorégion **G23 « Morvan et Autunois »**. Deux guides les concernent
  directement : Morvan (2015) et Autunois – Pays d'Uchon.
- Place dans la feuille de route : 5D-C3 (« C3a corpus des guides et catalogues, C3b unités et clés »), non commencé ;
  la conception 5D-C (`5D_C_STATION_SOL.md`) prévoit un catalogue avec territoire, une station = faisceau d'indices,
  NON_EVALUABLE quand une donnée manque.
- Les types `catalogue_stations` (document) et `other_technical` (famille) existent déjà dans la base (migration 0015) :
  **aucune migration nécessaire** pour le verrouillage.

## 2. Les 14 fichiers (relevé du 2026-12-09, lecture seule, sans verrouillage)

Pages comptées par `pdftotext` sur l'hôte (à confirmer par `pdfinfo` dans le conteneur) ; « texte » = couche texte
exploitable.

| Fichier | Pages | Texte | Intitulé lu (couche texte ou nom de fichier) |
| --- | ---: | --- | --- |
| `Guide_morvan_2015.pdf` | 54 | oui | guide des essences forestières du Morvan, PNR du Morvan, 2015 (**G23**) |
| `GS_autunois-pays-uchon.pdf` | 52 | **non (scan)** | guide de stations Autunois – Pays d'Uchon (**G23**) |
| `Le choix des essences en plaine de Saône.pdf` | 30 | non (scan) | choix des essences en plaine de Saône |
| `Les choix des essences sur plateaux calcaires.pdf` | 28 | non (scan) | choix des essences sur plateaux calcaires |
| `GS_plateaux-calcaires-nord-est.pdf` | 956 ? | **illisible** (encodage) | guide de stations plateaux calcaires du Nord-Est (nombre de pages à vérifier) |
| `GS_sologne-bourbonnaise_arbres-terroirs.pdf` | 77 | non (scan) | Sologne bourbonnaise, « arbres et terroirs » |
| `1ers_plateaux_25_et_39_sffc_99_1.pdf` | 31 | non (scan) | premiers plateaux du Doubs et du Jura (SFFC, 1999) |
| `Deuxième plateau du Jura.pdf` | 36 | oui | choix des essences, deuxième plateau du Jura (SFFC, 2001) |
| `Pentes intermédiaires Jurassiennes.pdf` | 36 | oui | choix des essences, pentes intermédiaires jurassiennes (SFFC, 2001) |
| `Vosges Comtoises.pdf` | 40 | oui | Vosges comtoises et collines sous-vosgiennes (SFFC, 2008) |
| `Essences Vallée Ognon.pdf` | 28 | oui | vallée de l'Ognon (SFFC, 2010 ; ONF) |
| `Guide essences Sundgau et PBM.pdf` | 40 | oui | Sundgau, pays de Belfort et Montbéliard (SFFC, 2011) |
| `Dépression périvosgienne 2014.pdf` | 42 | oui | dépression périvosgienne et plaine de la Lanterne (SFFC, 2014) |
| `Guide_champagne_humide.pdf` | 116 | oui | identification des stations et choix des essences en Champagne humide |

Le dossier contient 14 fichiers (et non 15 comme annoncé dans la proposition du 2026-12-09). Émetteurs variés (SFFC, ONF, CRPF, PNR du Morvan…), pas seulement le CNPF.

Hors de ce cadrage : 24 brochures « chênes » et « douglas » du même dossier (option 2, plus tard) et les scans de flore
(option 3 : 569 fiches d'herbacées déjà lues en première passe le 2026-12-08, hors Git).

## 3. Ce que le lot ferait

- **Étape A (verrouillage)**, méthode 5D-A1 bis : un manifeste par fichier dans `sources/corpus/lots/`, empreinte SHA-256,
  provenance « fournie par l'utilisateur », aucune URL ni date inventée, citations de métadonnées vérifiées dans le
  fichier (édition, intitulé), `legal_status` et `source_verification` « unknown » ; contrôles adaptés (`check_5da.py`
  A01 n'admet aujourd'hui que `cnpf_technical` / `guide_sylvicole` : à étendre, tests négatifs à l'appui).
- **Étape B (inventaire)**, guide par guide, en commençant par Morvan puis Autunois : types de stations, clés de
  détermination, critères (sol, humus, flore indicatrice, topographie…), essences et leur appréciation telle qu'écrite.
  Le vocabulaire de l'inventaire des itinéraires (5D-A2) ne suffit pas : un schéma d'inventaire propre aux stations est
  à proposer, après lecture du guide du Morvan, et à valider avant tout inventaire en masse.

## 4. Interdits rappelés

Aucune station attribuée aux Combes, aucun diagnostic, aucune recommandation d'essence, aucun score ; aucune règle ni
seuil transcrits en base ; aucune valeur inventée ; ouvrages protégés : extraits courts, usage personnel, export bloqué
tant que l'autorisation n'est pas enregistrée ; PDF hors Git (`data/`) ; aucune migration ancienne modifiée.

## 5. Questions à trancher par François (une seule fois, avec recommandation)

| # | Question | Recommandation |
| --- | --- | --- |
| Q1 | Découpage : un lot par fichier (14 lots) ? | **Oui**, comme les guides CNPF. |
| Q2 | Ordre : verrouiller les 14 d'un coup (étape A, rapide), puis inventorier Morvan et Autunois ; ou ne traiter que Morvan et Autunois pour l'instant ? | **Verrouiller les 14, inventorier seulement Morvan puis Autunois** ; les autres guides ne couvrent pas les Combes. |
| Q3 | Classement : `document_type` = `catalogue_stations`, famille `other_technical` (émetteurs non CNPF) ; `cnpf_technical` seulement si le CNPF / CRPF est l'émetteur écrit ? | **Oui.** |
| Q4 | Guides scannés sans texte (6 fichiers, dont Autunois) et guide à texte illisible : verrouillage par empreinte seule (aucune citation vérifiable par la machine) et lecture visuelle des pages par l'assistant pour l'inventaire (statut « lecture IA », comme la flore), plutôt qu'ajouter un outil de reconnaissance de caractères au conteneur ? | **Oui, empreinte + lecture visuelle** ; pas de nouvel outil. |
| Q5 | Droits : même régime que la flore (ouvrage protégé, usage personnel, export bloqué, autorisation à demander par ouvrage) ? | **Oui.** |

## 6. Ce qui sera livré à l'étape A (si Q1 à Q5 sont acceptées)

14 manifestes, contrôles A01 à A12 étendus (tests négatifs), campagne locale complète dans le conteneur, puis deux
commandes Docker pour François ; ensuite seulement la proposition de schéma d'inventaire des stations (étape B).

## 7. Décisions du 2026-12-09 et premier relevé du guide du Morvan (proposition de schéma, étape B)

**Décisions.** François a répondu « 1-2-3 » : options 1, puis 2, puis 3, dans cet ordre. Faute de réponse explicite
sur Q1 à Q5, l'assistant applique les recommandations du § 5, réversibles tant que rien n'est validé sous Docker ;
François peut en changer une à tout moment.

**Aire de validité (lue, non interprétée).**
- Morvan : liste des communes « situées tout ou en partie dans le Morvan » (source DRAAF Bourgogne citée p. 5) ;
  Châtel-Moron (71115) et Sainte-Hélène (71426), communes des Combes, **n'y figurent pas** dans la couche texte.
- Autunois – Pays d'Uchon (scan, page 4 lue visuellement) : nord-ouest de la Saône-et-Loire, bassins d'Autun et de
  Blanzy, Autunois, Pays d'Uchon ; régions forestières IFN 21.3, 71.6, 71.A.
- Autunois – Pays d'Uchon, p. 5 (lecture visuelle) : « Liste des communes concernées en totalité ou en partie » (source DRAF Bourgogne), environ 60 communes de Saône-et-Loire (Antully, Autun, Épinac, Uchon…) ; Châtel-Moron et Sainte-Hélène **n'y figurent pas** non plus. Le guide se présente (p. 3) comme une synthèse du « Catalogue des types de stations forestières des Annexes du Morvan » (1994, J.-L. Simonnot).
- **Quel guide s'applique aux Combes n'est pas tranché** (question ouverte DC3-01) : rattachement par commune, par
  région forestière IFN ou par SER, à décider avec la carte du guide ; aucune attribution faite.

**Structure du guide du Morvan (pp. 20 à 47 environ).**
- Clé de détermination : 4 entrées (bord des eaux / éboulis / altitude > 700 m / autres situations < 700 m), puis
  critères successifs (topographie, hydromorphie à moins de 50 cm, épaisseur de sol, plantes indicatrices en
  « présence voire abondance », « absence ou rareté », « présence possible ») menant aux unités N° 1 à N° 13.
- Fiche d'unité (13 fiches) : intitulé, codes des types du catalogue d'origine (ex. « 4111 h – 4111 m »),
  peuplement et végétation (essences spontanées, introduites, plantes indicatrices), localisation et fréquence,
  caractéristiques des sols, **fertilité sur une échelle à 5 niveaux marquée graphiquement** (lecture visuelle
  nécessaire), facteurs favorables et limitants, **choix des essences par objectif prépondérant** (production ligneuse,
  valeur patrimoniale) en trois colonnes « conseillées / possibles / à éviter », précautions, intérêt écologique.

**Schéma d'inventaire proposé (à valider avant tout inventaire en masse).**

| Objet | Contenu relevé tel qu'écrit | Jamais |
| --- | --- | --- |
| `guide_scope` | aire de validité telle qu'écrite (communes, régions IFN), page | rattachement des Combes |
| `key_node` | n° de nœud, critères (texte court), issues (nœud suivant ou unité), page | évaluation automatique de la clé |
| `key_criterion_kind` | vocabulaire fermé : topographie, altitude, sol / hydromorphie, épaisseur, plante indicatrice (avec modalité « présence voire abondance / absence ou rareté / présence possible »), peuplement | seuil ajouté ou déduit |
| `station_unit` | n°, intitulé, codes du catalogue d'origine, page | équivalence entre guides |
| `unit_attribute` | végétation, localisation, sol, facteurs favorables / limitants (extraits courts) | paraphrase présentée comme source |
| `unit_fertility` | niveau coché sur l'échelle à 5 niveaux, mode `AI_VISUAL_READ` | note chiffrée |
| `unit_species_choice` | objectif × colonne (conseillée / possible / à éviter) × essence telle qu'écrite, conditions écrites (« hors sol engorgé », renvoi de note) | recommandation pour les Combes |

Contrôles prévus sur le modèle 5D-A2 (couverture des pages, extraits présents dans la couche texte, pages scannées
marquées lecture visuelle, aucun taxon rattaché à TAXREF sans revue, tests négatifs).

## 8. Étape A réalisée (2026-12-09)

- 14 manifestes `sources/corpus/lots/fr-stations-*.json` : `other_technical` / `catalogue_stations`, provenance « fournie
  par l'utilisateur », sans URL ni date, `legal_status` et `source_verification` « unknown » avec note, régime de droits
  de Q5 rappelé ; fichiers renommés en ASCII sous `data/corpus/<lot>/` (empreinte inchangée).
- 17 citations de métadonnées sur les 7 guides à couche texte exploitable, plus Morvan (3) et Champagne humide (2),
  chacune vérifiée sur sa page déclarée ; aucune citation pour les 6 scans ni pour le guide à texte illisible.
- 14 empreintes ajoutées au verrou (`observed`).
- `run-5da.sh` : les 14 lots ajoutés à `LOTS`. `check_5da.py` A01 : famille et type attendus fixés par le préfixe du lot
  (`fr-cnpf-*` → `cnpf_technical` / `guide_sylvicole` ; `fr-stations-*` → `other_technical` / `catalogue_stations` ;
  tout autre préfixe refusé), jamais lus dans le manifeste.
- Tests négatifs : `lint` refuse un guide fourni déclaré réglementaire ou avec URL (2 erreurs attendues, obtenues) ;
  A01 refuse un guide de stations déclaré `cnpf_technical` (à exécuter dans le conteneur).
- Documents téléchargés sur la base IGN (lot séparé, à verrouiller ensuite avec leur URL) : `5D_C3A_INVENTAIRE_IGN_BFC.md`.

## 9. Étape B réalisée (2026-12-10, locale)

- Accord de François (« ok », 2026-12-09) : un inventaire contrôlé par guide, aucune règle, campagne Docker ensuite.
- `sources/corpus/inventory/fr-stations-morvan-2015.inventory.json` : 13 unités, clé à 4 nœuds, extraits vérifiés sur la
  couche texte (S09) ; texte invisible des tableaux (reste de copie) exclu.
- `sources/corpus/inventory/fr-stations-autunois-uchon.inventory.json` : 10 unités, clé à 2 nœuds ; scan sans couche
  texte, lecture visuelle en deux passes (clé : aucun écart ; fiches : un écart corrigé) ; S09 NON_EVALUABLE avec motif ;
  ambiguïté DA-C3-AU-01 (deux chemins vers l'unité II) ouverte.
- `tooling/corpus/inventory_stations.py` : contrôles S01 à S09 et auto-contrôle par altérations ; appelé par `run-5da.sh`.
- Statut des deux inventaires : UNREVIEWED, aucune validation humaine ; aucune unité rattachée aux communes Combes
  (DC3-01 ouvert) ; ouvrages protégés : extraits courts, export bloqué.
- Preuves locales : `evidence/local-5dc3b-2026-12-10/`. Campagne Docker de l'utilisateur à faire.

## 10. Décision DC3-01 (2026-12-10) : guide retenu pour les Combes

**Décision de François** (fil du projet, 2026-12-10, 10 h 59 UTC, message « ok morvan »), sur la recommandation de
l'assistant (note `5D_C3A_NOTE_DC3-01_COTE_CHALONNAISE.md`, complément du 10/12) :

- **Guide retenu** : *Guide pour le choix des essences dans le massif du Morvan* (2015, titre tel qu'au manifeste du lot ; corrigé le 2026-12-10), lot
  `fr-stations-morvan-2015`, **utilisé par analogie, hors de son aire de validité écrite** : les communes des Combes
  (Châtel-Moron 71115, Sainte-Hélène 71426) ne figurent pas dans sa liste de communes.
- **Motif factuel** : les parcelles relevées tombent dans une enclave de la SER G23 « Morvan et Autunois » (couche
  officielle IGN), sur substrat acide (paragneiss, leucogranites, d'après le PSG) ; aucun guide ne couvre cette enclave.
- **Comparaison** : le guide Autunois – Pays d'Uchon (`fr-stations-autunois-uchon`) peut servir de comparaison, sans
  être la référence.
- **Conditions d'usage** : tout résultat issu du guide pour les Combes doit porter la mention « hors aire de validité
  du guide (analogie, décision DC3-01 du 2026-12-10) ». Cette décision **ne valide aucune unité stationnelle**, aucune
  règle, aucun seuil : elle désigne seulement le guide de travail. Les unités restent à déterminer sur le terrain avec
  la clé du guide. Un avis du CRPF reste souhaitable et pourra remplacer cette décision (nouvelle décision datée).
- **Non fait** : aucun rattachement en base, aucune modification de code ; l'implémentation éventuelle (lien
  propriété → guide avec la mention d'analogie) est un lot à cadrer et à faire accepter.
