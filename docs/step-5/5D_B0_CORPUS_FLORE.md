# 5D-B0 — Audit et conception du corpus flore forestière

> **Statut proposé : 5D-B0 — AUDIT DU CORPUS FLORE VALIDÉ POUR LA CONCEPTION TECHNIQUE, NON VALIDÉ JURIDIQUEMENT.**
> Aucune implémentation, aucune migration, aucune table, aucun import, aucune donnée insérée en base.
> Aucune validation juridique. Aucune validation botanique ou relecture experte n'est simulée. Les droits de diffusion ne sont pas résolus.
> Les grilles ont une signification fonctionnelle fournie par l'utilisateur (section O). Toute autre interprétation dont la légende n'est pas établie reste NON_EVALUABLE.

Historique de ce document :

| Version | Date | Objet |
|---|---|---|
| v1 | 2026-10-06 | audit initial du corpus (295 pages) |
| v2 | 2026-10-06 | mise à jour et clôture : identité de l'ouvrage vérifiée (C1), signification des teintes fournie par l'utilisateur (C2), stratégie de corpus propre à l'application et de diffusion (C3), reclassement de C4, invariants, feuille de route |

---

## A. Résumé exécutif

- Le dossier contient **16 PDF, 295 pages, ≈ 2,0 Go**. Ce sont des **photographies de pages**, sans couche texte.
- Les 295 pages se répartissent en :
  - **290 fiches espèces** ;
  - **3 pages de méthode** (folios 26, 27, 28–29) ;
  - **1 tableau** (folios 668–669) ;
  - **1 doublon de capture** (folio 723).
- Les fiches portent sur **290 taxons distincts tels qu'imprimés**, dans **≈ 81 familles** et **≈ 155 genres**. Le gabarit de fiche est **très homogène**.
- **Ouvrage identifié (C1 — RÉSOLU)** : *Flore forestière française — Guide écologique illustré — Tome 1 : Plaines et collines*, nouvelle édition (2018), Institut pour le développement forestier (IDF / CNPF). Auteurs : J.-C. Rameau, D. Mansion, G. Dumé, C. Gauberville. ISBN 978-2-916525-47-1. Le détail des vérifications et des métadonnées encore incertaines est en section V.
- **Grande grille écologique** : « Fig. 3 – Écogramme combinant les gradients trophique et hydrique… » (folio 26). C'est la **méthode écologique source**. La table du gradient hydrique est au folio 27.
  - Matrice : **8 lignes physiques** (XX, X, m sur deux sous-lignes, f, h, hh, H) × **6 colonnes** (AA, A, aa, a, n, b).
- **Teintes des petites grilles (C2 — RÉSOLU FONCTIONNELLEMENT)** :
  - DARK = OPTIMAL ;
  - LIGHT = TOLERATED ;
  - WHITE = OUTSIDE_RANGE.
  - Provenance : **USER_PROVIDED_INFORMATION**. La corroboration par l'ouvrage reste **PENDING**, mais ne bloque pas.
- **Droits (C3 — STRATÉGIE DE DIFFUSION À SÉCURISER)** :
  - le corpus structuré propre à l'application peut être construit ;
  - les données issues exclusivement de l'ouvrage portent `rights_status = RIGHTS_REVIEW_REQUIRED` avant toute diffusion externe massive.
- **Tables flore (C4 — OUVERT, NON BLOQUANT)** : la base n'a toujours aucune table adaptée. Cela bloque uniquement l'import définitif en base, pas le référencement ni la conception.
- **Stratégie retenue** : PDF source → analyse → extraction des **seules informations fonctionnelles** → structuration → normalisation → corroboration par d'autres sources → **corpus propre à l'application PSG**. Ce n'est **pas** une copie numérique de l'ouvrage (sections AJ, AK).
- **Décision : B — OUI SOUS CONDITIONS. Le référencement manuel peut continuer** (section AG).
- **Prochain lot recommandé : 5D-B0a — Stabilisation du format source flore.** Il n'est pas commencé ici.

---

## B. Chemin du corpus source

| Élément | Valeur |
|---|---|
| Dossier source (poste utilisateur) | `C:\Users\franc\Desktop\Psg données\Flore forestière` |
| Mode d'accès | lecture seule, via le lien de session vers l'ordinateur de l'utilisateur |
| Modifications apportées aux PDF | **aucune** (ni déplacement, ni renommage, ni compression, ni copie dans le dépôt) |
| Copie dans le dépôt | **aucune** ; `data/` reste hors git |
| Dérivés temporaires | aperçus JPEG basse résolution (gris, 1500 px, qualité 55) dans `C:\Users\franc\Downloads\_tmp_5DB0_apercus` (295 fichiers, ≈ 50 Mo). Servent uniquement à la lecture visuelle. **Hors dépôt.** L'utilisateur peut les supprimer. |
| Dérivés côté session cloud | aperçus, planches-contact, OCR anglais approximatif (tesseract sans modèle français), tableau de relevé. Éphémères, hors dépôt. |

Les PDF sont identifiés ci-dessous par un **identifiant technique D01…D16** (ordre alphabétique du nom de fichier) et par leur **empreinte SHA-256**. Le nom de fichier n'est conservé que comme **étiquette opaque** (section C).

| ID | Étiquette de fichier (opaque) | Pages | Octets | SHA-256 |
|---|---|---|---|---|
| D01 | `177-251.pdf` | 24 | 37 387 281 | ae976b0a28f97fa25c27de9962bf8d304467a0d365819238d4329ff73cb027a7 |
| D02 | `2.pdf` | 16 | 109 734 042 | 85c318603f85623d5075d7917ef0e535566f831bf5dd71b207f8ff9a003b735b |
| D03 | `251-311.pdf` | 24 | 37 993 672 | 6a107808066cde49ea04c7d02fa575dbccbc784f988b4ade6aead140cd6ceea3 |
| D04 | `ANOM DONTACÉES.pdf` | 20 | 164 096 889 | bf5caf2a4e11d109bd868cff5223f4a9570105cc483ae90d946bc371d6901fed |
| D05 | `BÉTULACÉES.pdf` | 23 | 214 140 885 | ff1aafbaf645089df3978b17c57c6d9ae9b7bcd4c81ad3465ea5e2bebe9f24e5 |
| D06 | `BRACH HECIACEES.pdf` | 24 | 158 279 611 | f8c112cc020a64934315a06b5ebf0bbf59b5e9b62311ad8ac81974dd083ee7ad |
| D07 | `CAPRIFOLIACÉES.pdf` | 19 | 160 944 048 | d591a6a0ca6ee87563ae6790e36601b77fc9c787f6d090aa29f42e82944cd078 |
| D08 | `Document scanné.pdf` | 4 | 5 338 893 | 603ddfff77c8670258d44a6ad1e5c3f888578d6a59f849b1522131e2522241a1 |
| D09 | `MALVACÉES.pdf` | 15 | 100 078 288 | 5e469ea212c8608a37dc033277ad6e487e0cc3e5a94a4d4d444f89a094e07e99 |
| D10 | `NEACÉES.pdf` | 20 | 219 409 398 | d95ab39474b8ca79b59310adee9cd7a18d7fdfe0544729cadf945f2810b1ff33 |
| D11 | `PINACÉES.pdf` | 24 | 179 479 055 | 49160009eeca585882d5961bfe7c03b6d09eb022d94d370a5a5e4e18004f801d |
| D12 | `PSEUDOTSUGA.pdf` | 15 | 110 928 199 | d57a5ba6b93b65c911a7e126d770a2d811f6c8431edc64a77f839991dcf1051e |
| D13 | `ROSACEES.pdf` | 20 | 196 402 218 | 5833a175aea5d000f58fe80d710febee3582176f25455c40ed6adabcc9138403 |
| D14 | `ROSACÉES.pdf` | 7 | 92 878 409 | 0b450f83ce7bbecbc35fbac9c7682350e297c02bf0213826edd9d66cf28f63e1 |
| D15 | `SALICACÉES.pdf` | 19 | 116 816 521 | 085df298e9f22ab3c2ff390e462ec814537d273232b585f5de231a1efa7640cd |
| D16 | `nies alpinum L..pdf` | 21 | 148 957 787 | a9a35a09d867bd80646343e9d505cc02372499ca96f7d97239f17fdf6731331c |

Les empreintes ont été calculées le 2026-10-06 sur le poste de l'utilisateur. Toute référence future à un fichier passe par l'empreinte : un fichier renommé reste le même document, un fichier modifié devient un autre fichier.

---

## C. Règle « nom de fichier ≠ métadonnée »

**Règle absolue appliquée dans tout l'audit :** le nom d'un PDF n'a aucune valeur métier. Il n'en est déduit :

- ni titre, auteur, éditeur, édition ou année ;
- ni plage de pages ;
- ni genre, espèce ou famille ;
- ni territoire, ordre botanique ou type de données ;
- ni source bibliographique, période de validité ou statut réglementaire ;
- ni aucune information écologique.

Toute information métier vient **uniquement** :

- du contenu visible de la page ;
- du folio imprimé ;
- des titres et légendes effectivement présents ;
- des pages de méthode de l'ouvrage ;
- de ce que l'utilisateur fournit explicitement.

Constats qui démontrent la nécessité de la règle (le contenu lu contredit le nom) :

| ID | Étiquette | Contenu réellement lu |
|---|---|---|
| D01 | `177-251.pdf` | folios 179 à 249, avec lacunes. Ni 177 ni 251 ne sont présents. |
| D03 | `251-311.pdf` | folios 253 à 309. Le folio 311 se trouve dans D08. |
| D02 | `2.pdf` | folios 709 à 745, **dans le désordre**, avec un doublon |
| D05 | `BÉTULACÉES.pdf` | 23 fiches de 13 familles, dont 6 Bétulacées seulement |
| D09 | `MALVACÉES.pdf` | 2 fiches Malvacées sur 15 (Tilia), puis Fabacées, Ulmacées, Éricacées, Adoxacées, etc. |
| D12 | `PSEUDOTSUGA.pdf` | 1 fiche Pseudotsuga sur 15 |
| D16 | `nies alpinum L..pdf` | étiquette tronquée. Le contenu commence par *Ribes alpinum* L. et se poursuit sur 6 familles. |
| D13 / D14 | `ROSACEES.pdf` / `ROSACÉES.pdf` | deux étiquettes quasi identiques, contenus disjoints (folios 543–587 et 691–703). Plusieurs familles hors Rosacées dans D13. |
| D08 | `Document scanné.pdf` | contient les **pages de méthode**, pièce maîtresse du corpus |

Conséquence de modèle : le fichier est un **contenant technique** (empreinte, nombre de pages, pages photographiées). L'**ouvrage** est une entité distincte. Son identité est établie par l'utilisateur et par une vérification bibliographique (section V), jamais par un nom de fichier.

---

## D. Documents analysés

Couverture de lecture :

| Niveau de lecture | Pages |
|---|---|
| Lecture visuelle **intégrale** (page entière) | D01 (24), D02 (16), D03 (24), D08 (4), D04 p.1–10, D07 p.11, D13 p.15–17 : **≈ 85 pages** |
| Lecture **en-tête + folio** (famille, genre, taxon, synonymes, noms vernaculaires, folio) | toutes les autres pages : **≈ 210 pages** |
| Recherche plein texte assistée (OCR anglais approximatif) | 257 pages. Sert uniquement à localiser des mots-clés (« trophique », « annexe », « tome », « foncé »…). Jamais utilisée comme source de valeur. |

Contenu par fichier (folios lus sur les pages) :

| ID | Pages | Folios imprimés lus | Nature |
|---|---|---|---|
| D01 | 24 | 179–249 (lacunes) | bryophytes puis fougères |
| D02 | 16 | 709–745 (ordre non séquentiel ; 723 ×2) | ligneux (Pyrus, Quercus, Rhamnus, Rhododendron) |
| D03 | 24 | 253–309 | fougères, prêles |
| D04 | 20 | 81–119 (continu) | bryophytes |
| D05 | 23 | 491–537 | ligneux angiospermes |
| D06 | 24 | 127–177 | bryophytes |
| D07 | 19 | 641–685 + tableau 668–669 | ligneux (Lonicera…Populus) |
| D08 | 4 | 311 ; 26 ; 27 ; 28–29 | 1 fiche fougère + **3 pages de méthode** |
| D09 | 15 | 859–895 | ligneux (Tilia…Vitis) |
| D10 | 20 | 593–637 | ligneux (Fraxinus…Liriodendron) |
| D11 | 24 | 345–401 | gymnospermes |
| D12 | 15 | 403–415 ; 469–485 | gymnospermes puis ligneux angiospermes |
| D13 | 20 | 543–587 | ligneux (Crataegus…Frangula) |
| D14 | 7 | 691–703 | Prunus |
| D15 | 19 | 811–853 | Salix…Tamarix |
| D16 | 21 | 751–809 | Ribes…Salix |

Organisation de l'ouvrage, déduite **uniquement des folios et des intercalaires visibles par transparence** (hypothèse, à confirmer) :

- **pp. ≈ 1–80** : introduction et méthode. Seuls les folios 26–29 sont capturés.
- **pp. 81–≈ 221** : bryophytes. Les genres sont classés par ordre alphabétique (Anomodon → Tortula). Familles en en-tête.
- **pp. ≈ 223–311** : ptéridophytes. Transparence lue au verso : « PTÉRIDOPHYTES Prêles et Fougères principalement ».
- **pp. ≈ 313–415** : gymnospermes. Les folios 313–343 sont absents, intercalaire probable.
- **pp. ≈ 416–467** : transparence « LES ANGIOSPERMES » et « CLÉ GÉNÉRALE DE DÉTERMINATION… ». **Non capturé.**
- **pp. 469–895** : ligneux angiospermes, par ordre alphabétique de genre (Acer → Vitis).
- **après 895** : transparence « LES ESPÈCES HERBACÉES ». **Non capturé.** Les fiches renvoient par ailleurs à un « tome 2 » et à un « tome 3 ». L'ouvrage photographié est le tome 1 (section V).

**Statut : HYPOTHÈSE DE STRUCTURE, NON ÉTABLIE.** Elle ne doit être utilisée ni comme métadonnée ni pour compléter des lacunes.

---

## E. Volume

| Mesure | Valeur | Méthode |
|---|---|---|
| PDF | 16 | inventaire du dossier |
| Pages (fichiers) | 295 | `pdfinfo` + rendu de chaque page |
| Taille totale | ≈ 2,0 Go (2 052 934 076 octets) | `ls` |
| PDF avec couche texte | 0 / 16 | producteur « iOS Version 26.5.2 Quartz PDFContext ». Images seules. |
| Pages « fiche espèce » | 290 | lecture visuelle |
| Pages de méthode | 3 (folios 26, 27, 28–29) | lecture visuelle |
| Pages tableau | 1 (folios 668–669) | lecture visuelle |
| Doublons de capture | 1 (D02 p.1 = D02 p.2 = folio 723) | lecture visuelle |
| Taxons distincts tels qu'imprimés | 290 (un taxon par fiche, aucun taxon répété) | relevé |
| Libellés de famille distincts | 85 bruts, soit **≈ 81 familles** | regroupement des variantes graphiques, des 4 sections de Sphagnum et d'1 en-tête rogné |
| Genres (premier mot du nom imprimé) | ≈ 155 | comptage brut, non normalisé |
| Fiches imprimant au moins un synonyme (« = ») | 140 | relevé |
| Fiches avec mention de protection ou liste rouge relevée | ≥ 29 | relevé partiel : compté sur les fiches lues intégralement |
| Fiches dont la petite grille a **2 teintes** relevées | ≥ 22 | relevé partiel : idem |
| Folios impairs absents dans la plage 81–895 | 118 | calcul, voir annexe 2 |

Répartition par grand groupe (approximation par plages de folios) :

| Groupe | Fiches |
|---|---|
| Bryophytes | 20 + 24 + 19 = 63 |
| Ptéridophytes | 5 + 24 + 1 = 30 |
| Gymnospermes | 24 + 6 = 30 |
| Ligneux angiospermes | ≈ 167 |

---

## F. Structure des fiches

**Gabarit unique** (observé sur toutes les pages lues intégralement), dans l'ordre :

1. **En-tête gauche** : famille en capitales (« ROSACÉES », « FABACÉES (Papilionacées) », « SPHAGNACÉES (section …) »).
2. **En-tête droit** : genre en capitales grasses. Parfois une **variante orthographique entre crochets** (`[Aune]`, `[Pirus]`, `[Buddleia]`, `[salvifolius, salviaefolius]`, `[Evonymus]`).
3. **Nom scientifique** avec auteur, rang infraspécifique éventuel (subsp., var., aggr., s.l., ×) et **synonymes** introduits par « = ».
4. **Nom(s) français**. Le premier est en gras ; des compléments optionnels entre crochets (`Peuplier [hybride] euraméricain`).
5. **Noms étrangers** : « Angl. : », « Néerl. : », « Allem. : ». Parfois « Canada et USA : » ou « USA : ».
6. **Étymologie** (« du grec… », « du latin… », « dédié à… »).
7. **Nota** facultatif : changement de famille, confusion, variété.
8. **CARACTÈRES BIOLOGIQUES** : longévité, forme biologique, sexualité, phénologie, pollinisation, dispersion. Une variante d'intitulé a été relevée : « CARACTÉRISTIQUES BIOLOGIQUES » (folio 301).
9. **CARACTÈRES DIAGNOSTIQUES** : items numérotés 1…n, plus des items non numérotés. Se termine souvent par « Nota. Ne pas confondre avec… ».
10. **DISTRIBUTION GÉOGRAPHIQUE** : texte en tirets, avec une **carte de France** à droite.
11. **DONNÉES AUTÉCOLOGIQUES** : texte en tirets, se terminant par « caractère indicateur : … ». Une **petite grille (écogramme)** est placée à droite.
12. **BIOTOPES, FORMATIONS VÉGÉTALES, PHYTOSOCIOLOGIE** : texte en tirets, syntaxons en gras italique, « souvent avec … ».
13. **USAGES, PROPRIÉTÉS** : texte en tirets. Contient aussi les mentions de protection et de listes rouges.
14. **Folio imprimé** en bas à droite. Toujours impair, car seule la page de droite est photographiée.

Variantes de fiche relevées :

| Code | Variante | Exemples (folio) |
|---|---|---|
| V1 | Fiche bryophyte : carte à **plages grisées** ; forme biologique « bryochaméphyte » | 81–221 |
| V2 | Fiche ptéridophyte : carte à **points** | 241–311 |
| V3 | Fiche ligneuse : carte à points ; **USAGES, PROPRIÉTÉS** développés (bois, sylviculture) ; renvois de page (« voir p. 343 », « p. 715 ») | 345–895 |
| V4 | Rubrique USAGES vide (titre seul) | nombreuses bryophytes (81, 85, 89, 91, 93…) |
| V5 | Petite grille à **2 teintes** | 99, 285, 287, 299, 301, 303, 305, 579, 581, D02 (plusieurs) |
| V6 | Petite grille à **zones disjointes** | 309 (*Pteridium aquilinum*) |
| V7 | Taxon collectif (« aggr. ») ou hybride (« × ») | 769, 785 ; 673, 675, 679 |
| V8 | Noms vernaculaires suffixés « (c) » / « (p) » (signification non documentée sur la page) | 481 |
| V9 | Page de tableau hors gabarit (cultivars de peupliers, avec légende des notes) | 668–669 |

Les **pages d'illustration** (versos, folios pairs) sont **absentes**, à une exception près : le folio 580 est visible en marge de la page 581. Les fiches renvoient pourtant à des numéros de figure (« 1 », « 2 », « 5 », « 6 », « 3 » sur la planche).

---

## G. Taxonomie

Constats (tels qu'imprimés, **sans correction**) :

- Rangs observés : espèce ; subsp. ; var. ; « subsp. … var. … » (*Pinus nigra* … var. *calabrica*, *Salix repens* subsp. *repens* var. *repens*) ; agrégat (« aggr. ») ; « s.l. » (*Cotoneaster integerrimus* Medik. s.l.) ; hybride nothospécifique (« × ») ; section (Sphagnum). Un cultivar est désigné par l'usage (*Populus ×generosa*, « désignés le plus souvent par le nom d'un cultivar »).
- Les auteurs sont imprimés à chaque nom, synonymes compris. Leurs graphies varient : « Dougl. » / « Douglas », « Loud. » / « Loudon ».
- **Coquilles et variantes conservées telles quelles** :
  - « susbp. » (folio 377) ;
  - « Brachytecium » (folio 93) ;
  - « BRACHYTÉCIACÉES » (folios 133, 135) au lieu de « BRACHYTHÉCIACÉES » ailleurs ;
  - « ex. Hedw. » (folio 145) ;
  - « D. Don. » (folio 405).
- **Changements de rattachement signalés par l'ouvrage lui-même** (« Nota : le genre … était auparavant classé dans la famille des … ») : Tilia (Tiliacées → Malvacées), Acer (Acéracées → Sapindacées), Viburnum (Caprifoliacées → Adoxacées), Viscum (Loranthacées → Santalacées), Calliergon (Amblystégiacées → Calliergonacées).
- **Aucune version de référentiel taxonomique n'est citée** sur les pages lues (ni TAXREF, ni autre).

Règles de modèle :

- `source_taxon_name` = chaîne imprimée exacte (genre, épithète, rang, auteur), avec l'en-tête de famille imprimé et la variante entre crochets. **C'est la donnée source.**
- `canonical_taxon` = rattachement **ultérieur** à un référentiel choisi par l'utilisateur (décision AH-1). Il est **candidat**, avec méthode et statut de revue, et n'écrase jamais la donnée source.
- **Pas de rattachement TAXREF dans ce lot, aucun choix de version.**
- Agrégats, hybrides et cultivars sont conservés comme **taxons sources** distincts. Leur correspondance avec un référentiel est une décision ultérieure, ni automatique ni forcée.

---

## H. Synonymes

- 140 fiches impriment une **chaîne de synonymes** introduite par « = ». La longueur va de 1 à 4 synonymes. Exemples : 285 *Gymnocarpium dryopteris*, 4 synonymes ; 293 *Oreopteris limbosperma*, 4 synonymes.
- Les synonymes comprennent :
  - des **noms anciens** (*Quercus pedunculata*, *Picea excelsa*, *Pirus*) ;
  - des **sensu auct.** (« *C. purgans* auct. », « *B. alba* auct. », « *P. quinquefolia* auct. ») ;
  - des **p.p.** (« *F. vulgaris* Spach p.p. », « *C. oxyacantha* (L.) p.p. ») ;
  - des **taxons de rang différent** (« = *P. asplenioides* (L.) Dumort. var. *major* Nees »).
- L'ordre d'impression est porteur d'information : le premier nom est le nom retenu par l'ouvrage. Il est conservé (`position`).
- **Règle : un synonyme est une assertion de la source**, pas une vérité taxonomique.
  - On ne fusionne jamais deux taxons sources au motif qu'un synonyme coïncide.
  - Un nom « auct. » ou « p.p. » ne peut pas servir de clé de rattachement.
  - Un même nom peut apparaître comme synonyme dans une source et comme nom retenu dans une autre (multi-sources, section X).

---

## I. Biologie

La rubrique « CARACTÈRES BIOLOGIQUES » (une fois « CARACTÉRISTIQUES ») contient des énoncés courts en tirets :

- dimensions (« de 5-10 cm », « arbre de 30-40 m ») ;
- longévité ;
- forme biologique (« bryochaméphyte cespiteuse », « mésophanérophyte », « chaméphyte ») ;
- sexualité (« dioïque », « monoïque », « hermaphrodite ») ;
- phénologie (floraison, maturité des capsules) ;
- pollinisation, dispersion ;
- caractères de dynamique (« pionnière », « climacique stationnelle », « nomade »).

Modèle : une assertion par tiret, en **texte source** (sous réserve des droits, section Y), avec une **normalisation facultative** :

- vocabulaire contrôlé de forme biologique ;
- intervalle numérique avec unité ;
- statut de normalisation.

Les intervalles imprimés (« 0,5-0,7(2) cm ») sont conservés tels quels. La valeur exceptionnelle entre parenthèses n'est pas perdue.

---

## J. Diagnostic morphologique

- Les items sont numérotés (1…7). Le texte est en gras sur les caractères clés. Un « Nota. Ne pas confondre avec … » cite des taxons parfois absents du corpus et « décrite dans le tome 2/3 ».
- **C'est du diagnostic d'identification**, pas de l'écologie. Ce n'est en aucun cas un critère de station.
- Modèle : l'item est rattaché à la fiche, avec son numéro imprimé, le texte source (droits), les éventuels **taxons de confusion** (en `source_taxon_name`, non rattachés) et le renvoi « tome n » conservé tel quel.

---

## K. Distribution

- Texte en tirets :
  - fréquence (« très commune », « rare et disséminée ») ;
  - zones (« Vosges, Jura, Massif central ») ;
  - étages (« collinéen et montagnard ») ;
  - altitudes (« de 600 à 1 800 m ») ;
  - chorologie (« circumboréale », « subatlantique », « orophile boréale »).
- **Territoires tels qu'écrits** : mélange de massifs, régions naturelles, anciennes régions administratives et départements. Aucun n'est daté.
- Règle : les mentions géographiques sont des **chaînes sources**. Un éventuel lien vers `ref.territory` est une **décision ultérieure** (5D-B0e), jamais automatique. Une mention régionale ne devient jamais nationale.

---

## L. Cartes

- Une carte de France par fiche, sans légende de carte sur la page :
  - **bryophytes** : plages grises de plusieurs intensités (au moins 2 tons, plus une trame pointillée sur certaines) ;
  - **fougères et ligneux** : **cartes à points**.
- La légende des cartes (signification des tons et des points, source et période des données) **n'a pas été trouvée**. Interprétation **NON_EVALUABLE**.
- Règle : **aucune vectorisation**. Au mieux, plus tard :
  - présence de carte ;
  - type de carte (`teintes` / `points` / `autre`) ;
  - localisation dans la page ;
  - lien vers l'image de la page (pièce jointe, sous réserve des droits).
- La carte n'est **jamais** convertie en aire de présence exploitable.

---

## M. Autécologie

La rubrique « DONNÉES AUTÉCOLOGIQUES » contient des énoncés sur :

- **Lumière** : « héliophile », « photophile à sciaphile », « hygrosciaphile d'ubac ».
- **Climat** : « climat à humidité atmosphérique élevée », « hiver tempéré et humide ».
- **Humus** : « mull calcique à eumull », « moder à mor », « hydromoder à tourbes ».
- **Matériaux, substrats** : « substrats variés, souvent rochers carbonatés ».
- **Sols et régime hydrique** : « sols frais », « sols mouillés à longuement inondés ».
- **Trophie, pH** : « pH acide », « sols pauvres en bases et en azote ».
- **Caractère indicateur** : « acidicline de mésomull », « hygroacidiphile turficole », « neutronitrophile », « xérophile à large amplitude trophique ».

Règles :

- **Valeur source** (texte imprimé) et **valeur normalisée** (vocabulaire contrôlé à définir en 5D-B0c) sont deux attributs distincts. La normalisation ne remplace jamais la source.
- Le **« caractère indicateur » est une assertion distincte**, rattachée à la fiche et à la source. **Ce n'est pas un diagnostic de station.** La page de méthode (folio 27) précise que :
  - les groupes d'espèces indicatrices sont une **synthèse théorique** ;
  - dans une région couverte par un catalogue de stations, il faut utiliser les **groupes écosociologiques régionaux** ;
  - l'approche floristique doit être **accompagnée d'observations pédologiques** (humus, tarière).
- Les termes d'humus (mor, dysmoder, moder, oligomull, mésomull, eumull, mull calcique, mull carbonaté) sont ceux de la Fig. 3. Ils sont conservés tels quels. Leur correspondance avec un référentiel d'humus est une décision ultérieure.

---

## N. Grande grille écologique

**Trouvée.**

| Élément | Valeur relevée |
|---|---|
| Document | D08 (étiquette opaque `Document scanné.pdf`, SHA-256 603ddfff…a1), **page de fichier 2** |
| Folio imprimé | **26** |
| Titre exact | « **Fig. 3 – Écogramme combinant les gradients trophique et hydrique de répartition des espèces** » |
| Axe vertical | libellé « **HUMIDITÉ** » |
| Axe horizontal | libellé « **ACIDITÉ** » |

**Lignes (milieux, de haut en bas)** :

| Milieux (libellé imprimé) | Code | Espèces (libellé imprimé, colonne gauche « Espèces ↓ ») |
|---|---|---|
| très secs | XX | xérophiles |
| secs | X | mésoxérophiles |
| « méso-philes » (entre guillemets dans l'original) | m | mésophiles |
| frais | f | mésohygroclines |
| assez humides | h | hygroclines |
| humides | hh | mésohygrophiles |
| mouillés, inondés | H | hygrophiles |

**Colonnes (milieux, de gauche à droite, intitulé « Milieux → »)** :

| Milieux (libellé imprimé) | Code |
|---|---|
| très acides | AA |
| acides | A |
| assez acides | aa |
| faiblement acides | a |
| neutres | n |
| calcaires | b |

**Classes d'espèces (bandeau supérieur « Espèces → »)**, sur deux rangées décalées, dans l'ordre de lecture :

- rangée 1 : très acidiphiles, méso-acidiphiles, neutro-acidiclines, neutrophiles, calcaricoles ;
- rangée 2 : hyper acidiphiles, acidiphiles, acidiclines, méso-neutrophiles, calcicoles.

La correspondance exacte entre chaque classe d'espèces et chaque colonne n'est **pas biunivoque** : les classes sont décalées entre deux colonnes. Elle est **à transcrire en position**, pas à déduire.

**Formes d'humus (bandeau « Formes d'humus → »)**, de gauche à droite : mor, dysmoder, moder, oligomull, mésomull, eumull, mull calcique, mull carbonaté. Ce sont 8 libellés pour 6 colonnes, alignés en position.

**Sens des gradients** :

- humidité **croissante de haut en bas** (XX → H) ;
- acidité **décroissante de gauche à droite** (AA très acide → b calcaire). La richesse minérale et le pH croissent donc vers la droite.

**Contenu de la grille elle-même** : la Fig. 3 est un **cadre de référence** (axes, codes, libellés). Son intérieur n'a pas été lu comme une donnée de répartition d'espèces. Aucune valeur n'en est extraite.

**Particularité structurelle importante** : dans la Fig. 3 comme dans les petites grilles, **la ligne « m » est double** (deux sous-lignes physiques). La grille compte donc **8 lignes physiques pour 7 codes**, et 6 colonnes. Une teinte peut ne couvrir qu'**une moitié de m** (exemple : folio 99). Voir P.

**Pages associées** :

- **folio 27** (D08 page 3) : « Gradient hydrique » (section O) ;
- **folios 28–29** (D08 page 4) : « Fig. 4 – Position des différents groupes d'espèces indicatrices par rapport à l'acidité et à l'humidité ». 15 écogrammes de groupes, dont certains à 2 teintes, avec ces intitulés imprimés :
  1. Xérophiles (XX) et mésoxérophiles (X) à large amplitude trophique ;
  2. Xérophiles (XX) et mésoxérophiles (X) calcicoles à calcaricoles ;
  3. Calcaricoles ;
  4. Neutrocalcicoles ;
  5. Calciclines ;
  6. Neutrophiles ;
  7. Neutroclines à large amplitude ;
  8. Espèces à très large amplitude ;
  9. Neutronitroclines et neutronitrophiles (x, m) hygroclines (f, h) et hygrosciaphiles ;
  10. Acidiclines de mésomull, mésophiles (x, m) ou hygroclines (f, h) ;
  11. Acidiphiles d'oligomull mésophiles (x,m) ou hygroclines (f,h) ;
  12. Acidiphiles à large amplitude ;
  13. Acidiphiles d'hémimoder et dysmull, de moder, mésophiles (x, m) ou hygroclines (f, h) ;
  14. Acidiphiles de dysmoder ou de mor ;
  15. Mésohygrophiles (hh) et hygrophiles (H).

  Note : « x » minuscule est imprimé dans certains intitulés, alors que le code de ligne est « X ». La graphie est conservée telle quelle.

**Rattachement des petites grilles** : chaque petite grille de fiche est une **observation de cette méthode**. Elle est rattachée au schéma de la Fig. 3 (axes, codes, ordre, sous-lignes de m) et au tableau hydrique du folio 27. Elle n'a pas de schéma propre.

**Gradient horizontal — conservation** (codes AA…b) : pour chaque classe, on garde :

- `trophic_code_source` (AA, A, aa, a, n, b) ;
- `trophic_label_source` : libellé de colonne imprimé dans la Fig. 3 (« très acides », « acides », « assez acides », « faiblement acides », « neutres », « calcaires ») ;
- `trophic_order` : 1 → 6, de gauche à droite ;
- `trophic_normalized_value` : facultatif, dérivé, jamais substitué au libellé.

Le gradient va globalement des conditions **très acides** vers les conditions **calcaires**. **Aucune valeur de pH numérique** n'est associée aux codes : une correspondance code → pH ne sera retenue que si une source la documente explicitement. Aucune ne l'a été dans le corpus lu.

---

## O. Légende et méthode de grille

### O.1 Gradient hydrique — trouvé (folio 27, D08 page 3)

Tableau « Gradient hydrique », colonnes « Symboles / Espèces / État hydrique optimal du milieu » :

| `hydric_order` | `hydric_code_source` | Espèces | `hydric_label_source` (état hydrique optimal, résumé fidèle) |
|---|---|---|---|
| 1 | XX | xérophiles | très sec en permanence |
| 2 | X | mésoxérophiles | sec, notamment l'été |
| 3 | m | mésophiles | bien drainé (ex. pentes) / drainage moyen |
| 4 | f | mésohygroclines | frais |
| 5 | h | hygroclines | assez humide |
| 6 | hh | mésohygrophiles | humide en permanence |
| 7 | H | hygrophiles | inondé en permanence |

Une accolade relie f et h avec la mention « assèchement estival possible (sols hydromorphes) ».

Structure conceptuelle retenue :

- `hydric_code_source` ;
- `hydric_label_source` ;
- `hydric_order` ;
- `hydric_normalized_value` : facultatif.

La normalisation **n'écrase jamais** le libellé source.

**Texte de méthode (folio 27), points relevés** (paraphrasés, pas recopiés) :

- les écogrammes ont été réalisés à partir des connaissances accumulées par les typologies de stations, puis affinés par des experts ;
- les groupes d'espèces indicatrices sont une **synthèse théorique** ;
- ils sont utilisables sur un vaste territoire pour un **premier diagnostic** en l'absence de catalogue ; dans une région couverte par un catalogue de stations, il faut utiliser les **groupes écosociologiques régionaux** ;
- l'approche floristique doit être complétée par des **observations pédologiques** (humus, tarière) ;
- l'« annexe 1 » rassemble les espèces par groupe écologique. Elle est absente du corpus photographié ;
- deux notions sont mentionnées : compensations de facteurs, écotypes.

### O.2 Gradient trophique / acidité

La table détaillée « état trophique optimal » par code AA…b **n'a pas été trouvée** dans les pages photographiées. Les codes restent documentés par les libellés de colonne de la Fig. 3 (section N). Ce point est **IMPORTANT**, pas critique : les codes et leur ordre sont établis.

### O.3 Signification des teintes — information fournie par l'utilisateur

| État source (`shade_source`) | Signification fonctionnelle | Normalisation (`shade_normalized`) |
|---|---|---|
| **DARK** (foncé) | conditions écologiques et édaphiques les plus favorables à l'espèce : son **optimum** dans l'écogramme | **OPTIMAL** |
| **LIGHT** (clair) | conditions acceptées par l'espèce mais moins favorables que la zone foncée : l'espèce peut y fonctionner, ce n'est pas son optimum | **TOLERATED** |
| **WHITE** (blanc) | combinaison hydrique × trophique **non représentée** dans la fiche comme optimale ou tolérée | **OUTSIDE_RANGE** |
| UNCERTAIN | teinte ou limite de bloc ambiguë à la lecture | NON_EVALUABLE |
| UNREADABLE | cellule illisible (flou, recouvrement, cadrage) | NON_EVALUABLE |

**Précaution sur WHITE / OUTSIDE_RANGE** :

- cela ne signifie **pas** « survie biologiquement impossible » ;
- cela signifie seulement que la combinaison n'est pas représentée par la source comme optimale ou tolérée ;
- WHITE n'est **jamais** converti automatiquement en « INTERDIT » ou « IMPOSSIBLE À PLANTER ».

**Provenance de cette signification** :

| Champ | Valeur |
|---|---|
| `meaning_provenance` | **USER_PROVIDED_INFORMATION** : donnée explicitement par l'utilisateur le 2026-10-06 |
| citation documentaire | **aucune**. Aucune page de l'ouvrage n'est citée à l'appui : la légende n'a pas été retrouvée dans les 295 pages. |
| `document_corroboration` | **PENDING** |
| évolution prévue | si la légende de l'ouvrage est retrouvée et confirme l'interprétation, on **ajoute** DOCUMENT_CONFIRMED avec sa citation, **sans retirer** USER_PROVIDED_INFORMATION (historique conservé). Si elle la contredit, la divergence est signalée et soumise à l'utilisateur. Elle n'est jamais résolue silencieusement. |
| caractère bloquant | **non bloquant** pour la conception, le référencement manuel et le futur encodage |

### O.4 Autres éléments non trouvés (non bloquants)

- légende des cartes (section L) ;
- notation « (c) » / « (p) » sur des noms vernaculaires (folio 481).

### O.5 Autre légende trouvée (hors écologie)

Le tableau des folios 668–669, « Quelques caractéristiques des principaux cultivars de peupliers commercialisés en France entre 2006 et 2015 », porte sa propre légende :

- notes 1–3 pour le risque au vent et la vitesse de croissance ;
- notes 1–5 pour la tolérance sanitaire et la qualité du bois ;
- débourrement comparé au Peuplier d'Italie.

Une partie des lignes est masquée par un recouvrement de page.

---

## P. Petites grilles

**Présence** : une petite grille par fiche dans DONNÉES AUTÉCOLOGIQUES. Elle est présente sur toutes les fiches lues intégralement. Conceptuellement, c'est une **observation de la méthode Fig. 3** (section N).

**Structure observée** :

- **lignes** : XX, X, m_haut, m_bas, f, h, hh, H (8 lignes physiques) ;
- **colonnes** : AA, A, aa, a, n, b (6) ;
- **total** : **48 cellules**.
- **remplissage** : une seule teinte foncée dans la majorité des cas. Au moins 22 fiches relevées ont deux teintes (foncé + clair).
- **cas particuliers** :
  - zones disjointes (folio 309) ;
  - bord de bloc ambigu (folio 99) ;
  - ligne apparemment supplémentaire au folio 283, probablement la double ligne m. À vérifier.

**Encodage retenu** (une ligne par cellule) :

| Champ | Contenu |
|---|---|
| `row_code` | XX, X, m_haut, m_bas, f, h, hh, H |
| `column_code` | AA, A, aa, a, n, b |
| `shade_source` | **DARK / LIGHT / WHITE / UNCERTAIN / UNREADABLE** |
| `shade_normalized` | **OPTIMAL / TOLERATED / OUTSIDE_RANGE / NON_EVALUABLE / NON_EVALUABLE** (dans l'ordre) |
| `confidence` | haute / moyenne / basse |
| `transcription_method` | lecture visuelle d'une image pleine résolution ; double lecture recommandée |
| `source_page` | page de fichier + folio imprimé + empreinte du PDF |

S'y ajoutent, au niveau de la grille :

- `grid_present` ;
- `anomalies` ;
- `scheme_ref` (Fig. 3 + folio 27) ;
- `meaning_provenance` (USER_PROVIDED_INFORMATION) ;
- `document_corroboration` (PENDING).

**Conserver la matrice complète** :

- une grille n'est **jamais** réduite à une valeur unique. Les **48 cellules** sont la donnée source.
- **Enveloppes dérivées**, recalculables, jamais substituées à la matrice :
  - `OPTIMAL_ENVELOPE` = cellules DARK ;
  - `TOLERANCE_ENVELOPE` = cellules DARK + LIGHT ;
  - `OUTSIDE_RANGE` = cellules WHITE ;
  - cellules NON_EVALUABLE : signalées, jamais comptées dans une enveloppe.
- On pourra en tirer des projections par axe (par exemple `hydric_optimum = [f, h]`, `trophic_tolerance = [A, aa, a]`). Ce sont aussi des données dérivées.

**Exemples relevés sur aperçu** (à confirmer à pleine résolution, confiance moyenne) :

- folio 85, *Aulacomnium androgynum* : f et h × AA, A, aa = DARK ; autres cellules WHITE ;
- folio 99, *Campyliadelphus chrysophyllus* : XX et X × n, b = DARK ; m_haut × n, b = LIGHT. Le bord droit sur b est ambigu (UNCERTAIN possible).

**Grille écologique ≠ prescription sylvicole** :

- **DARK** ne veut pas dire « planter » ;
- **LIGHT** ne veut pas dire « déconseillé » ;
- **WHITE** ne veut pas dire « interdit ».

Une préférence écologique de la source est une donnée d'entrée. La compatibilité d'une essence ou d'un itinéraire relève du croisement prévu en 5D-E : climat, station, sol, topographie, peuplement, objectif, risques, références sylvicoles, réglementation, SRGS, CNPF, scénarios.

---

## Q. Biotopes

La première partie de la rubrique « BIOTOPES, FORMATIONS VÉGÉTALES, PHYTOSOCIOLOGIE » décrit des **biotopes**, c'est-à-dire des micro-milieux et des supports. Exemples :

- « pierres et rochers, plus occasionnellement bases des troncs, souches et racines » ;
- « talus au bord des chemins et des fossés, terre fraîchement remaniée » ;
- « bois mort ou pourrissant » ;
- « bords d'étangs ou de mares ».

Modèle : une assertion de biotope en texte source, avec un vocabulaire normalisé facultatif ultérieur. **Biotope ≠ formation végétale ≠ station.**

---

## R. Formations végétales

Exemples relevés :

- « chênaies sessiliflores acidiphiles » ;
- « hêtraies-sapinières acides » ;
- « pineraies » ;
- « aulnaies à sphaignes » ;
- « landes hautes » ;
- « forêts riveraines un peu nitrophiles » ;
- « pelouses ».

Règles :

- une **formation végétale** (type de végétation décrit par la source) n'est **ni une station** (unité du catalogue de stations, `corpus.term` de type `station`), **ni un peuplement** (unité dendrométrique de 5D-D2), **ni un habitat réglementaire** (Natura 2000, directive Habitats) ;
- aucun lien automatique avec `corpus.term`, les UG ou les habitats.

---

## S. Phytosociologie

- Les syntaxons sont imprimés en gras italique, entre parenthèses ou en liste. Exemples :
  - *Quercetalia robori-petraeae*, *Luzulo-Fagion*, *Deschampsio-Pinion*, *Dicrano-Pinion* ;
  - *Alnion glutinosae*, *Sphagno-Alnenion*, *Salicetalia auritae*, *Caricetalia elatae* ;
  - *Quercetalia pubescenti-sessiliflorae* ;
  - *Neckeretea complanatae*, *Pogonato-Dicranelletea heteromallae*, *Ctenidietea mollusci* ;
  - *Mesobromion*, *Berberidion*, *Ulicion minoris-Ericion tetralicis*, *Oxycocco-Sphagnetea* ;
  - *Molinion caeruleae*, *Vaccinio-Piceetea*, *Galio-Fagion*, *Aceri-fagion*.
- Graphies conservées telles quelles : « Aceri-fagion » avec un f minuscule ; « Ulicion minoris-Ericion tetralicis » imprimé comme un seul syntaxon.
- « souvent avec … » liste des espèces compagnes. Ce sont des `source_taxon_name`, **non rattachés**.
- Règle : **phytosociologie non modernisée**. Le rang (classe, ordre, alliance, sous-alliance) n'est pas déduit du suffixe dans ce lot. Il n'y a aucune correspondance vers un référentiel syntaxonomique ni vers un code d'habitat.

---

## T. Usages et propriétés

- **Bryophytes** : rubrique souvent vide, ou limitée aux mentions de protection ou de liste rouge.
- **Ligneux** : contenu développé :
  - propriétés du bois (densité, durabilité, usages : menuiserie, ébénisterie, caisserie, piquets…) ;
  - usages sylvicoles (haies vives, trognes, RTM) ;
  - toxicité (*Pteridium*, *Rhododendron*, Euonymus « fruits toxiques ») ;
  - caractère envahissant (*Rhododendron ponticum*, *Baccharis*, *Buddleja* : « devient menaçante ») ;
  - usages mellifères et ornementaux.
- **Renvois internes** (« voir p. 343 », « p. 715 ») : conservés comme chaînes. Ils ne sont pas résolus.
- Règle : ce sont des **assertions descriptives de la source**. Elles ne sont ni une règle sylvicole, ni une recommandation, ni une donnée de 5D-A. Toute réutilisation dans un itinéraire relève d'un lot ultérieur avec relecture.

---

## U. Conservation

Mentions relevées (dans USAGES, PROPRIÉTÉS) :

- « espèce **protégée** dans la région … / dans les départements … » (anciennes régions administratives) ;
- « inscrite sur la **liste nationale des espèces protégées** en France » ;
- « **annexe II de la directive européenne "Habitats, faune et flore sauvages"** » ;
- « **liste rouge des Bryophytes** » d'Alsace et d'Auvergne (NT / VU / EN) ; « liste rouge France LC » ;
- « récolte réglementée par arrêté préfectoral ».

Règles :

- **Une mention imprimée n'est pas un statut réglementaire en vigueur.** L'édition est datée de 2018 : les mentions reflètent au mieux l'état connu des auteurs à cette date. Le statut juridique actuel n'est **pas** vérifié dans ce lot. **Aucune validation juridique.**
- Le territoire est conservé tel qu'écrit, y compris les anciennes régions. Il n'est pas converti.
- Modèle : `ConservationMention` = texte source + type de liste + catégorie + territoire tels qu'écrits + provenance, avec le statut `source_assertion_unverified`.

---

## V. Provenance

**Chaque assertion** (nom, synonyme, phrase autécologique, cellule de grille, mention de protection…) porte :

| Champ | Exemple |
|---|---|
| ouvrage | `work_id` → *Flore forestière française*, tome 1 (voir ci-dessous) |
| fichier | empreinte SHA-256 du PDF (l'étiquette du fichier est opaque) |
| page de fichier | 1…n |
| folio imprimé | tel que lu (`"85"`, `"668-669"`) ; `null` si illisible |
| rubrique | intitulé imprimé |
| position | n° d'item imprimé ou rang du tiret |
| méthode | `visual_reading` / `manual_transcription` / `ocr_candidate` / `ai_candidate` / `user_provided` |
| lecteur et date | auteur de la transcription, horodatage |
| confiance | haute / moyenne / basse |
| qualité de capture | pivotée, rognée, recouvrement, flou, page en vis-à-vis |
| statut de revue | `draft` ; aucun relecteur simulé |
| `rights_status` | voir section AK |

**Identité de l'ouvrage — vérifiée le 2026-10-06** à partir de l'identification fournie par l'utilisateur (titre, nouvelle édition, Plaines et collines, CNPF, ISBN 978-2-916525-47-1) et de notices externes :

| Attribut | Valeur retenue | Statut | Provenance |
|---|---|---|---|
| Titre | *Flore forestière française — Guide écologique illustré* | ÉTABLI | utilisateur + notices de catalogue et de librairie |
| Tome | **Tome 1 — Plaines et collines** | ÉTABLI | notices (« tome 1 : Plaines et collines ») ; cohérent avec les renvois internes aux « tome 2 » et « tome 3 » |
| Édition | **Nouvelle édition** (2e édition, revue et augmentée ; 1re édition 1989) | ÉTABLI | utilisateur + notices |
| Auteurs | **Jean-Claude Rameau, Dominique Mansion, Gérard Dumé, Christian Gauberville** | ÉTABLI (ordre de mention variable selon les notices) | notices de catalogue et de librairie |
| Éditeur | **Institut pour le développement forestier (IDF)**, CNPF | ÉTABLI | notices ; rattachement CNPF déclaré par l'utilisateur |
| Lieu | Paris | PROBABLE (1 notice) | catalogue institutionnel |
| Année | **2018** | ÉTABLI | catalogue institutionnel + librairies |
| Date de publication | 10/12/2018 (une notice commerciale signale aussi une réédition au 25/05/2022) | NON CONFIRMÉE par une source officielle | notice commerciale |
| Pagination officielle | **NON ÉTABLIE** : 2 459 p. (catalogue institutionnel), 2 464 p. (notice commerciale), 672 p. (autre librairie, incompatible avec les folios ≥ 895 lus) | CONTRADICTOIRE | — |
| ISBN | **978-2-916525-47-1** | ÉTABLI | utilisateur + toutes les notices consultées |

**Limites de la vérification** :

- aucune page officielle CNPF ou IDF n'a été trouvée lors de la recherche ;
- la page de titre et l'achevé d'imprimer ne figurent pas dans les photos.

Les valeurs « PROBABLE », « NON CONFIRMÉE » et « NON ÉTABLIE » ne sont pas utilisées comme faits.

Sources consultées :

- catalogue de bibliothèque BTU (Bursa Teknik Üniversitesi), notice 101237 ;
- notices des librairies Summerfield Books, Le Club Biotope et Auchan ;
- notice OIEau (édition 1989) pour l'historique.

---

## W. Territoires

- **Territoires cités** :
  - France entière ;
  - massifs (Vosges, Jura, Massif central, Alpes, Pyrénées) ;
  - régions naturelles (Bretagne, Normandie, « quart sud-est », « Nord-Ouest ») ;
  - anciennes régions administratives (listes de protection) ;
  - départements (Lot, Aveyron, Tarn, Jura, Loire…).
- **Territoire de validité du corpus** : non déclaré par l'ouvrage sur les pages lues. Les cartes sont des cartes de France, Corse incluse. La page de méthode distingue explicitement l'usage sur un **vaste territoire** de l'usage **régional** (catalogues de stations).
- Règles :
  - toute assertion garde son **territoire tel qu'écrit** ;
  - une assertion locale ne devient **jamais** nationale ;
  - un groupe d'espèces indicatrices de l'ouvrage n'**écrase** jamais un groupe écosociologique régional d'un catalogue de stations (consigne de l'ouvrage lui-même, folio 27) ;
  - rattacher les territoires à `ref.territory` (`kind` : country / region / department / sylvoecoregion / commune) est possible plus tard pour les entités administratives. **Ce n'est pas possible** pour les massifs et les régions naturelles, absents de l'énumération actuelle (décision 5D-B0e).

---

## X. Multi-sources

- Le corpus actuel est **une seule source** (*Flore forestière française*, tome 1, nouvelle édition 2018), photographiée en 16 fichiers.
- Le modèle doit pourtant prévoir que **plusieurs sources coexistent** pour un même taxon : autre flore, catalogue de stations régional, fiche CNPF, liste rouge, arrêté.
  - Chaque assertion reste attachée à **sa** source.
  - **Aucune fusion** et aucune « valeur gagnante » automatique.
  - Les divergences sont **conservées et signalées**, jamais résolues silencieusement.
  - La synonymie de chaque source reste celle de la source.
- Le rapprochement entre les noms de sources différentes passe par le **taxon canonique** (G), une décision ultérieure et relue, jamais par l'égalité de chaînes.

**Exemple de coexistence** (illustratif, sans valeur réelle) :

- taxon X, source A : hydrique optimum = f ;
- source B : « préfère les stations fraîches » ;
- source C : indication locale.

Les trois assertions coexistent, chacune avec sa provenance, son territoire et son `rights_status`.

**Corroboration** : quand c'est possible, les données utiles sont vérifiées, confirmées ou complétées par des sources réutilisables :

- TAXREF / INPN pour la taxonomie ;
- données publiques CNPF lorsque les droits le permettent ;
- référentiels publics ;
- catalogues de stations ;
- sources scientifiques ouvertes ;
- référentiels régionaux.

Une affirmation peut avoir plusieurs provenances. Une confirmation **ajoute** une provenance et n'en retire aucune.

---

## Y. Droits et licences

- **Statut des droits de l'ouvrage : non établi pour la réutilisation.** C'est un ouvrage publié (IDF / CNPF, 2018). Aucune licence libre n'a été constatée. **On ne présume pas** qu'il soit librement réutilisable. **Aucune position juridique** n'est prise dans ce document.
- **Distinction retenue** :
  - **utilisation interne**, pour analyser, concevoir, structurer, normaliser et tester l'application ;
  - **redistribution**, c'est-à-dire la diffusion externe du corpus ou de l'application.
- La construction du corpus structuré **peut continuer**. Ce qui doit être sécurisé, c'est la **diffusion** (section AK).
- **Ne sont pas intégrés par défaut au corpus fonctionnel** :
  - scans, pages originales, fac-similés ;
  - illustrations botaniques, photographies, cartes originales ;
  - mise en page ;
  - fiches reproduites ;
  - paragraphes recopiés, longs extraits ;
  - reproduction ou paraphrase systématique des descriptions.
- **La reformulation n'est pas une solution juridique automatique.** Avoir reformulé, ne plus garder le PDF ou avoir changé la mise en page ne suffit pas, à soi seul, à régler la question des droits si une part substantielle du contenu est systématiquement reconstruite. D'où l'approche par **sélection d'informations fonctionnelles** (section AJ).
- **Extraits courts** : la base applique déjà une limite de 300 caractères aux extraits de citations hors réglementaire (`corpus.excerpt_limit()`, migration 0015). C'est une **règle interne conservatrice du projet**, **pas un seuil légal**. Elle ne garantit en rien la conformité juridique d'un usage. Les extraits servent seulement à la traçabilité interne, quand ils sont nécessaires.
- Les PDF et leurs dérivés (aperçus temporaires) restent **hors dépôt** et hors application.
- L'annexe 1 ne contient que des identifiants factuels : folio, famille et nom scientifique tels qu'imprimés.

---

## Z. Compatibilité avec le dépôt

Audit en lecture seule des migrations `packages/db/migrations/0001` à `0020s`. **Aucune modification.**

| Structure existante | Constat | Classement |
|---|---|---|
| `ref.species` (0004, renommée 0005c) : `stable_code`, `species_group CHECK IN ('conifer','broadleaf')`, `nomenclature_id`, `taxon_rank IN (genus, species, subspecies, hybrid, group)` | référentiel des **essences forestières**, avec un seed provisoire de 31 essences (`DEV_PROVISIONAL`). Mousses, fougères et arbrisseaux n'entrent pas dans `conifer`/`broadleaf`. Ni `variety`, ni `aggregate`, ni `section`. | **NE PAS DÉTOURNER.** Plus tard, lien éventuel essence ↔ taxon flore. |
| `ref.species_nomenclature` | gère déjà un statut de nomenclature (`provisional_dev` / `candidate` / `official` / `retired`). Bon principe. | **RÉUTILISABLE (principe)** pour le futur référentiel taxonomique flore |
| `ref.species_name` (`scientific`, `vernacular_fr` ; un seul nom accepté par type et par période) | pas de noms étrangers, pas d'auteur séparé, pas de pluralité de noms vernaculaires acceptés | **NE PAS DÉTOURNER** (sémantique « nom accepté » ≠ « nom imprimé par une source ») |
| `ref.species_synonym` (`UNIQUE (stable_code, synonym, name_kind)`, `source text`) | synonymie **rattachée à un code canonique** : contraire de la règle H (synonyme = assertion de source) | **NE PAS DÉTOURNER** |
| `ref.species_group` / `ref.species_group_member` (0015) + `corpus.species_group_citation` (0016) | groupes versionnés, sourcés, relus (`add_reviewed_columns`), cités. Membres limités à `ref.species`. | **EXTENSIBLE** pour les groupes d'espèces indicatrices (Fig. 4), **à condition** d'ajouter des membres de type taxon flore. Ne pas l'utiliser avant. |
| `ref.territory` / `ref.territory_relation` (0014) | territoires administratifs datés et sourcés | **RÉUTILISABLE** pour les mentions administratives. **EXTENSIBLE** (ou entité séparée) pour massifs et régions naturelles. |
| `corpus.source_document` (0015) : `issuer`, `document_code`, `edition_as_written`, `title` **NOT NULL** ; `rule_family IN (regulatory, cnpf_technical, other_technical)` ; `document_type` incl. `publication`, `other` ; `attachment_sha256` ; `legal_status` incl. `unknown` | structure adaptée, mais elle **impose des champs non établis**. Les remplir maintenant reviendrait à **inventer** (titre, éditeur, édition). | **RÉUTILISABLE** : l'identité de l'ouvrage est désormais établie (section V). Les champs non établis (pagination, date exacte) restent inconnus et ne sont pas inventés. Aucune insertion dans ce lot. |
| `corpus.citation` (0015) : `file_page_from`, `printed_page_from` (texte), `section`, `locator`, `excerpt` ≤ 300, `extraction_method IN (manual_transcription, pdf_text, ocr, ai_candidate)` | **très adapté** à la provenance par page, folio et rubrique | **RÉUTILISABLE** (`manual_transcription` couvre la lecture visuelle) |
| `corpus.document_territory` | territoire de validité d'un document | **RÉUTILISABLE** |
| `corpus.term` (`stage`, `structure`, `station`, `treatment`, `other`) | vocabulaire de règles ; `station` exige un catalogue | **NE PAS DÉTOURNER** pour formations végétales ou syntaxons |
| `corpus.rule*`, `corpus.variable` | règles sylvicoles versionnées (5C) | **NE PAS DÉTOURNER** (une assertion floristique n'est pas une règle) |
| `corpus.review_event`, `add_reviewed_columns`, garde 5C (`rules_5c.perimeter_violations`) | cycle de relecture, garde de périmètre | **RÉUTILISABLE (patron)**. Toute nouvelle table devra entrer dans le périmètre de la garde. |
| `corpus.document_link` (0018) | liens entre documents | **RÉUTILISABLE** (tome ↔ tome, version ↔ version) |
| `core.attachment` / `core.attachment_link` (0005) : `sha256`, `sensitivity`, `organization_id` | stockage des fichiers par empreinte | **RÉUTILISABLE** pour des pièces internes de traçabilité uniquement. Les PDF, scans et images de pages **ne font pas partie du corpus fonctionnel** (sections Y, AJ). |
| `core.data_provenance` (0007) | provenance par champ, mais **liée à `property_id` NOT NULL** (données de propriété) ; méthodes incluant `visual_reading` | **NE PAS DÉTOURNER** (le corpus flore n'appartient pas à une propriété). Bon patron de méthode. |
| `audit.audit_event` / `audit.capture()` (0003) | journal d'audit générique | **RÉUTILISABLE** |
| RLS : conventions `tenant_read`, `owner_all`, portée `organization_id` NULL = commun | applicable à un corpus partagé | **RÉUTILISABLE** |
| `core.field_visit` / `field_visit_revision` (0020) : champs « *_as_written », révisions immuables | **support naturel des futurs relevés floristiques** (5D-B1), sans les créer ici | **EXTENSIBLE** (B1) |
| `core.management_unit_version` (0020) | UG versionnées | **RÉUTILISABLE** comme ancrage spatial et temporel futur d'une observation, pas du corpus |
| `inv.*` (0010–0013) | inventaire dendrométrique | **NE PAS DÉTOURNER** (une observation floristique n'est pas une mesure d'arbre) |
| aucune table « flore », « écogramme », « relevé floristique » | recherche `flore\|floristi\|bryo\|ecogram` : 0 résultat | **À CRÉER PLUS TARD** (B0a/B0b/B0c/B1) |

---

## AA. Compatibilité station, peuplement et itinéraires

**Séparation des niveaux (à ne jamais fusionner)** :

| Niveau | Exemple flore | Lot |
|---|---|---|
| OBSERVATION | « taxon X présent, recouvrement 2 » | 5D-B1 |
| INTERPRÉTATION | « cortège caractéristique de conditions fraîches et acides » | 5D-B2 |
| DIAGNOSTIC | « station candidate Y » (avec alternatives, critères manquants, confiance) | 5D-B3 + 5D-C |

**Une espèce seule ne détermine jamais une station.** Le diagnostic croise :

- cortège, abondance, recouvrement ;
- groupes écologiques, écogrammes ;
- sol, hydromorphie, topographie, climat ;
- autres observations.

Le système doit pouvoir répondre **NON_EVALUABLE**.

**Station / sol (5D-C, non commencé)**. Il devra représenter :

- horizons, profondeur, texture, éléments grossiers, couleur ;
- hydromorphie, engorgement, drainage, enracinement, compaction ;
- humus, pH mesuré, carbonates observés ou testés ;
- pente, exposition, topographie, altitude ;
- station candidate, critères, confiance, alternatives, critères manquants.

La flore y contribue comme **un** faisceau d'indices.

**Peuplement / inventaire (5D-D2, non commencé)**. Il devra gérer :

- origine, structure, stade, composition, essences, âge ;
- classes de diamètre, N/ha, G, Dg, Hdom, volume, qualité ;
- arbres d'avenir, régénération, sous-étage, bois mort, mortalité ;
- état sanitaire, dégâts, stabilité, vigueur, concurrence, trouées.

La chaîne **MESURE → CALCUL → DIAGNOSTIC → RECOMMANDATION → DÉCISION → RÉALISATION** reste stricte. Exemple :

- 890 tiges/ha : mesure ou calcul ;
- « surdensité » : diagnostic ;
- « éclaircie souhaitable » : recommandation ;
- « éclaircie prévue en 2028 » : décision du gestionnaire ;
- « éclaircie réalisée le … 2028 » : réalisation.

**Itinéraires (5D-A)**. Les itinéraires portent :

- essence ou groupe d'essences, objectif, traitement ;
- régénération, plantation, densité, espacements ;
- dégagements, tailles, élagage, dépressage, éclaircies ;
- critères de déclenchement (âge, hauteur, N/ha, G, Dg, Hdom) ;
- diamètre objectif, âge et diamètre d'exploitabilité ;
- coupe finale, renouvellement ;
- variantes, conditions, limites, source.

**Une donnée flore ne crée jamais directement une prescription sylvicole.** La chaîne cible est :

FLORE + SOL + STATION + PEUPLEMENT + ESSENCE + RÉFÉRENCES + RÈGLES → **évaluation des itinéraires possibles**.

**5D-E (non commencé)** croise station × sol × flore × peuplement × essence × règles × références × itinéraires. Il produira :

- un verdict : COMPATIBLE / COMPATIBLE SOUS CONDITIONS / DÉFAVORABLE / NON_EVALUABLE ;
- avec, à chaque fois : critères favorables, facteurs limitants, contradictions, données manquantes, provenance.

**Le gestionnaire garde la décision.** Le moteur peut proposer, comparer, expliquer, signaler et classer selon des critères explicites. Il ne choisit pas silencieusement. La DÉCISION DU GESTIONNAIRE est un objet distinct.

Ce lot n'implémente rien de cette chaîne. Le module flore est conçu **extensible** : 5D-C et 5D-D2 peuvent avancer sans attendre que toute la flore soit référencée.

---

## AB. Modèle conceptuel

Sans SQL. Les noms sont indicatifs et pourront évoluer.

```
DocumentSource                     [ouvrage : titre, tome, édition, auteurs, éditeur, année, ISBN —
                                    chaque attribut {valeur | UNKNOWN, statut, preuve}]
  └── SourceFile                   [SHA-256, nb pages, étiquette opaque — jamais métadonnée]
        └── SourcePage             [page fichier, folio lu, type, qualité capture, doublon_de]
              ├── EcologicalGridMethod   [Fig. 3 : axes, codes, libellés source, ordre, sous-lignes m ;
              │                           gradient hydrique (folio 27) ; gradient trophique (Fig. 3)]
              └── PlantSourceSheet       [fiche telle que présente dans la source ; variante V1…V9]
                    ├── SourceTaxonName        [chaîne imprimée exacte, rang, auteur, famille imprimée]
                    │     └── TaxonSynonym     [synonyme imprimé, position, marqueurs auct./p.p. — assertion de source]
                    ├── EcologicalStatement    [rubrique, valeur source (si nécessaire), valeur normalisée, confiance]
                    ├── EcologicalGridObservation [rattachée à EcologicalGridMethod ; anomalies ;
                    │     │                        meaning_provenance ; document_corroboration]
                    │     └── EcologicalGridCell   [row_code, column_code, shade_source, shade_normalized,
                    │                               confidence, transcription_method, source_page]
                    ├── BiotopeStatement
                    ├── VegetationFormationStatement
                    └── PhytosociologyStatement
CanonicalTaxon  ←(rattachement candidat, relu)─ SourceTaxonName
  └── TaxonomyReference            [référentiel + version (ex. TAXREF vN), CD_NOM, CD_REF — choisi en B0b]
Territory                          [France, région, département, GRECO, SER, région forestière, massif,
                                    petite région naturelle, catalogue de stations, autre, UNKNOWN]
SourceProvenance                   [sur toute assertion : source, fichier, page, folio, rubrique, méthode,
                                    lecteur, date, confiance, statut de revue ; plusieurs par assertion]
RightsStatus                       [rights_status, source_exclusive, motif, date de revue]

— Corpus propre à l'application (dérivé) —
AppPlantProfile                    [notre fiche structurée, section AJ ; agrège des assertions multi-sources]

— Hors corpus documentaire —
FieldObservation      (5D-B1)  [propriété, version d'UG, visite, date, placette, point, localisation, strate,
                                taxon, nom observé, cf./aff., identification incertaine, confiance, abondance,
                                dominance, recouvrement, fréquence, méthode, photos, notes, observateur]
FloralInterpretation  (5D-B2)  [dérivée, versionnée, réversible]
FloristicDiagnosis    (5D-B3)  [croisement multi-indices ; alternatives ; NON_EVALUABLE autorisé]
```

### AB.1 Invariants

1. Aucune donnée source n'est écrasée.
2. Une normalisation ne remplace jamais la source.
3. Un taxon source n'est jamais silencieusement remplacé.
4. Plusieurs sources peuvent coexister.
5. Une donnée locale ne devient pas nationale sans justification.
6. La matrice écologique brute (8 × 6) reste disponible.
7. Une plante seule ne détermine pas une station.
8. Une préférence écologique n'est pas une prescription sylvicole.
9. UNKNOWN est autorisé.
10. NON_EVALUABLE est autorisé.
11. Une donnée propriétaire n'est pas automatiquement redistribuable.
12. Une donnée confirmée par une source ouverte garde aussi ses anciennes provenances.
13. Le nom d'un fichier ne fournit jamais d'information métier.
14. Les doublons de capture sont liés, jamais supprimés. Les taxons ne sont jamais fusionnés automatiquement.

---

## AC. Problèmes CRITIQUES

Après reclassement, **aucun problème critique ne bloque la conception ni le référencement manuel**.

| ID | Problème | Nouveau statut | Portée |
|---|---|---|---|
| C3 | Droits de réutilisation de l'ouvrage non établis | **OUVERT — STRATÉGIE DE DIFFUSION À SÉCURISER** | critique **uniquement** pour les scénarios de diffusion externe massive de données issues exclusivement de l'ouvrage. Non bloquant pour l'analyse, la conception, la structuration et les tests internes. |

### Synthèse C1 à C4

| ID | Objet | Statut |
|---|---|---|
| **C1** | Identité de l'ouvrage | **RÉSOLU** : *Flore forestière française — Guide écologique illustré — Tome 1 Plaines et collines*, nouvelle édition 2018, IDF / CNPF, ISBN 978-2-916525-47-1 (section V) |
| **C2** | Signification des teintes | **RÉSOLU FONCTIONNELLEMENT** : DARK = OPTIMAL, LIGHT = TOLERATED, WHITE = OUTSIDE_RANGE. Provenance USER_PROVIDED_INFORMATION. Corroboration documentaire PENDING (section O.3). |
| **C3** | Droits / diffusion | **OUVERT, REFORMULÉ** : stratégie de diffusion à sécuriser. Le corpus structuré peut être construit. Les données issues exclusivement de l'ouvrage sont marquées RIGHTS_REVIEW_REQUIRED avant toute diffusion externe massive (section AK). |
| **C4** | Tables flore | **OUVERT, NON BLOQUANT POUR LE RÉFÉRENCEMENT** : c'est une dette d'implémentation normale, qui bloque seulement l'import définitif en base. À traiter en 5D-B0b à B0e. Ne pas détourner `ref.species`, `species_name`, `species_synonym`, `corpus.term`, `corpus.rule*`, `core.data_provenance`, `inv.*`. |

---

## AD. Problèmes IMPORTANTS

| ID | Problème | Détail |
|---|---|---|
| I1 | Couverture partielle de l'ouvrage | Seuls les rectos sont photographiés : 118 folios impairs manquent entre 81 et 895 (annexe 2). Manquent aussi les versos d'illustration, l'introduction (sauf 26–29), la clé générale, l'annexe 1 et la partie « espèces herbacées ». |
| I2 | Table du gradient trophique absente | Les codes AA…b ne sont documentés que par les libellés de colonne de la Fig. 3. Aucun pH ne leur est associé. |
| I3 | Légende des teintes non retrouvée dans l'ouvrage | La signification est établie par l'utilisateur. La corroboration documentaire est PENDING (non bloquante). |
| I4 | Tables flore absentes (C4) | Dette d'implémentation. Bloque uniquement l'import définitif. |
| I5 | Doublon de capture | D02 p.1 = p.2 (folio 723) : à lier, pas à supprimer |
| I6 | Ordre non séquentiel et découpage arbitraire des fichiers | Le classement se fait par folio lu, jamais par fichier |
| I7 | Qualité de capture | Pages pivotées (D08 p.1, D13 p.15–19). Page en grande partie hors cadre (D14 p.1). Pages en vis-à-vis (≥ 14 cas). Doigt dans le champ. Perspective (bords de blocs ambigus). Recouvrement (tableau 668–669). |
| I8 | Pas de couche texte ; pas d'OCR français | Transcription manuelle ou OCR candidate à relire |
| I9 | Ligne m double | L'encodage doit compter 8 lignes physiques |
| I10 | Mentions de protection historiques | Datées au mieux de 2018, sur d'anciennes régions. Ce ne sont pas des statuts en vigueur. |
| I11 | Renvois hors corpus | Tomes 2 et 3, pages absentes |
| I12 | Taxons collectifs, hybrides, cultivars, auct., p.p. | Pas de rattachement naïf à un référentiel |
| I13 | Variantes graphiques et coquilles | À conserver ; jamais utilisées comme clé |
| I14 | Pagination officielle contradictoire selon les notices | Sans effet sur la provenance, qui repose sur le folio lu |
| I15 | Notations non documentées | « (c) » / « (p) » ; tons des cartes de bryophytes |

---

## AE. Éléments OPTIONNELS

Ces éléments ne sont conservés dans le corpus de l'application que si leur utilité est démontrée :

- noms étrangers ;
- étymologies et dédicaces ;
- usages médicinaux ou traditionnels ;
- détails morphologiques très poussés ;
- descriptions historiques ;
- tableau des cultivars de peupliers (668–669) : utilité potentielle pour 5D-A ou 5D-D2, hors périmètre flore ;
- nouvelle capture à plat des pages critiques ;
- recherche de la page de légende des teintes pour la corroboration documentaire ;
- typage des cartes (teintes / points), sans vectorisation ni reproduction.

---

## AF. Conservation du travail existant

- **PDF** : intacts. Aucune écriture dans le dossier source. Empreintes relevées (section B) pour détecter toute modification future.
- **Dépôt** : seul `docs/step-5/5D_B0_CORPUS_FLORE.md` est créé (v1), puis mis à jour (v2). Rien d'autre n'est modifié :
  - aucune migration ;
  - aucun test, aucun script ;
  - aucune donnée ;
  - ni D1b, ni STATUS.
- **Relevé page par page** (295 lignes : fichier, page, folio, type, famille et taxon imprimés, grille, carte, notes) : repris en **annexe 1** du présent document, sous forme factuelle (sans texte rédactionnel). Il sert de base de reprise à 5D-B0a sans relire les 295 pages.
- **Aperçus temporaires** : `C:\Users\franc\Downloads\_tmp_5DB0_apercus` (295 JPEG basse résolution, ≈ 50 Mo).
  - Ce sont des dérivés d'un ouvrage dont les droits de réutilisation ne sont pas établis.
  - Ils restent hors dépôt. Ils ne sont ni déplacés, ni importés, ni supprimés, ni distribués : **aucune action sans demande explicite**.
- **Dérivés côté session cloud** (OCR approximatif, planches) : éphémères, non versés au dépôt.

---

## AG. Recommandation de poursuite

**Question : « Le format actuel est-il suffisamment solide pour poursuivre le référencement du reste du corpus flore ? »**

**Décision : B — OUI SOUS CONDITIONS. LE RÉFÉRENCEMENT PEUT CONTINUER.**

Conditions :

- conserver le nom source ;
- conserver le folio ;
- conserver la provenance ;
- conserver la grille (matrice 8 × 6 complète) ;
- conserver les valeurs originales lorsqu'elles sont nécessaires ;
- ne rien écraser ;
- ne pas diffuser massivement le contenu original ;
- construire progressivement **notre propre corpus structuré** (section AJ).

Le projet n'attend pas que toute la flore soit référencée. Le corpus s'enrichit progressivement. En parallèle, on peut avancer sur 5D-D2 (peuplement / inventaire) et 5D-C (station / sol), puis 5D-E (compatibilités et scénarios).

**Statut proposé pour le lot** :

> **5D-B0 — AUDIT DU CORPUS FLORE VALIDÉ POUR LA CONCEPTION TECHNIQUE, NON VALIDÉ JURIDIQUEMENT.**

Ce statut signifie :

- la structure du corpus est comprise ;
- la méthode écologique est comprise fonctionnellement ;
- le corpus source est exploitable pour poursuivre le travail ;
- la stratégie de transformation est définie ;
- les droits de diffusion restent à sécuriser ;
- aucune importation finale n'a été réalisée.

Ce statut est **proposé** : il attend la validation humaine.

---

## AH. Décisions encore ouvertes

| ID | Décision | Bloquante pour |
|---|---|---|
| AH-1 | **Version TAXREF** à adopter, et politique de rattachement (manuel relu uniquement ?) | 5D-B0b (rattachement canonique), pas le référencement source |
| AH-2 | **Stratégie de diffusion** : quelles données exclusives à l'ouvrage pourront être diffusées, après quelle revue des droits ou quel contact avec l'éditeur | diffusion externe uniquement |
| AH-3 | **Corroboration de la légende des teintes** : photographier les pages d'introduction ≈ 20–30 ou l'annexe 1 ? | aucun (corroboration souhaitable) |
| AH-4 | **Captures complémentaires** (pages pivotées ou illisibles, folios manquants, clé générale) | aucun |
| AH-5 | **Périmètre biologique** du module flore : bryophytes et ptéridophytes incluses ? herbacées (autre partie, non capturée) attendues ? autres tomes (montagnes, méditerranée) envisagés ? | 5D-B0a (champs et priorités) |
| AH-6 | **Référentiel des territoires non administratifs** (massifs, petites régions naturelles, GRECO, SER, régions forestières) | 5D-B0e |
| AH-7 | **Groupes d'espèces indicatrices (Fig. 4)** à modéliser comme groupes sourcés, subordonnés aux groupes écosociologiques régionaux ? | 5D-B0c / B0d |
| AH-8 | **Aperçus temporaires** (`Downloads\_tmp_5DB0_apercus`) : à conserver hors dépôt ou à supprimer, **sur demande explicite uniquement** | aucun |

Décisions **closes** depuis la v1 :

- identité de l'ouvrage (ex-AH-2 / C1) ;
- signification des teintes (ex-AH-4 / C2), sur le plan fonctionnel ;
- principe du corpus propre et de la distinction usage interne / diffusion (ex-AH-3 / C3).

---

## AI. Sous-lots suivants

| Lot | Objet | Préalables |
|---|---|---|
| **5D-B0a** | **STABILISATION DU FORMAT SOURCE FLORE** : définir précisément les champs de notre future fiche structurée (`AppPlantProfile`), le format de provenance, l'encodage des grilles et le `rights_status`. Échantillon pilote d'environ 20 fiches couvrant V1–V9, en double lecture. | validation humaine de la clôture B0 ; AH-5 souhaitable |
| 5D-B0b | RÉFÉRENTIEL TAXONOMIQUE / TAXREF : version, CD_NOM, CD_REF, synonymie, non-trouvés, ambiguïtés, changements de noms, historique | AH-1 |
| 5D-B0c | MÉTHODES ÉCOLOGIQUES / GRILLES : schémas Fig. 3 et Fig. 4, gradients, corroboration de la légende, vocabulaires contrôlés dérivés | AH-3 souhaitable, AH-7 |
| 5D-B0d | CORPUS ÉCOLOGIQUE MULTI-SOURCES : coexistence, divergences, corroboration par sources réutilisables | B0a |
| 5D-B0e | PROVENANCE / TERRITOIRES / DROITS : territoires multi-types, `rights_status`, `source_exclusive`, règles de diffusion | AH-2, AH-6 |
| 5D-B1 | OBSERVATIONS BOTANIQUES TERRAIN | B0a, B0b |
| 5D-B2 | INTERPRÉTATION FLORISTIQUE | B1, B0c |
| 5D-B3 | DIAGNOSTIC FLORISTIQUE (avec 5D-C) | B2 |

Articulation ensuite avec :

- **5D-C** : SOL / PÉDOLOGIE / STATION ;
- **5D-D2** : PEUPLEMENT / INVENTAIRE ;
- **5D-E** : croisement STATION × FLORE × PEUPLEMENT × ESSENCE × ITINÉRAIRE.

5D-C et 5D-D2 peuvent avancer en parallèle du référencement flore.

**Prochain lot recommandé : 5D-B0a.** Il n'est **pas** commencé. Il sera lancé séparément, après validation humaine de la clôture B0.

---

## AJ. Stratégie du corpus propre à l'application PSG

**Objectif** : l'application n'est **pas** une copie numérique de la *Flore forestière française*. Les PDF sont des **documents sources de travail**. Le corpus de l'application est **une base flore propre à l'application PSG**.

Chaîne : **PDF source → analyse → extraction des seules informations fonctionnelles nécessaires → structuration → normalisation → vérification par d'autres sources → corpus propre à l'application.**

**Ne pas paraphraser le livre en entier.** Le but n'est pas de reformuler chaque paragraphe pour le republier : cela reviendrait à reconstruire l'ouvrage sous une autre rédaction. On sélectionne uniquement ce qui sert au fonctionnement forestier. On préfère par exemple :

```
hydric_optimum   = [f]
hydric_tolerance = [m, h]
trophic_optimum  = [a, n]
```

à un paragraphe recopié. Les textes sources ne servent qu'à la traçabilité interne, quand c'est nécessaire. Le moteur utilise principalement des **données structurées**.

**Notre fiche structurée (`AppPlantProfile`)**, à préciser en 5D-B0a :

| Bloc | Contenu |
|---|---|
| IDENTITÉ | taxon source ; nom scientifique canonique ; famille ; genre ; synonymes utiles ; identifiant taxonomique (CD_NOM / CD_REF futurs) ; version du référentiel |
| ÉCOLOGIE | classes hydriques optimales et tolérées ; classes trophiques optimales et tolérées ; **matrice 8 × 6** ; lumière ; hydromorphie ; substrat ; altitude ; amplitude écologique ; autres variables réellement utiles |
| INDICATION | caractère indicateur ; groupes écologiques éventuels ; facteurs stationnels |
| MILIEUX | biotopes normalisés ; formations végétales ; phytosociologie si elle est utile au diagnostic |
| PROVENANCE | sources (plusieurs) ; folio ; méthode ; confiance ; statut de validation ; `rights_status` ; `source_exclusive` |

Cette fiche **n'est pas** la reproduction de la fiche originale : pas de texte rédactionnel, pas d'illustration, pas de carte, pas de mise en page.

**Données secondaires** (étymologie, noms étrangers, usages médicinaux ou traditionnels, morphologie très détaillée, descriptions historiques) : elles restent hors du corpus principal, sauf utilité démontrée.

**Taxonomie** : SOURCE TAXON NAME ≠ CANONICAL TAXON.

- Le nom imprimé est conservé pour la provenance.
- Le taxon canonique viendra d'un référentiel externe, cible probable TAXREF. **Aucune version n'est choisie dans ce lot** : c'est 5D-B0b.
- Le corpus source reste indépendant de la version TAXREF.

**Territoires** : le système doit représenter :

- France, région, département ;
- GRECO, SER, région forestière ;
- massif, petite région naturelle ;
- catalogue de stations ;
- autre territoire, territoire inconnu.

Une donnée locale ne devient jamais automatiquement nationale.

## AK. Statut de diffusion des données

Champs conceptuels portés par chaque assertion du corpus de l'application :

| Champ | Valeurs (noms indicatifs) |
|---|---|
| `rights_status` | `OPEN_SOURCE_CONFIRMED` · `PUBLIC_REUSE_CONFIRMED` · `MULTI_SOURCE_CONFIRMED` · `INTERNAL_USE` · `RIGHTS_REVIEW_REQUIRED` · `DO_NOT_DISTRIBUTE` · `UNKNOWN` |
| `source_exclusive` | vrai si l'information n'est établie que par la *Flore forestière française* |

Règles :

1. **Donnée issue exclusivement de l'ouvrage** : elle peut être structurée pour les besoins internes de développement, avec `source_exclusive = true` et `rights_status = RIGHTS_REVIEW_REQUIRED` jusqu'à clarification.
2. **Donnée confirmée ailleurs** : on **ajoute** la provenance de la source réutilisable et on ne supprime aucune provenance historique. Le statut de diffusion pourra alors être déterminé à partir des sources disponibles (par exemple `MULTI_SOURCE_CONFIRMED` ou `PUBLIC_REUSE_CONFIRMED`), **après revue**.
3. **Pas de droit présumé** : en l'absence d'information, la valeur est `UNKNOWN` ou `RIGHTS_REVIEW_REQUIRED`, jamais un statut ouvert.
4. **La reformulation ne change pas à elle seule le statut.**
5. **Signification des teintes** : comme information méthodologique fournie par l'utilisateur, elle porte la provenance USER_PROVIDED_INFORMATION. Les **matrices de chaque espèce** restent des données issues de l'ouvrage (`source_exclusive = true` tant qu'elles ne sont pas corroborées).

Aucune de ces règles n'est une validation juridique. Elles organisent la prudence en attendant une revue des droits.

## AL. Contrôle de cohérence de la v2

Affirmations de la v1 recherchées et corrigées :

| Ancienne affirmation | Traitement |
|---|---|
| « ouvrage inconnu », identité NON ÉTABLIE | remplacé (sections A, V, AC) |
| C1 critique | retiré des critiques ; RÉSOLU |
| teintes inconnues, NON_EVALUABLE | remplacé par la signification USER_PROVIDED_INFORMATION (O.3, P) ; corroboration PENDING |
| C2 bloquant | RÉSOLU FONCTIONNELLEMENT |
| C3 présenté comme interdisant de construire le corpus | reformulé : stratégie de diffusion à sécuriser (Y, AK) |
| C4 présenté comme blocage | reclassé : dette d'implémentation, bloque seulement l'import définitif |
| limite de 300 caractères | précisée comme **règle interne du projet**, pas comme seuil légal (Y) |
| nom de fichier comme information bibliographique | aucun usage ; règle rappelée (section C, invariant 13) |

---

---

## Annexe 1 — Relevé page par page (factuel)

Colonnes : identifiant technique du fichier, page de fichier, folio imprimé lu, type de page, famille et nom tels qu'imprimés (en-tête, synonymes « = »), grille et carte quand elles ont été observées sur lecture intégrale (`?` = non vérifié, page lue en en-tête seulement), observations. Aucune donnée n'est déduite du nom de fichier. Graphies et coquilles conservées.

| Fichier | Page | Folio | Type | Famille (imprimée) | Taxon (imprimé) | Grille | Carte | Observations |
|---|---|---|---|---|---|---|---|---|
| D08 | 1 | 311 | fiche | THÉLYPTÉRIDACÉES | Thelypteris palustris Schott = Polystichum thelypteris (L.) Roth. | oui(2 teintes?) | oui | usages: protégée régions citées; page orientée paysage |
| D08 | 2 | 26 | méthode | - | - | GRANDE GRILLE Fig.3 | - | Écogramme combinant gradients trophique et hydrique |
| D08 | 3 | 27 | méthode | - | - | tableau gradient hydrique | - | symboles XX..H ; groupes indicatrices ; annexe 1 citée |
| D08 | 4 | 28-29 | méthode | - | - | Fig.4 15 écogrammes de groupes | - | double page photographiée ensemble |
| D01 | 1 | 179 | fiche | POLYTRICHACÉES | Polytrichum juniperinum Hedw. | oui | oui | mousse |
| D01 | 2 | 181 | fiche | BRACHYTHÉCIACÉES | Pseudoscleropodium purum (Hedw.) M. Fleisch. = Scleropodium purum (Hedw.) Limpr. | oui | oui |  |
| D01 | 3 | 183 | fiche | BRYACÉES | Ptychostomum capillare (Hedw.) Holyoak & N. Pedersen = Bryum capillare Hedw. | oui | oui | usages: polluants |
| D01 | 4 | 185 | fiche | MNIACÉES | Rhizomnium punctatum (Hedw.) T. J. Kop. = Mnium punctatum Hedw. | oui | oui |  |
| D01 | 5 | 187 | fiche | BRYACÉES | Rhodobryum roseum (Hedw.) Limpr. = Bryum roseum (Hedw.) Crome = Mnium roseum Hedw. | oui | oui |  |
| D01 | 6 | 191 | fiche | HYLOCOMIACÉES | Rhytidiadelphus loreus (Hedw.) Warnst. = Hypnum loreum Hedw. | oui | oui | p.189 absente |
| D01 | 7 | 193 | fiche | HYLOCOMIACÉES | Rhytidiadelphus squarrosus (Hedw.) Warnst. = Hypnum squarrosum Hedw. | oui | oui |  |
| D01 | 8 | 195 | fiche | HYLOCOMIACÉES | Rhytidiadelphus triquetrus (Hedw.) Warnst. = Hypnum triquetrum [triqueter] Hedw. | oui | oui |  |
| D01 | 9 | 197 | fiche | SCAPANIACÉES | Scapania nemorea (L.) Grolle = S. nemorosa (L.) Dumort = Jungermannia nemorosa L. | oui | oui | hépatique |
| D01 | 10 | 199 | fiche | BRACHYTHÉCIACÉES | Scorpiurium circinatum (Brid.) M.Fleisch. & Loeske = Eurhynchium circinatum (Brid.) Schimp. | oui(2 teintes) | oui | usages: liste rouge Bryophytes d'Auvergne VU |
| D01 | 11 | 205 | fiche | SPHAGNACÉES (section Acutifolia) | Sphagnum fimbriatum Wilson | oui | oui | liste rouge Auvergne NT; p.201-203 absentes |
| D01 | 12 | 207 | fiche | SPHAGNACÉES (section Cuspidata) | Sphagnum flexuosum Dozy & Molk. = S. amblyphyllum (Russow) Warnst. = S. recurvum aggr. var. majus (Ångstr. ex Warnst.) Warnst. | oui | oui | liste rouge Auvergne NT |
| D01 | 13 | 209 | fiche | SPHAGNACÉES (section Cymbifolia) | Sphagnum palustre L. = S. cymbifolium (Ehrh.) Hedw. | oui | oui | liste rouge Auvergne NT |
| D01 | 14 | 211 | fiche | SPHAGNACÉES (section Squarrosa) | Sphagnum squarrosum Crome | oui | oui | liste rouge Auvergne NT |
| D01 | 15 | 213 | fiche | POTTIACÉES | Syntrichia ruralis (Hedw.) F. Weber & D. Mohr = Tortula ruralis (Hedw.) G. Gaertn., B. Mey. & Scherb. | oui | oui |  |
| D01 | 16 | 215 | fiche | NECKÉRACÉES | Thamnobryum alopecurum (Hedw.) Gangulee = Thamnium alopecurum (Hedw.) Schimp. | oui | oui |  |
| D01 | 17 | 217 | fiche | THUIDIACÉES | Thuidium tamariscinum (Hedw.) Schimp. = T. tamariscifolium Lindb. | oui | oui |  |
| D01 | 18 | 219 | fiche | POTTIACÉES | Tortella tortuosa (Hedw.) Limpr. = Barbula tortuosa (Hedw.) F. Weber & D. Mohr | oui | oui |  |
| D01 | 19 | 221 | fiche | POTTIACÉES | Tortula subulata Hedw. | oui | oui |  |
| D01 | 20 | 241 | fiche | ASPLÉNIACÉES | Asplenium adiantum-nigrum L. | oui | oui(points) | p.223-239 absentes (en filigrane : « PTÉRIDOPHYTES Prêles et Fougères principalement »); renvoi « tome 3 » |
| D01 | 21 | 243 | fiche | ASPLÉNIACÉES | Asplenium ceterach L. = Ceterach officinarum Willd. | oui(2 teintes) | oui(points) | usages médicinaux |
| D01 | 22 | 245 | fiche | ASPLÉNIACÉES | Asplenium scolopendrium L. = Phyllitis scolopendrium (L.) Newm. = Scolopendrium vulgare Sm. = Scolopendrium officinale DC. | oui | oui(points) | protégée Limousin, PACA |
| D01 | 23 | 247 | fiche | ASPLÉNIACÉES | Asplenium trichomanes L. | oui | oui(points) | renvoi « tome 2 » |
| D01 | 24 | 249 | fiche | ATHYRIACÉES | Athyrium filix-femina (L.) Roth | oui(2 teintes) | oui(points) | usages médicinaux |
| D02 | 1 | 723 | fiche | FAGACÉES | Quercus palustris Münchh. | oui | oui(points) | photo incluant la page gauche (illustration) ; DOUBLON de capture avec D02-2 |
| D02 | 2 | 723 | doublon | FAGACÉES | Quercus palustris Münchh. | oui | oui | même page 723, seconde prise de vue |
| D02 | 3 | 725 | fiche | FAGACÉES | Quercus petraea (Mattuschka) Liebl. = Q. sessiliflora Salisb. = Q. sessilis Schur | oui(2 teintes) | oui | renvoi p.715 (Q. robur, bois) |
| D02 | 4 | 727 | fiche | FAGACÉES | Quercus pubescens Willd. = Q. lanuginosa Lam. = Q. humilis Mill. | oui(2 teintes) | oui | usages: chêne truffier, bois |
| D02 | 5 | 729 | fiche | FAGACÉES | Quercus pyrenaica Willd. = Q. toza Bosc | oui(2 teintes) | oui(points) | protégée Limousin |
| D02 | 6 | 731 | fiche | FAGACÉES | Quercus robur L. = Q. pedunculata Ehrh. | oui(2 teintes) | oui | photo incluant page gauche illustration |
| D02 | 7 | 733 | fiche | FAGACÉES | Quercus rubra L. = Q. borealis Michx. f. | oui(2 teintes) | oui(points) | introduite (aire naturelle Est USA) |
| D02 | 8 | 735 | fiche | FAGACÉES | Quercus suber L. | oui(2 teintes) | oui(points) |  |
| D02 | 9 | 739 | fiche | RHAMNACÉES | Rhamnus alpina L. subsp. alpina [alpinus] | oui | oui(points) | protégée Alsace; page gauche illustration visible; p.737 absente |
| D02 | 10 | 741 | fiche | RHAMNACÉES | Rhamnus cathartica L. [catharticus] | oui(2 teintes) | oui(points) |  |
| D02 | 11 | 743 | fiche | RHAMNACÉES | Rhamnus saxatilis Jacq. subsp. saxatilis | oui | oui(points) | protégée Poitou-Charentes |
| D02 | 12 | 745 | fiche | ÉRICACÉES | Rhododendron ponticum L. subsp. baeticum (Boiss. & Reut.) Hand.-Mazz. | oui | oui(points) | introduite, envahissante, toxique |
| D02 | 13 | 719 | fiche | FAGACÉES | Quercus cerris L. | oui | oui(points) | renvoi p.715 |
| D02 | 14 | 721 | fiche | FAGACÉES | Quercus ilex L. | oui | oui(points) |  |
| D02 | 15 | 709 | fiche | ROSACÉES | Pyrus communis L. subsp. pyraster (L.) Ehrh. = P. pyraster (L.) Du Roi [Pirus] | oui(2 teintes) | oui(points) |  |
| D02 | 16 | 711 | fiche | ROSACÉES | Pyrus cordata Desv. = P. communis L. subsp. cordata (Desv.) P. Fourn. [Pirus] | oui(2 teintes) | oui(points) | renvoi « tome 3 » en filigrane |
| D03 | 1 | 253 | fiche | OPHIOGLOSSACÉES | Botrychium lunaria (L.) Sw. [Botrychium] | oui | oui(points) | protégée 8 régions citées; p.251 absente |
| D03 | 2 | 255 | fiche | CYSTOPTÉRIDACÉES | Cystopteris fragilis (L.) Bernh. var. fragilis | oui | oui(points) | protégée régions citées |
| D03 | 3 | 261 | fiche | DRYOPTÉRIDACÉES | Dryopteris aemula (Aiton) Kuntze = Polystichum aemulum (Aiton) Corb. = P. foenisecii (Lowe) P. Fournier | oui | oui(points) | liste nationale espèces protégées + liste rouge France LC; p.257-259 absentes |
| D03 | 4 | 263 | fiche | DRYOPTÉRIDACÉES | Dryopteris affinis (Lowe) Fraser-Jenkins = D. pseudomas (Woll.) Holub & Pouzar = D. paleacea auct. | oui | oui(points) | 2 sous-espèces citées en Nota |
| D03 | 5 | 265 | fiche | DRYOPTÉRIDACÉES | Dryopteris carthusiana (Vill.) H.P. Fuchs = Polystichum spinulosum auct. | oui | oui(points) |  |
| D03 | 6 | 267 | fiche | DRYOPTÉRIDACÉES | Dryopteris dilatata (Hoffm.) A. Gray = Polystichum dilatatum (Hoffm.) Schumach. = P. spinulosum (Müller) Lam. & DC. subsp. dilatatum (Hoffm.) Corb. | oui | oui(points) |  |
| D03 | 7 | 269 | fiche | DRYOPTÉRIDACÉES | Dryopteris filix-mas (L.) Schott = Polystichum filix-mas (L.) Roth | oui | oui(points) |  |
| D03 | 8 | 271 | fiche | DRYOPTÉRIDACÉES | Dryopteris remota (A. Braun ex Döll) Druce | oui | oui(points) | protégée régions citées; renvoi tome 2 |
| D03 | 9 | 277 | fiche | EQUISÉTACÉES | Equisetum arvense L. | oui | oui(points) | p.273-275 absentes |
| D03 | 10 | 279 | fiche | EQUISÉTACÉES | Equisetum hyemale L. subsp. hyemale [hiemale] | oui | oui(points) | protégée régions citées |
| D03 | 11 | 281 | fiche | EQUISÉTACÉES | Equisetum palustre L. | oui | oui(points) |  |
| D03 | 12 | 283 | fiche | EQUISÉTACÉES | Equisetum telmateia Ehrh. subsp. telmateia = E. maximum auct. | oui | oui(points) | grille imprimée avec colonne/ligne supplémentaire apparente (à vérifier) |
| D03 | 13 | 285 | fiche | CYSTOPTÉRIDACÉES | Gymnocarpium dryopteris (L.) Newman = Dryopteris linnaeana C. Chr. = Polypodium dryopteris L. = Currania dryopteris (L.) Wherry | oui(2 teintes) | oui(points) | protégée régions citées |
| D03 | 14 | 287 | fiche | CYSTOPTÉRIDACÉES | Gymnocarpium robertianum (Hoffm.) Newman = Dryopteris robertiana (Hoffm.) C. Chr. = Polypodium calcareum Sm. = Currania robertiana (Hoffm.) Wherry | oui(2 teintes) | oui(points) |  |
| D03 | 15 | 289 | fiche | HYMÉNOPHYLLACÉES | Hymenophyllum tunbrigense (L.) Sm. | oui | oui(points) | liste nationale protégées + liste rouge LC |
| D03 | 16 | 291 | fiche | OPHIOGLOSSACÉES | Ophioglossum vulgatum L. | oui | oui(points) | protégée régions citées |
| D03 | 17 | 293 | fiche | THÉLYPTÉRIDACÉES | Oreopteris limbosperma (Bellardi ex All.) Holub = Thelypteris limbosperma (Bellardi ex All.) H.P. Fuchs = Polystichum montanum (Vogler) Roth = Dryopteris oreopteris (Ehrh.) Maxon | oui | oui(points) | protégée régions + départements |
| D03 | 18 | 295 | fiche | OSMONDACÉES | Osmunda regalis L. | oui | oui(points) | protégée régions + départements; récolte réglementée par arrêté préfectoral |
| D03 | 19 | 299 | fiche | POLYPODIACÉES | Polypodium cambricum L. subsp. cambricum = P. australe Fée = P. vulgare L. subsp. serratum (Willd.) Christ | oui(2 teintes) | oui(points) | protégée Limousin; p.297 absente |
| D03 | 20 | 301 | fiche | POLYPODIACÉES | Polypodium interjectum Shivas = P. vulgare L. subsp. prionodes (Asch.) Rothm. | oui(2 teintes) | oui(points) | intitulé variant « CARACTÉRISTIQUES BIOLOGIQUES » |
| D03 | 21 | 303 | fiche | POLYPODIACÉES | Polypodium vulgare L. | oui(2 teintes) | oui(points) |  |
| D03 | 22 | 305 | fiche | DRYOPTÉRIDACÉES | Polystichum aculeatum (L.) Roth = Aspidium lobatum (Huds.) Sw. | oui(2 teintes) | oui(points) | protégée régions/départements |
| D03 | 23 | 307 | fiche | DRYOPTÉRIDACÉES | Polystichum setiferum (Forssk.) T. Moore ex Woyn. = Aspidium angulare Kit. ex Willd. | oui | oui(points) | protégée régions |
| D03 | 24 | 309 | fiche | DENNSTAEDTIACÉES | Pteridium aquilinum (L.) Kuhn = Pteris aquilina L. | oui(zones disjointes) | oui(points) | grille à DEUX zones non contiguës (A–aa ; b en XX–X) ; écotypes |
| D04 | 1 | 81 | fiche | ANOMODONTACÉES | Anomodon attenuatus (Hedw.) Huebener = Leskea attenuata Hedw. | oui | oui(teintes) |  |
| D04 | 2 | 83 | fiche | POLYTRICHACÉES | Atrichum undulatum (Hedw.) P. Beauv. | oui | oui(teintes) |  |
| D04 | 3 | 85 | fiche | AULACOMNIACÉES | Aulacomnium androgynum (Hedw.) Schwägr. = Mnium androgynum (Hedw.) Sm. | oui | oui(teintes) |  |
| D04 | 4 | 87 | fiche | AULACOMNIACÉES | Aulacomnium palustre (Hedw.) Schwägr. = Mnium palustre Hedw. | oui | oui(teintes) | LR Bryophytes Alsace NT; Nota var. polycephalum |
| D04 | 5 | 89 | fiche | LÉPIDOZIACÉES | Bazzania trilobata (L.) Gray = Mastigobryum trilobatum (L.) Nees = Jungermannia trilobata L. | oui | oui(teintes) | hépatique |
| D04 | 6 | 91 | fiche | BRACHYTHÉCIACÉES | Brachythecium rutabulum (Hedw.) Schimp. | oui | oui(teintes) |  |
| D04 | 7 | 93 | fiche | BRACHYTHÉCIACÉES | Brachytheciastrum velutinum (Hedw.) Ignatov & Huttunen = Brachytecium velutinum (Hedw.) Schimp. | oui | oui(teintes) | graphie imprimée « Brachytecium » conservée telle quelle |
| D04 | 8 | 95 | fiche | BUXBAUMIACÉES | Buxbaumia viridis (Moug. ex Lam. & DC.) Brid. ex Moug. & Nestl. = B. aphylla Hedw. var. viridis DC. | oui | oui(teintes) | liste nationale protégées + annexe II directive Habitats |
| D04 | 9 | 97 | fiche | CALLIERGONACÉES | Calliergon cordifolium (Hedw.) Kindb. = Amblystegium cordifolium Lindb. = Hypnum cordifolium Hedw. | oui | oui(teintes) | LR Alsace NT; Nota changement de famille |
| D04 | 10 | 99 | fiche | AMBLYST[…] (en-tête rogné) | Campyliadelphus chrysophyllus (Brid.) R.S. Chopra = Campylium chrysophyllum (Brid.) Lange | oui(2 teintes) | oui(teintes) | LR Auvergne EN; famille illisible (rognée) |
| D04 | 11 | 101 | fiche | LEUCOBRYACÉES | Campylopus flexuosus (Hedw.) Brid. = Dicranum flexuosum Hedw. | ? | ? | capture inclinée incluant la page en vis-à-vis |
| D04 | 12 | 103 | fiche | LEUCOBRYACÉES | Campylopus pilifer Brid. = C. polytrichoides De Not. = C. introflexus (Hedw.) Brid. var. polytrichoides (De Not.) Giacom. | ? | ? |  |
| D04 | 13 | 105 | fiche | BRACHYTHÉCIACÉES | Cirriphyllum piliferum (Hedw.) Grout = Hypnum piliferum Hedw. = Brachythecium piliferum (Hedw.) Kindb. | ? | ? |  |
| D04 | 14 | 107 | fiche | CLIMACIACÉES | Climacium dendroides (Hedw.) F. Weber & D. Mohr = Hypnum dendroides (Hedw.) L. ex With. = Calliergon solitarium (H. Möller) Broth. | ? | ? |  |
| D04 | 15 | 109 | fiche | CONOCÉPHALACÉES | Conocephalum conicum (L.) Dumort. = Fegatella conica (L.) Corda = Marchantia conica L. | ? | ? | hépatique à thalle |
| D04 | 16 | 111 | fiche | HYLOCOMIACÉES | Ctenidium molluscum (Hedw.) Mitt. | ? | ? |  |
| D04 | 17 | 113 | fiche | DICRANACÉES | Dicranella heteromalla (Hedw.) Schimp. = Dicranum heteromallum Hedw. | ? | ? |  |
| D04 | 18 | 115 | fiche | DICRANACÉES | Dicranum majus Sm. | ? | ? |  |
| D04 | 19 | 117 | fiche | DICRANACÉES | Dicranum polysetum Sw. ex anon. = Dicranum undulatum Ehrh. ex F. Weber & D. Mohr = D. rugosum Hoffm. ex Brid. | ? | ? |  |
| D04 | 20 | 119 | fiche | DICRANACÉES | Dicranum scoparium Hedw. | ? | ? |  |
| D05 | 1 | 491 | fiche | BÉTULACÉES | Alnus cordata (Loisel.) Duby [Aune] | ? | ? |  |
| D05 | 2 | 493 | fiche | BÉTULACÉES | Alnus glutinosa (L.) Gaertn. [Aune] | ? | ? |  |
| D05 | 3 | 495 | fiche | BÉTULACÉES | Alnus incana (L.) Moench subsp. incana [Aune] | ? | ? |  |
| D05 | 4 | 497 | fiche | ROSACÉES | Amelanchier ovalis Medik. subsp. ovalis = A. vulgaris Moench = A. rotundifolia Pers. | ? | ? |  |
| D05 | 5 | 499 | fiche | ÉRICACÉES | Arbutus unedo L. | ? | ? |  |
| D05 | 6 | 501 | fiche | ASTÉRACÉES (Composées) | Baccharis halimifolia L. = Baccharis cuneifolia Moench | ? | ? |  |
| D05 | 7 | 503 | fiche | BERBÉRIDACÉES | Berberis aquifolium Pursh = Mahonia aquifolium (Pursh) Nutt. | ? | ? | capture incluant la page en vis-à-vis |
| D05 | 8 | 505 | fiche | BERBÉRIDACÉES | Berberis vulgaris L. | ? | ? |  |
| D05 | 9 | 507 | fiche | BÉTULACÉES | Betula pendula Roth = B. verrucosa Ehrh. = B. alba auct. | ? | ? | p.509 absente |
| D05 | 10 | 511 | fiche | SCROPHULARIACÉES | Buddleja davidii Franch. = B. variabilis Hemsley [Buddleia] | ? | ? |  |
| D05 | 11 | 513 | fiche | BUXACÉES | Buxus sempervirens L. | ? | ? | capture incluant la page en vis-à-vis |
| D05 | 12 | 515 | fiche | ÉRICACÉES | Calluna vulgaris (L.) Hull | ? | ? |  |
| D05 | 13 | 517 | fiche | BÉTULACÉES | Carpinus betulus L. | ? | ? |  |
| D05 | 14 | 519 | fiche | FAGACÉES | Castanea sativa Mill. = C. vesca Gaertn. = C. vulgaris Lam. | ? | ? |  |
| D05 | 15 | 521 | fiche | CISTACÉES | Cistus lasianthus Lam. subsp. alyssoides (Lam.) Demoly = Halimium alyssoides (Lam.) K. Koch = Helianthemum alyssoides Vent. | ? | ? |  |
| D05 | 16 | 523 | fiche | CISTACÉES | Cistus salviifolius L. [salvifolius, salviaefolius] | ? | ? |  |
| D05 | 17 | 525 | fiche | RENONCULACÉES | Clematis flammula L. | ? | ? |  |
| D05 | 18 | 527 | fiche | RENONCULACÉES | Clematis vitalba L. | ? | ? |  |
| D05 | 19 | 529 | fiche | FABACÉES (Papilionacées) | Colutea arborescens L. | ? | ? | capture incluant la page en vis-à-vis |
| D05 | 20 | 531 | fiche | CORNACÉES | Cornus mas L. | ? | ? |  |
| D05 | 21 | 533 | fiche | CORNACÉES | Cornus sanguinea L. subsp. sanguinea | ? | ? |  |
| D05 | 22 | 535 | fiche | BÉTULACÉES | Corylus avellana L. | ? | ? |  |
| D05 | 23 | 537 | fiche | ROSACÉES | Cotoneaster integerrimus Medik. s.l. = C. vulgaris Lindl. [integerrima] | ? | ? |  |
| D06 | 1 | 127 | fiche | BRACHYTHÉCIACÉES | Eurhynchium striatum (Hedw.) Schimp. = Hypnum striatum Schreb. ex Hedw. | ? | ? |  |
| D06 | 2 | 129 | fiche | NECKÉRACÉES | Exsertotheca crispa (Hedw.) S. Olsson, Enroth & D. Quandt = Neckera crispa Hedw. = Hypnum crispum L. | ? | ? |  |
| D06 | 3 | 131 | fiche | FISSIDENTACÉES | Fissidens taxifolius Hedw. | ? | ? |  |
| D06 | 4 | 133 | fiche | BRACHYTÉCIACÉES (graphie imprimée) | Homalothecium lutescens (Hedw.) H. Rob. = Camptothecium lutescens (Hedw.) Schimp. | ? | ? | graphie de famille différente de p.91/93 |
| D06 | 5 | 135 | fiche | BRACHYTÉCIACÉES (graphie imprimée) | Homalothecium sericeum (Hedw.) Schimp. = Camptothecium sericeum (Hedw.) Kindb. | ? | ? |  |
| D06 | 6 | 137 | fiche | HYLOCOMIACÉES | Hylocomium splendens (Hedw.) Schimp. = Hypnum splendens Hedw. | ? | ? |  |
| D06 | 7 | 139 | fiche | HYPNACÉES | Hypnum cupressiforme Hedw. var. cupressiforme | ? | ? |  |
| D06 | 8 | 141 | fiche | HYPNACÉES | Hypnum jutlandicum Holmen & E. Warncke = H. ericetorum (Schimp.) Loeske = H. cupressiforme Hedw. var. ericetorum Schimp. | ? | ? |  |
| D06 | 9 | 143 | fiche | LEMBOPHYLLACÉES | Isothecium alopecuroides (Lam. ex Dubois) Isov. = I. myurum Brid. = I. viviparum Lindb. | ? | ? |  |
| D06 | 10 | 145 | fiche | BRACHYTHÉCIACÉES | Kindbergia praelonga (Hedw.) Ochyra = Eurhynchium praelongum (Hedw.) Schimp. var. stokesii (Turner) Dixon = Hypnum praelongum L. ex. Hedw. | ? | ? |  |
| D06 | 11 | 147 | fiche | LEUCOBRYACÉES | Leucobryum glaucum (Hedw.) Ångstr. | ? | ? |  |
| D06 | 12 | 149 | fiche | HYLOCOMIACÉES | Loeskeobryum brevirostre (Brid.) M. Fleisch. = Hylocomium brevirostre (Brid.) Schimp. = Hypnum brevirostre (Brid.) Ehrh. | ? | ? |  |
| D06 | 13 | 151 | fiche | LOPHOCOLÉACÉES | Lophocolea bidentata (L.) Dumort. | ? | ? |  |
| D06 | 14 | 153 | fiche | MARCHANTIACÉES | Marchantia polymorpha L. | ? | ? | transparence d'une page-intercalaire de genre (PLAGIOMNIUM/RHIZOMNIUM « Mnies ») ; p.155 absente |
| D06 | 15 | 157 | fiche | MNIACÉES | Mnium hornum Hedw. | ? | ? |  |
| D06 | 16 | 159 | fiche | BRACHYTHÉCIACÉES | Oxyrrhynchium hians (Hedw.) Loeske = Eurhynchium swartzii (Turner) Curn. = E. hians (Hedw.) Sande Lac. | ? | ? |  |
| D06 | 17 | 161 | fiche | PELLIACÉES | Pellia epiphylla (L.) Corda = Jungermannia epiphylla L. | ? | ? |  |
| D06 | 18 | 163 | fiche | PLAGIOCHILACÉES | Plagiochila asplenioides (L. emend. Taylor) Dumort. = P. asplenioides (L.) Dumort. var. major Nees | ? | ? |  |
| D06 | 19 | 165 | fiche | MNIACÉES | Plagiomnium affine (Blandow ex Funck) T.J. Kop. | ? | ? |  |
| D06 | 20 | 167 | fiche | MNIACÉES | Plagiomnium undulatum (Hedw.) T.J. Kop. = Mnium undulatum Hedw. | ? | ? |  |
| D06 | 21 | 169 | fiche | PLAGIOTHÉCIACÉES | Plagiothecium undulatum (Hedw.) Schimp. = Hypnum undulatum Hedw. | ? | ? |  |
| D06 | 22 | 171 | fiche | HYLOCOMIACÉES | Pleurozium schreberi (Willd. ex Brid.) Mitt. = Hypnum schreberi Willd. ex Brid. | ? | ? | p.173 absente (transparence « Polytrics ») |
| D06 | 23 | 175 | fiche | POLYTRICHACÉES | Polytrichum commune Hedw. | ? | ? |  |
| D06 | 24 | 177 | fiche | POLYTRICHACÉES | Polytrichum formosum Hedw. = Polytrichastrum formosum (Hedw.) G.L. Sm. = P. attenuatum Menzies ex Brid. | ? | ? |  |
| D07 | 1 | 641 | fiche | CAPRIFOLIACÉES | Lonicera caprifolium L. | ? | ? | capture incluant page en vis-à-vis + doigt ; n° page partiellement masqué |
| D07 | 2 | 643 | fiche | CAPRIFOLIACÉES | Lonicera etrusca Santi = Caprifolium etruscum (Santi) Schult. | ? | ? |  |
| D07 | 3 | 645 | fiche | CAPRIFOLIACÉES | Lonicera periclymenum L. subsp. periclymenum | ? | ? |  |
| D07 | 4 | 647 | fiche | CAPRIFOLIACÉES | Lonicera xylosteum L. | ? | ? |  |
| D07 | 5 | 649 | fiche | ROSACÉES | Malus sylvestris Mill. = M. acerba Mérat = Pyrus malus L. = P. sylvestris Gray | ? | ? |  |
| D07 | 6 | 651 | fiche | MYRICACÉES | Myrica gale L. = Gale palustris (Lam.) Chevall. | ? | ? |  |
| D07 | 7 | 653 | fiche | SANTALACÉES | Osyris alba L. | ? | ? |  |
| D07 | 8 | 655 | fiche | VITACÉES | Parthenocissus inserta (A. Kern.) Fritsch = P. quinquefolia auct. = P. vitacea Hitchc. | ? | ? |  |
| D07 | 9 | 657 | fiche | OLÉACÉES | Phillyrea latifolia L. = P. stricta Bertol. [Filaire, Philaire] | ? | ? | p.659 absente |
| D07 | 10 | 661 | fiche | PLATANACÉES | Platanus hispanica Münchh. = P. hybrida Brot. = P. acerifolia (Aiton) Willd. | ? | ? | pp.663-667 absentes |
| D07 | 11 | 668-669 | tableau | — | « QUELQUES CARACTÉRISTIQUES DES PRINCIPAUX CULTIVARS DE PEUPLIERS COMMERCIALISÉS EN FRANCE ENTRE 2006 ET 2015 » | non | non | double page pivotée ; 29 cultivars ; légende des notes imprimée sous le tableau (1-3 risque vent/vitesse ; 1-5 tolérance sanitaire/qualité bois) ; recouvrement partiel lignes Flevo/Fritzy Pauley |
| D07 | 12 | 671 | fiche | SALICACÉES | Populus alba L. | ? | ? |  |
| D07 | 13 | 673 | fiche | SALICACÉES | Populus ×canadensis Moench = Populus ×euramericana (Dode) Piccarolo | ? | ? | hybride |
| D07 | 14 | 675 | fiche | SALICACÉES | Populus ×canescens (Aiton) Sm. | ? | ? | hybride |
| D07 | 15 | 677 | fiche | SALICACÉES | Populus deltoides (Bartram) Marshall | ? | ? |  |
| D07 | 16 | 679 | fiche | SALICACÉES | Populus ×generosa Henry | ? | ? | hybride ; désigné par nom de cultivar |
| D07 | 17 | 681 | fiche | SALICACÉES | Populus nigra L. subsp. betulifolia (Pursh) W. Wettst. | ? | ? |  |
| D07 | 18 | 683 | fiche | SALICACÉES | Populus tremula L. | ? | ? |  |
| D07 | 19 | 685 | fiche | SALICACÉES | Populus trichocarpa Torr. & Gray ex Hook. | ? | ? |  |
| D09 | 1 | 859 | fiche | MALVACÉES | Tilia cordata Mill. = T. parvifolia (Ehrh.) Hoffm. = T. silvestris Desf. | ? | ? | Nota : genre auparavant dans Tiliacées |
| D09 | 2 | 861 | fiche | MALVACÉES | Tilia platyphyllos Scop. = T. grandifolia Ehrh. | ? | ? | p.863 absente |
| D09 | 3 | 865 | fiche | FABACÉES (Papilionacées) | Ulex europaeus L. subsp. europaeus | ? | ? |  |
| D09 | 4 | 867 | fiche | FABACÉES (Papilionacées) | Ulex gallii Planch. = U. minor subsp. gallii (Planch.) Castrov. & Valdés Berm. | ? | ? |  |
| D09 | 5 | 869 | fiche | FABACÉES (Papilionacées) | Ulex minor Roth = U. nanus T. F. Forst ex Symons | ? | ? | pp.871-873 absentes |
| D09 | 6 | 875 | fiche | ULMACÉES | Ulmus glabra Huds. = U. montana With. = U. scabra Mill. | ? | ? |  |
| D09 | 7 | 877 | fiche | ULMACÉES | Ulmus laevis Pall. = U. effusa Willd. = U. pedunculata Foug. | ? | ? |  |
| D09 | 8 | 879 | fiche | ULMACÉES | Ulmus minor Mill. = U. campestris auct. = U. vulgaris Pall. | ? | ? |  |
| D09 | 9 | 881 | fiche | ÉRICACÉES | Vaccinium myrtillus L. | ? | ? |  |
| D09 | 10 | 883 | fiche | ÉRICACÉES | Vaccinium oxycoccos (Hill) A. Gray = Oxycoccus quadripetalus Gilib. = O. palustris Pers. | ? | ? | p.885 absente |
| D09 | 11 | 887 | fiche | ADOXACÉES | Viburnum lantana L. | ? | ? |  |
| D09 | 12 | 889 | fiche | ADOXACÉES | Viburnum opulus L. | ? | ? |  |
| D09 | 13 | 891 | fiche | ADOXACÉES | Viburnum tinus L. | ? | ? | Nota : genre auparavant dans Caprifoliacées |
| D09 | 14 | 893 | fiche | SANTALACÉES | Viscum album L. subsp. album | ? | ? | Nota : genre auparavant dans Loranthacées |
| D09 | 15 | 895 | fiche | VITACÉES | Vitis vinifera L. subsp. sylvestris (C.C. Gmel.) Hegi = V. sylvestris C.C. Gmel. | ? | ? | transparence page suivante : « LES ESPÈCES HERBACÉES » (intercalaire de partie, non capturé) |
| D10 | 1 | 593 | fiche | OLÉACÉES | Fraxinus angustifolia Vahl subsp. angustifolia | ? | ? |  |
| D10 | 2 | 595 | fiche | OLÉACÉES | Fraxinus excelsior L. | ? | ? |  |
| D10 | 3 | 597 | fiche | CISTACÉES | Fumana procumbens (Dunal) Gren. & Godr. = F. vulgaris Spach p.p. = Helianthemum procumbens Dunal | ? | ? | p.599 absente (transparence « Genêts ») |
| D10 | 4 | 601 | fiche | FABACÉES (Papilionacées) | Genista anglica L. | ? | ? |  |
| D10 | 5 | 603 | fiche | FABACÉES (Papilionacées) | Genista germanica L. | ? | ? |  |
| D10 | 6 | 605 | fiche | FABACÉES (Papilionacées) | Genista pilosa L. subsp. pilosa | ? | ? | capture incluant page en vis-à-vis |
| D10 | 7 | 607 | fiche | FABACÉES (Papilionacées) | Genista sagittalis L. = Chamaespartium sagittale (L.) P. Gibbs = Genistella sagittalis (L.) Gams | ? | ? |  |
| D10 | 8 | 609 | fiche | FABACÉES (Papilionacées) | Genista tinctoria L. | ? | ? | capture incluant page en vis-à-vis |
| D10 | 9 | 611 | fiche | ARALIACÉES | Hedera helix L. | ? | ? |  |
| D10 | 10 | 613 | fiche | ASTÉRACÉES (Composées) | Helichrysum stoechas (L.) Moench subsp. stoechas = Gnaphalium stoechas L. [staechas] | ? | ? |  |
| D10 | 11 | 615 | fiche | FABACÉES (Papilionacées) | Hippocrepis emerus (L.) Lassen subsp. emerus = Coronilla emerus L. subsp. emerus | ? | ? |  |
| D10 | 12 | 617 | fiche | ÉLÉAGNACÉES | Hippophaë rhamnoides L. | ? | ? |  |
| D10 | 13 | 619 | fiche | HYPÉRICACÉES | Hypericum androsaemum L. = Androsaemum officinale All. | ? | ? |  |
| D10 | 14 | 621 | fiche | AQUIFOLIACÉES | Ilex aquifolium L. | ? | ? | p.623 absente |
| D10 | 15 | 625 | fiche | JUGLANDACÉES | Juglans nigra L. | ? | ? | capture incluant page en vis-à-vis |
| D10 | 16 | 627 | fiche | JUGLANDACÉES | Juglans regia L. | ? | ? | capture incluant page en vis-à-vis |
| D10 | 17 | 629 | fiche | FABACÉES (Papilionacées) | Laburnum anagyroides Medik. = L. vulgare (Griseb.) J. Presl = Cytisus laburnum L. | ? | ? |  |
| D10 | 18 | 631 | fiche | LAURACÉES | Laurus nobilis L. | ? | ? | p.633 absente |
| D10 | 19 | 635 | fiche | ALTINGIACÉES | Liquidambar styraciflua L. | ? | ? |  |
| D10 | 20 | 637 | fiche | MAGNOLIACÉES | Liriodendron tulipifera L. | ? | ? |  |
| D11 | 1 | 345 | fiche | PINACÉES | Abies alba Mill. = A. pectinata (Lam.) DC. | ? | ? |  |
| D11 | 2 | 347 | fiche | PINACÉES | Abies bornmuelleriana Mattf. = A. nordmanniana subsp. bornmuelleriana (Mattf.) Coode & Cullen | ? | ? | p.351 absente |
| D11 | 3 | 349 | fiche | PINACÉES | Abies cephalonica J.W. Loudon | ? | ? |  |
| D11 | 4 | 353 | fiche | PINACÉES | Abies grandis (Douglas ex D. Don) Lindl. | ? | ? | nom vernaculaire « Canada et USA : Grand Fir » |
| D11 | 5 | 355 | fiche | PINACÉES | Abies nordmanniana (Steven) Spach | ? | ? |  |
| D11 | 6 | 357 | fiche | PINACÉES | Cedrus atlantica (Manetti ex Endl.) Carrière | ? | ? |  |
| D11 | 7 | 359 | fiche | CUPRESSACÉES | Chamaecyparis lawsoniana (A. Murray) Parl. = Cupressus lawsoniana A. Murray | ? | ? |  |
| D11 | 8 | 361 | fiche | CUPRESSACÉES | Cryptomeria japonica (L. f.) D. Don | ? | ? | pp.363 absente |
| D11 | 9 | 365 | fiche | CUPRESSACÉES | Cupressus macrocarpa Hartw. | ? | ? | p.367 absente |
| D11 | 10 | 369 | fiche | CUPRESSACÉES | Juniperus communis L. subsp. communis | ? | ? |  |
| D11 | 11 | 371 | fiche | CUPRESSACÉES | Juniperus oxycedrus L. subsp. oxycedrus | ? | ? |  |
| D11 | 12 | 373 | fiche | PINACÉES | Larix decidua Mill. subsp. decidua = L. europaea DC. | ? | ? |  |
| D11 | 13 | 375 | fiche | PINACÉES | Larix kaempferi (Lamb.) Carrière = L. leptolepis (Siebold & Zucc.) Gordon = L. japonica Carrière | ? | ? |  |
| D11 | 14 | 377 | fiche | PINACÉES | Picea abies (L.) H. Karst. susbp. abies = P. excelsa Link | ? | ? | coquille imprimée « susbp. » conservée |
| D11 | 15 | 379 | fiche | PINACÉES | Picea sitchensis (Bong.) Carrière = P. menziesii Carrière | ? | ? | pp.381-383 absentes (transparence « Pins ») |
| D11 | 16 | 385 | fiche | PINACÉES | Pinus contorta Dougl. ex Loudon var. murrayana (Balf.) Engelm. = P. murrayana Balf. | ? | ? |  |
| D11 | 17 | 387 | fiche | PINACÉES | Pinus nigra Arnold subsp. laricio (Poir.) Maire var. calabrica (Loud.) Schneid. = P. laricio Poir. var. calabrica (Loud.) Schneid. | ? | ? |  |
| D11 | 18 | 389 | fiche | PINACÉES | Pinus nigra Arnold subsp. laricio (Poir.) Maire var. corsicana (Loudon) Hyl. = P. laricio Poir. var. corsicana (Loudon) Hyl. | ? | ? |  |
| D11 | 19 | 391 | fiche | PINACÉES | Pinus nigra Arnold subsp. nigra = P. nigra Arnold subsp. nigricans Host var. austriaca (Höss) Newman = P. laricio Poir. var. austriaca Loudon | ? | ? |  |
| D11 | 20 | 393 | fiche | PINACÉES | Pinus pinaster Aiton = P. maritima Mill. | ? | ? |  |
| D11 | 21 | 395 | fiche | PINACÉES | Pinus radiata D. Don = P. insignis Dougl. | ? | ? |  |
| D11 | 22 | 397 | fiche | PINACÉES | Pinus strobus L. | ? | ? |  |
| D11 | 23 | 399 | fiche | PINACÉES | Pinus sylvestris L. | ? | ? |  |
| D11 | 24 | 401 | fiche | PINACÉES | Pinus taeda L. | ? | ? |  |
| D12 | 1 | 403 | fiche | PINACÉES | Pseudotsuga menziesii (Mirb.) Franco var. menziesii = P. douglasii (Sabine ex Lamb.) Carrière = P. taxifolia (Lamb.) Britton | ? | ? | nom vernaculaire « USA : Oregon Pine » |
| D12 | 2 | 405 | fiche | CUPRESSACÉES | Sequoia sempervirens (D. Don.) Endl. | ? | ? |  |
| D12 | 3 | 407 | fiche | CUPRESSACÉES | Sequoiadendron giganteum (Lindl.) J. Buchholz = Sequoia gigantea (Lindl.) Decne = Wellingtonia gigantea Lindl. | ? | ? | p.409 absente |
| D12 | 4 | 411 | fiche | TAXACÉES | Taxus baccata L. | ? | ? |  |
| D12 | 5 | 413 | fiche | CUPRESSACÉES | Thuja plicata D. Don ex Lamb. = T. gigantea Nutt. = T. lobbii Hort. | ? | ? |  |
| D12 | 6 | 415 | fiche | PINACÉES | Tsuga heterophylla (Rafn.) Sarg. = T. albertiana (A. Murray) Sénéclauze | ? | ? | transparence p.416 : « LES ANGIOSPERMES » + « CLÉ GÉNÉRALE DE DÉTERMINATION… » (non capturée) ; pp.417-467 absentes |
| D12 | 7 | 469 | fiche | SAPINDACÉES | Acer campestre L. | ? | ? | Nota : genre auparavant dans Acéracées |
| D12 | 8 | 471 | fiche | SAPINDACÉES | Acer monspessulanum L. | ? | ? |  |
| D12 | 9 | 473 | fiche | SAPINDACÉES | Acer negundo L. | ? | ? |  |
| D12 | 10 | 475 | fiche | SAPINDACÉES | Acer opalus Mill. subsp. opalus = A. opulifolium Chaix = A. italicum Lauth | ? | ? |  |
| D12 | 11 | 477 | fiche | SAPINDACÉES | Acer platanoides L. | ? | ? |  |
| D12 | 12 | 479 | fiche | SAPINDACÉES | Acer pseudoplatanus L. | ? | ? |  |
| D12 | 13 | 481 | fiche | FABACÉES (Papilionacées) | Adenocarpus complicatus (L.) J. Gay | ? | ? | noms vernaculaires suffixés « (c) » / « (p) » : signification non documentée sur la page |
| D12 | 14 | 483 | fiche | SAPINDACÉES | Aesculus hippocastanum L. | ? | ? |  |
| D12 | 15 | 485 | fiche | SIMAROUBACÉES | Ailanthus altissima (Mill.) Swingle = A. glandulosa Desf. [Ailanthus] | ? | ? | pp.487-489 absentes |
| D13 | 1 | 543 | fiche | ROSACÉES | Crataegus germanica (L.) Kuntze = Mespilus germanica L. | ? | ? | pp.539-541 absentes |
| D13 | 2 | 545 | fiche | ROSACÉES | Crataegus laevigata (Poir.) DC. = C. oxyacantha (L.) p.p. = C. oxyacanthoides Thuill. | ? | ? |  |
| D13 | 3 | 547 | fiche | ROSACÉES | Crataegus monogyna Jacq. | ? | ? |  |
| D13 | 4 | 549 | fiche | ROSACÉES | Crataegus rosiformis Janka = C. lindmannii (Hrabetová) Chr. = C. rhipidophylla auct. | ? | ? | p.551 absente |
| D13 | 5 | 553 | fiche | FABACÉES (Papilionacées) | Cytisus hirsutus L. = Chamaecytisus supinus (L.) Link = C. supinus L. subsp. capitatus Scop. = C. capitatus Scop. | ? | ? | capture incluant page en vis-à-vis ; lecture des synonymes à confirmer |
| D13 | 6 | 555 | fiche | FABACÉES (Papilionacées) | Cytisus oromediterraneus Rivas Mart. et al. = C. purgans auct. = C. balansae (Boiss.) Ball subsp. europaeus (G. López & Jarvis) Muñoz Garm. = Genista purgans L. | ? | ? |  |
| D13 | 7 | 557 | fiche | FABACÉES (Papilionacées) | Cytisus scoparius (L.) Link subsp. scoparius = Sarothamnus scoparius (L.) Wimm. = Genista scoparia Lam. | ? | ? |  |
| D13 | 8 | 559 | fiche | ÉRICACÉES | Daboecia cantabrica (Huds.) K. Koch = D. polifolia Don | ? | ? | p.561 absente (transparence « Daphnés ») |
| D13 | 9 | 563 | fiche | THYMÉLÉACÉES | Daphne gnidium L. | ? | ? |  |
| D13 | 10 | 565 | fiche | THYMÉLÉACÉES | Daphne laureola L. | ? | ? |  |
| D13 | 11 | 567 | fiche | THYMÉLÉACÉES | Daphne mezereum L. | ? | ? | p.569 absente (transparence « Bruyères ») |
| D13 | 12 | 571 | fiche | ÉRICACÉES | Erica ciliaris L. | ? | ? |  |
| D13 | 13 | 573 | fiche | ÉRICACÉES | Erica cinerea L. | ? | ? |  |
| D13 | 14 | 575 | fiche | ÉRICACÉES | Erica scoparia L. subsp. scoparia | ? | ? |  |
| D13 | 15 | 577 | fiche | ÉRICACÉES | Erica tetralix L. | oui | oui(points) | page photographiée pivotée 90° ; protégée régions + dépt |
| D13 | 16 | 579 | fiche | ÉRICACÉES | Erica vagans L. | oui(2 teintes) | oui(points) | page pivotée ; protégée régions + dépts |
| D13 | 17 | 581 | fiche | CÉLASTRACÉES | Euonymus europaeus L. = E. vulgaris Mill. [Evonymus] | oui(2 teintes) | oui(points) | page pivotée ; inclut la page d'illustration en vis-à-vis (p.580, planche numérotée) |
| D13 | 18 | 583 | fiche | CÉLASTRACÉES | Euonymus latifolius (L.) Mill. (lecture partielle) | ? | ? | page pivotée ; identité à confirmer à pleine résolution |
| D13 | 19 | 585 | fiche | FAGACÉES | Fagus sylvatica L. | ? | ? | page pivotée |
| D13 | 20 | 587 | fiche | RHAMNACÉES | Frangula alnus Mill. subsp. alnus = Rhamnus frangula L. = F. dodonei Ard. | ? | ? | capture incluant page en vis-à-vis |
| D14 | 1 | 691 | fiche | ROSACÉES | Prunus avium L. = Ce[rasus…] (tronqué) | ? | ? | photo majoritairement hors page (clavier d'ordinateur) ; fiche largement illisible ; transparence « Clé partielle » |
| D14 | 2 | 693 | fiche | ROSACÉES | Prunus cerasifera Ehrh. | ? | ? | capture incluant page en vis-à-vis |
| D14 | 3 | 695 | fiche | ROSACÉES | Prunus laurocerasus L. = Cerasus laurocerasus (L.) Loisel. | ? | ? | capture incluant page en vis-à-vis |
| D14 | 4 | 697 | fiche | ROSACÉES | Prunus mahaleb L. = Cerasus mahaleb (L.) Mill. | ? | ? |  |
| D14 | 5 | 699 | fiche | ROSACÉES | Prunus padus L. var. padus = Cerasus padus (L.) Delarb. = P. racemosa Lam. | ? | ? |  |
| D14 | 6 | 701 | fiche | ROSACÉES | Prunus serotina Ehrh. | ? | ? |  |
| D14 | 7 | 703 | fiche | ROSACÉES | Prunus spinosa L. var. spinosa | ? | ? |  |
| D15 | 1 | 811 | fiche | SALICACÉES | Salix elaeagnos Scop. = S. incana Schrank [eleagnos] | ? | ? |  |
| D15 | 2 | 813 | fiche | SALICACÉES | Salix fragilis L. | ? | ? |  |
| D15 | 3 | 815 | fiche | SALICACÉES | Salix pentandra L. | ? | ? |  |
| D15 | 4 | 817 | fiche | SALICACÉES | Salix purpurea L. | ? | ? |  |
| D15 | 5 | 819 | fiche | SALICACÉES | Salix repens L. subsp. repens var. repens | ? | ? |  |
| D15 | 6 | 821 | fiche | SALICACÉES | Salix triandra L. = S. amygdalina L. | ? | ? |  |
| D15 | 7 | 823 | fiche | SALICACÉES | Salix viminalis L. | ? | ? | p.825 absente (transparence « Sureaux ») |
| D15 | 8 | 827 | fiche | ADOXACÉES | Sambucus nigra L. | ? | ? |  |
| D15 | 9 | 829 | fiche | ADOXACÉES | Sambucus racemosa L. subsp. racemosa | ? | ? |  |
| D15 | 10 | 831 | fiche | SOLANACÉES | Solanum dulcamara L. var. dulcamara | ? | ? | pp.833-835 absentes (transparence « Alisiers, Sorbiers, Cormier » + « Clé partielle de détermination ») |
| D15 | 11 | 837 | fiche | ROSACÉES | Sorbus aria (L.) Crantz [Allouchier] | ? | ? |  |
| D15 | 12 | 839 | fiche | ROSACÉES | Sorbus aucuparia L. subsp. aucuparia | ? | ? |  |
| D15 | 13 | 841 | fiche | ROSACÉES | Sorbus domestica L. | ? | ? |  |
| D15 | 14 | 843 | fiche | ROSACÉES | Sorbus latifolia (Lam.) Pers. | ? | ? |  |
| D15 | 15 | 845 | fiche | ROSACÉES | Sorbus torminalis (L.) Crantz | ? | ? |  |
| D15 | 16 | 847 | fiche | FABACÉES (Papilionacées) | Spartium junceum L. | ? | ? | Nota confusion avec Genista hispanica L. |
| D15 | 17 | 849 | fiche | ROSACÉES | Spiraea hypericifolia L. subsp. obovata (Waldst. & Kit. ex Willd.) H. Huber = S. obovata Willd. | ? | ? |  |
| D15 | 18 | 851 | fiche | OLÉACÉES | Syringa vulgaris L. | ? | ? |  |
| D15 | 19 | 853 | fiche | TAMARICACÉES | Tamarix gallica L. = T. anglica Webb | ? | ? | pp.855-857 absentes (transparence « Tilleuls ») |
| D16 | 1 | 751 | fiche | GROSSULARIACÉES | Ribes alpinum L. | ? | ? |  |
| D16 | 2 | 753 | fiche | GROSSULARIACÉES | Ribes nigrum L. | ? | ? |  |
| D16 | 3 | 755 | fiche | GROSSULARIACÉES | Ribes rubrum L. = R. sylvestre (Lam.) Syme = R. vulgare Lam. var. sylvestre | ? | ? |  |
| D16 | 4 | 757 | fiche | GROSSULARIACÉES | Ribes uva-crispa L. | ? | ? |  |
| D16 | 5 | 759 | fiche | FABACÉES (Papilionacées) | Robinia pseudoacacia L. | ? | ? | pp.761-765 absentes (transparence « Rosiers, Églantiers ») |
| D16 | 6 | 767 | fiche | ROSACÉES | Rosa arvensis Huds. | ? | ? |  |
| D16 | 7 | 769 | fiche | ROSACÉES | Rosa canina aggr. (incluant notamment R. canina L., R. corymbifera Borkh., R. obtusifolia Desv., R. stylosa Desv., R. abietina Gren.) | ? | ? | agrégat (taxon collectif) |
| D16 | 8 | 771 | fiche | ROSACÉES | Rosa rubiginosa L. | ? | ? |  |
| D16 | 9 | 773 | fiche | ROSACÉES | Rosa sempervirens L. | ? | ? |  |
| D16 | 10 | 775 | fiche | ROSACÉES | Rosa spinosissima L. subsp. spinosissima = R. pimpinellifolia L. | ? | ? | pp.777-779 absentes (transparence « Ronces, Framboisier ») |
| D16 | 11 | 781 | fiche | ROSACÉES | Rubus caesius L. | ? | ? |  |
| D16 | 12 | 783 | fiche | ROSACÉES | Rubus canescens DC. = R. tomentosus Borkh. | ? | ? |  |
| D16 | 13 | 785 | fiche | ROSACÉES | Rubus fruticosus aggr. | ? | ? | agrégat |
| D16 | 14 | 787 | fiche | ROSACÉES | Rubus idaeus L. subsp. idaeus | ? | ? |  |
| D16 | 15 | 789 | fiche | ROSACÉES | Rubus ulmifolius Schott | ? | ? |  |
| D16 | 16 | 791 | fiche | ASPARAGACÉES | Ruscus aculeatus L. | ? | ? | mention « Habitats, faune, flore » ; pp.793-799 absentes (transparence « Saules, Osiers ») |
| D16 | 17 | 801 | fiche | SALICACÉES | Salix alba L. | ? | ? |  |
| D16 | 18 | 803 | fiche | SALICACÉES | Salix atrocinerea Brot. = S. acuminata Mill. = S. oleifolia Sm. | ? | ? |  |
| D16 | 19 | 805 | fiche | SALICACÉES | Salix aurita L. | ? | ? |  |
| D16 | 20 | 807 | fiche | SALICACÉES | Salix caprea L. | ? | ? |  |
| D16 | 21 | 809 | fiche | SALICACÉES | Salix cinerea L. | ? | ? |  |

## Annexe 2 — Folios impairs absents (plage 81–895)

Calcul sur les folios de fiches lus (118 folios impairs absents). Le contenu de ces pages est **inconnu** ; des transparences suggèrent parfois une page d'introduction de genre (« Mnies », « Polytrics », « Genêts », « Pins », « Rosiers, Églantiers », « Saules, Osiers », « Tilleuls »…) — hypothèse non établie. Les folios 1–80 (hors 26–29) et > 895 ne sont pas capturés.

121–125, 155, 173, 189, 201–203, 223–239, 251, 257–259, 273–275, 297, 313–343, 351, 363, 367, 381–383, 409, 417–467, 487–489, 509, 539–541, 551, 561, 569, 589–591, 599, 623, 633, 639, 659, 663–667, 687–689, 705–707, 713–717, 737, 747–749, 761–765, 777–779, 793–799, 825, 833–835, 855–857, 863, 871–873, 885

Note : le folio 723 est capturé deux fois (D02 p.1 et p.2) ; le tableau 668–669 occupe des folios pairs.

