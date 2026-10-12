# 5D-C2b1 — Audit scientifique et juridique des référentiels pédologiques réels

Date : 2026-10-07

**Statut : 5D-C2b1 — AUDIT PARTIEL, RÉFÉRENTIELS OU DROITS BLOQUANTS ENCORE OUVERTS.**

Phase : recherche, audit et conception. Aucune migration, aucun SQL, aucun test, aucun chargement de référentiel.
Rien n'est validé pédologiquement ni juridiquement : ce document qualifie des sources, il ne les valide pas.

Conventions de statut : OPEN, TO_VERIFY, RIGHTS_REVIEW_REQUIRED, NON_EVALUABLE, METADATA_ONLY ; classement final
READY_FOR_C2B2, METADATA_ONLY, RIGHTS_REVIEW_REQUIRED, SCIENTIFIC_SPEC_REQUIRED, SOURCE_NOT_FOUND, REJECTED.
« Lu » = contenu effectivement consulté pendant ce lot ; « cité » = connu seulement par une autre source.

---

## A. État d'entrée

- 5D-C1 et 5D-C2a : VALIDÉS POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉS PÉDOLOGIQUEMENT NI
  JURIDIQUEMENT.
- Arbitrages en vigueur (C2a § B) : D-6 = RP 2008 (METADATA_ONLY), WRB en correspondance ; D-19 = AISNE_JAMAGNE_15,
  AISNE_JAMAGNE_16 = variante alternative ; D-33 = humus RP 2008 + MULL / MODER / MOR / AMPHI, Humusica 2018 en
  correspondance ; RU = Bruand, Duval & Cousin 2004 (METADATA_ONLY, RIGHTS_REVIEW_REQUIRED) ; Jamagne / Baize =
  référence historique candidate.
- Amorçage 0023 : 11 référentiels, 13 méthodes, une seule exécutable (conversion de pente).

## B. Périmètre

Les 13 questions de la demande (§ 3) : frontières AISNE_JAMAGNE_15, fractions, tolérance, triangle de Bruand, méthode
Bruand / SOLHYDRO, droits Bruand, droits RP 2008, GEPPA, WRB, Humusica, g/cm³, OL / OF / OH, compatibilité C1 / C2a.

Hors périmètre : C2b2 (chargement), C3, B1, D2b, 5D-E ; toute modification de C1 ou C2a.

## C. Sources

### C.1 Sources lues (web, ce lot)

| Id | Source | Nature | Accès |
|---|---|---|---|
| S1 | Bruand A., Duval O., Cousin I. 2004. « Estimation des propriétés de rétention en eau des sols à partir de la base de données SOLHYDRO : une première proposition combinant le type d'horizon, sa texture et sa densité apparente ». *Étude et Gestion des Sols* 11(3) : 323-332 | publication scientifique originale | PDF AFES : <https://afes.fr/wp-content/uploads/2024/10/EGS_2004_11_3_bruand.pdf> |
| S2 | Richer de Forges A., Feller C., Jamagne M., Arrouays D. 2008. « Perdus dans le triangle des textures ». *Étude et Gestion des Sols* 15(2) : 97-111 | publication scientifique (revue historique des triangles) | <https://afes.fr/wp-content/uploads/2023/04/EGS_15_2_richerdeforges.pdf> |
| S3 | Arrêté du 24 juin 2008 précisant les critères de définition et de délimitation des zones humides (NOR DEVO0813942A), modifié par l'arrêté du 1er octobre 2009 ; annexe I « version en vigueur depuis le 25 novembre 2009 » | texte réglementaire officiel | Légifrance : <https://www.legifrance.gouv.fr/loda/article_lc/LEGIARTI000021331766> ; copie consolidée : <https://www.artois-picardie.eaufrance.fr/IMG/pdf/arrete_du_24_juin_2008_consolide_apres_1er_oct_2009.pdf> |
| S4 | Jeu de données LEGI (codes, lois et règlements consolidés), producteur Premier ministre, Licence Ouverte / Open Licence | statut de réutilisation des textes | <https://www.data.gouv.fr/datasets/legi-codes-lois-et-reglements-consolides/community-resources> |
| S5 | IUSS Working Group WRB 2022. *World Reference Base for Soil Resources*, 4e édition, IUSS, Vienne ; version « corrected 2024 » (errata 2024-09-24) | référentiel international | <https://wrb.isric.org/documents.html> |
| S6 | Fiche AFES de l'ouvrage *Référentiel pédologique 2008* (Baize D., Girard M.-C. coord.), éditions Quæ, collection Savoir-faire, ISBN 978-2-7592-0185-3, © 2009, « toute reproduction, même partielle, … est interdite sans autorisation » (CFC) | métadonnées d'éditeur | <https://www.afes.fr/?p=6134> |
| S7 | Zanella A. et al. 2018. « Humusica 1, article 5 : Terrestrial humus systems and forms — Keys of classification of humus systems and forms ». *Applied Soil Ecology* 122 : 75-86, doi:10.1016/j.apsoil.2017.06.012 ; article 4 (« Specific terms and diagnostic horizons ») : 122 : 56-74 ; article 7 : 122 : 92-102 | publications scientifiques | notices <https://forschung.boku.ac.at/en/publications/112638>, <https://ecodiv.univ-rouen.fr/fr/node/474>, <https://serval.unil.ch/notice/serval:BIB_2B3CA3108721> |
| S8 | Montagne D. 2023. « Texture », carte n° 10 (AFES) — fractions granulométriques d'après Baize (2021) | document institutionnel secondaire | <https://www.afes.fr/wp-content/uploads/2023/04/10Vf.-Texture.docx.pdf> |
| S9 | Moeys J. *soiltexture* (paquet R) : triangle `FR.AISNE.TT` numérisé d'après Baize & Jabiol (1995) et Jamagne (1967) ; code AGPL-3, vignette CC BY-SA 3.0 | numérisation tierce (secondaire) | <https://anorien.csc.warwick.ac.uk/CRAN/web/packages/soiltexture/vignettes/soiltexture_vignette.pdf> |
| S10 | Tétégan M., Nicoullaud B., Baize D., Bouthier A., Cousin I. 2011. « The contribution of rock fragments to the available water content of stony soils: proposition of new pedotransfer functions » (revue, volume, pages : TO_VERIFY) | publication scientifique (notice) | <https://agris.fao.org/search/en/records/64738cfee01106880096d84b> |

### C.2 Sources citées non lues (TO_VERIFY)

Jamagne M. 1967 (*Bases et techniques d'une cartographie des sols*) ; Jamagne M., Bétrémieux R., Bégon J.-C., Mori A.
1977 (*BTI* n° 324-325) ; Baize D. 1988 ; Baize D. & Jabiol B. 1995 (*Guide pour la description des sols*) ;
Delaunois & Maucorps 1980 ; Jabiol, Feller, Grève 2005 (*EGS* 12(2), formes d'humus) ; Al Majou H. et al.
(*EGS* 12(3) et 14(2), références exactes à établir) ; norme NF X 31-107 (granulométrie) ; loi n° 2019-773 du 24 juillet
2019 (critères alternatifs de L. 211-1 du code de l'environnement).

### C.3 Fichiers locaux utilisés (empreintes observées, non modifiés)

| Fichier (dossier Téléchargements) | SHA-256 observé le 2026-10-07 | Statut |
|---|---|---|
| `FallbackPDF.pdf` (tableau Jamagne / Baize, FIF-ENGREF 1990) | `b86d09241cc2d3c873a5c249b2ac7bff697231232978697511df903e4f8af6a0` | USER_SUPPLIED_REFERENCE |
| `Aide_releve_pedologique.pdf` | `487540ac015a535d6a3c914644284836b6e3dee89111340a6c30acf4ffbd3195` | USER_SUPPLIED_REFERENCE |
| `CHARTS FOR ESTIMATING PROPORTIONS.pdf` | `afd1c73c95da2ba3f50c72ee21fe20720544cf32bd8e3397614d08cfabd7047d` | USER_SUPPLIED_REFERENCE |
| `RELEVE DES VARIABLES STATIONNELLES.pdf` | `c17c5437d09bfd4de22de207d29ae6b02a7d230beffd51a64623df496c94d5be` | USER_SUPPLIED_REFERENCE |

Empreintes identiques au manifeste C1 (`data/reference/user_supplied/5D_C1/`, hors git). Ce sont des empreintes
**observées** ; aucune empreinte « validée par un humain » n'existe.

### C.4 Sources rejetées ou écartées comme référence

Supports de cours universitaires étrangers non sourcés (e-learning univ-msila, umc, biskra, tlemcen, mila) ;
academia.edu ; Wikipédia ; sites commerciaux (librairies numériques, bureaux d'études) ; page sols-de-bretagne
(numérisation secondaire). `soiltexture` (S9) n'est pas rejeté mais **ne peut pas** servir de référence principale :
numérisation d'une illustration, licence AGPL (§ D). Les notices HAL (hal.inrae.fr, hal.archives-ouvertes.fr) étaient
inaccessibles (protection anti-robot) : non lues, aucun contournement tenté.

---

## D. D-19 — AISNE_JAMAGNE_15

| Point | Constat | Source |
|---|---|---|
| Origine | triangle « de l'Aisne », construit à partir d'environ 3 000 échantillons du département de l'Aisne pour sa cartographie des sols ; attribué à Jamagne | S2 |
| Historique | n° 1 : 14 classes (1967) ; n° 2 : 15 classes (séparation « limon sableux » / « limon moyen sableux ») ; **n° 3 : 15 classes, limite sables / sables limoneux modifiée** ; n° 4 : 16 classes ; versions simplifiées 9 et 6 classes. « Ces changements ont conservé le même nom » | S2 |
| Classes (15) | ALO, A, AL, AS, LA, LAS, LSA, SA, LM, LMS, LS, SL, S, LL, LLS | S1 (liste utilisée par Bruand) ; S9 (même liste) |
| Fractions | argile < 2 µm, limon 2-50 µm, sable 50-2000 µm | S2 tableau 2 (en-tête « mm », valeurs en µm) ; S9 ; S8 |
| Frontières numériques | **aucune source primaire lue ne les donne sous forme numérique** ; S2 décrit seulement leur forme (limites parallèles à la base, définies par deux teneurs en argile) et cite des valeurs isolées (limon moyen 17,5 % → 20 % d'argile proposé ; limite des sables 87,5 % → 92 %, propositions Delaunois & Maucorps 1980) | S2 |
| Géométrie numérisée | S9 fournit des sommets numérisés d'une illustration (Baize & Jabiol 1995) ; version (n° 2 ou n° 3) non établie ; numérisation, pas définition | S9 |

**Conclusion D-19.** Le nom `AISNE_JAMAGNE_15` est **ambigu** : deux variantes à 15 classes (n° 2 et n° 3) existent
sous le même nom et diffèrent par une frontière. Frontières exactes : **non disponibles** ; format disponible :
figure seulement (numérisation tierce S9). Interdiction respectée : aucun redessin depuis une image.
Classement : **SCIENTIFIC_SPEC_REQUIRED** ; reste METADATA_ONLY dans 0023.

Décision utilisateur nécessaire : préciser l'identité, par exemple `AISNE_JAMAGNE_15_N2` ou `_N3`, ou « la variante
de Jamagne et al. 1977 utilisée par Bruand 2004 », puis fournir une source primaire de géométrie (Jamagne 1967,
Jamagne et al. 1977 ou Baize & Jabiol 1995, avec autorisation d'extraction des coordonnées).

## E. Variantes 15 / 16 classes

| Variante | Classes | Différence documentée |
|---|---|---|
| n° 1 (1967) | 14 | origine |
| n° 2 | 15 | scission limon sableux / limon moyen sableux |
| n° 3 | 15 | limite sables / sables limoneux déplacée |
| n° 4 | 16 | non décrite dans le texte de S2 |

Correspondance automatique : **NO_AUTOMATIC_CROSSWALK**. Les noms de classes identiques recouvrent des domaines
différents d'une variante à l'autre ; S2 souligne qu'une classe d'un triangle peut recouper jusqu'à 5 classes d'un
autre. AISNE_JAMAGNE_16 : METADATA_ONLY.

Tableau utilisateur Jamagne / Baize (FallbackPDF) : classes transcrites S, SL, SA, LlS, LS, LmS, LSA, LAS, Ll, Lm, LA,
AS, ALS (manuscrit), AL, Alo (sédimentaire), Alo (altération). Pas de classe « A », une classe « ALS » ajoutée à la
main, ALO dédoublée. Ce n'est donc **pas** la même liste que celle de Bruand 2004. Aucune équivalence.

## F. Fractions granulométriques

- **Établi** (S2, S8, S9) : argile < 2 µm ; limons 2-50 µm ; sables 50-2000 µm, sur terre fine (< 2 mm ; S1 mentionne
  le tamisage à 2 mm pour les données Jamagne et al. 1977).
- Le triangle utilise trois fractions. Les sous-fractions (limons fins 2-20, limons grossiers 20-50, sables fins
  50-200, sables grossiers 200-2000 µm) sont des fractions d'analyse courantes (S8 donne 50-200 et 200-2000) :
  l'agrégation en 3 fractions est une **somme exacte** si le laboratoire fournit les 5 fractions.
- **TO_VERIFY** : base massique, décarbonatation ou non, destruction de la matière organique, méthode (pipette /
  sédimentation, NF X 31-107). Ces points relèvent du protocole d'analyse (`core.pedo_granulometry_protocol` de
  C2a). Sans eux, la règle reste : NON_EVALUABLE.
- Pas de `clay + silt + sand = 100` implicite : la somme est contrôlée, jamais forcée.

## G. Tolérance granulométrique

Aucune source lue ne prescrit de tolérance de somme pour le triangle de l'Aisne, ni n'autorise de renormalisation. La
tolérance de 2 % reste **NON ADOPTÉE**. Conception C2b2 : `sum_tolerance` porté par la version de méthode, valeur
nulle par défaut, donc somme hors tolérance → `SUM_OUT_OF_TOLERANCE` → NON_EVALUABLE. Aucune renormalisation.
Classement : **SCIENTIFIC_SPEC_REQUIRED** (décision utilisateur ou norme d'analyse sourcée).

## H. Bruand, Duval & Cousin 2004 (S1, lu)

| Élément | Constat |
|---|---|
| Référence | EGS 11(3) : 323-332, 2004 (reçu juin 2004, accepté septembre 2004) ; ISTO UMR 6113 CNRS-Université d'Orléans, INRA Unité de Science du Sol d'Orléans ; DOI non trouvé (TO_VERIFY) |
| Données | SOLHYDRO (§ I) |
| Classes de pédotransfert | (1) type d'horizon (A / E-B-C) × classe de texture ; (2) type d'horizon × texture × densité apparente |
| Densité | classes de densité de motte Da_m (pas 0,2 pour A ; 0,1 pour E/B/C), converties en densité d'horizon Da_h par δ = 0,11 (A) et δ = 0,04 (E/B/C) |
| Variables | teneurs en eau **volumiques** (cm³ cm⁻³) à 7 potentiels : θ1,0 (−10 hPa), θ1,5, θ2,0, θ2,5, θ3,0, θ3,5, θ4,2 (−15 000 hPa) ; mesurées sur mottes, converties de massique en volumique par Da_h |
| Capacité au champ | **non tabulée directement** : encadrée entre θ1,5 et θ2,0 |
| RU | deux estimations en mm cm⁻¹ : **haute** θ1,5 − θ4,2 ; **basse** θ2,0 − θ4,2 (tableau 2) |
| Tableaux | 1 (θ moyens par type d'horizon et texture), 2 (RU avec et sans densité), 3 (θ proposés par texture et Da_h), annexe (écarts-types ; effectifs < 5 signalés) |
| Incertitude | écarts-types publiés ; certaines différences entre classes de densité non significatives |
| Domaine | horizons français non ou peu calcaires |
| Éléments grossiers | **non traités** (§ L) |

Spécification exploitable scientifiquement : **en partie**. Il manque :

- le choix entre la RU haute et la RU basse (décision utilisateur) ;
- la variante exacte du triangle (§ J) ;
- la règle pour les classes à effectif < 5 ;
- la règle hors domaine (horizons calcaires).

## I. SOLHYDRO

Base de données de rétention en eau d'horizons de sols français, constituée sur une quinzaine d'années (programme
de mesures INRA lancé dans les années 1990, gérée par l'Unité de Science du Sol d'Orléans).

- Environ 340 horizons ont des teneurs en eau à 7 potentiels.
- L'étude utilise 85 horizons A et 217 horizons E, B, C non ou peu carbonatés, puis en retient 76 et 187.

Distinction : **SOLHYDRO dataset** (données brutes, non publiées dans S1, non disponibles : SOURCE_NOT_FOUND pour la
base) ≠ **méthode de pédotransfert Bruand 2004** (moyennes tabulées publiées).

## J. Triangle utilisé par Bruand

S1 utilise « le triangle de l'Aisne (Jamagne et al., 1977) » à **15 classes** (liste § D).

Réponse : **NOT_ESTABLISHED** au niveau des frontières, car la variante (n° 2 ou n° 3) n'est pas identifiable depuis S1.
Les noms de classes sont identiques à ceux d'AISNE_JAMAGNE_15. La compatibilité directe sera établie seulement si
D-19 est défini comme « la variante de Jamagne et al. 1977 ».

## K. RU — chaîne documentée (sans formule inventée)

Selon S1 :

1. Classe de texture (triangle de l'Aisne 15 classes) et type d'horizon (A / E-B-C), plus éventuellement la classe de
   Da_h.
2. Lecture de θ (volumique) dans les tableaux.
3. RU par cm = θ(capacité au champ retenue) − θ4,2, soit θ1,5 ou θ2,0, en mm cm⁻¹.
4. RU d'horizon = RU par cm × épaisseur (cm), sur **terre fine**.

L'étape 4 et la somme sur le profil sont l'usage habituel des tableaux en mm cm⁻¹, mais S1 ne fixe aucune correction
pour les éléments grossiers : toute correction est une méthode distincte. Humidité massique → volumique : déjà faite
dans S1 (via Da_h) ; l'application ne la refait pas. Profil : somme des horizons d'épaisseur connue, sans extrapolation
(règle C2a).

Classement Bruand : **RIGHTS_REVIEW_REQUIRED + SCIENTIFIC_SPEC_REQUIRED** — **pas READY_FOR_C2B2**.

**Droits Bruand.** L'article est diffusé gratuitement sur le site de l'AFES sans licence affichée (S1 : aucune mention
de licence ni de copyright dans le texte lu). Gratuité ≠ licence. Les valeurs numériques sont des moyennes de mesures,
mais les tableaux (sélection, structure) et la base sous-jacente peuvent relever du droit d'auteur ou du droit sui
generis des bases de données. **RIGHTS_REVIEW_REQUIRED** : demande d'autorisation à l'AFES (éditeur de l'EGS) et aux
auteurs ou à INRAE avant toute structuration. Aucune valeur copiée.

## L. Éléments grossiers

S1 travaille sur des mottes de terre fine et ne traite pas les éléments grossiers. Correction : **non incluse dans
Bruand 2004**.

Méthode complémentaire identifiée : Tétégan et al. 2011 (S10). Ce sont des fonctions de pédotransfert pour l'eau
utile des éléments grossiers eux-mêmes (cailloux de 2-5 cm ; silex, chert, craie, gaize, calcaire) :

- relation entre θ à −100 hPa et θ à −15 840 hPa ;
- variante à partir de la seule densité sèche.

Revue, volume et pages : TO_VERIFY. Statut : FUTURE_METHOD_CANDIDATE, METADATA_ONLY, distincte de Bruand ; aucune
méthode hybride. Elle exige une proportion **volumique** et la lithologie (C1 : `coarse_fragments_basis` = VOLUME,
nature). Une proportion surfacique (planche) reste inutilisable.

## M. RP 2008 (D-6)

Source exacte : Baize D., Girard M.-C. (coord.), *Référentiel pédologique 2008*, AFES, éditions Quæ, collection
Savoir-faire, ISBN 978-2-7592-0185-3 (fiche AFES S6 ; copyright 2009 ; ISBN 978-2-7592-0186-0 sur la page de copyright).
Version 2008 (actualise 1992 et 1995). Aucune consultation en ligne indiquée.

## N. Droits RP 2008

S6 : « Toute reproduction, même partielle, du présent ouvrage est interdite sans autorisation » (gestion CFC).

| Catégorie | Exemples | Statut |
|---|---|---|
| FACTUAL_TERMS | noms des références (« Rédoxisol », « Brunisol »), noms d'horizons (« Bt », « g ») | usage nominatif probablement possible (termes d'usage courant, repris par l'arrêté de 2008) ; **TO_VERIFY** pour une liste exhaustive |
| CLASSIFICATION_STRUCTURE | arborescence complète références / qualificatifs, rattachements | RIGHTS_REVIEW_REQUIRED |
| STRUCTURED_DATA | tableaux de critères diagnostiques | RIGHTS_REVIEW_REQUIRED |
| DEFINITION_TEXT | définitions des horizons et références | COPYRIGHTED_REFERENCE_ONLY (non reproductible) |
| COPYRIGHTED_TEXT | textes descriptifs | COPYRIGHTED_REFERENCE_ONLY |
| ILLUSTRATION | figures, schémas, clés | COPYRIGHTED_REFERENCE_ONLY |

Droits d'extraction structurée : **non établis**.

**Minimum fonctionnel proposé** (à soumettre à l'AFES ou à Quæ), pour chaque référence :

- code interne du projet ;
- nom de la référence (terme) ;
- parent éventuel ;
- liste nominative des horizons de référence utilisés comme critères ;
- renvoi « RP 2008, chapitre / page » sans texte.

Aucune définition, aucune clé.

Classement : **RIGHTS_REVIEW_REQUIRED**.

## O. Rattachement pédologique

Automatisable sans risque : un **candidat** avec critères appariés / manquants / contradictoires, statut POSSIBLE,
PROBABLE, AMBIGUOUS ou NON_EVALUABLE et une confiance. C'est ce que fait `core.pedo_assessment` +
`core.pedo_evidence` (C2a). Il faut au minimum les critères diagnostiques du RP 2008 sous forme structurée (§ N,
bloqué).

Jamais de `soil_type = X` à partir de critères isolés. En l'état : NON_EVALUABLE.

## P. GEPPA

Les classes d'hydromorphie GEPPA (1981) sont citées par l'arrêté. Le diagramme GEPPA lui-même (figure d'un document
tiers) n'a pas été lu. Ses droits sont distincts de ceux du texte réglementaire : RIGHTS_REVIEW_REQUIRED pour la
figure. L'application n'a besoin que des conditions écrites dans l'arrêté.

## Q. Zones humides réglementaires (S3)

Version : annexe I en vigueur depuis le **25 novembre 2009** (arrêté du 24 juin 2008, NOR DEVO0813942A, modifié par
l'arrêté du 1er octobre 2009).

Critère « sols » (1.1.1) :

| Cas | Classe GEPPA | Condition |
|---|---|---|
| Histosols | H | engorgement permanent, accumulation de matière organique peu décomposée |
| Réductisols | VI c, VI d | traits réductiques débutant à moins de 50 cm |
| Autres sols, cas 1 | V a, b, c, d | traits rédoxiques débutant à moins de 25 cm, se prolongeant ou s'intensifiant en profondeur |
| Autres sols, cas 2 | IV d | traits rédoxiques débutant à moins de 50 cm, se prolongeant ou s'intensifiant, et traits réductiques entre 80 et 120 cm |

- Cas particuliers (1.1.2) : fluviosols sur matériaux pauvres en fer, à nappe peu profonde bien oxygénée, et
  podzosols humiques ou humoduriques. Ils exigent une expertise hydrogéomorphologique → NON_EVALUABLE automatiquement.
- 1.1.3 : table de correspondance des noms CPCS 1967.
- Méthode (1.2) : sondage d'environ 1,20 m, horizons histiques ≥ 50 cm débutant à moins de 50 cm, période
  recommandée (fin d'hiver, début de printemps).

Critères structurables : **OUI**. Conditions de profondeur (25 / 50 / 80-120 cm), présence et profondeur
d'apparition de traits rédoxiques et réductiques (C1 : `soil_feature_observation`, profondeur d'apparition), épaisseur
histique.

Réserves :

1. Le passage de C1 (taches, marbrures, matrice réduite) à « trait rédoxique / réductique » est une
   **interprétation** déclarée (C2a `pedo_assessment` + preuves), pas une conversion automatique.
2. Le résultat reste un `REGULATORY_WETLAND_SOIL_ASSESSMENT` candidat, jamais une délimitation légale ; aucune
   conversion en faible / moyen / fort.
3. Articulation du critère sol avec le critère végétation : depuis la loi n° 2019-773 du 24 juillet 2019, les critères
   de L. 211-1 seraient redevenus alternatifs (TO_VERIFY sur Légifrance) ; hors périmètre de l'application.

Droits : texte réglementaire, réutilisable sous **Licence Ouverte** (S4, jeu LEGI). Classement : **READY_FOR_C2B2**
(critère sol de l'annexe I seulement, sous les réserves 1 à 3).

## R. WRB

Version pertinente : IUSS Working Group WRB 2022, 4e édition, IUSS (Vienne), version corrigée en 2024 (S5).

- Licence : **non indiquée** sur la page des documents (TO_VERIFY).
- Rôle inchangé : SECONDARY_CROSSWALK_REFERENCE.
- Correspondances RP 2008 ↔ WRB : aucune source officielle de correspondance lue → NO_AUTOMATIC_CROSSWALK.

Classement : **METADATA_ONLY** (version à mettre à jour : `wrb@unverified` → `wrb@2022-corr2024` dans C2b2,
métadonnées seulement).

## S. Humusica

Humusica 1, *Applied Soil Ecology* 122 (2018), série de 8 articles :

- article 4, termes et horizons diagnostiques : p. 56-74 ;
- article 5, clés de classification : p. 75-86, doi:10.1016/j.apsoil.2017.06.012 ;
- article 7, pratique de terrain : p. 92-102.

Licence : **non établie** (aucune mention de libre accès ou de licence Creative Commons sur les notices lues ; éditeur
Elsevier) → RIGHTS_REVIEW_REQUIRED.

Rôle inchangé : SECONDARY_CROSSWALK_REFERENCE, aucune équivalence automatique avec le RP 2008. Classement :
**METADATA_ONLY** (+ RIGHTS_REVIEW_REQUIRED pour tout contenu). Le DOI déjà amorcé dans 0023 est cohérent avec
l'article 5.

## T. D-33 — humus RP 2008

La typologie des formes d'humus forestières figure dans le RP 2008 (droits § N) ; Jabiol, Feller, Grève 2005 est cité
(TO_VERIFY).

Compatibilité C2a : **confirmée pour l'architecture**. Il y a deux vocabulaires distincts :

- `rp2008_humus_forms` (METADATA_ONLY) ;
- `humus_simplified` (MULL / MODER / MOR / AMPHI, regroupement du projet, chargé).

Le rattachement humain est possible ; le rattachement par règle reste NON_EVALUABLE. La compatibilité avec C1 est
**partielle** (§ U).

## U. OL / OF / OH

Problème : **confirmé**.

- C1 `soil_horizon.upper_depth_value >= 0`, mesurée depuis une surface de référence non qualifiée.
- Les couches holorganiques (OL, OF, OH) sont **au-dessus** de la surface minérale ; leur épaisseur n'est exprimable
  qu'en texte (`humus_as_written`, `litter_as_written`).

| Option | Principe | Avantages | Limites | Compatibilité C1 | Migration | Historique | RP 2008 / humus |
|---|---|---|---|---|---|---|---|
| A | colonnes d'épaisseur organique (OL, OF, OH) sur l'observation | simple | une seule valeur par couche ; sous-types (OLn, OLv, OFr…) et continuité mal représentés ; ajoute des colonnes à une table C1 | modifie une table C1 (ALTER) | nouvelle migration altérant `soil_observation` | correction = nouvelle ligne C1, comme aujourd'hui | moyen |
| B | référence verticale explicite (ORGANIC_SURFACE / MINERAL_SURFACE) sur chaque profondeur | rend explicite le zéro | ne résout pas les profondeurs négatives ; ambiguïté rétroactive sur les données existantes | ALTER sur `soil_horizon` + valeur par défaut à décider pour l'existant | nouvelle migration + décision de rétro-qualification | données existantes = référence UNKNOWN | faible seule, bon en complément |
| C | profondeurs signées (négatives au-dessus du minéral) | un seul modèle d'horizon | casse la contrainte C1 `>= 0` et le sens actuel des profondeurs ; risque de confusion | **incompatible sans modifier une contrainte C1** | migration modifiant C1 | sémantique historique changée | bon, mais coûteux |
| D | **table dédiée aux couches organiques**, rattachée à la lignée d'observation : code tel qu'écrit, épaisseur (cm) au-dessus de la surface minérale, continuité, sous-type, confiance, référence verticale explicite MINERAL_SURFACE | additive ; aucune table C1 modifiée ; une ligne par couche ; normalisable par C2a (attribut à ajouter) | une table de plus ; lien avec `humus_as_written` à documenter | **compatible** (aucune modification C1) | nouvelle migration additive (C1_EXTENSION_REQUIRED) | patron lignée / correction C1 réutilisable | bon |

Option recommandée : **D**, avec la référence verticale de B intégrée à la nouvelle table : 0 = surface minérale,
épaisseurs positives vers le haut. Extension C1 nécessaire : **OUI** (`C1_EXTENSION_REQUIRED`, nouvelle migration
future, additive).

Contraintes de nommage à respecter : les gardes figées C1-00d, C1-36 et C1-29b. Un nom `core.soil_organic_layer`
est compatible : il ne contient ni `humus_ref`, ni `pedolog`, ni colonne interdite.

## V. g/cm³

Audit des dépendants du compte de 21 unités (lu dans le dépôt) :

| Dépendant | Fichier | Nature |
|---|---|---|
| R56 | `packages/db/test/rls_audit.test.sql` l. 160 | attend `21` |
| C1-43c | `packages/db/test/step5d_c1_soil_observations.test.sql` (gelé) | attend `NULL|g/cm3|21` |
| **C2A-S09** | `packages/db/test/step5d_c2a_pedo_foundation.test.sql` (gelé) | attend `21|0` (aucun `g/cm3` / `g_cm3`) — dépendant supplémentaire, non listé en C2a |
| Catalogue TypeScript | `packages/units/src/catalog.ts` + `tooling/parse-db-checks.ts` (seed identique au catalogue) | liste et natures (`QUANTITY_KINDS`) |
| U14 | `packages/units/test/units.test.ts` | exactement une unité canonique par nature |
| Générateur | `tooling/gen-reference-seed.ts` | seed généré depuis le catalogue |

Unités équivalentes présentes : aucune (pas de nature « masse volumique »).

Proposition de migration future (non créée) :

- nouvelle nature `mass_density` ;
- unité `g_cm3` (symbole `g/cm³`, code UCUM `g/cm3`), canonique, facteur 1 → 22 unités ;
- `kg_m3` en option (facteur 0,001 vers g/cm³, conversion exacte) → 23 unités, à décider ;
- aucune rétro-conversion des mesures C1 saisies en `unit_as_written` (elles restent telles qu'écrites).

Pré-requis :

- autorisation explicite de modifier R56, **C1-43c** et **C2A-S09** (tests gelés) ;
- mise à jour du catalogue TypeScript et du seed généré.

Recommandée : **OUI**, en lot dédié.

Densité apparente : les natures MEASURED / REFERENCE / ESTIMATED_BULK_DENSITY sont conservées (C2a). Unités à
supporter : g/cm³ (usage pédologique, Bruand), kg/m³ en option ; conversion triviale × 1000.

## W. Droits et licences — synthèse

| Source | rights_basis | license | distribution | Extraction structurée |
|---|---|---|---|---|
| RP 2008 | PROTECTED_PUBLICATION | © 2009, reproduction interdite sans autorisation | NOT_DISTRIBUTABLE | non établie |
| Bruand 2004 (EGS) | SCIENTIFIC_PUBLICATION | UNKNOWN (diffusion gratuite AFES, licence non affichée) | NOT_DISTRIBUTABLE | non établie |
| SOLHYDRO | DATABASE | UNKNOWN | non accessible | — |
| Richer de Forges 2008 (EGS) | SCIENTIFIC_PUBLICATION | UNKNOWN | référence seulement | non requise |
| Triangle de l'Aisne (géométrie) | UNKNOWN | UNKNOWN | — | non établie |
| soiltexture (S9) | OPEN_LICENSE | AGPL-3 (code), CC BY-SA 3.0 (doc) | redistribuable sous conditions de copyleft | possible juridiquement, inadéquat scientifiquement (numérisation) |
| Arrêté du 24 juin 2008 | PUBLIC_REGULATORY_TEXT | Licence Ouverte (LEGI) | PUBLIC | **oui** |
| Diagramme GEPPA 1981 | UNKNOWN | UNKNOWN | — | RIGHTS_REVIEW_REQUIRED |
| WRB 2022 | PUBLICATION | TO_VERIFY | PDF public | non établie |
| Humusica 1 | SCIENTIFIC_PUBLICATION | TO_VERIFY (Elsevier) | — | non établie |
| Tétégan 2011 | SCIENTIFIC_PUBLICATION | TO_VERIFY | — | non établie |
| Tableau Jamagne / Baize | USER_SUPPLIED_REFERENCE | UNKNOWN | NOT_DISTRIBUTABLE | non établie |

## X. Matrice des référentiels

Abréviations des colonnes :

- **Spéc. exacte** : `exact_specification_available` ;
- **Extr.** : `structured_extraction_allowed` ;
- **Statut** : `implementation_status`.

Toutes les autres colonnes demandées sont dans § C et § W.

| reference_id | subject | source_title | authors / organization | year | version / edition | source_url | local_file / sha256 | territory | scientific_role | project_role | content_needed | Spéc. exacte | rights_basis / license | Extr. | Statut | blocking_issue | recommended_action |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| rp2008_reference | PEDOLOGICAL_REFERENCE | Référentiel pédologique 2008 | Baize, Girard (coord.) / AFES, Quæ | 2008 (© 2009) | 3e éd. | S6 | — | France | référentiel national | PRIMARY | termes, structure, critères | non (non consulté) | PROTECTED / © | non établie | **RIGHTS_REVIEW_REQUIRED** | droits | demande AFES / Quæ pour le minimum fonctionnel (§ N) |
| rp2008_horizon | HORIZON | idem | idem | 2008 | idem | S6 | — | France | horizons de référence | PRIMARY | noms et symboles d'horizons | non | idem | non établie | **RIGHTS_REVIEW_REQUIRED** | droits | idem |
| rp2008_humus_forms | HUMUS_FORM | idem (typologie humus) | idem ; Jabiol et al. | 2008 | idem | S6 | — | France (forêt) | typologie humus | PRIMARY (D-33) | noms de formes, critères | non | idem | non établie | **RIGHTS_REVIEW_REQUIRED** | droits | idem |
| rp2008_redox | HYDROMORPHY_PEDOLOGICAL | idem | idem | 2008 | idem | S6 | — | France | caractères rédox | PRIMARY | définitions des traits | non | idem | non établie | **RIGHTS_REVIEW_REQUIRED** | droits | idem |
| humus_simplified | HUMUS_SIMPLIFIED | regroupement projet | projet | — | 1 | — | — | — | regroupement | PRIMARY | 4 codes | oui | PROJECT_ORIGINAL | oui | déjà chargé (C2a) | — | aucune |
| aisne_jamagne_15 | TEXTURE_TRIANGLE | triangle de l'Aisne | Jamagne (INRA) | 1967 / 1977 | **ambigu (n° 2 ou n° 3)** | S2, S1 | — | Aisne, usage France | classification texturale | PRIMARY (D-19) | 15 polygones exacts | **non** | UNKNOWN | non établie | **SCIENTIFIC_SPEC_REQUIRED** | variante et géométrie non établies | décision de variante + source primaire de géométrie |
| aisne_jamagne_16 | TEXTURE_TRIANGLE | triangle de l'Aisne n° 4 | — | — | 16 classes | S2 | — | — | variante | ALTERNATIVE | — | non | UNKNOWN | — | **METADATA_ONLY** | — | aucune |
| granulometric_fractions | (protocole) | fractions du triangle | S2, S8 | 2008 / 2023 | 2 / 50 / 2000 µm | S2, S8 | — | — | définition | requis | limites, base, prétraitement | partielle | — | — | **SCIENTIFIC_SPEC_REQUIRED** | base massique et prétraitement TO_VERIFY | rester sur `pedo_granulometry_protocol` |
| sum_tolerance | (paramètre) | — | — | — | — | — | — | — | — | requis | valeur sourcée | non | — | — | **SCIENTIFIC_SPEC_REQUIRED** | aucune source | décision utilisateur ou norme |
| ru_bruand_2004 (A et B) | RU | Bruand, Duval, Cousin, EGS 11(3) 323-332 | ISTO / INRA Orléans | 2004 | unique | S1 | — | France, horizons non ou peu calcaires | pédotransfert | PRIMARY | tableaux 1-3, annexe | **partielle** (CC haute / basse, triangle) | SCIENTIFIC_PUBLICATION / UNKNOWN | non établie | **RIGHTS_REVIEW_REQUIRED** (+ SPEC) | droits + choix CC + triangle | demande AFES / auteurs ; décision CC |
| solhydro | (base de données) | SOLHYDRO | INRA Orléans | 1990-2004 | — | S1 | — | France | données sources | — | — | — | UNKNOWN | — | **SOURCE_NOT_FOUND** | base non publique | aucune (non requise si tableaux publiés) |
| ru_jamagne_baize_table | RU | tableau texture / RU | Jamagne et al. 1977 ; Baize 1988 ; Maucorps ; Jabiol 1990 | 1977 / 1990 | — | — | FallbackPDF.pdf / `b86d0924…` | Aisne | référence historique | LEGACY / CANDIDATE | tableau | partielle (CC à pF 2,5 ; liste de classes non identique) | USER_SUPPLIED / UNKNOWN | non établie | **RIGHTS_REVIEW_REQUIRED** | droits, transcription non revue | garder en comparaison |
| ru_al_majou | RU | Al Majou et al. (EGS) | — | — | — | — | — | — | pédotransfert | CANDIDATE | — | non étudiée | UNKNOWN | — | **METADATA_ONLY** | — | étude ultérieure |
| coarse_fragments_tetegan | EG | Tétégan et al. | INRA Orléans / Arvalis | 2011 | — | S10 | — | France | pédotransfert EG | FUTURE | fonctions | partielle (revue TO_VERIFY) | UNKNOWN | — | **METADATA_ONLY** | référence complète | vérifier la revue, puis audit droits |
| geppa_1981_wetland / arrêté 2008 | WETLAND_REGULATORY | arrêté du 24 juin 2008 modifié, annexe I | ministère (DEVO0813942A) | 2008 / 2009 | en vigueur depuis 2009-11-25 | S3 | — | métropole et Corse | règle réglementaire | PRIMARY | conditions 1.1.1 | **oui** | PUBLIC_REGULATORY_TEXT / Licence Ouverte | **oui** | **READY_FOR_C2B2** | interprétation des traits = déclarée | structurer en C2b2 (critère sol seul) |
| geppa_diagram | WETLAND_REGULATORY | diagramme GEPPA 1981 | GEPPA | 1981 | — | — | — | — | figure | — | non requis | — | UNKNOWN | — | **RIGHTS_REVIEW_REQUIRED** | droits figure | ne pas reproduire |
| wrb | PEDOLOGICAL_REFERENCE | WRB 4th ed. | IUSS WG WRB | 2022 (corr. 2024) | 4e éd. | S5 | — | monde | classification internationale | SECONDARY | métadonnées | — | TO_VERIFY | — | **METADATA_ONLY** | licence | version à mettre à jour |
| humusica | HUMUS_FORM | Humusica 1, articles 4, 5, 7 | Zanella et al. | 2018 | Applied Soil Ecology 122 | S7 | — | Europe | classification humus | SECONDARY | métadonnées | — | TO_VERIFY | — | **METADATA_ONLY** | licence | aucune |
| texture_class_from_granulometry | méthode | — | — | — | — | — | — | — | calcul | PRIMARY | géométrie | non | — | — | **SCIENTIFIC_SPEC_REQUIRED** | dépend d'aisne_jamagne_15 | — |
| unit_g_cm3 | unité | — | — | — | — | — | — | — | technique | requis | 1 unité + nature | oui | — | — | **READY_FOR_C2B2** (lot dédié) | tests gelés à adapter | autorisation explicite |
| soil_organic_layer (OL / OF / OH) | C1 extension | — | — | — | — | — | — | — | technique | requis pour D-33 détaillé | table additive | oui (conception § U) | — | — | **SCIENTIFIC_SPEC_REQUIRED** (décision d'option) | choix utilisateur | valider l'option D |

## Y. Points bloquants avant C2b2

1. Identité exacte de D-19 (n° 2, n° 3 ou « Jamagne et al. 1977 ») et source primaire de géométrie.
2. Tolérance de somme et protocole granulométrique de référence (base massique, prétraitements).
3. Bruand 2004 : autorisation de structurer les tableaux (AFES / auteurs / INRAE) ; choix CC = θ1,5 ou θ2,0 ; règle
   pour les effectifs < 5 et hors domaine (horizons calcaires).
4. RP 2008 : autorisation d'extraction du minimum fonctionnel (AFES / Quæ).
5. Humusica, WRB, Tétégan : licences et références complètes (non bloquants pour C2b2 si laissés METADATA_ONLY).
6. g/cm³ : autorisation de modifier R56, C1-43c et C2A-S09.
7. OL / OF / OH : choix d'option (D recommandée).

## Z. Plan C2b2 (proposé, non commencé)

**C2b2 possible immédiatement**, sur décision utilisateur :

- (a) critère « sols » de l'annexe I de l'arrêté de 2008 structuré comme méthode d'interprétation
  WETLAND_REGULATORY_ASSESSMENT, fondée sur des traits déclarés ;
- (b) mise à jour des métadonnées WRB 2022 (corrigée 2024) et Humusica 1 ;
- (c) migration g/cm³ (avec autorisations) ;
- (d) extension C1 additive OL / OF / OH (option D).

**C2b2 conditionnel** (après levée des blocages 1 à 4) : géométrie du triangle, méthode de classe de texture, tableaux
Bruand, minimum fonctionnel RP 2008.

Aucune de ces étapes n'est engagée.
