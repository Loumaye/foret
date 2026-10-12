# Étape 5D-A1 / 5D-A2 — Clôture

Date : 2026-10-05.

**5D-A1 / 5D-A2 VALIDÉ pour le périmètre technique testé sous Docker le 2026-10-05 ; non validé juridiquement.**

Ce document clôt les deux premières sous-étapes de 5D-A : la réception et le verrouillage des documents (A1), et
l'inventaire des références (A2). Il ne modifie ni les 632 relevés, ni les lots, ni le verrou. Il ne crée aucune
migration, aucune règle, aucun identifiant métier. 5D-A3 (proposition de schéma) n'est pas commencé.

## 1. Nature de la couche 5D-A

5D-A est une couche de **références techniques**, distincte des règles réglementaires et du SRGS.

| Catégorie | Où elle vit | Force |
| --- | --- | --- |
| Donnée observée (inventaire, terrain) | données Combes, futures saisies 5D-F | constat, avec provenance |
| Donnée calculée (N/ha, G/ha, Dg…) | moteur d'inventaire (4C) | calcul, ou NOT_COMPUTABLE |
| Diagnostic (peuplement, station) | 5D-C, 5D-D (à venir) | appréciation sourcée |
| Règle réglementaire / règle SRGS | corpus `regulatory` (5C : 41 règles DRAFT / candidate) | contrainte, effets sourcés |
| Recommandation CNPF, référence sylvicole, itinéraire technique | **5D-A** (`cnpf_technical`) | référence, jamais obligation |
| Hypothèse | scénarios (à venir) | explicitement marquée |
| Choix du gestionnaire / du propriétaire | décisions (à venir) | décision humaine tracée |

- Une recommandation n'est jamais transformée en obligation, ni par son vocabulaire (« doit », « impératif »), ni par
  sa classe d'inventaire. Les formulations de force sont **relevées telles qu'écrites** (`force_as_written`), sans
  force normative.
- Exemple : « il est impératif de reboiser ou d'enrichir » (relevé `CB.I5M.R.GES.REN`, fiche **chênes blancs**,
  itinéraire I5M, p. 10 — et non la fiche Douglas) reste une recommandation technique, rattachée à DA-16 (obligation
  légale éventuelle à sourcer dans un texte réglementaire). La fiche Douglas contient une autre formule de ce type,
  « Il est impératif de mettre en place un réseau de cloisonnements d'exploitation » (`DG.I2.R.GES.FR.3`, p. 4), elle
  aussi relevée comme consigne technique.
- La seule mention d'une obligation extérieure (`CB.I5.R.GES.REN`, p. 8, arrêté départemental non fourni) est classée
  `rappel_reglementaire` : elle n'est **pas** transcriptible depuis le document technique.

## 2. Sources

| Lot | Document (code interne) | `document_type` | PDF | SHA-256 |
| --- | --- | --- | --- | --- |
| `fr-cnpf-douglas-2020` | `FR.CNPF.ITINERAIRES.DOUGLAS.2020-04` | `guide_sylvicole` | `data/corpus/fr-cnpf-douglas-2020/douglas_compressed.pdf` (6 p.) | `a3e52fc655b73e007c9dc068e912df9b244a6defc0ab68bfcc5735d68e4de84f` |
| `fr-cnpf-chenes-blancs-2020` | `FR.CNPF.ITINERAIRES.CHENES-BLANCS.2020-04` | `guide_sylvicole` | `data/corpus/fr-cnpf-chenes-blancs-2020/chenes_blancs_compressed.pdf` (30 p.) | `6aa468ea73bc352d2e320fef11db10eadeb044ec6082c92dab3983d27104a577` |

- **`guide_sylvicole`** est un choix volontaire, confirmé par l'utilisateur : chaque PDF contient plusieurs
  itinéraires et ne se réduit pas à une fiche essence.
- **Codes internes à l'application**, jamais des identifiants officiels du CNPF.
- **Titres internes**, construits à partir des en-têtes des fiches (les fichiers n'ont pas de page de titre) :
  « Itinéraires techniques de Pseudotsuga menziesii — Douglas » et « Itinéraires techniques de Quercus petraea, robur et
  pubescens — Chênes sessile, pédonculé et pubescent ». Le titre bibliographique officiel complet n'est pas établi : ce
  ne sont pas des titres CNPF vérifiés.
- **Provenance.** Copies retravaillées (métadonnées PDF : PDFsam Basic v4.2.1, iLovePDF) fournies par l'utilisateur.
  Elles portent des éléments du CNPF (« Centre National de la Propriété Forestière », « Avril 2020 »), mais :
  aucune URL source et aucune date de téléchargement ne sont enregistrées ; la provenance officielle n'est pas
  établie ; statut juridique et vérification de la source `unknown`, avec note obligatoire. Ce sont des
  **références techniques, jamais une source réglementaire**.
- Verrou : deux entrées `observed`, observation `user_supplied` du 2026-10-05 ; aucune n'est `validated`.

## 3. Inventaire 5D-A2

- **632 relevés** : Douglas 141, chênes blancs 491. **18 itinéraires** conservés tels qu'écrits : Douglas I1, I2,
  I12 ; chênes blancs I1, I2, I3, I5, I5M, I6, I6M, I7, I8, I8M, I9, I10, I12, I13, I13M.
- Classes : valeur de référence 111, recommandation 98, étape d'itinéraire 89, repère de phase 74, méthode 71,
  objectif 52, consigne d'exécution 32, option 31, définition 29, contexte 24, attention / risque 18, exigence
  stationnelle 2, rappel réglementaire 1. 366 valeurs écrites relevées, chacune dans son extrait.
- Chaque relevé : page, cadre, ligne et colonne du tableau, extrait exact (≤ 300 caractères), dimensions d'entrée
  (« dépend de X »), pictogramme, formulation de force, répétition, ambiguïtés.
- Détail : `5D_A_INVENTAIRE_DOUGLAS_CHENES.md` (synthèse) et `5D_A_REGISTRE_REFERENCES_CNPF.md` (registre), générés
  depuis `sources/corpus/inventory/fr-cnpf-5da.inventory.json`.

## 4. Résultats Docker (2026-10-05)

Preuves : `docs/step-5/evidence/docker-postgis-5da-2026-10-05/` (copies non modifiées des résultats, `MANIFEST.md`,
`SHA256SUMS.txt`).

| Contrôle | Résultat |
| --- | --- |
| Lots CNPF | lint 0 erreur sur 2 lots ; 2 fichiers VERIFIED, `user_supplied`, jamais téléchargés ; aucune URL ni date de récupération |
| Inventaire 5D-A2 | 12/12 PASS ; 632 relevés ; 0 BLOCKED ; auto-contrôle 23/23 altérations détectées |
| Préparation | 2 documents, 15 citations, aucun territoire ; `load.sql` identique au passage local |
| Chargement (deux fois) | idempotent ; contrôles A01–A10 : 10/10 PASS |
| Non-régression 5C (`run-5c` enchaîné) | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; 0 BLOCKED, 0 INFO ; sémantique 360/360 ; inventaire 5C 863/0/28 |
| Empreintes figées T1–T2c | 12/12 avant et après le chargement 5D-A |
| Non-régression 5B (`run-5b`) | 290/290 PASS ; 2 BLOCKED (B16, B34) ; 20 INFO ; auto-contrôle 13/13 |

Ce que A01–A10 établissent : documents `cnpf_technical` / `guide_sylvicole`, DRAFT / candidate, `unknown` avec note,
empreinte = verrou ; 15 citations de métadonnées conformes ; aucune règle, aucun territoire, aucun lien documentaire,
jamais réglementaire ; seuls pièces du corpus, documents et citations ajoutés ; aucune donnée Combes ni donnée
`core` / `inv` / `ref` modifiée hors pièces du corpus ; lignes T1–T2c inchangées ; aucune règle technique, aucune
règle hors DRAFT.

**5B : COG de INFO à PASS.** Les trois CSV du COG 2026 ont été réellement retéléchargés par `run-5b`, comparés aux
copies précédentes et trouvés identiques (SHA-256 `d903566d…`, `513900ca…`, `7be1153d…`). La chaîne a donc enregistré
une **observation indépendante concordante** (`chain_fetch`) dans la copie du verrou produite en résultat, et B01
passe de INFO à PASS pour ces trois fichiers. Ce n'est **pas** une validation humaine : les empreintes restent
`observed`. Report dans le verrou canonique : le verrou canonique `sources/corpus/sources.lock.json` a ensuite été mis à jour (décision de l'utilisateur, 2026-10-05) : l'observation `chain_fetch` du 2026-10-05, recopiée telle quelle depuis la copie du verrou du passage Docker, a été ajoutée aux seules entrées `cog-2026-region`, `cog-2026-departement`, `cog-2026-commune` ; SHA-256, tailles, URL et statut (`observed`) inchangés ; aucune validation humaine (§ 9). Les deux BLOCKED (B16, B34 : relations SER ↔ communes, faute
de couche géographique officielle) sont connus depuis 5B et ne sont pas une régression.

## 5. Limites et données manquantes

- **Non évaluable sur les Combes : 611 relevés sur 632.** Ils dépendent d'au moins une dimension absente ou non
  calculable (stade, Dg, G/ha, hauteur, âge, station, sol, flore, régénération, qualité, gibier, historique…). Les
  21 autres ne citent que la densité, mais ne s'appliquent qu'une fois l'itinéraire et la phase connus, qui ne sont
  jamais déduits. C'est **voulu** : aucune donnée, aucun seuil n'est inventé pour rendre une référence évaluable.
- Aucun peuplement des Combes n'est rattaché à un itinéraire ; ce rattachement est une décision du gestionnaire.
- Territoires : « France entière », « France hors zone méditerranéenne », « Zone méditerranéenne » sont enregistrés
  tels qu'écrits, sans rattachement au COG (DA-09).
- Taxons enregistrés tels qu'écrits ; aucun code TAXREF (à décider en 5D-A3).

## 6. Ambiguïtés (25, toutes ouvertes)

DA-01 à DA-25 restent ouvertes et ne sont pas résolues par interprétation. Principales :

- DA-01 pictogrammes sans légende ; DA-02 statut de la ligne « valeurs » (repère constaté ou cible) ;
- DA-08 « diamètre d'exploitabilité » non défini ; DA-10 catégories de grosseur CNPF ≠ SRGS ;
- DA-09 territoires hors référentiel ; DA-17 / DA-20 contextes méditerranéens A / B définis par la hauteur dominante
  à 50 ans, bornes différentes selon les fiches (12–16 m / 12–18 m) ;
- DA-12 choix du chêne à favoriser ; DA-16 obligation légale citée par un document technique ; DA-18 pression
  pastorale rattachée provisoirement à la pression du gibier ;
- divergences internes non tranchées : DA-03 à DA-06 (Douglas), DA-21 à DA-25 (chênes blancs) ;
- DA-19 renvoi vers une fiche absente (« I2M_CB »).

## 7. Articulation avec la suite (rien n'est codé)

Chaîne métier cible : propriété / foncier → parcelles → unités de gestion homogènes → subdivisions justifiées et
historisées (parent, date, raison) → inventaires → indicateurs dendrométriques → diagnostic du peuplement →
diagnostic stationnel → sol → flore indicatrice → contraintes environnementales et réglementaires → objectifs du
propriétaire → règles SRGS / références CNPF → compatibilité essence × station × peuplement → itinéraires possibles →
scénarios → comparaison multicritère → décision du gestionnaire → programme de coupes et travaux → calendrier → PSG →
suivi annuel (prescrit / prévu / réalisé / date / avancement) → nouveaux inventaires et révisions.

| Étape | Ce qu'elle apportera aux références 5D-A | Dimensions concernées |
| --- | --- | --- |
| 5D-A3 | schéma des références techniques, groupes sourcés, TAXREF, décisions sur les ambiguïtés | essence, statut des valeurs |
| 5D-B | flore forestière et indicatrice | `flore_indicatrice`, `vegetation_concurrente` |
| 5D-C | pédologie et stations | `station`, `sol`, `eau_hydromorphie`, `climat`, `topographie` |
| 5D-D | diagnostic complet des peuplements | `stade_structure`, `diametre_dg`, `surface_terriere`, `hauteur_hdom`, `age`, `volume`, `qualite`, `regeneration`, `intervention_precedente` |
| 5D-E | aptitude essence × station × peuplement | `essence`, `station`, `climat`, `materiel_vegetal` |
| 5D-F | terrain mobile, hors ligne, synchronisation | `etat_sanitaire`, `pression_gibier`, `exploitation_desserte`, `milieu_paysage`, observations datées |

Une dimension manquante indispensable rend la référence NON_EVALUABLE ; les futures prescriptions devront rester
reliées aux observations de terrain. Moteur de recommandations, scénarios, comparaison multicritère, programme,
calendrier, génération du PSG et suivi viendront dans des lots ultérieurs.

## 8. Statut final

| Élément | Statut |
| --- | --- |
| 5D-A1 (lots documentaires CNPF Douglas, chênes blancs) | **VALIDÉ** pour le périmètre technique testé sous Docker le 2026-10-05 ; non validé juridiquement ; provenance officielle non établie |
| 5D-A2 (inventaire 632 relevés, 18 itinéraires, 25 ambiguïtés) | **VALIDÉ** pour le périmètre technique testé sous Docker le 2026-10-05 ; aucune référence validée humainement ni juridiquement |
| 5C | clôturé pour son périmètre technique testé (confirmé sous Docker le 2026-10-05) |
| 5B | non-régression Docker 290/290, 2 BLOCKED connus, 20 INFO, 13/13 |
| 5D-A3, 5D-B, 5D-C, 5D-D, 5D-E, 5D-F | NON COMMENCÉS |
| Moteur sylvicole décisionnel | non implémenté |

Hors périmètre : chêne rouge et autres essences (lots ultérieurs).

## 9. Correction finale (2026-10-05)

- **Verrou canonique** : report des trois observations `chain_fetch` du 2026-10-05 (fichiers COG 2026 seulement),
  copiées de `evidence/docker-postgis-5da-2026-10-05/5b/sources.lock.after-fetch.json` après comparaison entrée par
  entrée ; aucun autre changement ; les trois entrées restent `observed`, sans `validated_by` ni `validated_at`.
  Objectif : qu'un `run-5b` sur les fichiers déjà présents, sans retéléchargement, redonne 290/290 et 20 INFO au lieu
  de retomber à 287/287 et 23 INFO.
- **Contrôle local après report** (cloud, PostgreSQL 16 + PostGIS ; CSV du COG conservés, aucun téléchargement) :
  voir `DOCKER_PREUVES.md`, section « Correction finale ». **Le passage Docker de contrôle reste à faire par
  l'utilisateur** (`run-5b`, puis `run-5da`).
- Formulations 287/287 et 23 INFO : conservées seulement comme historique daté du 2026-10-04.
- DA-02, DA-09, DA-12, DA-17, DA-20 et la version TAXREF restent ouvertes, à trancher dans une passe d'architecture
  métier dédiée, avant la flore, les sols, les stations, les peuplements et le croisement essence × station ×
  peuplement. Aucun schéma n'est créé.

