# PSG-G15 — Classeur officiel des tableaux du formulaire CNPF 2026 : CADRAGE (2026-12-11)

**Statut : proposé le 2026-12-11 vers 16 h 25 (Paris), après la question de François « On fait quoi maintenant ? » ;
accepté par sa règle permanente (« prends toujours les meilleures décisions et prends-les tout seul », 2026-12-10,
11 h 07 UTC), comme G13 et G14. François peut l'arrêter ou le modifier à tout moment.**

## 1. Point de départ

Le formulaire de PSG du CNPF, version 2026, a deux parties : les textes (`PSG-IFC-textes-2026.docx`) et un classeur de
tableaux (`PSG-IFC-tableaux-2026.xlsx`, sha256 23103819…, 12 feuilles). Le brouillon Word de l'application suit les
textes et dessine ses propres tableaux ; le dossier déposé doit porter **les tableaux du CNPF eux-mêmes**. Feuilles du
classeur :

| Feuille | Contenu | Ce que l'application sait déjà |
|---|---|---|
| page 10-1, 10-2, 10-3 | types de peuplement par parcelle (20 colonnes de parcelles au plus, totaux) | classement 4.4 (G14), validé pour les Combes le 11/12 |
| page 14-1 | coupes et travaux, taillis simple et mélange futaie taillis | programme saisi (feuilles « Coupes » et « Travaux ») |
| page 15-1 | conversion en futaie régulière | idem |
| page 13-2 | futaie irrégulière et conversion en futaie irrégulière | idem |
| page 18-1 | futaie feuillue régulière | idem |
| Page 19-1 | futaie résineuse et futaie mixte | idem |
| Page 21-1 | peupleraie, noyeraie | (aucune aux Combes) |
| Page 17 | autres travaux d'amélioration (parcellaire, desserte, boisement…) | réponse 5.3-1 |
| Annexe 1, Annexe 1(2) | parcelles cadastrales, un bloc par commune | 27 parcelles, 2 communes (reconstruction) |

Ce qui manque pour remplir les tableaux de coupes et travaux : **dans quel tableau** va chaque unité (son traitement) et
**dans quelle colonne** va chaque coupe ou chaque travail, car le programme des Combes garde les libellés de l'ancien
PSG (« coupe de bois de chauffage », « coupe de conversion en futaie irrégulière », « visite diagnostic »…), qui ne sont
pas ceux des colonnes du formulaire.

## 2. Proposition

Deux côtés, comme G13 et G14 :

1. **Côté application, déterministe** — `tooling/psg/tableaux_cnpf.py` remplit une **copie** du classeur de référence
   (empreinte vérifiée) :
   - mise en forme, fusions, zones d'impression et formules du CNPF conservées ; seules les cellules de saisie
     reçoivent une valeur ; les résultats des formules sont recalculés par l'outil et Excel les recalcule à l'ouverture ;
   - **pages 10-1 à 10-3** : une colonne par parcelle forestière, surfaces par ligne de la nomenclature d'après le
     classement 4.4 (même module que G14, classes de hauteur lues sur le LiDAR) ; plus de 20 parcelles : refus motivé ;
   - **Annexe 1** : une feuille ou un bloc par commune (section, numéro, lieu-dit, surface comprise dans le PSG,
     parcelle forestière correspondante) ; engagements fiscaux et DEFI d'après les réponses A1 ; nom du propriétaire et
     date d'établissement laissés vides tant que la fiche ne les donne pas ;
   - **tableaux de coupes et travaux** : une ligne par année et par unité (coupe et travaux de la même année réunis
     quand ils vont dans des colonnes différentes), surface dans la colonne retenue, taux de prélèvement et OLD
     repris du programme, libellé d'origine et observations dans la colonne « Observations » ; feuilles de suite
     (« page 13-2 (2) »…) quand les lignes du modèle ne suffisent pas ;
   - **Page 17** : les lignes proposées, sur les natures du modèle ;
   - une feuille finale « À lire (application) » : sources et empreintes, état de chaque partie (validée ou
     proposition), cases laissées vides et pourquoi, contrôles des totaux, surfaces non reportées en colonne,
     corrections apportées au modèle.
   - Contrôles du fichier de répartition : chaque unité du programme a un tableau ; tableau cohérent avec le traitement
     de l'itinéraire SRGS déclaré (correspondance de libellés entre les en-têtes de la matrice du SRGS et les titres de
     traitement du formulaire : taillis et mélange futaie taillis vers 14-1, conversion en futaie régulière vers 15-1,
     futaie irrégulière et conversion en futaie irrégulière vers 13-2, futaie régulière vers 18-1 ou 19-1 selon la
     ligne 4.4 feuillue ou résineuse) ; chaque libellé du programme rangé dans une colonne existante du bon tableau
     (coupe dans une colonne de coupe, travail dans une colonne de travaux) ou, avec un motif, en observation seule ;
     chaque choix sourcé.
2. **Côté agent** — l'assistant écrit `data/combes/tableaux-cnpf-2026-12-11/repartition.json` : tableau de chaque
   unité, colonne de chaque libellé, OLD par défaut d'après la réponse 3.5-3, lignes de la Page 17, avec les sources ;
   marqué « lecture IA, non vérifiée ». Tant que François ne l'a pas validé par écrit, chaque tableau de coupes porte
   la mention « proposition de l'assistant, lecture IA, non vérifiée, à valider par le rédacteur ».

## 3. Garde-fous

- Aucune valeur inventée : une case sans donnée reste vide et figure dans « À lire » ; aucun taux, aucune surface,
  aucune date ajoutés.
- Le classeur de référence n'est jamais modifié ; la copie est produite hors git (`data/`), octet pour octet identique
  à chaque relance.
- Les données personnelles (nom, adresse, signature) ne sont jamais tapées par l'assistant.
- Toute correction d'une formule manifestement fausse du modèle est limitée, écrite dans « À lire » et dans la preuve.
- La correspondance SRGS vers formulaire ne produit aucune valeur : elle refuse une répartition incohérente.
- Peupleraie, noyeraie, libre évolution avec coupes, typologie des chênaies (types .1 à .9) : refus motivé ou case
  vide, pas de remplissage approximatif.

## 4. Critères d'acceptation

1. Tests : écriture de cellules (case vide, case déjà remplie, case ou ligne absente), recalcul des formules (sommes,
   formules partagées, renvois entre feuilles), contrôles du fichier de répartition (unité sans tableau, tableau hors
   liste ou incohérent, libellé non rangé, colonne inexistante ou du mauvais genre, observation seule sans motif,
   source absente, marque « lecture IA » absente, validation incomplète), feuille de suite, sortie identique à la
   relance.
2. Combes : totaux des pages 10 égaux au tableau 4.4 (25,81 ha) ; totaux des tableaux de coupes et travaux rapprochés
   du programme (coupes 64,12 ha, travaux 92,96 ha), écarts expliqués dans « À lire » ; classeur ouvert par Excel sans
   réparation, rendu vérifié en PDF.
3. Brouillon Word inchangé.
4. Preuves locales dans `docs/step-5/evidence/local-psg-g15-2026-12-11/` ; exécution locale, PAS une validation Docker.

## 5. Hors périmètre

Les textes du formulaire (docx), la notice DFCI, les signatures, le choix des traitements ou des coupes, toute
modification de la base ou des écrans.

## 6. Résultat (2026-12-11, fin d'après-midi) — réalisé, local, PAS Docker

Cadrage accepté par la règle permanente de François (« prends toujours les meilleures décisions et prends-les tout
seul ») ; réalisation le même jour.

- **Outil** `tooling/psg/tableaux_cnpf.py` (`psg-g15@1`, bibliothèque standard) : édition du classeur au niveau de son
  XML (style des cases conservé, case ou ligne absente insérée à sa place, refus d'écrire sur une formule), recalcul
  des sommes du modèle (formules partagées et renvois entre feuilles compris ; tout autre calcul refusé), feuilles de
  suite, feuille « À lire (application) », sortie identique à la relance. 6 tests (PG60 à PG65) ; suite complète 88/88.
- **Unités imposées par le modèle** (constat à l'ouverture dans Excel) : les formats `#0"ha" 00"a"` des pages 10, des
  tableaux de coupes et travaux et de la page 17 attendent des **ares**, ceux de l'annexe 1 (`… 00"ca"`) des
  **centiares**, et les taux `0%` une fraction. Conversion d'unités exacte (1 ha = 100 a = 10 000 ca), écrite dans
  « À lire » ; aucune autre transformation des surfaces.
- **Écarts au § 2, décidés en réalisation** :
  - colonne « Observations » : une note courte par libellé (fichier de répartition) au lieu du libellé d'origine et
    des observations internes du programme, trop longues pour la colonne ; hauteur de ligne agrandie quand la note
    tient sur plusieurs lignes (jamais réduite) ; correspondance complète des libellés dans « À lire » ;
  - OLD : aucune valeur par défaut. La réponse 3.5-3 conclut à l'absence d'obligation mais demande une confirmation
    de la DDT : les colonnes OLD restent vides et figurent dans les cases à compléter ;
  - en-têtes de l'annexe 1 : réponse courte (« aucun », ou la réponse si elle tient sur la ligne), réponse entière
    dans « À lire ».
- **Correction du modèle**, limitée et écrite dans « À lire » : totaux D45 et E45 de « Annexe 1(2) », qui sommaient
  D16:D44 et E16:E44 (lignes et total du premier bloc compris), ramenés à D30:D44 et E30:E44. L'anomalie
  `SUM(E18:E19)` de « Page 21-1 » (tableau des plantations, non rempli) est laissée telle quelle.
- **Combes** : répartition proposée par l'assistant (lecture IA, **non validée**) dans
  `data/combes/tableaux-cnpf-2026-12-11/repartition.json` (23 unités, 29 libellés) : futaies et peuplements en
  conversion vers l'irrégulier (itinéraires 1.3 et 4.2) dans la page 13-2 ; taillis en conversion (5.1) dans la page
  15-1 ; douglas réguliers (1.2) dans la page 19-1 ; robinier, frêne, chêne (1.1 et 1.2) et plantations feuillues de la
  parcelle 9 (5.2 et 6.1) dans la page 18-1 ; visites diagnostic en observation seule (aucune colonne). Classeur
  `Tableaux_CNPF_PSG_Combes_v1.xlsx` (sha256 `426cda95d9fb…`, hors git) : 15 feuilles ; pages 10 = 25,81 ha ;
  coupes en colonnes 64,12 ha (= programme) ; travaux 67,36 ha en colonnes + 25,60 ha de visites en observation
  = 92,96 ha (= programme) ; ouvert par Excel sans réparation, PDF de 19 pages relu.
- **Brouillon Word** v22 identique octet pour octet à la relance.
- Preuves : [evidence/local-psg-g15-2026-12-11/](evidence/local-psg-g15-2026-12-11/README.md).

Reste à François : valider (ou corriger) la répartition des coupes et travaux dans les colonnes du formulaire ; nom du
propriétaire et date d'établissement de l'annexe 1 ; confirmation OLD par la DDT.
