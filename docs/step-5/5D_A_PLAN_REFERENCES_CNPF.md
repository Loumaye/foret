# Étape 5D-A — Corpus de références techniques CNPF : plan

Date : 2026-10-05. **Mise à jour (même jour) : 5D-A1 et 5D-A2 VALIDÉS pour le périmètre technique testé sous Docker le 2026-10-05, non validés juridiquement (`5D_A_CLOTURE.md`) — voir aussi `5D_A1_LOTS_CNPF.md` et `5D_A_INVENTAIRE_DOUGLAS_CHENES.md` ; ce plan reste la référence, 5D-A3 n'est pas proposé.**

Version initiale : **plan seulement, à valider.** Rien n'est codé : aucune migration, aucun manifeste, aucun
identifiant, aucune recommandation, aucun seuil, aucun document CNPF lu ou interprété.

- 5C est clôturée (`5C_CLOTURE.md`) : T1, T2a, T2b, T2c sont la base de non-régression et ne sont pas modifiés.
- Cas pilote : Domaine des Combes. Essences pilotes : **Douglas et chênes** (peuplements présents dans le classeur
  d'inventaire des Combes : « Futaie douglas adulte », « Jeune futaie douglas », « Futaie adulte de chêne », « Jeune
  futaie de chêne », « Jeune futaie de chêne chétif »). Les autres essences suivront avec la même méthode.
- Les documents par essence seront **redonnés par l'utilisateur**. Ce sont des références techniques CNPF, pas des
  « SRGS par essence ». Leur transcription ne commence pas avant qu'ils soient fournis dans le contexte de 5D-A.
- Le SRGS y renvoie lui-même, sans leur donner de force réglementaire (p. 74 : « Voir aussi les fiches pratiques sur
  cnpf.fr et notamment les fiches-essences, qui peuvent donner des itinéraires plus précis par essence »).

## 0. Principes non négociables

1. **Réglementaire ≠ recommandation technique.** La famille `regulatory` n'est pas élargie. Un conseil technique ne
   peut **jamais** produire seul une non-conformité réglementaire.
2. Aucune donnée forestière inventée ; aucune valeur reprise de mémoire ; toute valeur a sa source, sa page, son
   extrait, son édition.
3. Aucune recommandation ne devient silencieusement une obligation, ni l'inverse.
4. Inconnu ≠ faux : une donnée absente donne NOT_EVALUABLE, avec son motif.
5. Rien n'est ACTIVE sans relecture par une seconde personne et validation humaine ; aucune validation simulée.
6. Les documents CNPF sont protégés par le droit d'auteur : jamais redistribués (dossier `data/`, hors ZIP), extraits
   courts (limite de 300 caractères déjà imposée par la base pour les familles non réglementaires).

## 1. Format du lot documentaire

- Même chaîne que 5B : manifeste `sources/corpus/lots/<lot>.json`, schéma `corpus-lot-v1`, outil `corpus_lot.py`
  (lint, fetch / pin, prepare), contrôles B-xx, verrou `sources/corpus/sources.lock.json`.
- **Un lot par ensemble documentaire cohérent**, proposé par défaut : un lot par essence ou groupe d'essences du CNPF
  (`fr-cnpf-douglas`, `fr-cnpf-chenes`…). Avantages : intégration progressive, verrouillage indépendant,
  non-régression lot par lot. Le découpage final sera fixé une fois les fichiers reçus (un même document peut couvrir
  plusieurs essences : il n'appartient alors qu'à un seul lot).
- Par document : `rule_family` technique, `issuer` tel qu'écrit (CNPF national, délégation régionale, ancien CRPF,
  coéditeurs), `document_type`, `title`, `edition_as_written`, `publication_date` (seulement si écrite), territoire de
  validité tel qu'écrit, URL officielle si elle existe, date de réception, fichier.
- Citations de métadonnées (titre, édition, date) contrôlées sur une page unique, comme en 5B.
- Aucun contenu technique dans le lot documentaire : il ne transcrit rien, il identifie et verrouille.

## 2. Verrouillage SHA-256

- SHA-256 calculé **sur les octets reçus**, jamais deviné ni recopié d'ailleurs ; statut `observed` au dépôt,
  `validated` seulement après relecture humaine (`validated_by`, `validated_at`).
- Chaque observation garde son origine : `user_supplied` (fichier redonné par l'utilisateur, date) ou téléchargement
  officiel (URL, date). Si un fichier fourni a le même SHA-256 qu'un fichier téléchargé sur le site officiel, la
  provenance officielle est établie ; sinon il reste « fourni par l'utilisateur, provenance officielle non vérifiée ».
- `prepare` refuse tout fichier dont l'empreinte diffère du verrou ; un fichier absent donne BLOCKED (jamais PASS).
- Deux fichiers de même SHA-256 = un seul document. Même titre, empreinte différente = **autre édition**, jamais un
  remplacement silencieux.
- Les fichiers restent dans `data/corpus/<lot>/` (hors dépôt, hors ZIP) ; seul le verrou est versionné.

## 3. Types de documents acceptés

| Type (`document_type`) | Accepté en 5D-A | Remarque |
| --- | --- | --- |
| `fiche_essence` | oui | cœur du pilote |
| `guide_sylvicole` | oui | itinéraires, sylvicultures par essence |
| `publication` | oui, au cas par cas | article technique CNPF daté et signé |
| `catalogue_stations` | **enregistré seulement** | exploité en 5D-C ; aucune station transcrite en 5D-A |
| `other` | au cas par cas, motivé | ex. outil d'aide (notice) |

Exclus de 5D-A : documents d'autres émetteurs (INRAE, IGN, ONF… → famille `other_technical`, lots ultérieurs),
pages web non datées sans fichier, résumés ou synthèses produits par une IA, copies sans source identifiable.

**Territoire** : un document CNPF d'une autre région (ex. une fiche « pin d'Alep » méditerranéenne) n'est pas
applicable par défaut en Bourgogne-Franche-Comté. Son territoire est enregistré tel qu'écrit ; il est affiché
comme référence hors territoire, jamais comme référence régionale.

## 4. Modèle de provenance

Chaîne complète, sans maillon implicite :

`fichier (SHA-256, observation)` → `document (édition, émetteur, territoire, statut)` → `citation (page de fichier,
page imprimée, section, localisateur, extrait ≤ 300, méthode d'extraction)` → `référence technique (version,
contenu, paramètres)` → `relecture (transcribed_by ≠ checked_by, validated_by)`.

- Méthode d'extraction : `manual_transcription`, `pdf_text`, `ocr` (documents scannés) ; `ai_candidate` ne produit
  que des candidats.
- Toute lecture interprétative est tracée (`transcription_decisions`, comme en 5C) ; une hypothèse reste une
  hypothèse.
- Une valeur **calculée** par nous (conversion d'unité, moyenne) n'est jamais présentée comme une valeur de la
  source : elle porte la mention « calculée » et la méthode.

## 5. Taxonomie des essences (décision de l'utilisateur)

- **Référentiel canonique : TAXREF / INPN** pour le nom scientifique accepté, l'identifiant taxonomique, les
  synonymes et les correspondances avec les noms vernaculaires. **La version TAXREF utilisée est enregistrée** (numéro
  et date relevés au moment de l'import, fichier verrouillé par SHA-256 comme toute source).
- Existant à respecter : `ref.species` (seed `DEV_PROVISIONAL`, 31 taxons), `ref.species_nomenclature`,
  `ref.species_name`, `ref.species_synonym`, `taxonomic_parent_code`, `replaced_by_code`.
- Proposition (migration future, non écrite) :
  - nomenclature `TAXREF` (version) ; identifiants TAXREF portés par chaque taxon ;
  - table de correspondance `DEV_PROVISIONAL → TAXREF` décidée par une personne, jamais un remplacement
    silencieux ; les codes stables existants restent valides pour la non-régression des Combes ;
  - l'import peut couvrir aussi la flore non arborée (utile à 5D-B), en distinguant les taxons forestiers suivis.
- **Points de l'existant contraires au principe**, à traiter sans casser l'existant :
  - `ref.species.species_group` (`conifer` / `broadleaf`) est une classification métier portée par la table des
    taxons ;
  - `taxon_rank` admet `group`.
  Proposition : les geler (pas de nouvel usage), et représenter « résineux / feuillus » comme groupes métier sourcés
  (§ 6).
- Les libellés d'inventaire des Combes restent « non interprétés » tant qu'une décision humaine ne les rattache pas à
  un taxon ; l'arrivée de TAXREF ne change aucun résultat 4C.

## 6. Groupes d'essences (référentiel métier séparé)

Existant : `ref.species_group` (code, version, libellé, définition, `source_ref`, statut de relecture) et
`ref.species_group_member`, `corpus.species_group_citation`.

Exigences de l'utilisateur et proposition :

| Exigence | Existant | Proposition |
| --- | --- | --- |
| Source | `source_ref`, citations | citation obligatoire ; document propriétaire du groupe |
| Version | `version` | inchangé |
| Définition | `definition` | telle qu'écrite + citation |
| Membres | `species_group_member` (taxons) | ajouter le membre **tel qu'écrit** (« chênes », « érables », « … ») et sa résolution en taxons, décidée et tracée ; liste ouverte signalée |
| Territoire | absent | à ajouter (territoire de validité du groupe) |
| Période | absente | à ajouter (période de validité) |

Règles :

- **Un groupe appartient à un document.** Un groupe du SRGS (`fiche12_resineux`, `fig24_*`, `annexe1_*`…) et un
  groupe d'un document CNPF portant le même nom sont **deux groupes distincts**. Aucune fusion.
- Pour évaluer une règle du SRGS, **seule la définition du SRGS** est utilisée. Une classification CNPF reste attachée
  à son document et n'écrase jamais celle du SRGS.
- Un rapprochement entre groupes (mêmes membres, recouvrement) peut être noté par une personne, à titre d'information ;
  il n'est jamais utilisé pour évaluer.
- Membre au rang du genre (« érables ») ou liste ouverte (« noyers, merisiers… ») : appartenance inconnue pour un taxon
  non listé → NOT_EVALUABLE, jamais FALSE. Les 22 groupes BLOCKED de 5C restent BLOCKED jusqu'à leur résolution.

## 7. Séparation règle / recommandation / valeur de référence / méthode / itinéraire

Séparation conceptuelle proposée (le nom exact de la ou des familles techniques sera décidé après l'inventaire des
documents 5D-A) :

| Catégorie | Nature | Peut produire | Ne peut jamais produire |
| --- | --- | --- | --- |
| `regulatory` (inchangé) | obligation, interdiction, condition de conformité du SRGS ou d'un texte | conformité / non-conformité avec effet sourcé (avis défavorable, exclusion…), signal de revue | — |
| Recommandation technique | conseil formulé par la source (« conseillé », « à éviter », « possible ») | « aligné », « hors recommandation », non évaluable, non applicable | une non-conformité, un effet d'agrément |
| Valeur de référence | valeur ou fourchette technique (densité, rotation, diamètre objectif…) | position par rapport à la référence | idem |
| Méthode | protocole ou mode de calcul (mesure, diagnostic) | une procédure de calcul ou de relevé | idem |
| Itinéraire sylvicole | suite d'étapes conditionnées (§ 13) | une proposition de programme | idem |

Constat sur l'existant : la base sépare déjà les familles (`regulatory` n'admet que obligation / interdiction /
condition de conformité ; `cnpf_technical` et `other_technical` n'admettent que recommandation / valeur de référence /
méthode). Mais :

- le noyau d'interprétation renvoie `SATISFIED` / `NOT_SATISFIED` quelle que soit la famille ; il faudra un
  **vocabulaire de résultat distinct** pour les références techniques, pour qu'un conseil ne puisse jamais être lu
  comme une non-conformité ;
- la base interdit déjà tout effet (`breach_effect`) hors de la famille `regulatory` (contrainte
  `rule_version_breach_effect_family`, 0019) : à conserver et à tester pour les références techniques ;
- les **recommandations contenues dans le SRGS** (pictogrammes « ! », colonne « Recommandé » de la figure 24…) ne
  sont pas représentables aujourd'hui, car la famille d'une règle doit égaler celle de son document. Option à
  trancher après l'inventaire : une famille technique qui peut citer un document réglementaire, ou rester hors
  corpus. **Jamais** dans `regulatory`.

## 8. Représentation d'une recommandation CNPF

Contenu d'une référence (structure ; exemple **fictif**) :

- énoncé tel qu'écrit (extrait court) et citation (page, localisateur) ;
- portée : taxons ou groupe (du document), stade ou structure (vocabulaire sourcé), station (terme d'un catalogue
  cité, sinon « non restreint »), territoire de validité du document, objectif s'il est écrit ;
- force telle qu'écrite (« conseillé », « possible », « à éviter », « déconseillé ») conservée mot pour mot ;
- condition d'applicabilité et contenu, dans la même grammaire que 5C (aucune constante ; valeurs en paramètres
  cités) ;
- alternatives écrites par la source, gardées comme alternatives ;
- relecture, version, empreinte.

Exemple fictif : « Document X, p. N : “éclaircie conseillée lorsque …” » → recommandation, portée « essence du
document, stade cité », paramètre `…` cité p. N. Aucun exemple réel n'est donné avant lecture des documents.

## 9. Valeurs numériques

- Comme en 5C : paramètre typé (grandeur, unité `@foret/units`, bornes, inclusif / exclusif), **valeur telle
  qu'écrite** conservée, citation obligatoire ; aucune valeur dans une condition.
- Qualificatifs d'approximation (« environ », « voisin de », « généralement », « de l'ordre de ») gardés tels quels ;
  jamais convertis silencieusement en bornes (même règle que AMB-12).
- Fourchettes, valeurs par stade ou par hauteur dominante, **tableaux** (par ex. densité selon la hauteur) : le
  modèle actuel ne connaît que des paramètres simples. Un type « tableau cité » (lignes et colonnes telles
  qu'écrites, chaque cellule localisée) sera probablement nécessaire : migration à proposer après l'inventaire.
- Valeurs lues sur un graphique : interdites, sauf si la source les écrit.
- Conversion d'unité : faite par `@foret/units`, tracée ; la valeur source reste la référence.

## 10. Divergences entre documents

- Aucune fusion, aucune moyenne, aucun choix automatique.
- Chaque valeur reste attachée à son document, avec sa date et son territoire.
- Une divergence constatée est enregistrée par une personne (relation de type `conflicts_with`, note, documents
  cités) ; elle est affichée.
- Ordre d'affichage possible (document régional avant national, plus récent avant plus ancien) : **présentation
  seulement**, jamais une règle de priorité cachée.
- Le choix du gestionnaire entre deux références est une décision (`manager_decision`) qui cite la référence retenue et
  s'écarte motivément des autres (`deviates_from`, déjà prévu).
- Une contrainte réglementaire reste toujours affichée comme contrainte, même si une référence technique dit autre
  chose.

## 11. Dates et versions

- Document : édition telle qu'écrite, date de publication si écrite, sinon « non daté » + date de réception ; chaîne
  `supersedes` quand une nouvelle édition paraît ; statut (en usage, remplacé, retiré) **sans date inventée**.
- Référence : versionnée comme une règle (version, contenu, empreinte) ; nouvelle édition du document → nouvelles
  versions ; les anciennes sont archivées, jamais supprimées.
- Toute évaluation conserve les versions et empreintes utilisées (comme `inputs_hash` en 4C), pour rejouer un PSG ou
  un scénario passé à l'identique.

## 12. Relations possibles avec une règle SRGS

| Relation | Quand | Effet |
| --- | --- | --- |
| `derived_from` | le texte du SRGS reprend explicitement une valeur du document CNPF (sourcé) | traçabilité ; deux objets distincts |
| `refines` | référence technique plus précise à l'intérieur d'une limite SRGS, notée par une personne | affichage côte à côte |
| `conflicts_with` | référence hors d'une limite SRGS | conflit visible ; la limite SRGS reste la contrainte |
| aucune (défaut) | pas de lien sourcé | affichage parallèle par portée commune (essence, stade, fiche) |

Lien de document à document : le SRGS (p. 74) renvoie aux fiches-essences du CNPF ; ce renvoi peut être enregistré
comme lien documentaire cité, sans conséquence normative.

## 13. Préparer les itinéraires sylvicoles

- **Phase 1 (5D-A)** : références unitaires (densité, éclaircie, rotation, diamètre objectif…), chacune portée par
  essence, stade, station et objectif ; aucune séquence modélisée.
- **Phase 2 (après validation, migration)** : objet « itinéraire de référence » versionné et cité :
  - traitement (vocabulaire de l'annexe 8 du SRGS ou du document, sourcé) ;
  - étapes ordonnées, chacune avec un déclencheur (âge, hauteur dominante, surface terrière, densité, stade),
    une intervention (vocabulaire contrôlé, commun au futur programme de coupes et travaux), une intensité, une
    rotation, des alternatives ;
  - rattachement éventuel à la fiche SRGS correspondante, par relation sourcée.
- L'itinéraire produit une **proposition**, jamais une obligation ; le contrôle de conformité reste celui des règles
  `regulatory` sur le programme qui en découle.

## 14. Préparer les croisements essence × station × peuplement

- Les trois portées existent déjà dans le schéma (`rule_species` / groupe, `rule_station` avec catalogue obligatoire,
  `rule_stage`).
- En 5D-A : les exigences stationnelles des documents (sol, eau, climat, exposition, altitude) sont relevées **telles
  qu'écrites**, comme références non restreintes ; aucune station n'est créée sans catalogue cité.
- La compatibilité elle-même (aptitude) est construite en 5D-E, à partir des références 5D-A, des descripteurs 5D-C et
  du diagnostic 5D-D ; elle restera une évaluation technique, distincte de la conformité.

## 15. Dépendances vers 5D-B (flore)

- Même colonne vertébrale taxonomique (TAXREF) pour les arbres et la flore indicatrice : l'import TAXREF doit être
  pensé pour toute la flore vasculaire, avec la version enregistrée.
- Les mentions de plantes indicatrices dans les documents CNPF sont relevées telles qu'écrites et rattachées plus tard
  (5D-B), jamais interprétées en 5D-A.

## 16. Dépendances vers 5D-C (sols et stations)

- Catalogues ou guides de stations : enregistrés comme documents en 5D-A si fournis, exploités en 5D-C.
- Le SRGS cite des catalogues (2004, 2021, hors corpus pour l'annexe 7) et des outils (Bioclimsol, ClimEssences) : à
  intégrer comme sources, pas de mémoire.
- Le dictionnaire des descripteurs stationnels (texture, profondeur, réserve utile, hydromorphie, humus, pH,
  exposition, pente, altitude) sera défini en 5D-C avec ses unités et méthodes ; 5D-A ne crée aucune variable
  stationnelle.

## 17. Dépendances vers 5D-D (peuplements)

- Les références par stade exigent un vocabulaire de stades sourcé : le SRGS en fournit un (figure 14, p. 43 :
  semis, fourré, gaulis, bas perchis, haut perchis, jeune futaie, futaie adulte, vieille futaie), à reprendre comme
  termes cités ; les typologies citées p. 43 (SFFC 2012 et 2009, CRPF Centre 1999) sont des documents à obtenir.
- Les références qui s'appuient sur G/ha, Dg, la hauteur dominante ou le volume resteront NOT_EVALUABLE sur les
  Combes tant que 4C les rend NOT_COMPUTABLE (aucune convention de classes validée, aucune hauteur, aucun tarif) :
  c'est le comportement attendu, et un test.

## 18. Conséquences pour le futur moteur de scénarios

- Évaluation en couches, chacune rendue séparément :
  1. contraintes `regulatory` (conformité, effets sourcés) ;
  2. décisions du gestionnaire et choix du propriétaire ;
  3. références techniques (alignement, hors référence), affichées en parallèle.
- Un scénario = choix d'itinéraires et de paramètres par unité de gestion, avec les versions de références utilisées.
- La comparaison multicritère n'utilise une référence technique qu'en tant que référence ; aucune n'est promue en
  contrainte.
- À noter pour plus tard : le **choix du propriétaire** n'est pas encore une famille distincte du choix du gestionnaire.

## 19. Conséquences pour le mode terrain / hors connexion

- Le corpus (règles et références) doit pouvoir être embarqué en lecture seule : paquets versionnés par région et par
  essence, avec empreinte de contenu ; jamais modifié sur l'appareil.
- Évaluation hors ligne par le même noyau pur (`@foret/rule-corpus`) : mêmes résultats en ligne et hors ligne.
- Les formulaires de relevé s'appuient sur des codes stables (taxons TAXREF, stades, interventions) : ces vocabulaires
  doivent être fixés avant la conception des écrans.
- Les observations restent en ajout seul avec provenance (auteur, date, appareil, GPS) ; synchronisation et conflits
  traités en 5D-F.

## 20. Tests et protections de non-régression

**Non-régression de l'existant (à chaque étape)** :

- `run-4d` 502/502, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 ;
- `run-5b` 290/290 (2 BLOCKED, 20 INFO), auto-contrôle 13/13 ;
- `run-5c` : inventaire 863/0/28, cas sémantiques 360/360, T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ;
- empreintes figées T1 / T2a / T2b, et **création de `t2c.hashes.json`** à partir des valeurs Docker T2c avant le
  premier chargement 5D-A dans la même base ;
- empreintes 4C des Combes inchangées (CE90) ; libellés d'inventaire non réinterprétés.

**Nouveaux contrôles (lot documentaire)** : fichier différent du verrou refusé ; fichier absent BLOCKED ; citation de
métadonnée unique sur sa page ; extrait ≤ 300 ; famille du document technique ; doublon d'empreinte détecté ; édition
différente jamais écrasée ; territoire du document enregistré.

**Nouveaux contrôles (références)** :

- une référence technique ne porte aucun effet et ne produit jamais `NOT_SATISFIED`, ni « non conforme » (base et
  noyau) ;
- une recommandation transcrite en `obligation`, ou placée dans `regulatory`, est refusée ;
- toute valeur numérique a une citation ; aucune valeur inventée ni lue sur un graphique ;
- qualificatif d'approximation conservé ;
- un groupe CNPF n'est jamais utilisé pour évaluer une règle SRGS ;
- un membre non listé d'une liste ouverte donne NOT_EVALUABLE ;
- version TAXREF enregistrée ; correspondance `DEV_PROVISIONAL → TAXREF` explicite ;
- divergence entre documents visible, jamais résolue automatiquement ;
- auto-contrôle par mutations du manifeste (comme TC01–TC20 en 5C).

## 21. Séquence proposée (chaque étape validée avant la suivante)

| Étape | Contenu | Code / migration |
| --- | --- | --- |
| 5D-A0 | décisions : découpage des lots, nom de la famille technique (après inventaire), version TAXREF, second lecteur | aucun |
| 5D-A1 | lot documentaire Douglas + chênes : réception, SHA-256, métadonnées citées, chargement documentaire | manifestes de lot ; aucune migration |
| 5D-A2 | inventaire des références Douglas + chênes (passages, pages, classes : recommandation / valeur / méthode / étape d'itinéraire / exigence stationnelle), sans base | aucun |
| 5D-A3 | proposition de schéma : vocabulaire de résultat technique, groupes (territoire, période, membres tels qu'écrits), TAXREF, tableaux cités | migration(s) proposée(s), validées avant écriture |
| 5D-A4 | lot pilote de références (DRAFT / candidate), cas sémantiques, contrôles, Docker | oui, après validation |
| suite | autres essences, même méthode | — |

## 22. Ce dont j'ai besoin pour démarrer 5D-A1

1. Les fichiers Douglas et chênes (puis les autres), avec, si tu l'as, leur origine (site CNPF, date de
   téléchargement, document papier scanné).
2. Ta validation du découpage des lots (par défaut : un lot par essence ou groupe d'essences du CNPF).
3. Ta validation des rattachements AMB proposés dans `5C_CLOTURE.md` § 7 (ils ne bloquent pas 5D-A).
