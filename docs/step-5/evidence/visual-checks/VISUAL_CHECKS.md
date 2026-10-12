# Lectures visuelles archivées (étape 5C, lot T2a)

Date : 2026-10-04. Fichier lu : `srgs-cnpf-bfc-version-web.pdf` du lot verrouillé `fr-bfc-srgs-2023` (5B), dont le
SHA-256 a été vérifié contre le verrou avant le rendu :
`6484747ad4bc1377cd93e227372197c6da161d911a0bde10824ca5c19aace37d`.

**Méthode.**

- Rendu par `pdftoppm` (poppler 24.02.0) : pages entières à 90 ou 110 dpi, recadrages à 220 dpi.
- Chaque image a été examinée visuellement, en plus de l'extraction texte (`pdftotext`).
- Les images sont reproductibles avec la même version de poppler ; seuls les fichiers archivés ici, d'empreinte figée
  dans le manifeste T2a (`block_evidence`), font foi.

| Image | Commande | SHA-256 |
| --- | --- | --- |
| `srgs-p76-076.png` | `pdftoppm -f 76 -l 76 -r 90 -png` | `6880b1e78f04a6e2024b941b5b2709103e1a8fa62d150aa864cf24e2c9cb98c1` |
| `srgs-p76-table-coupes-regeneration.png` | p. 76 à 220 dpi, recadrage du tableau | `36623c1ab01744b9c0cc83fdf8bbdba90b8731b0c14db7062607e4aa5d58991c` |
| `srgs-p77-077.png` | `pdftoppm -f 77 -l 77 -r 110 -png` | `e888b0810297ed4a5eb113a237dfc05af9aff0e8735da832005a5e154bd1b9ac` |
| `srgs-p77-table-densites.png` | p. 77 à 220 dpi, recadrage du tableau | `e9e974fa97974296514a2c1c50d903055221612007756c3c85baf5c9f2e88642` |
| `srgs-p81-081.png` | `pdftoppm -f 81 -l 81 -r 90 -png` | `ea576e7ed1defceeb14e37adc29d6aee3881a12eb3ebe82c688495ad61afed96` |
| `srgs-p86-086.png` | `pdftoppm -f 86 -l 86 -r 110 -png` | `d92991a4c08bbea57ce720b176157c8e597ac9b8869bddb67b4761d8cbbc77ec` |
| `srgs-p86-fiche41-regles.png` | p. 86 à 220 dpi, recadrage des Règles à respecter de la fiche 4.1 | `d6a8c6b24741d642e35945a72678467dd9ce98bfbf8b76107d5cbbb5496b5590` |
| `srgs-p86-fiche42-regles.png` | p. 86 à 220 dpi, recadrage des Règles à respecter de la fiche 4.2 | `cad17eb142f747f6873f03d6e3bb63fdba626c602c9a04bad262634c9750b178` |
| `srgs-p89-089.png` | `pdftoppm -f 89 -l 89 -r 90 -png` | `87e8cb8d3a1210ed36d93226ef7c9c2c5b723403a2df8263f28e0d85f5237e61` |
| `srgs-p90-090.png` | `pdftoppm -f 90 -l 90 -r 90 -png` | `6b73282d4f4eca1fd914f2cbcd4eebe819b7e0bd81b0bf10d69a9a12b87f3cf8` |
| `srgs-p91-091.png` | `pdftoppm -f 91 -l 91 -r 90 -png` | `5c8633ccabed0788933dbb07b3f6e07808d0a043ff7431cf0cec61826277b24e` |
| `srgs-p92-092.png` | `pdftoppm -f 92 -l 92 -r 90 -png` | `e5cfd4cb35c12206f8a2a8a9a7f7c15a3a7ac5dc010b24f6a5377f06b749391c` |
| `srgs-p94-094.png` | `pdftoppm -f 94 -l 94 -r 90 -png` | `94d9a073c9a64dd62d8837a17d6c98d1ead1ab095b0a119ee197e7e8a541ac83` |
| `srgs-p95-095.png` | `pdftoppm -f 95 -l 95 -r 90 -png` | `f59abbb1403afbe2d8d84959b12955ea867f19a7359ec13f8ef5877417242a88` |

## Page 77 — fiche 1.2, tableau des densités objectif (décision D6, R0310)

**Constats** :

- **En-têtes de colonnes** : « Densité initiale de plantation » | « Stade » | « Densité objectif de tiges d'avenir ».
- **Lignes**, telles qu'écrites :

  | Densité initiale de plantation | Stade | Densité objectif de tiges d'avenir |
  | --- | --- | --- |
  | Supérieure à 400 t/ha | Fin de stade fourré - gaulis | Au moins 300 t/ha |
  | Entre 120 et 400 t/ha | Fin de stade gaulis | Au moins 100 t/ha |
  | Inférieure à 120 t/ha (noyers, merisiers…) | Fin de stade perchis | Au moins 55 t/ha |

- **Cellule fusionnée** à droite des trois lignes : « Ces densités incluent d'éventuels semis naturels d'avenir pour des
  essences objectifs en station ».
- **Position** : le tableau est situé sous l'intitulé « RÈGLES À RESPECTER » de la fiche 1.2. Il y est annoncé par
  « tous travaux permettant d'obtenir les densités de tiges d'avenir suivantes (cf. tableau ci-dessous) ».
- **Bornes** :
  - 120 et 400 apparaissent dans les trois libellés de classe ;
  - les classes extrêmes sont strictes (« Supérieure à », « Inférieure à ») ;
  - la classe médiane est « Entre 120 et 400 ». Elle est lue inclusive : c'est la seule lecture sans trou à 120 et à
    400. Cette lecture est consignée dans la note de R0310.
- **Minima** : 300, 100 et 55 t/ha, précédés de « Au moins » (bornes larges).
- **Stade** : **démontré**, un stade explicite par classe. R0310 est donc transcrite, et le stade est porté par trois
  variables distinctes, une par stade.

## Page 76 — fiche 1.1, tableau des coupes de régénération (R0304, R0306, R0307, R0308, R0373, R0374)

**Constats** :

- **En-têtes** : « Coupes » | « Prélèvement » | « Rotation & commentaires ».
- **Lignes**, telles qu'écrites :
  - Ensemencement | 25 à 50 % de V ou G de futaie (+ sous-étage si existant) | Si possible année fructifère ou semis acquis ;
  - Secondaire(s) (0 à 3) | 30 à 50 % de V ou G restantes | 2 à 6 ans en conditions favorables, sinon 6-8 ans / Moduler / station & essences ;
  - Définitive | Reliquat des tiges * | 2 à 6 ans ;
  - Bandes successives | 100 % des bandes coupées * | 3 à 6 ans ; régénération sur toute la surface < 20 ans ;
  - Bandes alternes | 100 % des bandes coupées * | 3 à 10 ans ; régénération sur toute la surface < 10 ans ;
  - Unique | Coupe unique | Possible si année fructifère ou semis acquis.
- **Renvoi** : « * sauf éventuelles sur-réserves ou arbres « bios » conservés ».
- **Position** : le tableau est situé dans le bloc « RÈGLES À RESPECTER ». Il y est annoncé par « Coupes : rotations et
  taux de prélèvements à respecter » et « Coupes de régénération : Voir tableau ci-dessous ».
- **Cellule « Rotation & commentaires » des bandes** : elle contient deux prescriptions séparées par « ; », la rotation et
  la durée de régénération de toute la surface. C'est le fondement matériel de l'atomisation D3 (R0373, R0374).

## Page 81 — fiches 2.3 / 2.4 et encadré NB (R0327)

**Constats** :

- La phrase « NB2 : un reboisement après exploitation d'une peupleraie, destiné à être traité en taillis, est un itinéraire
  « taillis » et doit faire l'objet d'un argumentaire car il s'agit d'une régression » est dans un **encadré séparé**,
  placé sous les fiches 2.3 et 2.4.
- Elle n'est **pas** dans un bloc « Règles à respecter » (fiche 2.4 : « Règles à respecter : Voir Fiche 1.3 ou Fiche 3.1
  (selon configuration) »).

**Conséquence** : R0327 n'est pas transcrite en T2a. La force normative d'une formulation impérative hors des blocs
relève d'AMB-01 et demande une décision humaine.

## Page 86 — fiches 4.1 et 4.2, Règles à respecter (AMB-30, R0342 / R0343)

**Constats**

- **Fiche 4.1.** Bloc « RÈGLES À RESPECTER », en **prose**, sans tableau :
  - « ► Coupe de préparation à la conversion : prélèvement < 25 % de V ou G de la futaie et du taillis. » ;
  - « Pour la première intervention avec cloisonnement, prélèvement dans le taillis jusqu'à 50 % de V ou G. » ;
  - « Rotations : 6 à 15 ans. Le couple prélèvement - rotation doit permettre d'augmenter progressivement le capital de
    la futaie. »
- **Fiche 4.2**, même page, bloc « RÈGLES À RESPECTER » : sous « Coupes d'amélioration (préparation de conversion) »,
  deux puces distinctes :
  - « futaie : prélèvement < 25 % de V ou G ; rotations : 6 à 15 ans » ;
  - « taillis : furetage, avec 1ère intervention pouvant prélever jusqu'à 50 % de V ou G, les suivantes moins de 25 % ».

**Conclusion**

- La mise en page de la fiche 4.1 ne sépare pas la futaie du taillis : la structure ne lève pas l'ambiguïté.
- Trois indices favorisent la lecture « 25 % par compartiment », sans la prouver :
  - la séparation explicite de la fiche 4.2 ;
  - l'exception propre au taillis ;
  - la phrase sur le capital de la futaie.
- AMB-30 reste ouverte ; aucun identifiant n'est attribué.

**Constat incident (P-SRGS-078, p. 81)** : déjà consigné ci-dessus. R0327 est désormais rattachée à AMB-01 dans
l'inventaire.

## Pages 89 à 95 — fiches 5.1, 5.3, 5.5.1, 5.5.2, 6.2, 6.5 (lot T2b)

Chaque énoncé transcrit en T2b est situé dans le bloc « RÈGLES À RESPECTER » de sa fiche. Leurs localisateurs
d'inventaire le nomment déjà : aucune `block_evidence` n'est nécessaire.

| Page | Fiche | Constats |
| --- | --- | --- |
| 89 | 5.1 | « ► Coupes : Coupe de détourage, balivage et d'amélioration : prélèvement < 30 % de V ou G total (< 50 % avec cloisonnements). Rotations : 4 à 15 ans. Le couple prélèvement - rotation doit permettre d'augmenter progressivement le capital de la futaie. » |
| 90 | 5.3 | Titre « FICHE 5.3 » lisible sur le rendu. L'extraction texte le restitue « F I CH5.3 », chaîne utilisée comme citation et dont la présence est contrôlée. « ► Coupes d'amélioration : prélèvement avec 1ère intervention (dont cloisonnements) pouvant prélever jusqu'à 50 % de V ou G, les suivantes moins de 25 %. Rotation : 4 à 15 ans. Le couple … » ; puis « ► Travaux : des visites … Ces « visites diagnostic » sont planifiées dans le programme des travaux » (source supplémentaire de R0318, DB-4). |
| 91 | 5.5.1 | « ► Coupes : prélèvement < 50 % de V ou G. Rotation de 20 à 50 ans en fonction des enjeux, des stations et des essences. » |
| 92 | 5.5.2 | « ► Coupes : coupe rase dont la rotation de 20 à 50 ans selon la fertilité des sols. » La phrase « Dans le cas d'une plantation destinée à être traitée en taillis et selon l'essence, possibilité d'avancer la première coupe à partir de 6 ans … (puis rotation de coupe normale) » est en **italique**, sous « ► Travaux » et non sous « ► Coupes », dans le bloc « RÈGLES À RESPECTER » (AMB-34). |
| 94 | 6.2 | « ► Coupes de balivage / amélioration : prélèvement < 20 % de V ou G total (< 30 % avec cloisonnements). Rotations : 4 à 15 ans. Le couple … » ; la fiche 6.3 ne contient que des renvois (fiches 3.1 et 5.3). |
| 95 | 6.5 | « ► Coupes : rotation de 20 à 50 ans selon la fertilité des sols. ► Renouvellement et travaux : Voir Fiche 5.5.1 ou Fiche 5.5.2 » (renvoi non transcrit). |

La phrase « Le couple prélèvement - rotation doit permettre d'augmenter progressivement le capital de la futaie »
apparaît exactement aux p. 86 (4.1), 89 (5.1), 90 (5.3) et 94 (6.2), et nulle part ailleurs dans le document (recherche
dans le texte extrait). Elle est inventoriée sous R0377 à R0380 (DB-5).

