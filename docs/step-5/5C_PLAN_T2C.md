# Étape 5C — Plan du lot T2c (partie II, encadrés « Limites »)

Date : 2026-10-05. Révision 2 (même jour) : décisions de l'utilisateur sur l'effet `attention_conseil`, R0101,
R0103, R0104, R0112, R0111, R0121 et R0131 (§ 0). **Révision 3 (même jour) : codage T2c autorisé puis réalisé ; les
décisions de transcription prises au codage sont au § 00 et priment sur les lignes « Variables » / « Paramètres » des
fiches du § 3.** Résultats : `5C_RAPPORT_T2C.md`.

- Aucune migration, aucun nouvel identifiant (les 12 identifiants existants seulement).
- Toutes les règles resteront DRAFT / candidate.
- Ce plan est établi **après** la recherche sur sources officielles (`5C_RECHERCHE_AMBIGUITES_SOURCES_OFFICIELLES.md`).

## 00. Révision 3 — décisions de transcription prises au codage T2c

### 00.1 Politique de paramètres (décision de l'utilisateur, option 1 « termes cités »)

La grammaire des conditions (0016, inchangée) n'admet aucune constante : un test `in` porte toujours sur un paramètre.
Un lot « sans aucun paramètre » est donc impossible à représenter. Décision :

> T2c ne contient aucun paramètre numérique. Des paramètres catégoriels sont utilisés uniquement pour représenter des
> termes ou expressions explicitement présents dans les passages sources cités. Aucun seuil ni valeur métier n'est
> inventé.

- Chaque catégorie est un terme lu dans la citation du paramètre ; aucune valeur inventée (« vrai », « faux », « oui »,
  « non », « conforme », « autre », « concerné »…).
- UNKNOWN n'est jamais FALSE : variable non renseignée → NOT_EVALUABLE.
- Aucune migration, aucun opérateur `is_true`, grammaire 0016 inchangée.
- Manifeste : `"parameter_policy": "categorical_sourced_only"`, contrôlé par `rules_5c.py` (TC01–TC20) et en base
  (C45, C50, C51).

16 paramètres catégoriels :

| Règle | Paramètre | Catégories (termes du texte) | Citation (page, section) |
| --- | --- | --- | --- |
| R0101 | `t2c_r0101_presente` | « présente » | `c-t2c-production-49` (p. 49, Partie II, § 2.4 Limites) |
| R0103 | `t2c_r0103_finalites` | « sapins de Noël » ; « vergers à truffes » | `c-t2c-sapins` (p. 49, Partie II, § 2.4 Limites) |
| R0104 | `t2c_r0104_natures` | « agroforesterie » ; « TTCR » | `c-t2c-agroforesterie` (p. 49, Partie II, § 2.4 Limites) |
| R0105 | `t2c_r0105_installations` | « installations d’accrobranches, cabanes perchées… » | `c-t2c-installations` (p. 49, Partie II, § 2.4 Limites) |
| R0105 | `t2c_r0105_demontables` | « démontables » | `c-t2c-installations` (p. 49, Partie II, § 2.4 Limites) |
| R0111 | `t2c_r0111_hors_acca` | « hors contexte ACCA » | `c-t2c-efforts` (p. 52, Partie II, § 3.3 Limites) |
| R0111 | `t2c_r0111_sylvopastoralisme` | « zones où le sylvo-pastoralisme est pratiqué » | `c-t2c-efforts` (p. 52, Partie II, § 3.3 Limites) |
| R0112 | `t2c_r0112_enclos` | « enclos d’élevage » | `c-t2c-enclos` (p. 52, Partie II, § 3.3 Limites) |
| R0113 | `t2c_r0113_parcs` | « parcs et enclos de chasse » | `c-t2c-parcs-analyse` (p. 52, Partie II, § 3.3 Limites) |
| R0114 | `t2c_r0114_peuplements` | « âgés » ; « pauvres en réserves » | `c-t2c-regeneration` (p. 52, Partie II, § 3.3 Limites) |
| R0121 | `t2c_r0121_atteintes` | « destruction » ; « dégradation évidente » | `c-t2c-milieux` (p. 57, Partie II, § 4.3 Limites) |
| R0122 | `t2c_r0122_reboisement` | « projets de reboisement » | `c-t2c-reboisement` (p. 57, Partie II, § 4.3 Limites) |
| R0122 | `t2c_r0122_limite_station` | « en limite de station » | `c-t2c-reboisement` (p. 57, Partie II, § 4.3 Limites) |
| R0122 | `t2c_r0122_sanitaire` | « problèmes sanitaires connus et identifiés » | `c-t2c-reboisement` (p. 57, Partie II, § 4.3 Limites) |
| R0131 | `t2c_r0131_atteintes` | « destruction » ; « dégradation évidente » | `c-t2c-patrimoine` (p. 59, Partie II, § 5.3 Limites) |
| R0142 | `t2c_r0142_perimetres` | « immédiat » ; « rapproché » ; « éloigné » | `c-t2c-captages` (p. 63, Partie II, § 6.3 Limites) |

Compte par règle : R0101 1, R0103 1, R0104 1, R0105 2, R0111 2, R0112 1, R0113 1, R0114 1, R0121 1, R0122 3,
R0131 1, R0142 1.

### 00.2 R0121 — OU(milieux, patrimoine) ; variable patrimoine partagée avec R0131

- R0121 = `or(in(projet_degradation_evidente_milieux_associes, t2c_r0121_atteintes),
  in(projet_degradation_evidente_patrimoine_culturel, t2c_r0121_atteintes))`.
- R0131 = `in(projet_degradation_evidente_patrimoine_culturel, t2c_r0131_atteintes)`.
- La variable patrimoine est **une seule** variable, partagée : un fait de patrimoine seul déclenche R0121 **et**
  R0131 ; un fait de milieu seul déclenche R0121 seulement. Aucune relation entre les deux règles (C49).

### 00.3 R0111 — « hors contexte ACCA » : variable dédiée, T1 non modifié

- La variable T1 `situation_cynegetique_parcelle` a pour domaine « parcs et enclos de chasse » ou autre ; elle ne dit
  rien d'une ACCA.
- Elle n'est donc **pas** réutilisée pour R0111 : nouvelle variable T2c `contexte_acca_parcelle`. T1 n'est pas modifié.
- Elle **est** réutilisée, par référence, pour R0113 (« parcs et enclos de chasse », même terme).

### 00.4 Déclencheurs de revue : extension du noyau (écart au plan)

- Le plan prévoyait que le « noyau existant » suffise. Ce n'est pas le cas : une règle ordinaire produit
  SATISFIED / NOT_SATISFIED.
- Ajout dans `packages/rule-corpus/src/interpret.ts` : statut `REVIEW_REQUIRED`, **dérivé de l'effet persistant et
  hashé `attention_conseil`** (révision 2 après revue externe ; le drapeau `reviewTrigger` / `review_trigger` de la
  version 1, absent de la base et de l'empreinte, est supprimé).
  - Condition vraie → REVIEW_REQUIRED ; fausse → NOT_APPLICABLE ; inconnue → NOT_EVALUABLE.
  - Jamais SATISFIED ni NOT_SATISFIED ; les exceptions ne s'y appliquent pas.
- Deux versions de même contenu persistant et de même empreinte ont donc toujours le même comportement. Aucune
  migration : `breach_effect` est déjà une colonne contrôlée (0019) incluse dans rule-content-v2.
- Les autres effets gardent le comportement antérieur (PR05) ; aucune règle T1 / T2a / T2b n'utilise
  `attention_conseil` : leurs empreintes, SQL et lignes sont identiques.

### 00.5 Autres points de codage

- R0103 et R0104 : effet `exclusion_document_gestion` ; l'écart à l'inventaire (avis défavorable) est tracé dans
  `transcription_decisions` du manifeste.
- R0104 : aucun seuil « 15 ans », aucune fusion avec R0358 (cas sémantique d'indépendance).
- R0105 : la liste « installations d'accrobranches, cabanes perchées… » reste ouverte ; elle est gardée telle
  qu'écrite, points de suspension compris ; la qualification est humaine.
- R0142 : seuls les trois périmètres nommés par le texte ; le contenu des arrêtés de protection n'est pas inventé.
- R0101 : la phrase répétée dans six encadrés → **une** règle, six citations d'énoncé (C52). Pour l'unicité de chaque
  citation, la phrase précédente est incluse ; cinq passages d'inventaire ajoutés (P-SRGS-121 à 125, répétitions de
  P-SRGS-013).
- Empreintes T2b figées : `fr-bfc-srgs-2023.t2b.hashes.json` (créé, comme pour T1 et T2a).

## 0. Révision 2 — décisions de l'utilisateur et vérification du vocabulaire

### 0.1 Vérification : `attention_conseil` est-il déjà dans le vocabulaire des effets ?

**Oui, sur les quatre points vérifiés, dans les fichiers du dépôt, le 2026-10-05.**

| Où | Ce qui a été vérifié | Résultat |
| --- | --- | --- |
| SQL — migration actuelle | `packages/db/migrations/0019_corpus_effect_exception.sql`, l. 37-38 : `CONSTRAINT rule_version_breach_effect CHECK (breach_effect IN ('avis_defavorable_instructeur', 'refus_agrement_possible', 'attention_conseil', 'argumentaire_requis', 'avis_externe_requis', 'autorisation_requise', 'non_conformite', 'exclusion_document_gestion', 'renvoi'))` ; commentaire l. 8 : « attention_conseil : la source annonce seulement une attention particulière de l'instance » | présent |
| TypeScript | `packages/rule-corpus/src/content.ts`, l. 46 : `BREACH_EFFECTS` contient `'attention_conseil'` | présent |
| Outillage Python | `tooling/corpus/inventory_5c.py`, l. 46 : `EFFECTS` contient `'attention_conseil'` | présent |
| Tests existants | `packages/db/test/step5c_effect_exception.test.sql`, l. 39 ; `packages/rule-corpus/test/m1m4.test.ts`, l. 39 (liste des 9 effets attendus) | couvert |

**Conclusion.** Le vocabulaire existant suffit. Aucune extension, aucune migration, aucune substitution.

- `exclusion_document_gestion` (décision 0.3) est lui aussi déjà dans le vocabulaire : SQL l. 38, TypeScript l. 47. Il
  est déjà employé en T1 par R0358.
- Constat annexe : aucune règle gelée T1 / T2a / T2b n'emploie encore `attention_conseil`. T2c en sera le premier
  usage exécutable, mais 10 candidats de l'inventaire le portent déjà.

### 0.2 R0101 — décision

- La règle reste **toujours applicable** au document et à la forêt. La présence éventuelle d'autres objectifs est un
  **contexte**, pas une condition d'applicabilité : aucune branche ne produit NOT_APPLICABLE.
- La forme est une « exigence seule, toujours applicable », déjà prévue par le noyau d'interprétation
  (`interpret.ts` : décomposition SI / ALORS, sinon exigence seule).
- Variable unique : `production_bois_presente_qualifiee` (OUI / NON / UNKNOWN), qualifiée par un humain ;
  UNKNOWN → NOT_EVALUABLE.
- Aucun seuil minimal de production n'est inventé.

### 0.3 R0103, R0104, R0112 — effets

Décision de modélisation, qui est une **transcription technique de l'effet, pas une validation juridique** :

| Candidat | Effet transcrit | Motif |
| --- | --- | --- |
| R0103 | `exclusion_document_gestion` | « impossibles en forêt (ils nécessitent une demande de défrichement) » |
| R0104 | `exclusion_document_gestion` | « ne peuvent être un itinéraire forestier du SRGS » |
| R0112 | `avis_defavorable_instructeur` (conservé) | « n'ont pas vocation à être intégrés » : pas de durcissement en exclusion automatique |

L'inventaire porte `avis_defavorable_instructeur` pour R0103 et R0104. Au codage, la divergence entre l'inventaire et
la transcription sera déclarée dans `transcription_decisions` (champ `breach_effect`, avec justification), comme pour
R0358 en T1. L'inventaire n'est pas modifié dans ce tour.

### 0.4 R0111 — atomicité

- **Un seul** candidat / une seule règle R0111.
- Applicabilité en **OU** à deux branches : « hors contexte ACCA » ; « sylvo-pastoralisme pratiqué ». Même mécanisme
  d'attention, même passage.
- Aucun nouvel identifiant.

### 0.5 R0121 et R0131 — patrimoine culturel

- Deux règles sources **distinctes**, chacune avec sa citation.
- **Aucune** relation `refines` ni autre relation documentaire : rien ne la source.
- Le patrimoine culturel n'est **pas** retiré de R0121 : son contenu est conservé tel qu'écrit.
- Le dédoublonnage d'un éventuel double signal relève plus tard de la restitution / de l'interface, jamais d'une
  altération du corpus.

### 0.6 Inchangé

Le reste du plan est inchangé.

- T1, T2a et T2b ne sont pas modifiés ; aucune empreinte n'est modifiée.
- Aucune règle ACTIVE ; aucun nouvel identifiant.
- R0375 et R0376 restent never_assigned.

La vérification 0.1 étant positive, la condition « pas de codage avant vérification » est levée. Le **codage T2c n'est
pas commencé** et attend le feu vert de l'utilisateur.

## 1. Périmètre (inchangé)

R0101, R0103, R0104, R0105, R0111, R0112, R0113, R0114, R0121, R0122, R0131, R0142.

## 2. Ce que la recherche apporte au lot

- **Statut des encadrés.** Les 12 candidats viennent d'**encadrés « Limites »** de la partie II (p. 49, 52, 57, 59, 63).
  - SRGS p. 44 : ce sont des « limites au-delà desquelles les instructeurs devront faire remonter un avis défavorable
    auprès des élus du Conseil de Centre. Ce dernier décide ».
  - Il n'y a donc pas d'incertitude sur l'emplacement (AMB-01 ne joue pas) : l'effet `avis_defavorable_instructeur`
    est conforme au texte (AMB-02, RESOLVED_FOR_MODEL).
- **Nature de la phrase.** Être dans un encadré ne fait pas de chaque phrase une obligation binaire. On distingue trois
  classes :
  - **Obligation objective** : la phrase prescrit ou interdit un état vérifiable (« doivent être démontables »,
    « impossibles en forêt »).
  - **Déclencheur de revue humaine** : « le Conseil sera (particulièrement) attentif », « fera l'objet d'une analyse
    approfondie », « seront analysés », « seront particulièrement étudiées ». La règle ne produit **jamais**
    SATISFIED ou NOT_SATISFIED de façon automatique. Elle signale seulement que la situation est présente (ou
    inconnue), avec l'effet `attention_conseil`.
  - **Recommandation** : aucune dans ce périmètre ; les recommandations de la partie II sont hors encadré.
- **Paramètres.** Aucun des 12 énoncés ne contient de valeur chiffrée. T2c ne contient aucun paramètre numérique.
  Des paramètres catégoriels sont utilisés uniquement pour représenter des termes ou expressions explicitement présents
  dans les passages sources cités. Aucun seuil ni valeur métier n'est inventé. (Décision de transcription, § 00.1.)
- **Période d'effet.** Celle du SRGS (application au 15/04/2024, déjà sourcée en 5B). Aucune annexe verte n'est en jeu.

## 3. Fiches par candidat

Légende de l'évaluation : `auto`, `partial` ou `human`, comme dans l'inventaire. Inconnu → NOT_EVALUABLE ; jamais FALSE.

### R0101 — Production de bois toujours présente

- **Texte source** (p. 49, § 2.4, encadré ; répété mot pour mot aux § 3.3, 4.3, 5.3, 6.3 et 7.3) : « Si certaines
  parties de la forêt peuvent être dédiées à d'autres objectifs, la production de bois devra toujours être présente. »
- **Statut normatif** : obligation objective, dans des encadrés « Limites ».
- **Effet** : `avis_defavorable_instructeur`.
- **Évaluation** : `human`. « Présente » n'a ni seuil ni mesure.
- **Applicabilité** : **toujours applicable** au document et à la forêt (exigence seule, décision 0.2). La présence
  d'autres objectifs est un contexte, jamais une condition produisant NOT_APPLICABLE.
- **Variables** (proposées, non créées) : `production_bois_presente_qualifiee` (OUI / NON / UNKNOWN), qualifiée par un
  humain. C'est la seule variable.
- **Paramètres** : aucun ; **aucun seuil minimal de production**.
- **Inconnues** : ce que veut dire « présente » ; c'est laissé à la qualification humaine.
- **Atomicité** : une seule règle, avec **six citations** (une par encadré), jamais six règles.
- **Lien** : avec la moindre intervention (R0361). La réponse de la DRAAF précise que les 10 % « n'impose[nt] donc pas
  une obligation d'exploiter 90 % ». Aucune relation exécutable ; une note seulement.
- **Tests prévus** :
  - UNKNOWN → NOT_EVALUABLE ;
  - OUI → SATISFIED ;
  - NON → NOT_SATISFIED avec l'effet sourcé ;
  - **aucun** cas ne produit NOT_APPLICABLE, quel que soit le contexte d'autres objectifs ;
  - aucune valeur par défaut.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE avec motif.

### R0103 — Sapins de Noël et vergers à truffes impossibles en forêt

- **Texte source** (p. 49, § 2.4) : « Les plantations à seules fins de produire des sapins de Noël et les vergers à
  truffes sont impossibles en forêt (ils nécessitent une demande de défrichement). »
- **Statut normatif** : interdiction objective (éligibilité).
- **Effet** : **`exclusion_document_gestion`** (décision 0.3 ; transcription technique, pas validation juridique).
  L'inventaire dit `avis_defavorable_instructeur` : la divergence sera déclarée dans `transcription_decisions`.
- **Évaluation** : `partial`. Automatique une fois la finalité qualifiée.
- **Variables** : `finalite_plantation` (sapins_de_noel_exclusivement / verger_truffier / autre / UNKNOWN).
- **Paramètres** : aucun.
- **Inconnues** : la frontière entre un « verger à truffes » (interdit) et la **sylvitrufficulture** de la fiche 8.1
  (itinéraire admis). Cette frontière demande une qualification humaine ; l'outil ne la déduit jamais du nom de
  l'essence.
- **Atomicité** : une règle et deux catégories interdites, même effet, même phrase. À scinder seulement si les effets
  diffèrent.
- **Tests prévus** :
  - finalité inconnue → NOT_EVALUABLE ;
  - « autre » → SATISFIED ;
  - chacune des deux catégories → NOT_SATISFIED ;
  - une plantation en sylvitrufficulture qualifiée « autre » ne déclenche pas la règle.
- **Qualification humaine** : oui, pour la frontière avec la fiche 8.1.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0104 — Agroforesterie et TTCR exclus des itinéraires

- **Texte source** (p. 49) : « L'agroforesterie et les TTCR relèvent de l'agriculture et ne peuvent être un itinéraire
  forestier du SRGS. »
- **Statut normatif** : interdiction objective (éligibilité).
- **Effet** : **`exclusion_document_gestion`** (décision 0.3) ; divergence avec l'inventaire déclarée dans
  `transcription_decisions`.
- **Évaluation** : `partial`.
- **Variables** : `nature_itineraire_prevu` (agroforesterie / TTCR / forestier / UNKNOWN). Les catégories sont prises
  telles qu'écrites.
- **Paramètres** : aucun. Les « TTCR » ne sont pas définis par une durée dans ce passage.
- **Inconnues** : la définition de TTCR. La fiche 5.5.2 exclut aussi « les taillis à courte révolution (< 15 ans) ou
  très courte révolution (TCR, TTCR) ». Ce sont **deux sources distinctes** :
  - aucune fusion avec R0356 / R0357, ni avec R0358 (T1, gelée : exclusion des TCR / TTCR de la fiche 5.5.2) ;
  - aucun seuil de 15 ans importé dans R0104.
- **Atomicité** : une règle.
- **Tests prévus** :
  - nature inconnue → NOT_EVALUABLE ;
  - forestier → SATISFIED ;
  - agroforesterie ou TTCR → NOT_SATISFIED ;
  - absence d'interférence avec la fenêtre 6 ≤ âge < 20 de R0357.
- **Qualification humaine** : oui (classement de l'itinéraire).
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0105 — Installations de loisirs démontables

- **Texte source** (p. 49) : « Les installations d'accrobranches, cabanes perchées… doivent être démontables pour ne
  pas empêcher l'exploitation des arbres arrivés à maturité. »
- **Statut normatif** : obligation objective.
- **Effet** : `avis_defavorable_instructeur`.
- **Évaluation** : `human`. La liste est ouverte (« … ») : l'applicabilité ne peut pas être fermée.
- **Variables** :
  - applicabilité : `installation_loisir_sur_arbres` (PRESENT / ABSENT / UNKNOWN), qualifiée par un humain (liste
    ouverte) ;
  - exigence : `installation_demontable` (OUI / NON / UNKNOWN).
- **Paramètres** : aucun.
- **Inconnues** : ce que couvre « … ».
- **Atomicité** : une règle.
- **Tests prévus** : applicabilité inconnue → NOT_EVALUABLE ; ABSENT → NOT_APPLICABLE ; démontable inconnu →
  NOT_EVALUABLE ; NON → NOT_SATISFIED.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0111 — Efforts pour l'équilibre forêt-gibier

- **Texte source** (p. 52, § 3.3) : « Le Conseil de Centre sera particulièrement attentif aux efforts réalisés par les
  propriétaires forestiers privés pour la recherche de l'équilibre forêt-gibier (hors contexte ACCA). Cette même
  attention sera portée dans les zones où le sylvo-pastoralisme est pratiqué. »
- **Statut normatif** : **déclencheur de revue humaine**, pas une obligation binaire.
- **Effet** : `attention_conseil`.
- **Évaluation** : `human`.
- **Variables** : `situation_cynegetique_parcelle` (T1, à réutiliser sans la réémettre) pour « hors contexte ACCA » ;
  `sylvopastoralisme_pratique` (PRESENT / ABSENT / UNKNOWN).
- **Paramètres** : aucun.
- **Inconnues** : la mesure des « efforts » (aucun critère).
- **Atomicité** (décision 0.4) : **une seule règle R0111**, applicabilité en **OU** à deux branches (« hors contexte
  ACCA » ; « sylvo-pastoralisme pratiqué »), même mécanisme d'attention. Aucun nouvel identifiant.
- **Logique à trois valeurs du OU** (noyau existant) :
  - une branche vraie → applicable ;
  - les deux branches fausses → NOT_APPLICABLE ;
  - sinon (au moins une inconnue et aucune vraie) → NOT_EVALUABLE.
- **Tests prévus** :
  - la règle ne produit jamais SATISFIED ou NOT_SATISFIED de façon automatique ;
  - chacune des deux branches seule déclenche le signal de revue avec `attention_conseil` ;
  - deux branches fausses → NOT_APPLICABLE ;
  - une branche inconnue sans branche vraie → NOT_EVALUABLE.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0112 — Enclos d'élevage hors document de gestion

- **Texte source** (p. 52, § 3.3) : « Les enclos d'élevage n'ont pas vocation à être intégrés dans un document de
  gestion. »
- **Statut normatif** : interdiction objective (éligibilité), placée dans un encadré « Limites ». La tournure « n'ont
  pas vocation » est souple, mais l'emplacement en fait une limite (p. 44).
- **Effet** : `avis_defavorable_instructeur`, **conservé** (décision 0.3). « N'ont pas vocation à être intégrés »
  n'est pas durci en exclusion automatique.
- **Évaluation** : `partial`.
- **Variables** : `surface_enclos_elevage_dans_dgd` (PRESENT / ABSENT / UNKNOWN).
- **Paramètres** : aucun.
- **Inconnues** : la définition de l'enclos d'élevage, distinct de l'enclos de chasse (R0113).
- **Atomicité** : une règle. **Ne jamais confondre** avec R0113.
- **Tests prévus** : inconnu → NOT_EVALUABLE ; ABSENT → SATISFIED ; PRESENT → NOT_SATISFIED ; un enclos de chasse ne
  déclenche pas R0112.
- **Qualification humaine** : oui (nature de l'enclos).
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0113 — Parcs et enclos de chasse : analyse approfondie

- **Texte source** (p. 52) : « Les parcs et enclos de chasse quant à eux feront l'objet d'une analyse approfondie. »
- **Statut normatif** : **déclencheur de revue humaine**.
- **Effet** : `attention_conseil`.
- **Évaluation** : `human`.
- **Variables** : `parc_enclos_chasse` (PRESENT / ABSENT / UNKNOWN).
- **Paramètres** : aucun.
- **Inconnues** : le contenu de l'« analyse approfondie ».
- **Lien** : avec le refus d'agrément possible du § 3.3 (déjà en T1 : pression du gibier, présence d'enclos de chasse).
  Aucune relation exécutable nouvelle.
- **Tests prévus** : jamais de NOT_SATISFIED automatique ; PRESENT → signal de revue ; inconnu → NOT_EVALUABLE.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0114 — Capacité de régénération des peuplements âgés ou pauvres en réserves

- **Texte source** (p. 52) : « Dans les peuplements âgés ou pauvres en réserves, la capacité de régénération du
  peuplement et la quantité de semis viables et d'essences adaptées à la station seront particulièrement étudiées lors
  de l'instruction des documents de gestion durable. »
- **Statut normatif** : **déclencheur de revue humaine**.
- **Effet** : `attention_conseil`.
- **Évaluation** : `human`.
- **Variables** : `peuplement_age_ou_pauvre_en_reserves` (OUI / NON / UNKNOWN), qualifiée par un humain.
- **Paramètres** : aucun.
- **Inconnues** : les seuils de « âgé » et de « pauvre en réserves ».
  - Ne **pas** réutiliser la définition de « peuplement pauvre » de la p. 74 (G des tiges d'avenir ≤ 10 m²/ha), qui
    vise une autre notion.
  - Aucun lien avec AMB-06.
- **Tests prévus** : jamais de résultat binaire automatique ; inconnu → NOT_EVALUABLE.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0121 — Milieux naturels associés et patrimoine culturel

- **Texte source** (p. 57, § 4.3) : « Le Conseil de Centre sera particulièrement attentif à tout projet induisant la
  destruction ou la dégradation évidente des milieux naturels associés à la forêt (ripisylves, mares, éboulis, pelouses
  calcicoles) ou du patrimoine culturel (vernaculaire, archéologique, murets…). »
- **Statut normatif** : **déclencheur de revue humaine**.
- **Effet** : `attention_conseil`.
- **Évaluation** : `human`.
- **Variables** : `projet_degradation_evidente_milieux_associes` (OUI / NON / UNKNOWN).
- **Paramètres** : aucun ; les listes entre parenthèses sont des exemples ouverts (« … »).
- **Inconnues** : le sens d'« évidente ».
- **Atomicité** (décision 0.5) : la règle est transcrite **telle qu'écrite**, patrimoine culturel compris.
  - Elle recoupe R0131 (§ 5.3), mais les deux restent des règles sources distinctes.
  - **Aucune** relation `refines` ni autre relation documentaire : rien ne la source.
  - Un éventuel double signal sera traité plus tard à la restitution / dans l'interface.
- **Tests prévus** :
  - inconnu → NOT_EVALUABLE ;
  - un même fait de patrimoine culturel peut déclencher R0121 **et** R0131 au niveau du corpus (comportement attendu,
    non dédoublonné) ;
  - aucune relation entre R0121 et R0131 n'est créée.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0122 — Reboisement : essences en limite de station ou à problèmes sanitaires

- **Texte source** (p. 57) : « Pour les projets de reboisement, le Conseil de Centre sera particulièrement attentif aux
  essences en limite de station d'après les outils de diagnostic existants, ou présentant des problèmes sanitaires
  connus et identifiés. »
- **Statut normatif** : **déclencheur de revue humaine**.
- **Effet** : `attention_conseil`.
- **Évaluation** : `human`.
- **Variables** :
  - `projet_reboisement` (OUI / NON / UNKNOWN) ;
  - `essence_en_limite_de_station_diagnostiquee` (OUI / NON / UNKNOWN), avec la provenance du diagnostic ;
  - `essence_probleme_sanitaire_connu` (OUI / NON / UNKNOWN).
- **Paramètres** : aucun.
- **Inconnues** : l'outil de diagnostic (le SRGS cite Bioclimsol, Climessences, les catalogues de stations, sans en
  imposer un). Aucune liste d'essences « à problèmes » n'est inventée.
- **Tests prévus** : jamais de résultat binaire ; diagnostic absent → NOT_EVALUABLE, jamais NON.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0131 — Patrimoine culturel

- **Texte source** (p. 59, § 5.3) : « Le Conseil de Centre sera particulièrement attentif à tout projet pouvant
  induire la destruction ou la dégradation évidente du patrimoine culturel (vernaculaire ou archéologique). »
- **Statut normatif** : **déclencheur de revue humaine**.
- **Effet** : `attention_conseil`.
- **Évaluation** : `human`.
- **Variables** : `projet_degradation_evidente_patrimoine_culturel` (OUI / NON / UNKNOWN).
- **Paramètres** : aucun.
- **Inconnues** : la connaissance des vestiges (souvent externe : carte archéologique, information du Parc national,
  voir AMB-23).
- **Atomicité** : règle source distincte de R0121, sans relation (décision 0.5).
- **Tests prévus** : inconnu → NOT_EVALUABLE ; signal de revue indépendant de R0121.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

### R0142 — Projets à proximité des captages

- **Texte source** (p. 63, § 6.3) : « Les projets à proximité des captages d'eau seront également analysés selon le
  périmètre concerné (immédiat, rapproché, éloigné). »
- **Statut normatif** : **déclencheur de revue humaine**. Les prescriptions réelles viennent de l'acte de protection du
  captage (AMB-21).
- **Effet** : `attention_conseil`.
- **Évaluation** : `human`.
- **Variables** : `perimetre_captage` (immédiat / rapproché / éloigné / aucun / UNKNOWN). C'est une donnée de zonage :
  architecture AMB-19, jamais FALSE par défaut, géométrie officielle ou qualification manuelle.
- **Paramètres** : aucun.
- **Inconnues** : le sens de « à proximité » quand aucun périmètre n'est connu.
- **Atomicité** : une règle. **Aucun** contenu de l'arrêté de captage n'est inventé.
- **Tests prévus** : périmètre inconnu → NOT_EVALUABLE ; « aucun » → NOT_APPLICABLE ; immédiat, rapproché ou éloigné →
  signal de revue ; jamais de NOT_SATISFIED automatique.
- **Qualification humaine** : oui.
- **Si la donnée est inconnue** : NOT_EVALUABLE.

## 4. Synthèse

| Candidat | Classe | Effet | Évaluation | Paramètres | Point à décider avant la transcription |
| --- | --- | --- | --- | --- | --- |
| R0101 | obligation objective, toujours applicable | avis_defavorable_instructeur | human | 1 (catégoriel) | 6 citations, 1 règle (réglé) |
| R0103 | interdiction objective | **exclusion_document_gestion** (décidé) | partial | 1 (catégoriel) | frontière avec la fiche 8.1 |
| R0104 | interdiction objective | **exclusion_document_gestion** (décidé) | partial | 1 (catégoriel) | pas de fusion avec la fiche 5.5.2 ni avec R0358 |
| R0105 | obligation objective | avis_defavorable_instructeur | human | 2 (catégoriel) | liste ouverte |
| R0111 | déclencheur de revue | attention_conseil | human | 2 (catégoriel) | 1 règle, OU à 2 branches (réglé) |
| R0112 | interdiction objective | avis_defavorable_instructeur (conservé) | partial | 1 (catégoriel) | réglé |
| R0113 | déclencheur de revue | attention_conseil | human | 1 (catégoriel) | — |
| R0114 | déclencheur de revue | attention_conseil | human | 1 (catégoriel) | ne pas réutiliser « peuplement pauvre » |
| R0121 | déclencheur de revue | attention_conseil | human | 1 (catégoriel) | OU(milieux, patrimoine) ; distincte de R0131, sans relation (réglé) |
| R0122 | déclencheur de revue | attention_conseil | human | 3 (catégoriel) | provenance du diagnostic |
| R0131 | déclencheur de revue | attention_conseil | human | 1 (catégoriel) | distincte de R0121, sans relation (réglé) |
| R0142 | déclencheur de revue | attention_conseil | human | 1 (catégoriel) | donnée de zonage (AMB-19) |

**Aucun** candidat T2c n'est `auto`. Les trois candidats `partial` (R0103, R0104, R0112) ne deviennent évaluables
qu'après qualification d'une catégorie.

## 5. Conditions avant tout codage T2c (remplies ; codage réalisé, voir `5C_RAPPORT_T2C.md`)

1. Validation de ce plan par l'utilisateur.
2. ~~Effets de R0103, R0104 et R0112~~ : décidé (§ 0.3).
3. ~~Atomisation de R0111 ; relation entre R0121 et R0131~~ : décidé (§ 0.4, § 0.5).
4. ~~Vérification du vocabulaire `attention_conseil`~~ : faite, positive (§ 0.1).
5. Variables réutilisées (T1 / T2a / T2b) jamais réémises ; nouvelles variables listées dans le manifeste T2c au moment
   du codage.
6. T1, T2a et T2b restent identiques octet pour octet ; empreintes T1 et T2a figées et contrôlées.
