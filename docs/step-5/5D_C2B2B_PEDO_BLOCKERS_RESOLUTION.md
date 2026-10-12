# 5D-C2b2b — Levée des verrous scientifiques, documentaires et de droits pédologiques

Date : 2026-10-08

**Statut : 5D-C2b2b — EN COURS — AUDIT ET LEVÉE DES VERROUS SCIENTIFIQUES / DOCUMENTAIRES / DROITS ; AUCUNE NOUVELLE
MÉTHODE PÉDOLOGIQUE EXÉCUTABLE.**

Nature du lot à ce stade : audit, arbitrage scientifique et préparation d'architecture.

Passes :

- **première passe** (2026-10-08) : sections A à J ;
- **deuxième passe** (2026-10-08) : recherche des sources primaires D-19, droits de réutilisation, préparation des
  demandes, et trois précisions (§ E, § F.5, § F.6). Nouveautés : § E réécrit, § F.5 à F.7, § H et § I complétés,
  sections K à N. Suivi des demandes : `5D_C2B2B_SOURCE_AND_RIGHTS_REQUESTS.md`.

- Aucune migration, aucun SQL, aucun test ni aucune donnée modifiés.
- 0001 → 0024 inchangées. C2b1 et C2b2a ne sont pas réécrits.
- Ce document n'est pas une validation pédologique ni juridique.

---

## A. État d'entrée

| Lot | Statut |
|---|---|
| 5D-C2a | VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT |
| 5D-C2b1 | AUDIT PARTIEL, RÉFÉRENTIELS OU DROITS BLOQUANTS ENCORE OUVERTS (audit historique, non modifié) |
| 5D-C2b2a | VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT |

Acquis de C2b2a, non refaits ici :

- unité g/cm³ ;
- table des couches organiques OL / OF / OH ;
- critère SOL réglementaire des zones humides, distinct de l'hydromorphie pédologique et sans verdict global de zone
  humide ;
- métadonnées WRB / Humusica ;
- statuts non exécutables de D-19 et Bruand.

Empreintes vérifiées au début du lot (ordinateur de l'utilisateur, 2026-10-08) :

| Fichier | SHA-256 |
|---|---|
| `packages/db/migrations/0023_pedo_foundation.sql` | `59855b6641e94836f22cbac36e640fe15dda29d953a3ba8ffce8830026c09b82` |
| `packages/db/migrations/0024_safe_pedo_references.sql` | `e71a85e1c6f2dbde25ac7325192f9f230c149743f095d5d4c4d5c076bf378830` |
| `docs/step-5/5D_C2B1_PEDO_REFERENCE_AUDIT.md` | `9957f843fde4f24ed635d3b1c5e7a0b6af19e81e50c7fb81030ad08ae8aaac3f` |
| `docs/step-5/5D_C2B2A_SAFE_PEDO_REFERENCES_IMPLEMENTATION.md` | `b3c6a59e0ad86b5e903db64b2a950630c9286cabe1a4e43e61614f3b1de0e375` |
| `docs/step-5/STATUS.md` (avant ce lot) | `94ac0c7715e6afbea9c77295e1c1ddd2756421c1295ca02d52431dbcd269c70d` |

35 fichiers de migration (dernier : 0024).

## B. Périmètre

Dans le périmètre :

- nouvelle analyse de l'identité de D-19 ;
- granulométrie ;
- enregistrement de l'arbitrage Bruand P1 et de son architecture future ;
- droits Bruand et RP 2008 ;
- conditions préalables à tout futur chargement.

Hors périmètre :

- toute migration et toute méthode rendue exécutable ;
- toute géométrie D-19, valeur numérique Bruand ou contenu structuré du RP 2008 ;
- C3, B1, D2b, 5D-E.

## C. Sources

Les deux PDF sont hors dépôt, dans le dossier Téléchargements de l'utilisateur. Ils ont été lus mais pas copiés dans le
dépôt. Empreintes observées le 2026-10-08, identiques aux valeurs fournies par l'utilisateur :

| Id | Source | Nature | Fichier local | SHA-256 observé |
|---|---|---|---|---|
| T | Gaudin S., *Texturothèque — Création et valorisation d'une collection de boîtes à texture*, CNPF du Grand Est, version 1.2 (2 décembre 2025 ; PDF créé le 2025-12-18, 18 pages). URL connue : <https://www.afes.fr/wp-content/uploads/2025/10/Texturotheque-1.2-XII-2025.pdf> | source **secondaire** institutionnelle contemporaine (guide pédagogique) | `Texturotheque-1.2-XII-2025.pdf` | `e71c03d0a342da3f8a40bd841156cf7def6bf7e2db75aeb3268027f9226c1518` |
| R | Richer de Forges A., Feller C., Jamagne M., Arrouays D. 2008, « Perdus dans le triangle des textures », *Étude et Gestion des Sols* 15(2) : 97-111 | publication scientifique (revue historique des triangles ; co-signée par M. Jamagne) | `EGS_15_2_Richer_de_Forges_2008.pdf` | `715e34fcf970ba6630a0ba5ab1e7fe9c635fd245a8706e75df346ff116ab91dc` |
| J | Jamagne M., Bétrémieux R., Bégon J.-C., Mori A. 1977, *BTI* n° 324-325 (nov.-déc. 1977) | source **primaire** présumée de la variante utilisée par Bruand 2004 | **non obtenue** | — |
| F | `FallbackPDF.pdf` (document utilisateur ; « d'après JAMAGNE et al. (BTI … n° 324-325, Nov.-Déc. 1977), cité et corrigé par D. BAIZE, 1988 ») | citation secondaire, USER_SUPPLIED_REFERENCE | `FallbackPDF.pdf` | `b86d09241cc2d3c873a5c249b2ac7bff697231232978697511df903e4f8af6a0` |
| B | Bruand A., Duval O., Cousin I. 2004, *EGS* 11(3) : 323-332 | publication originale de la méthode RU | consultée en ligne en C2b1 | — |

La source primaire Jamagne (J) **n'a pas été obtenue**. Aucune géométrie primaire n'est donc disponible.

Ce que ce lot a vérifié dans les textes (extraction locale `pdftotext`, sans reproduction) :

- **T** :
  - mentionne explicitement le « triangle de Jamagne à 15 classes », « en usage chez les forestiers » ;
  - classes de la figure 4 : S, SL, SA, AS, A, AL, LSA, LAS, LS, LmS, Lm, LlS, Ll, LA, Alo ;
  - signale que la classe A « dans certaines variantes » est notée ALS ;
  - cite R ;
  - aucune licence de réutilisation n'est indiquée (mentions « ©CNPF » sur des photographies).
- **R** :
  - « À l'origine, ce triangle comportait 14 classes », puis 15 avec « la séparation du limon sableux et du limon moyen
    sableux » ;
  - « un troisième triangle … 15 classes également mais avec une modification de limite entre les sables et les sables
    limoneux » ;
  - les changements ont été faits « sans changement du nom du triangle », source de « confusion » ;
  - figures 15 à 18 : Aisne n° 1 (14 classes, 1967), n° 2 (15), n° 3 (15), n° 4 (16) ;
  - aucune licence indiquée dans le texte.

## D. Nouvelle analyse D-19

### D.1 Comparaison visuelle

Comparaison des figures 16 (Aisne n° 2) et 17 (Aisne n° 3) de R avec la figure 4 de T :

- faite par l'utilisateur ;
- **refaite indépendamment dans ce lot** : rendu des pages en image, agrandissement de la zone basse des figures.

**Différence observée entre n° 2 et n° 3 dans R** : la zone des sables (coin S).

- n° 2 : la limite S / SL est un segment oblique unique qui joint la base du triangle à la limite horizontale supérieure
  de la zone sableuse ; cette limite horizontale est continue.
- n° 3 : la limite supérieure de la classe S est **décrochée** (un ressaut horizontal plus bas que pour SL), ce qui
  correspond à la « modification de limite entre les sables et les sables limoneux » du texte.

**Figure 4 de T** : la limite S / SL est un segment oblique unique, et la limite horizontale au-dessus de S et SL est
continue, sans ressaut. Elle correspond donc à la configuration de la **variante n° 2**.

Observation annexe, **non adoptée** : la figure 4 de T porte des graduations d'argile sur son côté droit. Elles ne sont
pas transcrites comme frontières et ne constituent pas une géométrie.

### D.2 Statut proposé

`AISNE_JAMAGNE_15` → **VARIANT_N2_STRONGLY_CORROBORATED**, toujours **SCIENTIFIC_SPEC_REQUIRED** et **NON_EXECUTABLE**.

Ce statut n'est **pas** VARIANT_ESTABLISHED. Le niveau de chaque élément de preuve :

| Élément | Niveau |
|---|---|
| Existence de deux variantes à 15 classes sous le même nom | établie par R (publication co-signée par M. Jamagne) |
| Rapprochement CNPF 2025 ↔ n° 2 | **corroboration visuelle** sur des figures de petite taille ; pas une identité géométrique mesurée |
| Nature de T | **source secondaire** : guide pédagogique ; ne dit pas quelle variante historique il reprend, ni d'où vient son tracé |
| Géométrie normative | **non disponible** : ni R ni T ne donnent de coordonnées ; R ne donne que des valeurs isolées (limite de 17,5 % d'argile du limon moyen et propositions de correction de Delaunois & Maucorps 1980) |
| Source primaire | **non obtenue** (Jamagne 1967 ; Jamagne et al. 1977) |
| Droits d'extraction | **non établis** (T, R et J sans licence indiquée) |

### D.3 Limites de la conclusion

1. Seule la zone S / SL a été examinée en détail : c'est la zone où R situe la différence. Les autres zones n'ont pas
   été comparées trait par trait. Un écart ailleurs ne serait pas détecté.
2. La comparaison porte sur des figures redessinées (R) et une figure pédagogique (T), pas sur un document cartographique
   d'origine.
3. Le lien entre la variante de Bruand 2004 (« Jamagne et al., 1977 ») et la variante n° 2 **n'est pas établi** :
   - T ne cite pas Jamagne 1977 ;
   - R ne date pas les variantes n° 2 et n° 3.

   La compatibilité Bruand ↔ D-19 reste **NOT_ESTABLISHED** au niveau des frontières.
4. Les noms de classes ne départagent pas les variantes : 15 classes de mêmes noms dans les deux cas. La variante ALS
   au lieu de A, signalée par T, ajoute un écart de nomenclature à suivre.
5. Le tableau utilisateur (F) a une liste de classes différente (pas de A, ALS manuscrite, ALO dédoublée) : il ne
   corrobore aucune variante.

Interdits respectés : aucun polygone, aucune frontière numérique, aucun redessin de figure, aucune géométrie chargée.

## E. Granulométrie

| Point | Statut |
|---|---|
| Argile < 2 µm ; limons 2-50 µm ; sables 50-2000 µm | **établi** pour le triangle de l'Aisne (R, tableau 2 ; corroboré en C2b1) |
| Terre fine < 2 mm | établi comme base du triangle ; tamisage à 2 mm mentionné par Bruand 2004 pour les données de Jamagne et al. 1977 |
| Protocole analytique complet (base massique, décarbonatation, destruction de la matière organique, méthode pipette / sédimentation, NF X 31-107) | **TO_VERIFY** : à déclarer par analyse dans `core.pedo_granulometry_protocol` |
| Tolérance de somme | **non établie** : aucune tolérance universelle n'est adoptée ; 2 % non adopté |
| Renormalisation vers 100 % | **interdite** |

**Précision (deuxième passe).** Tant que le protocole d'analyse ou la version de méthode ne fournit pas une règle de
tolérance **vérifiée et sourcée**, la classification texturale depuis la granulométrie est **NON_EVALUABLE**, quelle que
soit la somme obtenue.

L'étiquette `SUM_OUT_OF_TOLERANCE` ne doit pas être employée comme si un seuil scientifique existait déjà. Elle ne
deviendra pertinente qu'une fois une tolérance sourcée attachée à une version de méthode. Jusque-là, le motif correct
est l'absence de règle de tolérance (`NO_VERIFIED_SUM_TOLERANCE`, proposition de libellé, non implémentée).

Comportement actuel du socle (0023, lu, non modifié) :

- `core.before_pedo_record` refuse tout résultat COMPUTED de classe texturale si `specification.sum_tolerance` est
  absente ;
- seul un enregistrement NON_EVALUABLE est alors possible ;
- aucune tolérance n'est posée dans 0023 ni 0024.

La rédaction de la première passe (« somme hors tolérance de la méthode → SUM_OUT_OF_TOLERANCE → NON_EVALUABLE ») est
donc corrigée par ce paragraphe.

## F. Bruand 2004 — arbitrage P1 VALIDÉ (décision utilisateur du 2026-10-08)

Décision enregistrée : **P1 est validé**. C'est une décision d'**architecture uniquement**.

1. Les deux méthodes de 0023 sont conservées et restent distinctes selon les **entrées** :
   - `ru_bruand_2004_texture_horizon@1` : texture + type d'horizon ;
   - `ru_bruand_2004_texture_horizon_bulk_density@1` : texture + type d'horizon + densité apparente.
2. θ1,5 et θ2,0 forment un **second axe, indépendant** :
   - RU haute = θ1,5 − θ4,2 ;
   - RU basse = θ2,0 − θ4,2.
3. Ni quatre méthodes croisées, ni remplacement des deux méthodes existantes.
4. Les deux valeurs sont conservées ; **aucune n'est choisie comme standard du projet**.
5. Les deux méthodes restent **METADATA_ONLY, RIGHTS_REVIEW_REQUIRED, NON_EXECUTABLE**. P1 ne lève aucun autre verrou.

### F.1 Architecture future (à implémenter seulement quand Bruand deviendra exécutable)

| Élément | Cible |
|---|---|
| Spécification | `specification.fc_potential_options = ["theta_1_5", "theta_2_0"]` sur chacune des deux méthodes : nouvelle version de méthode, puisque le contenu des méthodes de 0023 est immuable |
| Paramètre d'exécution | `core.pedo_calculation_run.parameters.fc_potential` **obligatoire**, valeur dans `fc_potential_options` |
| Traçabilité | la valeur choisie doit être **indissociable du résultat** : copiée par la base dans `core.pedo_calculated_value.inputs_snapshot`, donc couverte par `inputs_hash` |

### F.2 Constat sur 0023 (aucune correction dans ce lot)

- `core.pedo_calculation_run.parameters` existe (`jsonb NOT NULL DEFAULT '{}'`) mais **aucune règle ne contrôle son
  contenu**.
- `core.pedo_calculated_value` contient `inputs_snapshot`, `inputs_hash`, `intermediates`, `assumptions` et
  `input_measurement_ids`. Les `parameters` du run **ne sont pas injectés** dans `inputs_snapshot` : un résultat peut
  donc perdre la trace du θ choisi.

Besoin futur (NON implémenté tant que Bruand reste non exécutable) :

- garde de validation stricte de `fc_potential` à l'insertion du run ;
- copie par la base du paramètre dans les entrées figées du résultat ;
- refus d'un résultat RU Bruand sans ce paramètre ;
- tests et mutations correspondants.

### F.3 Autres points Bruand encore ouverts

| Point | Statut |
|---|---|
| Tableaux numériques (θ par classe, type d'horizon et densité ; écarts-types) | **non chargés** |
| Droits de structuration (AFES éditeur de l'EGS, auteurs, INRAE) | **RIGHTS_REVIEW_REQUIRED** ; article diffusé gratuitement sans licence affichée ; gratuité ≠ licence |
| Domaine | horizons français non ou peu calcaires : hors domaine → NON_EVALUABLE (règle à spécifier) |
| Effectifs faibles (< 5 signalés dans l'annexe de l'article) | règle à décider : exclusion, avertissement ou NON_EVALUABLE |
| Densité apparente | l'article raisonne sur la densité de motte Da_m, convertie en densité d'horizon Da_h (δ = 0,11 pour A ; 0,04 pour E/B/C) ; la nature de la densité attendue en entrée doit être fixée |
| Triangle | dépend de D-19 (§ D) : NOT_ESTABLISHED |
| Éléments grossiers | **non traités par Bruand** ; voir § F.4 |

### F.4 Anomalie documentaire relevée (0023, non corrigée)

La spécification de métadonnées des deux méthodes Bruand dans 0023 liste `coarse_fragments_volume_pct` parmi les
`required_inputs`. Par ailleurs, la contrainte C2a `pedo_calc_coarse_volume` impose une proportion volumique pour toute
RU calculée.

Cela suppose une **correction des éléments grossiers** que Bruand 2004 ne publie pas. Cette correction devra relever
d'une méthode distincte et sourcée (candidate : Tétégan et al. 2011, FUTURE_METHOD_CANDIDATE), jamais d'une hybridation
implicite.

0023 étant historique, la clarification se fera dans la future version de méthode qui portera `fc_potential_options`.

### F.5 Éléments grossiers : trois notions à ne pas confondre (deuxième passe)

| Notion | Ce que c'est | Où en est le projet |
|---|---|---|
| 1. Proportion volumique **exigée par le modèle de données** | une donnée d'entrée : part du volume de l'horizon occupée par les éléments grossiers, déclarée VOLUME (jamais une surface de planche) | existe : C1 (`coarse_fragments_basis`), contrainte C2a `pedo_calc_coarse_volume`, `required_inputs` de 0023 |
| 2. **Correction mathématique** réellement appliquée | une opération sur la RU de terre fine (par exemple une pondération par la fraction de terre fine, avec ou sans eau retenue par les cailloux) | **aucune n'est définie ni appliquée** ; aucun moteur Bruand n'existe |
| 3. **Méthode scientifique** justifiant cette correction | une publication sourcée, versionnée, avec domaine de validité, qui fixe la formule et ses paramètres | **aucune n'est adoptée** ; Tétégan et al. 2011 n'est qu'un candidat futur, METADATA_ONLY |

L'existence de `coarse_fragments_volume_pct` parmi les entrées obligatoires **ne démontre pas** l'existence d'une
correction : elle prépare seulement l'entrée qu'une correction future consommerait.

Toute RU calculée devra déclarer :

- soit « terre fine seulement, sans correction » ;
- soit la méthode de correction adoptée, avec sa version.

Jamais une correction implicite.

### F.6 Réserve utile Bruand : chaîne de grandeurs (deuxième passe)

Aucun calcul numérique nouveau ; seulement la définition des grandeurs successives.

| Étape | Grandeur | Unité | Source |
|---|---|---|---|
| 1 | teneur en eau **volumique** θ à un potentiel donné (θ1,5, θ2,0, θ4,2), lue dans les tableaux selon la classe de texture, le type d'horizon et éventuellement la densité | cm³ cm⁻³ | Bruand 2004 (tableaux non chargés, droits non établis) |
| 2 | **différence** θ1,5 − θ4,2 (RU haute) ou θ2,0 − θ4,2 (RU basse) | cm³ cm⁻³, ou mm cm⁻¹ par équivalence (1 cm³ cm⁻³ = 10 mm cm⁻¹) | Bruand 2004 (tableau 2 en mm cm⁻¹) |
| 3 | **réserve de l'horizon en mm** = différence × épaisseur de l'horizon | mm | usage des tableaux en mm cm⁻¹ ; s'applique à la **terre fine** |
| 4 | **correction éventuelle des éléments grossiers** | mm | **méthode indépendante et sourcée** obligatoire (§ F.5) ; Bruand ne la fournit pas |
| 5 | **RU du profil** = somme des horizons d'épaisseur et de données connues, sans extrapolation | mm | règle C2a |

Chaque étape doit rester traçable séparément dans le résultat :

- étape 1 : entrées ;
- étapes 2 et 3 : intermédiaires ;
- étape 4 : méthode distincte ;
- étape 5 : RU de profil citant ses horizons.

### F.7 Risques futurs de l'architecture P1 (signalés, non traités dans ce lot)

1. **Paramètre absent ou hors liste** : un run sans `fc_potential`, ou avec une valeur hors de `fc_potential_options`.
   Aujourd'hui, `parameters` n'est contrôlé par rien (§ F.2).
2. **Perte de traçabilité** : le résultat ne recopie pas le paramètre. `inputs_hash` ne couvre que `inputs_snapshot`,
   pas `parameters` ; le θ utilisé serait alors invisible depuis le résultat seul.
3. **Modification après calcul** : `core.pedo_calculation_run` est déjà immuable (garde `core.forbid_mutation`, 0023).
   Le risque restant est indirect : un nouveau run avec un autre θ, rattaché par erreur à des résultats existants, ou un
   résultat corrigé qui change de run sans changer de θ déclaré. La correction devra imposer la cohérence
   run ↔ paramètre ↔ résultat.
4. **Mélange des deux axes** : une RU de profil sommant des horizons calculés les uns en θ1,5, les autres en θ2,0. Il
   faudra exiger l'homogénéité de `fc_potential` dans un même profil.
5. **Comparaisons trompeuses** : afficher côte à côte des RU hautes et basses sans libellé. L'affichage devra toujours
   indiquer le θ.
6. **Choix implicite** : une valeur par défaut posée par l'interface ou le moteur, ce qui reviendrait à choisir un
   standard que l'utilisateur a refusé.

## G. RP 2008

Inchangé : **RIGHTS_REVIEW_REQUIRED**.

Minimum fonctionnel envisagé, à soumettre à l'AFES ou à Quæ, pour chaque référence :

- code interne du projet ;
- nom de la référence ;
- parent éventuel ;
- noms des horizons de référence utilisés comme critères ;
- renvoi chapitre / page.

Sans définition, clé, texte descriptif, figure ni tableau complet. **Rien n'est chargé dans ce lot.**

## H. Points encore ouverts

| Sujet | Statut |
|---|---|
| D-19 identité | VARIANT_N2_STRONGLY_CORROBORATED ; SCIENTIFIC_SPEC_REQUIRED ; NON_EXECUTABLE |
| D-19 géométrie | source primaire non obtenue ; aucune coordonnée ; droits non établis |
| Lien Bruand ↔ variante n° 2 | NOT_ESTABLISHED |
| Nomenclature A / ALS | TO_VERIFY |
| Protocole granulométrique | TO_VERIFY par analyse |
| Tolérance de somme | non établie |
| Bruand | P1 validé (architecture) ; tableaux, droits, domaine, effectifs, densité, éléments grossiers ouverts |
| RP 2008 | RIGHTS_REVIEW_REQUIRED |
| Droits T et R | licences non indiquées : usage limité à la citation et à l'analyse ; aucune extraction |
| Source primaire D-19 (deuxième passe) | **toujours non obtenue** ; références bibliographiques établies (§ K) ; aucune frontière numérique trouvée |
| Attribution du triangle par l'équipe Bruand | Bruand et al. 2002 citent « Jamagne, 1967 », Bruand 2004 cite « Jamagne et al., 1977 » ; date contradictoire avec Richer de Forges (1967 = 14 classes) → variante NOT_ESTABLISHED |
| Règle sur les points frontières | aucune source trouvée → TO_VERIFY |
| Droits de réutilisation | demandes préparées, **non envoyées** (§ L, § N) |

## I. Conditions minimales avant tout futur chargement SQL

**D-19 (géométrie et classification)** :

1. source primaire ou source normative identifiée, avec version, et rattachement explicite de cette source à la variante
   retenue ;
2. géométrie exacte reproductible : coordonnées ou règles algébriques publiées, pas un redessin ;
3. droits d'extraction établis par écrit ;
4. décision utilisateur sur l'identité finale (VARIANT_ESTABLISHED) ;
5. règle de traitement des points situés sur une frontière ;
6. tests de frontière ; aucune exécution sans ces éléments.

**Bruand** :

1. droits de structuration des tableaux obtenus (AFES / auteurs / INRAE) ;
2. transcription intégrale vérifiée en double lecture ;
3. compatibilité du triangle établie (dépend de D-19) ;
4. règles de domaine, d'effectifs faibles et de densité fixées ;
5. méthode éléments grossiers distincte choisie, ou RU limitée à la terre fine explicitement ;
6. garde `fc_potential` et traçabilité dans le résultat (§ F.1), avec tests et mutations ;
7. nouvelle version de méthode (0023 immuable) ; mise à jour explicite des contrôles gelés qui comptent les méthodes
   (C2A-S00).

**RP 2008** : autorisation écrite pour le minimum fonctionnel ; aucune définition, clé ou tableau.

**Préalables documentaires (deuxième passe)** :

- réponses écrites aux demandes du § N, archivées avec leur date ;
- sources primaires consultées physiquement ou en copie autorisée, avec empreinte du fichier si copie numérique.

**Commun** : nouvelle migration seulement ; 0001 → 0024 inchangées ; validation Docker avant toute clôture ; jamais
« validé pédologiquement » ni « validé juridiquement ».

## J. Contrôles de ce lot

Première passe : ci-dessous. Deuxième passe : § N.4.

Voir `STATUS.md`, section 5D-C2b2b, et le rapport de fin de lot :

- empreintes de 0023 et 0024 avant / après ;
- aucune migration créée ;
- aucune méthode passée en SPECIFICATION_LOADED ;
- aucune valeur Bruand, géométrie D-19 ni contenu RP 2008 ajoutés.

---

# Deuxième passe (2026-10-08)

## K. Recherche primaire D-19

Méthode :

- recherche web (moteur de recherche, pages publiques) ;
- relecture de la bibliographie de R (copie locale) ;
- lecture de Bruand et al. 2002 (PDF public AFES).

Aucun contact extérieur. Les pages HAL / INRAE (hal.inrae.fr) et Semantic Scholar ont refusé l'accès automatisé
(protection anti-robot, erreur 403). Elles n'ont pas été contournées : ces documents sont classés **SOURCE_INACCESSIBLE
en ligne pour ce lot**.

### K.1 Fiches des sources

| # | Référence | Organisme | URL vérifiée | Type de preuve | Ce que la source établit | Limites | Droits |
|---|---|---|---|---|---|---|---|
| K1 | Jamagne M. (en collaboration avec J. Maucorps et al.), *Bases et techniques d'une cartographie des sols*, Annales agronomiques, vol. 18, n° hors-série, 142 p. + planches | INRA, Paris, 1967 | notice de bibliothèque : <https://katalog-bg.urk.edu.pl/bib/42856> (OCLC 860508514) | **référence bibliographique vérifiée** ; contenu **non consulté** | existence, auteurs, éditeur, pagination ; collaboration de J. Maucorps (service de la carte de l'Aisne) | pas de version en ligne trouvée ; présence et tracé exact du triangle **non vérifiés** ; R la date de **1968** dans sa bibliographie alors que sa figure 15 et le catalogue indiquent 1967 | **inconnus** (INRA, aujourd'hui INRAE) |
| K2 | Jamagne M., Bétrémieux R., Bégon J.-C., Mori A., 1977, « Quelques données sur la variabilité dans le milieu naturel de la réserve en eau des sols », *Bulletin technique d'information* (ministère de l'Agriculture), n° 324-325 | ministère de l'Agriculture / INRA | notice HAL hal-01123379 et notice Semantic Scholar identifiées par recherche, **pages inaccessibles** | **indice** : identification bibliographique par deux index ; titre corroboré ; contenu non consulté | source citée par Bruand 2004 pour le triangle, par le tableau utilisateur Jamagne / Baize, et par Ridremont et al. 2011 (classes de pédotransfert) | pagination non vérifiée ; contenu, figure et variante inconnus | **inconnus** |
| K3 | Bruand A., Pérez Fernández P., Duval O., Quétin P., Nicoullaud B., Gaillard H., Raison L., Pessaud J.-F., Prud'Homme L., 2002, « Estimation des propriétés de rétention en eau des sols : utilisation de classes de pédotransfert après stratifications texturale et texturo-structurale », *EGS* 9(2) : 105-125 | AFES | <https://afes.fr/wp-content/uploads/2023/04/EGS_9_2_bruand.pdf> | **preuve vérifiée** (lu) | attribue le triangle au « Service de la Carte de l'Aisne (Jamagne, 1967) » ; 15 étiquettes (ALO, A, AL, AS, LA, LM, LL, LAS, LSA, LMS, LS, LLS, SA, SL, S) ; ALO dédoublé (sédimentaire / d'altération) en annexe ; regroupement en 8 classes pour les classes de pédotransfert ; LL et LLS non couverts | pas de frontière numérique ; la figure 2 porte des graduations, **non adoptées** ; variante n° 2 / n° 3 non identifiable ; annexe partiellement illisible dans la version consultée | article gratuit sans licence affichée → **inconnus** |
| K4 | Delaunois et Maucorps, 1980, *Présentation de la carte des sols de l'Aisne*, Service de conseil agronomique (SUAD), Chambre d'agriculture de l'Aisne, 12 p. | Chambre d'agriculture de l'Aisne | **non trouvée en ligne** | référence citée par R | propose des corrections de limites (limon moyen 17,5 → 20 % d'argile ; limite des sables) ; **hypothèse** : témoin d'une des modifications ayant produit les variantes | non consultée | inconnus |
| K5 | Falipou P., Legros J.-P., Bertrand R., 1981, « Un algorithme général pour le calcul des textures à partir de l'analyse granulométrique », *Sols* n° 5 : 29-40 | — | **non trouvée en ligne** | référence citée par R | **hypothèse** : pourrait contenir une définition algorithmique des triangles français, donc des frontières numériques | non consultée ; contenu inconnu | inconnus |
| K6 | Baize D., Jabiol B., 1995, *Guide pour la description des sols*, INRA éditions | INRA / Quæ | non consultée ; notices de bibliothèques identifiées par recherche | référence citée par la documentation de `soiltexture` comme source de sa numérisation | **hypothèse** : contient une figure du triangle de l'Aisne | ouvrage commercial ; variante inconnue | protégés (éditeur) |
| K7 | Baize D., 2000, *Guide des analyses en pédologie*, INRA, 2e éd., 257 p. | INRA | non consultée | référence citée par R | **hypothèse** : protocoles granulométriques (§ E) | ouvrage commercial | protégés |
| K8 | Jamagne M., thèse 1973 (fichier `1973_These_Jamagne_1.pdf`, HAL tel-02859648) | — | identifiée par recherche ; **page inaccessible** | indice | **hypothèse** : pourrait reprendre le triangle | contenu inconnu | inconnus |
| K9 | Richer de Forges et al., 2008 (R) et Texturothèque CNPF 2025 (T) | AFES ; CNPF | déjà en § C | preuves vérifiées (première passe) | historique des variantes ; usage forestier du « triangle de Jamagne à 15 classes » | pas de géométrie normative | inconnus |

### K.2 Réponses aux questions D-19

| Question | Réponse | Niveau |
|---|---|---|
| Variante exacte utilisée par le projet | toujours **non établie** ; n° 2 fortement corroborée visuellement (première passe) | indice / corroboration |
| Frontières numériques | **aucune source trouvée** ne les publie ; les seules valeurs chiffrées lues sont isolées (17,5 % et propositions de correction dans R ; graduations de figures dans K3 et T, non adoptées) | blocage restant |
| Lien avec les classes de Bruand 2004 | noms identiques (15 étiquettes) ; attribution incohérente selon les textes (K3 : Jamagne 1967 ; Bruand 2004 : Jamagne et al. 1977 ; R : 1967 = version à 14 classes) ; frontières non comparables | NOT_ESTABLISHED |
| Règle sur les points frontières | aucune source trouvée | TO_VERIFY |
| Nomenclature A / ALS | K3 et Bruand 2004 emploient « A » ; T signale « ALS » dans certaines variantes ; le tableau utilisateur porte « ALS » manuscrit | TO_VERIFY |
| Dédoublement ALO (sédimentaire / altération) | présent dans K3 (annexe) et dans le tableau utilisateur : convention des tableaux de RU, **pas** une classe du triangle | **indice** nouveau |

**Conclusion : la source primaire reste introuvable en ligne.** Les statuts sont conservés :
`VARIANT_N2_STRONGLY_CORROBORATED`, `SCIENTIFIC_SPEC_REQUIRED`, `NON_EXECUTABLE`. VARIANT_ESTABLISHED n'est pas
atteint.

Pistes, toutes hors ligne et sans contact pris :

- consultation de K1, K2, K4, K5 en bibliothèque (INRAE, BnF, bibliothèques agronomiques) ;
- question directe aux auteurs de R et au CNPF (§ N).

## L. Droits de réutilisation

Analyse documentaire, **pas un avis juridique**. Elle devra être confirmée par les ayants droit, et au besoin par un
juriste.

Principe : un PDF gratuit ou librement téléchargeable **n'emporte aucune licence de réutilisation**. Aucune des sources
lues n'affiche de licence. La page de la revue EGS indique un « accès et un téléchargement libres et gratuits » depuis
2013, sans licence.

### L.1 Permissions par usage

| Usage | Triangle (Jamagne / R / T) | Tableaux Bruand 2004 | RP 2008 |
|---|---|---|---|
| 1. Consulter | possible (PDF publics pour R, T, Bruand ; K1, K2 en bibliothèque) | possible (PDF public) | achat ou bibliothèque |
| 2. Citer (référence, courte citation) | en principe possible avec mention de la source (exception de courte citation, à confirmer) | idem | idem |
| 3. Transcrire tableaux ou frontières | **autorisation requise** (figures et tableaux protégeables ; caractère « factuel » des frontières non tranché) | **autorisation requise** | **autorisation requise** (« toute reproduction, même partielle… interdite sans autorisation ») |
| 4. Stocker en base | **autorisation requise** (reproduction + éventuel droit des bases de données) | **autorisation requise** | **autorisation requise** |
| 5. Exploiter dans l'application PSG (calcul, classification) | **autorisation requise**, dès l'usage personnel actuel ; extension distincte pour une commercialisation éventuelle | **autorisation requise** | **autorisation requise** |
| 6. Redistribuer ou afficher aux utilisateurs | **autorisation explicite et distincte** (affichage du triangle, des classes, des tableaux) | **autorisation explicite et distincte** | **autorisation explicite et distincte** |

### L.2 Interlocuteurs identifiés (coordonnées publiées et vérifiées seulement)

| Corpus | Ayants droit probables | Contact publié et vérifié | Source du contact |
|---|---|---|---|
| Figures de R (EGS 2008) ; article Bruand 2004 ; article Bruand 2002 | AFES, éditrice de la revue *Étude et Gestion des Sols*, et les auteurs | rédaction EGS : rédactrice en chef Anne Richer-de-Forges, `anne.richer-de-forges[at]inrae.fr` (adresse publiée pour proposer un article) ; direction AFES : Sophie Raous, `sophie.raous[at]afes.fr` ; adresse postale AFES : INRAE Centre de recherche d'Orléans, 2163 avenue de la Pomme de Pin, CS 40001 Ardon, F-45075 Orléans Cedex 2 | <https://www.afes.fr/nos-missions/valoriser/etude-et-gestion-des-sols/> ; <https://www.afes.fr/contact/> |
| Auteurs Bruand 2004 (A. Bruand, ISTO / Université d'Orléans ; O. Duval, I. Cousin, INRA Orléans à l'époque) | auteurs ; INRAE pour les données SOLHYDRO | **aucune adresse vérifiée** : passer par l'AFES / la rédaction EGS, ou annuaires institutionnels à vérifier par l'utilisateur | — |
| Texturothèque (T) | CNPF du Grand Est ; auteur Sylvain Gaudin | `sylvain.gaudin@cnpf.fr` (adresse imprimée dans le document T) | T, page de titre |
| Triangle historique (K1, K2, K4) | INRAE (successeur de l'INRA) ; ministère de l'Agriculture (BTI) ; Chambre d'agriculture de l'Aisne | **aucun contact vérifié** | — |
| RP 2008 | Éditions Quæ (éditeur) ; AFES (référentiel coordonné sous son égide) ; coordinateurs | Quæ : `secretariat@quae.fr`, Éditions Quæ, RD 10, 78026 Versailles Cedex (consignes aux auteurs Quæ, qui mentionnent un « formulaire de demande d'autorisation de reproduction ») ; AFES : voir ci-dessus | <https://www.quae.com/asset_ref/0c55777339a0b1b6d257b9d6f6f02565bfa6fe4117d8f4a6/instructions-auteurs.pdf> ; <https://www.afes.fr/contact/> |

Le CFC (Centre français d'exploitation du droit de copie), cité sur la page de copyright du RP 2008, gère la
reprographie. Il n'est **pas** l'interlocuteur pour une extraction structurée en base (hypothèse à confirmer auprès de
Quæ).

Aucune adresse n'a été inventée. Celles notées `[at]` sont reproduites telles que publiées.

## M. Classement des éléments (deuxième passe)

| Catégorie | Éléments |
|---|---|
| **Preuve vérifiée** | référence bibliographique K1 (catalogue) ; contenu de K3 (attribution « Jamagne, 1967 », 15 étiquettes, ALO dédoublé, LL / LLS exclus des classes de pédotransfert) ; R et T (première passe) ; comportement de 0023 vis-à-vis de `sum_tolerance` et de `parameters` (lu) ; contacts publiés AFES, EGS, Quæ ; adresse de l'auteur imprimée dans T |
| **Indice ou corroboration** | identification bibliographique de K2 (deux index) ; correspondance visuelle T ↔ Aisne n° 2 (première passe) ; dédoublement ALO = convention des tableaux de RU |
| **Hypothèse** | K1 contient le triangle d'origine ; K4 documente une modification ; K5 donne une définition algorithmique ; K6 contient une figure du triangle ; CFC non compétent pour l'extraction en base |
| **Source inaccessible** | K2 et K8 (HAL, Semantic Scholar : accès automatisé refusé) ; K4, K5 (introuvables en ligne) ; K1 (pas de version en ligne) |
| **Droit inconnu** | toutes les sources scientifiques (R, T, K1-K8, Bruand 2002 et 2004) ; RP 2008 protégé (reproduction interdite sans autorisation) |
| **Blocage restant** | géométrie D-19 ; variante ; règle des frontières ; tableaux Bruand et droits ; règle de tolérance granulométrique ; méthode éléments grossiers ; minimum fonctionnel RP 2008 |

## N. Demandes préparées et contrôles

### N.1 Suivi

Voir `5D_C2B2B_SOURCE_AND_RIGHTS_REQUESTS.md` : état par organisme et projets de courriels. **Aucun envoi** : tout
contact extérieur exige l'autorisation de l'utilisateur.

### N.2 Décisions encore nécessaires (utilisateur)

1. Autoriser, ou non, l'envoi de chaque demande (AFES / rédaction EGS, CNPF Grand Est, Quæ) et choisir l'expéditeur.
2. ~~Préciser le cadre d'usage~~ : **tranché le 2026-10-08** — usage personnel actuel (développement, expérimentation,
   tests) ; commercialisation professionnelle future éventuelle, conditionnelle et non décidée. Les demandes visent les
   deux périmètres ; l'usage personnel n'autorise pas à lui seul la reproduction (suivi, § 0).
3. Décider d'une consultation en bibliothèque de K1, K2, K4, K5.
4. Plus tard : choix de la règle de tolérance granulométrique, de la méthode éléments grossiers, de la règle des points
   frontières.

### N.3 Ce que cette passe ne fait pas

- aucune migration ; aucune méthode exécutable ;
- aucune valeur Bruand, frontière, graduation ou coordonnée transcrite en donnée ;
- aucun contenu RP 2008 ;
- aucun courriel envoyé.

### N.4 Contrôles de la deuxième passe

Voir `STATUS.md`, section 5D-C2b2b, et le compte rendu de fin de passe.

---

# Lot technique T1 (2026-10-08)

## O. Paramètres explicites des calculs (0026)

Mise en œuvre du **mécanisme** de la décision P1, sans aucune donnée scientifique : déclaration des paramètres
dans la version de méthode, contrôle à l'exécution, contexte et empreinte figés dans le résultat. Les risques 1 à 4 et 6
du § F.7 sont couverts par la base. Le risque 5 (affichage avec libellé du θ) relève de la future interface.

Détail, tests et preuves : `5D_C2B2B_CALCULATION_PARAMETERS.md`. Statut : **5D-C2b2b-T1 : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT** (2026-10-08) ; le chantier 5D-C2b2b reste EN COURS.
Les blocages D-19, Bruand et RP 2008 (§ H, § K à N) sont inchangés.

