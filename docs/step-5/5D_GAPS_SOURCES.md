# 5D-ARCH — Sources et corpus manquants

**5D-ARCH révision 2 — architecture confrontée aux documents de terrain sol / station / inventaire.** (Pas une
validation de modèle SQL.)

**5D-ARCH révision 3 — architecture inventaire confrontée à ANALYSE_FICHE_INVENTAIRE.md.** (Pas une validation de modèle SQL.) Le document est désormais
disponible ; les manques qu'il établit lui-même sont repris au § 6. **Le corpus flore reste manquant** (§ 2).

Date : 2026-10-05. Aucun téléchargement n'a été fait. Ce document dit **ce qu'il faut obtenir** et **pourquoi**, sans
choisir de source à la place de l'utilisateur et sans remplir aucune valeur. Les règles de verrouillage seront celles
de 5B / 5D-A1 : fichier, SHA-256 sur les octets reçus, statut `observed`, provenance (URL officielle ou
`user_supplied`), métadonnées citées depuis le fichier, aucune provenance inventée.

## 1. Documents de travail : état réel après la révision 3

La révision 1 les déclarait absents. **Trois d'entre eux sont devenus disponibles et ont été étudiés en révision 2**
(fournis par l'utilisateur le 2026-10-05, copies numérisées, aucune provenance web). **Le quatrième,
`ANALYSE_FICHE_INVENTAIRE.md`, est disponible et étudié en révision 3.** Ils ne sont **pas verrouillés** dans le corpus
(décision D-20). Détail des métadonnées et des empreintes : document maître § 0.2.

| Document | État | Étudié en révision 2 | Portée | Limites |
| --- | --- | --- | --- | --- |
| `RELEVE DES VARIABLES STATIONNELLES.pdf` | **DISPONIBLE** (1 page, photo d'une fiche vierge) | oui, lecture visuelle intégrale | localisation (forêt, parcelle, x, y, carte, auteur, n° de relevé, date) ; géomorphologie à trois échelles ; position topographique au point ; bilan des circulations latérales ; éclairement direct au sol ; remarques ou croquis ; tableau floristique (n°, nom, ab/do) | aucun auteur, organisme, date ni version ; aucune méthode, aucune définition de classe ; « confinement » et « exposition » en cases libres ; échelle ab/do non écrite ; ni strate ni surface de relevé ; aucune clé de station ; une page seulement |
| `Aide_releve_pedologique.pdf` | **DISPONIBLE** (1 page, couche texte) | oui, texte intégral | 12 rubriques (litière, profondeur, texture, éléments grossiers, structure, compacité, calcaire, hydromorphie, racines, pH, réserve utile, conclusion) et les thèmes de commentaire associés | aide à l'interprétation, **pas une fiche de description** : ni horizons, ni couleur, ni vocabulaires, ni seuils, ni méthodes ; aucune métadonnée, aucun auteur |
| Documents joints : `FallbackPDF.pdf` (table de réserve utile par classe de texture) et `CHARTS FOR ESTIMATING PROPORTIONS.pdf` (planches « ANNEXE 3 ») | **DISPONIBLES** (photos, 1 page chacun) | oui, lecture visuelle | méthode candidate de RU (table) ; méthode d'estimation visuelle des % de taches et d'éléments grossiers (planches) | table : moyennes d'un département (Aisne), triangle de texture de l'Aisne, capacité au champ à pF 2,5 (remarque écrite) ; planches : extraites d'une annexe non fournie ; texte transparent au verso non exploité |
| `ANALYSE_FICHE_INVENTAIRE.md` (`docs/step-4/ANALYSE_FICHE_INVENTAIRE.md`) | **DISPONIBLE** | **oui, ÉTUDIÉ EN RÉVISION 3** (lecture intégrale) | source d'analyse du classeur d'inventaire Combes : contenu (53 placettes, 753 cellules, 2 702 tiges), protocole déduit avec niveau de certitude, rattachements, anomalies, calculable / non calculable, informations manquantes (document maître § 0.5 et § 6.3) | ce n'est ni un protocole ni une méthode officielle ; il distingue les faits constatés des conventions seulement déduites ; aucune date ni auteur écrits ; outils cités (`parse_fiche.py`, `out/*.csv`) absents du dépôt |
| 16 guides CNPF du dossier « CNPF ESSENCE » (hors Douglas et chênes blancs) | **DISPONIBLES** (fournis le 2026-10-05) | oui, **contrôle de généralité seulement** | besoins N1–N9 et précautions C1–C4 (document maître § 11.4) | **verrouillés le 2026-12-08 (5D-A1 bis, `5D_A1BIS_CADRAGE_16_GUIDES_CNPF.md`)** ; non inventoriés, aucune valeur transcrite ; inventaire (étape B) à faire |

Manques que ces documents **ne comblent pas** (et qui restent des manques) : vocabulaires de couleur, structure,
compacité, litière, humus ; méthode de relevé de profil ; échelle d'abondance-dominance ; strates et surface du relevé
floristique ; système de coordonnées ; vocabulaire du confinement ; référentiel pédologique ; catalogue de stations.

## 2. FLORE FORESTIÈRE — **CORPUS MANQUANT / À CONSTITUER**

Révision 3 : **inchangé**. `ANALYSE_FICHE_INVENTAIRE.md` ne traite que des essences du peuplement (libellés du
classeur) ; il ne contient aucune espèce de la flore, aucune valeur écologique, aucun groupe indicateur. **Le corpus
flore forestière reste manquant et le lot documentaire 5D-B0 reste obligatoire.**

Révision 2 : **inchangé, toujours le manque principal.** La fiche station prévoit un relevé floristique (n°, nom,
ab/do) mais ne contient aucune espèce, aucune échelle, aucune valeur ; l'aide sol ne nomme aucune espèce. Aucun
taxon, aucun coefficient, aucun groupe indicateur, aucune valeur écologique n'est ajouté ; TAXREF n'est pas choisi ;
**le lot documentaire 5D-B0 reste obligatoire.**

**Constat.** Le dépôt ne contient aucune source botanique : ni référentiel taxonomique de flore, ni flore forestière,
ni valeurs écologiques, ni groupes d'espèces indicatrices. `ref.species` ne contient que 31 essences forestières en
nomenclature provisoire (`DEV_PROVISIONAL`, « nomenclature botanique usuelle », non sourcée). **Aucune liste
d'espèces, aucun coefficient, aucun groupe écologique, aucune valeur d'Ellenberg ni aucun rattachement stationnel
n'est fourni ou supposé ici.**

Ce qu'il faudra obtenir **avant 5D-B** (lot proposé 5D-B0, documentaire seulement) :

| Besoin | Ce que la source doit apporter | Questions à trancher | Couche |
| --- | --- | --- | --- |
| **Référentiel taxonomique** | identifiants stables, noms valides, rangs, synonymies, version datée | **version de TAXREF** (D-1) ; règle de mise à jour ; articulation avec `ref.species` (D-3) | A |
| **Flore forestière de référence** | liste des taxons de la flore forestière du territoire, critères d'identification, noms vernaculaires | quelle(s) source(s) (D-2) ; territoire couvert (Bourgogne-Franche-Comté ? national ?) ; édition | A, B |
| **Valeurs écologiques / groupes indicateurs** | pour chaque taxon ou groupe : position sur les gradients (humidité, acidité, niveau trophique, humus, milieu), force indicatrice, telles qu'écrites | quelle(s) source(s) (D-4) ; échelles (classes ou valeurs) ; territoire de validité ; règle d'affichage si deux sources divergent | C |
| **Méthode de relevé** | surface de relevé, strates et seuils de hauteur, échelle d'abondance-dominance | D-7 (la fiche station dit « ab/do » sans écrire l'échelle, et n'a ni strate ni surface) | B |
| **Lien flore → station** | groupes ou espèces utilisés par un catalogue de stations | dépend du catalogue retenu (§ 3) | C, diagnostic stationnel |

Exigences pour chaque source de flore :

- **Couverture territoriale** explicite (territoire tel qu'écrit, rattachement au référentiel de territoires si
  possible, sinon ambiguïté enregistrée comme DA-09).
- **Version** ou édition, date, éditeur tels qu'écrits.
- **Droits et provenance** : fichier verrouillé ; si copie fournie par l'utilisateur, `user_supplied` sans URL
  inventée ; extraits ≤ 300 caractères ; dépôt privé si les extraits reproduisent l'essentiel d'un tableau.
- **Citations exploitables** : page et localisateur pour chaque valeur écologique ; une valeur lue sur un graphique
  ou déduite n'est pas admise.
- **Contradictions** : deux sources qui classent différemment un même taxon sont gardées toutes les deux.

Effet tant que le corpus manque : un relevé botanique pourra être saisi (couches A minimales et B), mais **aucun
diagnostic floristique** ne sera produit ; les références qui en dépendent restent NOT_EVALUABLE avec le motif
« corpus flore absent ».

## 3. Stations forestières

| Besoin | État | Référence dans le dépôt |
| --- | --- | --- |
| Catalogue(s) ou guide(s) de stations couvrant les Combes | aucun | SRGS annexe 7 : diamètres par classe de station définis par deux catalogues (2004 et 2021) **hors corpus** → règle BLOCKED (`5C_INVENTAIRE_NORMATIF.md`, AMB annexe 7) |
| Typologies de peuplement | aucune | SRGS p. 43 cite des typologies (SFFC 2012 et 2009, CRPF Centre 1999), à obtenir (`5D_A_PLAN_REFERENCES_CNPF.md` § 17) |
| Outils climatiques cités par le SRGS (Bioclimsol, ClimEssences) | non intégrés | cités au plan 5D-A § 16 : à traiter comme sources, jamais de mémoire |
| Méthode de relevé des variables stationnelles | **fiche disponible** (variables, cases), **méthode non écrite** (instruments, unités de l'altitude et de l'exposition, vocabulaire du confinement, système de coordonnées) | § 1 ; D-16, D-17, D-18 |
| Clé de détermination des stations | absente (la fiche n'en contient pas) | D-5 |

## 4. Sol et pédologie

| Besoin | État |
| --- | --- |
| Aide à l'interprétation du relevé pédologique | **disponible** (`Aide_releve_pedologique.pdf`, § 1) |
| Méthode d'estimation des % de taches et d'éléments grossiers | **disponible** (planches « ANNEXE 3 », § 1) |
| Fiche de description de profil (horizons, couleur, vocabulaires de structure, compacité, litière, humus) | **absente** : les deux sources sol ne la remplacent pas |
| Référentiel de couleur | absent (l'en-tête des planches cite un « Revised Standard Soil Color Chart », non fourni) |
| Triangle de texture de référence et version | à choisir (D-19) ; la table RU cite le triangle de l'Aisne (JAMAGNE) |
| Référentiel pédologique (types de sols, formes d'humus) et version | à choisir (D-6) |
| Méthode de calcul de la réserve utile | **une table candidate disponible** (portée : Aisne ; classes du triangle de l'Aisne) ; non retenue (D-6) ; sans décision, RU NOT_COMPUTABLE |
| Analyses de laboratoire éventuelles | aucune |

## 5. Données externes (lieu)

| Donnée | Usage | État |
| --- | --- | --- |
| Géométries réelles (UG, parcelles) | surfaces, subdivisions, rattachement des placettes | aucune géométrie réelle Combes (étape 4) |
| Positions des placettes et plan d'échantillonnage (coordonnées GPS, plan ou carte) | rattachement placette → UG ; précision statistique liée au plan | aucune (étape 4) ; **manque confirmé par AFI** (r3) |
| Modèle numérique de terrain | pente, exposition, altitude externes | absent |
| Carte géologique | substrat externe | absente |
| Données climatiques (séries, projections) | contexte climatique, aptitude | absentes |
| Zonages environnementaux et risques (dont risque incendie, aléas gravitaires : besoins N4, N5) | contraintes (R0141 différée) | absents |
| Couche des sylvoécorégions (communes ↔ SER) | B16 / B34 BLOCKED (5B) | absente |

## 6. Dendrométrie (décisions de l'étape 4 encore ouvertes)

Révision 3 : les manques ci-dessous sont **ceux que `ANALYSE_FICHE_INVENTAIRE.md` établit lui-même** (son § 6), plus
les décisions 4C déjà ouvertes. Aucun n'est comblé par le document.

| Besoin | Effet | Dimensions 5D-A concernées |
| --- | --- | --- |
| **Protocole écrit complet** de l'inventaire Combes (r3) | toutes les conventions ci-dessous restent des hypothèses | toutes |
| Convention de classes de diamètre (grilles 10→90 et 5→85 ; centre ou borne) | G/ha, Dg, Dm NOT_COMPUTABLE | `surface_terriere`, `diametre_dg` |
| **(r3)** Hauteur de mesure du diamètre (« 1,30 m probable » : hypothèse) et seuil minimal (10 puis 5 en cours de campagne) | aucune convention possible | `surface_terriere`, `diametre_dg` |
| Campagne de hauteurs et définition de Hdom | Hdom NOT_COMPUTABLE | `hauteur_hdom` |
| Tarif de cubage sourcé (r3 : aucun tarif choisi, aucune hauteur) | volume NOT_COMPUTABLE | `volume` |
| Correction de pente (8 placettes v2) ; **(r3)** signification de la cellule de pente sans libellé ; la formule du classeur n'est pas une méthode | surfaces indéterminées | toutes les densités concernées |
| **(r3)** Signification de « Perte de surface » et origine des surfaces 0,12 / 0,11 / 0,105 ha | sémantique de calcul fixée par décision (D2), non par un protocole ; surfaces utilisées sans explication | densités |
| **(r3)** Autres fichiers d'inventaire : 27 n° de fiche absents de la série 1–78 ; types T4, T5, T9, T13 sans fiche | strates et types non inventoriés ; aucune fiche n'est inventée | `densite`, `stade_structure` |
| **(r3)** Statut des 2 placettes Taillis sans date ni n° et de la placette n° 65 (« résultats à déduire ») ; origine des soustractions codées en dur | inclusion dans les calculs ; comparaison historique | `densite` |
| **(r3)** Confirmation de la correspondance feuille → type du PSG (Aulnaie → T12 ; Robinier → T8 ou T9) | rattachement et comparaison au PSG | toutes |
| Courbes de croissance / indices de fertilité sourcés | contexte d'itinéraire défini par la hauteur dominante à un âge de référence non évaluable (N2, D-23) | `station`, `hauteur_hdom`, `age` |
| Grandeur mesurée (circonférence) et règle de conversion | accroissement en circonférence non calculable (N1, D-24) | — (besoin hors des 27 dimensions) |
| Interprétations d'essences confirmées ; **(r3)** sens de « Merisier BE / BO », « BOULOT », « Douglas sec » compté ou non en « Doulgas » | composition par essence canonique | `essence` |

## 7. Références techniques et aptitude

| Besoin | État |
| --- | --- |
| Autres guides CNPF (lots 5D-A suivants, chêne rouge compris) | **fichiers disponibles** (§ 1) ; utilisés en révision 2 pour le contrôle de généralité seulement ; aucun lot, aucun verrou, aucune valeur |
| Source(s) d'aptitude essence × station | aucune ; **aucune matrice ne sera remplie sans source** |
| Vocabulaires de stade, structure, régime, traitement | SRGS fig. 14 p. 43 (termes à citer) ; typologies à obtenir (§ 3) ; catégories de grosseur : une définition par guide (C1) |
| Classes de qualité A / B / C (DA-13) | non définies dans les guides |
| Référentiel des agents sanitaires | absent (les guides en nomment, sans valeur de référentiel : C3) |
| Données économiques (coûts, prix) | absentes ; à déclarer ou sourcer le moment venu (N9) |
