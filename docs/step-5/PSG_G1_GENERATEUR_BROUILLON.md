# PSG-G1 — Générateur de brouillon de PSG (Word) — 2026-12-10

**Statut : LOCAL UNIQUEMENT (non intégré à une campagne Docker), brouillon NON VALIDÉ.**

## 1. Décision et cap

- 2026-12-10, 16 h 28 UTC, François : « Commençons déjà par faire de cette application un générateur de plan de gestion »,
  la partie gestion forestière viendra ensuite. 16 h 39 UTC : « vasy » sur l'ordre proposé (étape 1 : générateur ;
  2 : fiche de saisie de ses textes et choix ; 3 : programme de coupes et travaux ; 4 : milieu naturel sourcé ;
  5 : cartes ; 6 : diagnostic et choix des essences). But final rappelé : l'application doit proposer les meilleurs
  choix sylvicoles à partir de toutes ses données (sol, peuplements, station, flore, zone).
- 16 h 45 UTC : François fournit 5 documents du CNPF. Décision de l'assistant (délégation du 10/12) : la trame du
  générateur est le **formulaire de PSG du CNPF, version 2026**, plutôt que la structure du PSG 2026-2045 des Combes.

## 2. Sources (hors git : `data/reference/cnpf-psg-2026/`, empreintes dans la preuve)

| Fichier | Contenu |
|---|---|
| `PSG-IFC-textes-2026.docx` | formulaire de PSG, version 2026 (rubriques I à V, page de signature, annexes obligatoires) |
| `PSG-IFC-tableaux-2026.xlsx` | tableaux p. 10 (répartition des types par parcelle), coupes et travaux par traitement, p. 17, annexe 1 |
| `notice_psg_2016_a4.pdf` | notice de rédaction (égalité des surfaces, tableau des coupes non réalisées obligatoire…) |
| `ce_quil_faut_savoir_avant_rediger_son_psg_2018.pdf` | contenu réglementaire (R.312-4, arrêté du 19 juillet 2012), procédure d'agrément |
| `2026_CNPF_Notice_DFCI_IFC.pdf` | volet DFCI (classement L.132-1 obligatoire, équipements DFCI, OLD) |

**Réserve** : ces documents sont ceux de la délégation **Île-de-France – Centre-Val de Loire**, pas de
Bourgogne-Franche-Comté. Le contenu obligatoire est national ; la liste des traitements et les numéros de fiches SRGS
sont régionaux et ne sont **pas** repris comme règles pour les Combes (rubrique 5.1 « à compléter », SRGS de la région).
Version BFC demandée à François.

## 3. Outil

`tooling/psg/build_psg_docx.py` (bibliothèque standard Python, sortie déterministe) :

- entrées : export de reconstruction foncière (`export.json`), dossier `db4c_*` de l'inventaire (run **strict** unique,
  estimateur par ratio), décisions enregistrées (`dc301.json`) ;
- sortie : `.docx` (titres Word navigables, pied de page « BROUILLON … non validé ») et manifeste JSON
  (statut de chaque rubrique : `rempli` / `partiel` / `a_completer`, contrôles de surface).

Règles : aucune valeur inventée ; motif `NOT_COMPUTABLE` repris tel quel ; chaque rubrique non remplie porte un
encadré « À COMPLÉTER » qui liste ce qui manque ; aucun texte d'un PSG existant n'est recopié ; le contrôle de la notice
(surfaces des parcelles, des types et de l'annexe 1 égales à la surface de la forêt) affiche les écarts sans les
corriger. Les hauteurs de grume données par François (8–10 m feuillus, 15–20 m résineux, de mémoire) ne sont **pas**
utilisées : le formulaire classe la futaie par hauteur **totale**.

## 4. Résultat sur les Combes (brouillon hors git, `data/combes/psg-2026-12-10/`)

25 rubriques : 0 remplie entièrement, 6 partielles (1.1, 1.3, 2.1, 4.3, 4.4, annexe 1), 19 à compléter.
Contrôle de surface : déclarée 25,8179 ha ; annexe 1 25,8180 ha ; parcelles forestières 25,8178 ha ;
types de peuplement 25,81 ha (surfaces d'UG arrondies à 0,01 ha dans la source).
Le document s'ouvre dans Word (11 pages), vérifié par conversion PDF locale.

## 5. Contrôles (`tooling/psg/test_build_psg_docx.py`, données d'essai fictives)

PG01 structure complète et ordre des 25 titres ; PG02 sortie déterministe ; PG03 valeurs reprises sans invention
(run non strict ignoré, motif repris, seuil d'affichage 5 %) ; PG04 décision de guide reprise, ignorée si remplacée ;
PG05 refus si plusieurs runs stricts ; PG06 sans pente ; PG07 mutation : statut faux détecté ; PG08 mutation : écart de
surface signalé. Local : 8/8 ; brouillon des Combes conforme (`evidence/local-psg-g1-2026-12-10/`).

## 6. Suite

Étape 2 : fiche de saisie (Excel) des textes et choix de François, reprise telle quelle et signée comme ses décisions.
