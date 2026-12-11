# 5D-N1 — Documents de la nuit du 11/12/2026 : verrouillage au corpus (copies fournies et téléchargements)

Statut : **DRAFT / candidate** — verrouillage documentaire seulement. Aucune règle, aucun seuil, aucune station, aucun
habitat, aucune recommandation d'essence transcrits ; aucun rattachement aux Combes. Aucune validation humaine.

## Décision

Le 11/12 (1 h 13, heure de Paris), le propriétaire passe la nuit en autonomie : « Étudie-les tous et prends tout ce
que tu as besoin pour améliorer la base de données », « il y a des liens étudie et télécharge tout ce que tu as besoin.
Je t'autorise à tout », « Renforce un maximum la base de données ». Les interdits absolus et l'accord préalable pour
pousser, fusionner, étiqueter ou supprimer restent en vigueur. Les choix ci-dessous sont ceux de l'assistant,
réversibles, **à relire**.

## Documents remis (lot N1a, copies fournies, vérification « unknown »)

| Lot | Fichier(s) | Famille / type | Émetteur (source) | Édition |
|---|---|---|---|---|
| `fr-stations-yveline-essonne-2002` | 51 p., texte | other_technical / catalogue_stations | CRPF Île-de-France et Centre (p. 50) | août 2002, ISBN 2-915057-00-1 |
| `fr-stations-centre-fiche-releves` | 3 p., texte | other_technical / catalogue_stations | non écrit (nom du fichier : guide simplifié, région Centre) | non écrite |
| `fr-cnpf-brochure-scc-nouvelle-aquitaine` | 2 p., texte | cnpf_technical / guide_sylvicole | CNPF Nouvelle-Aquitaine (p. 2) | non écrite (nom remis « VF-2025 ») |
| `fr-cnpf-pub-guide-habitats-centre-2023` | 2 fichiers (112 et 74 p.), texte | cnpf_technical / publication | CNPF Île-de-France Centre-Val de Loire (p. 6, 112) | septembre 2023, 2e édition |

14 citations de métadonnées, chacune retrouvée sur sa page de fichier (contrôle local, même normalisation que
`corpus_lot.py prepare`). Remarques :

- Le guide des habitats est remis en deux fichiers découpés (producteur « iLovePDF ») ; la page de fin figure dans les
  deux. Deux documents, un par fichier, dans un même lot.
- Les numéros de groupes d'espèces de la fiche de relevés (3e, 5e, 7e, 8e, 12e, 15e, 16e) sont ceux de la clé du guide des
  habitats (p. 2) : observation, aucun lien documentaire déclaré.
- Nouveau préfixe `fr-cnpf-pub-` (publication CNPF fournie qui n'est pas un guide sylvicole) : `check_5da.py` A01 choisit
  désormais le **plus long préfixe** déclaré.

Non verrouillés, conservés hors Git dans `data/documents-proprietaire-2026-12-11/` : `Dossier_PSG_Expansion_v2.pdf`,
`Corpus_PSG_Bourgogne_France_v1.xlsx` et `PSG_schema_inventaire_v1.json`. Ce sont un index de ressources (il le dit
lui-même : « ce corpus est un index de ressources et une architecture d'intégration ») et un schéma de départ, pas des
documents d'un émetteur ; leurs liens ont servi au lot N1b.

## Documents téléchargés (lot N1b, 15 lots, 101 fichiers)

Sources : les 21 liens du dossier remis et les pages du CNPF, de l'IGN, de l'ONF, du ministère chargé de l'agriculture et du
site de la démarche équilibre forêt-gibier qu'ils désignent. 165 fichiers téléchargés par l'assistant le 2026-12-11 entre
00 h 31 et 01 h 05 UTC (curl, quarantaine hors du dépôt, empreinte calculée à la réception), puis triés.

### Décisions (réversibles, à relire)

1. **Préfixes de lots** `fr-web-*` : fichier téléchargé, URL au manifeste, date au verrou (observation `first_fetch`).
   Vérification `verified_official_source` quand le site est celui de l'émetteur ; `official_copy` (préfixes
   `fr-web-cnpf-copy-`, `fr-web-other-copy-`) quand le diffuseur n'est pas l'émetteur ou que l'émetteur exact n'est pas
   établi. Famille et type par préfixe (`check_5da.py` A01, plus long préfixe) : `fr-web-cnpf-` guide sylvicole,
   `fr-web-cnpf-pub-` et `fr-web-cnpf-copy-` publication CNPF, `fr-web-cnpf-essences-` fiche essence, `fr-web-other-` et
   `fr-web-other-copy-` publication d'un autre émetteur (`other_technical`).
2. **Émetteur, édition, titre** cités depuis le fichier ; ce qui n'y est pas écrit est dit (« non écrit », « lecture
   visuelle »). **Aucun nom de personne** repris dans les métadonnées (auteurs, crédits photos, coordonnées) : seuls les
   organismes.
3. **Citations** : 1 à 4 par fichier (titre, édition, émetteur), page trouvée dans la couche texte ; aucune sur les scans.
4. **Droits** : régime protégé par défaut (décision Q5) ; la méthodologie IGN porte sa propre licence (reproduction non
   commerciale avec mention « © IGN 2024 »), recopiée au lot.
5. **Doublons écartés** : 60 téléchargements sont identiques octet pour octet à **58 fichiers déjà verrouillés**
   (18 itinéraires CNPF 2020, 23 brochures CNPF Bourgogne-Franche-Comté, 14 guides de stations remis, 2 copies IGN,
   l'arrêté SRGS BFC). Ils ne sont pas verrouillés une seconde fois ; aucune entrée existante du verrou n'est modifiée.
   **Conséquence** : les copies remises de ces 58 fichiers sont exactement celles que diffusent le CNPF (cnpf.fr,
   bourgognefranchecomte.cnpf.fr) et l'IGN. Passer leur vérification de « unknown » à une provenance officielle est une
   décision de l'utilisateur (question N1-Q1), non prise ici.

### Lots

| Lot | Fichiers | Contenu | Vérification |
|---|---|---|---|
| `fr-web-cnpf-pub-ifc-fiches-gestion-2023` | 21 | fiches « Gestion » CNPF IFC (typologie des peuplements, description, taillis, mélanges, desserte, biodiversité, documents de gestion…), 2e éd. sept. 2023 | site de l'émetteur |
| `fr-web-cnpf-essences-ifc-fiches-2023` | 12 | fiches « Essence » CNPF IFC, 2e éd. sept. 2023 | site de l'émetteur |
| `fr-web-cnpf-pub-ibp-v3-2` | 3 | IBP FR v3.2 (02/02/2026), méthodes de relevé (09/09/2025), correspondance des versions (le lien remis, `2026-02/…`, répondait 404 : version retrouvée sur la page « Réaliser des relevés IBP ») | site de l'émetteur |
| `fr-web-other-copy-eforown-2019` | 10 | modules eforOwn : inventaire par échantillonnage systématique, diagnostics taillis / mélange / futaies régulière et irrégulière, types de peuplements, changement climatique (2), paysage, accueil | copie (CNPF diffuseur, partenaire) |
| `fr-web-other-ign-inventaire-forestier-2024` | 2 | IGN, méthodologie de l'inventaire forestier national 2024 ; dépliant « agents IGN » | site de l'émetteur |
| `fr-web-cnpf-itineraires-complements-2020` | 3 | itinéraires CNPF absents des copies remises : introduction, chêne-liège, chêne vert | site de l'émetteur |
| `fr-web-cnpf-essences-bfc-fiches` | 14 | fiches essences CRPF Bourgogne : Guide du sylviculteur en Morvan (6 scans), arbustes méconnus du Morvan (6), peuplier 2014, robinier | site de l'émetteur |
| `fr-web-cnpf-pub-archi` | 12 | méthode ARCHI (vitalité des arbres) : guide CNPF-IDF 2023, guides Douglas (Bourgogne), pin maritime, chêne-liège, 8 clés | site de l'émetteur |
| `fr-web-cnpf-pub-foret-entreprise` | 3 | Forêt-entreprise n° 189, 195 (traitement irrégulier), 254 | site de l'émetteur |
| `fr-web-cnpf-pub-couvert-continu-bilans` | 2 | bilans des marteloscopes Centre / Île-de-France (2014) et du traitement irrégulier en Bretagne (2022) | site de l'émetteur |
| `fr-web-other-copy-guide-equilibre-foret-gibier-2016` | 1 | guide pratique de l'équilibre forêt-gibier (FDC 22, 2016), copie de la bibliothèque ONF | copie |
| `fr-web-other-demarche-equilibre-foret-gibier` | 12 | fiches d'inventaire des dégâts de grand gibier (plantations, régénération, couvert continu), diagnostic, renouvellement | site de la démarche |
| `fr-web-other-copy-oncfs-ice-2015` | 2 | ONCFS, indicateurs de changement écologique (brochure, fiches 2015) | copie |
| `fr-web-other-copy-cemagref-degats-gibier-2009` | 3 | Cemagref, guide d'évaluation des dégâts en forêt (2009), procédures de calcul, addenda | copie (ministère) |
| `fr-web-cnpf-copy-label-bas-carbone-boisement-2025` | 1 | Label bas-carbone, méthode Boisement v3bis (CNPF), statut de la version non établi | copie (ministère) |

Total N1b : 101 fichiers, 101 documents, 263 citations.

### Non verrouillés (conservés hors dépôt, dans la quarantaine de la session)

- Deux articles de revue (Revue forestière française 2015, Forêt & Innovation 2023) liés depuis la page ARCHI : recherche,
  pas de méthode de terrain ; droits des revues.
- Synthèse AFI 2020 (prosilva.fr) : émetteur non écrit aux pages lues, liste de forêts privées nommées.
- Guide simplifié Mille-Étangs (copie CNPF BFC, scan de 5,9 Mo) : la copie IGN (28 Mo) est déjà verrouillée ; identité non établie.
- Archive ZIP d'exemples du ministère (n° 44740), plaquette « sites pilotes », deux fiches ONCFS d'âge par la dent (scans) :
  hors objet du PSG ou sans couche texte.
- Fichiers tableur (xlsx) de la démarche forêt-gibier : versions saisissables des fiches PDF verrouillées.
- Pages du site du CNPF BFC hors liens (lien « outil d'aide à la décision » : 404).

## Contrôles (locaux, **pas Docker**)

- `corpus_lot.py lint` sur les 19 lots de la nuit : 0 erreur.
- Contrôle local des citations (`pdftotext` page par page, même normalisation que `prepare`, nombre de pages par PyMuPDF
  faute de `pdfinfo` sur le PC) : 106 fichiers conformes au verrou, 277 citations retrouvées sur leur page déclarée,
  0 échec.
- Contrôle local Docker de `run-5da` (lancé par l'assistant dans le conteneur du poste, **pas une validation Docker de
  l'utilisateur** ; preuves : [`evidence/local-5d-n1-docker-2026-12-11/`](evidence/local-5d-n1-docker-2026-12-11/)) :
  FAIL. Étape 0 : lint 0 erreur sur 94 lots, tous les fichiers retrouvés avec leur empreinte (dont les 106 de la nuit) ;
  étape 1 : tous les inventaires PASS ; étape 2 : run-5c en échec sur l'auto-contrôle du manifeste T2c (3 FAIL), car le
  garde-fou du périmètre figé 5C refuse la migration `0045_species_combes_additions.sql` du lot 4C-D6 (question N1-Q4) ;
  le chargement 5D-A et les contrôles A01–A10 n'ont pas tourné : NON_EVALUABLE pour les lots de la nuit.

## Questions ouvertes

- **N1-Q1** : relever la vérification des 58 copies remises identiques aux fichiers des sites du CNPF et de l'IGN ?
- **N1-Q2** : statut de la méthode Boisement v3bis (projet soumis à consultation ou version en vigueur) ?
- **N1-Q3** : faut-il verrouiller les fichiers xlsx des fiches forêt-gibier (formulaires saisissables) ?
- **N1-Q4 — RÉPONDUE le 2026-12-11 (9 h 03 Paris, « vasy ») : exception nominative 0045 ajoutée (voir STATUS.md)**. Texte initial : **(bloquante pour `run-5c` et `run-5da`)** : la migration `0045_species_combes_additions.sql` (lot 4C-D6,
  2026-12-10) est refusée par le garde-fou du périmètre figé 5C au motif « P2 ref.species_group ». Analyse : 0045 n'insère
  que dans `ref.species` et `ref.species_name` ; la seule occurrence de `species_group` est le nom de la colonne de
  `ref.species` dans la liste de colonnes de l'`INSERT` (la table `ref.species_group` n'est pas touchée). Faux positif
  très probable. Deux corrections possibles, à décider par l'utilisateur (aucune n'est appliquée) : (a) exception
  nominative épinglée pour 0045, sur le modèle de 0030 (empreinte SHA-256 du fichier du dépôt :
  `e25fd2fb126878a3e68311be85d35076e534a8f160c2349f826b68572a5e34c8`), recommandée car la plus étroite ; (b) révision du
  motif P2 pour ne plus compter un nom de colonne, qui élargirait le garde-fou à toutes les migrations futures.
