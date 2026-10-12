# Étape 5C — Plan du lot T2 (proposé, NON implémenté)

Date : 2026-10-04. Statut : **plan VALIDÉ SOUS RÉSERVE (décisions 123–126) ; T2a implémenté (`5C_RAPPORT_T2A.md`), T2b non commencé**. Le texte ci-dessous est le plan tel que soumis ; les décisions et leurs effets sont résumés en fin de document.

Statut d'origine : **plan soumis à validation**. Rien n'est codé : pas de manifeste T2, de migration, de cas
ni de modification d'outillage. 5D et 5E : NOT_STARTED.

Base de départ :

- T1 est validé sous Docker (décision 122).
- Les sources sont l'inventaire validé (`fr-bfc-srgs-2023.5c.json`, niveau candidat) et les fichiers verrouillés en
  5B. Aucune règle ne vient du PSG des Combes ni de l'annexe 2.

## 1. Objet de T2

T2 transcrit les **règles chiffrées des fiches d'itinéraires** du SRGS, c'est-à-dire les fourchettes de prélèvement et
de rotation et les « Règles à respecter » qui les accompagnent, quand elles remplissent deux conditions :

- aucun groupe d'essences n'est requis (aucun n'est résoluble aujourd'hui, cf. § 6) ;
- aucune ambiguïté ouverte ne porte sur la valeur ou sur la borne elle-même (AMB-06, AMB-10, AMB-11, AMB-12, AMB-13).

**Statut d'effet** (P-SRGS-050, p. 74). Les fourchettes de prélèvement et de rotation des fiches sont des limites :
leur dépassement donne `avis_defavorable_instructeur`. La même page précise qu'un avis défavorable reste possible
**même dans les fourchettes**. Pour T2, SATISFIED signifie donc seulement « dans la fourchette transcrite », jamais
« avis favorable ». Cette réserve sera écrite dans la note d'interprétation de chaque règle.

## 2. Règles proposées pour T2 : 21 règles

Tous les identifiants sont préfixés `FR-BFC.SRGS.2023.`. Page imprimée = page du fichier pour toutes ces fiches.

**Légende des colonnes**

- **Effet proposé** :
  - AVIS = `avis_defavorable_instructeur`, sourcé par P-SRGS-050 (p. 74) ;
  - ARG = `argumentaire_requis`, sourcé par l'énoncé de la règle ;
  - NULL = effet non établi par la source.
- **Δ** : divergence avec l'inventaire, à porter dans `transcription_decisions` (champ suivi, valeur de l'inventaire,
  valeur transcrite, justification).
- **AMB** : ambiguïtés rattachées (aucune ne bloque la valeur) ; « — » si aucune.

### Fiche 1.1 — futaie régulière par régénération naturelle

| ID | Titre | Passage | Page | Effet proposé | AMB | Δ |
| --- | --- | --- | --- | --- | --- | --- |
| R0301 | Travaux de reconstitution obligatoires dans un PSG | P-SRGS-060 | 76 | **NULL** | — | effet avis → NULL |
| R0304 | Coupe d'ensemencement : 25 à 50 % de V ou G de futaie | P-SRGS-063 | 76 | AVIS | AMB-29 (proposée, § 8) | — |
| R0306 | Coupe définitive : 2 à 6 ans | P-SRGS-065 | 76 | AVIS | — | — |
| R0307 | Bandes successives : 3 à 6 ans ; toute la surface régénérée en < 20 ans | P-SRGS-066 | 76 | AVIS (D3) | — | — |
| R0308 | Bandes alternes : 3 à 10 ans ; toute la surface régénérée en < 10 ans | P-SRGS-067 | 76 | AVIS (D3) | — | — |

Pour R0301 : précédent R0303 (T1) ; ce n'est ni une fourchette de prélèvement ni une fourchette de rotation.

### Fiche 1.2 — futaie régulière par reboisement

| ID | Titre | Passage | Page | Effet proposé | AMB | Δ |
| --- | --- | --- | --- | --- | --- | --- |
| R0310 | Densités de tiges d'avenir selon la densité initiale (> 400 → ≥ 300 ; 120–400 → ≥ 100 ; < 120 → ≥ 55 t/ha) | P-SRGS-069 | 77 | **NULL** | — | effet avis → NULL |

R0310 ne se transcrit qu'après vérification visuelle du tableau p. 77 (D6).

### Fiche 1.3 — conversion en futaie irrégulière

| ID | Titre | Passage | Page | Effet proposé | AMB | Δ |
| --- | --- | --- | --- | --- | --- | --- |
| R0316 | Rotation 5 à 12 ans ; prélèvement ≤ 25 % du volume | P-SRGS-073 | 78 | AVIS | — | — |
| R0318 | Visites diagnostic planifiées dans le programme des travaux (fiches 1.3 et 3.1) | P-SRGS-074 | 78 | **NULL** | — | effet avis → NULL |

### Fiche 2.1 — populiculture et fiche 2.4

| ID | Titre | Passage | Page | Effet proposé | AMB | Δ |
| --- | --- | --- | --- | --- | --- | --- |
| R0326 | Peupleraie : au moins 120 tiges/ha à 10 ans | P-SRGS-077 | 80 | **NULL** | AMB-12 (partie non transcrite) | effet avis → NULL |
| R0327 | Taillis après peupleraie : régression argumentée | P-SRGS-078 | 81 | ARG | — | — |

R0326 ne transcrit que la densité (D7).

### Fiche 3.1 — futaie irrégulière

| ID | Titre | Passage | Page | Effet proposé | AMB | Δ |
| --- | --- | --- | --- | --- | --- | --- |
| R0323 | Prélèvement dans le taillis ≤ 25 % en V ou G | P-SRGS-081 | 83 | AVIS | AMB-29 | — |

### Fiches 4.1 et 4.2 — conversion du mélange futaie-taillis

| ID | Titre | Passage | Page | Effet proposé | AMB | Δ |
| --- | --- | --- | --- | --- | --- | --- |
| R0342 | Préparation (4.1) : prélèvement < 25 % de V ou G, futaie et taillis ; rotation 6 à 15 ans | P-SRGS-084 | 86 | AVIS | AMB-29 | — |
| R0343 | Exception de R0342 : première intervention avec cloisonnements, taillis jusqu'à 50 % | P-SRGS-084 | 86 | **NULL** | — | effet renvoi → NULL (précédent R0117) |
| R0345 | Préparation (4.2) : futaie < 25 %, rotation 6 à 15 ans ; taillis 1re ≤ 50 %, suivantes < 25 % | P-SRGS-085 | 86 | AVIS | AMB-29 | — |

### Fiches 5.x — taillis

| ID | Titre | Passage | Page | Effet proposé | AMB | Δ |
| --- | --- | --- | --- | --- | --- | --- |
| R0353 | Conversion en futaie régulière (5.1) : < 30 % (< 50 % avec cloisonnements), rotation 4 à 15 ans | P-SRGS-090 | 89 | AVIS | AMB-29 | — |
| R0354 | Conversion en futaie irrégulière (5.3) : 1re ≤ 50 %, suivantes < 25 %, rotation 4 à 15 ans | P-SRGS-092 | 90 | AVIS | AMB-29 | — |
| R0355 | Taillis fureté (5.5.1) : < 50 %, rotation 20 à 50 ans | P-SRGS-093 | 91 | AVIS | AMB-29 | — |
| R0356 | Taillis simple (5.5.2) : rotation 20 à 50 ans | P-SRGS-095 | 92 | AVIS | AMB-24 (note D8) | — |
| R0357 | Exception de R0356 : plantation destinée au taillis, 1re coupe dès 6 ans | P-SRGS-095 | 92 | **NULL** | — | effet renvoi → NULL |

### Fiches 6.x — peuplements clairs

| ID | Titre | Passage | Page | Effet proposé | AMB | Δ |
| --- | --- | --- | --- | --- | --- | --- |
| R0359 | Conversion en futaie régulière (6.2) : < 20 % (< 30 % avec cloisonnements), rotation 4 à 15 ans | P-SRGS-096 | 94 | AVIS | AMB-29 | — |
| R0360 | Taillis (6.5) : rotation 20 à 50 ans | P-SRGS-097 | 95 | AVIS | — | — |

### Bilan

| | Nombre |
| --- | --- |
| Règles | 21 : 19 de base + 2 exceptions (R0343 → R0342, R0357 → R0356) |
| Effet AVIS | 14 |
| Effet ARG | 1 |
| Effet NULL | 6 |
| Évaluation | toutes **partielles** : chaque règle lit une donnée qualifiée par un humain (type de coupe, taux prévu, fiche retenue) |
| Divergences tracées attendues | 6 (effets), plus celles qu'imposeront les décisions D1 à D8 |
| Paramètres | environ 80 : 38 valeurs de l'inventaire donnant 52 bornes une fois les fourchettes éclatées en `_min` / `_max` comme en T1, plus environ 30 paramètres catégoriels (fiche, type de coupe, variantes) cités tels qu'écrits, propres à chaque version |
| Citations nouvelles | environ 20 : énoncés, P-SRGS-050 pour l'effet, titres des fiches |
| Groupes d'essences | aucun |

## 3. Dépendances techniques (aucune migration)

T2 ne demande **aucune évolution de schéma**. Les fourchettes s'écrivent avec les outils déjà en place :

| Besoin | Réponse avec l'existant |
| --- | --- |
| Fourchette inclusive (« 3 à 6 ans ») | `between` (inclusif) sur deux paramètres `_min` / `_max`, comme R0152 en T1 |
| Borne stricte (« < 25 % », « moins de 25 % ») | `cmp '<'` sur un paramètre `max_inclusive = false` |
| Borne large (« jusqu'à 50 % », « maximal de 25 % ») | `cmp '<='` |
| Variante interne (« < 50 % avec cloisonnements », « 1re / suivantes ») | une branche `or` par variante, chacune gardée par une variable catégorielle (`cloisonnements`, `rang_intervention`) et un paramètre tel qu'écrit |
| Applicabilité par fiche et type de coupe | `in` sur `fiche_itineraire_retenue` (variable T1 réutilisée **sans nouvelle version**) et sur une nouvelle `type_coupe_programmee`, paramètres cités sur la page |
| Exigence documentaire (planifiée, argumentée) | variable catégorielle + paramètre tel qu'écrit (motif R0154 de T1), sans booléen |
| Unités | `pct`, `year`, `stems_ha` : présentes dans `@foret/units` |

**Variables nouvelles**

- Toutes sont `manual_input` ; il y en a environ 15.
- Prélèvement :
  - taux prévu de la futaie, du taillis, du total futaie + taillis ;
  - taux en volume seul (R0316) ;
  - base V ou G (D1).
- Coupes et rotations :
  - rotation prévue ;
  - durée de régénération de toute la surface ;
  - type de coupe programmée ;
  - rang de l'intervention ;
  - cloisonnements.
- Densités :
  - densité initiale de plantation ;
  - densité de peupleraie à 10 ans.
- Exigences documentaires :
  - travaux de reconstitution ;
  - visites diagnostic ;
  - argumentaire de régression ;
  - destination de la plantation.
- Âge de première coupe d'une plantation.
- Variables T1 réutilisées : `fiche_itineraire_retenue` et `traitement_prevu`, sans changement, référencées par leur
  UUID T1.

**Outillage à généraliser (lot T2 = deuxième manifeste)**

| Outil | Changement |
| --- | --- |
| `rules_5c.py` | Accepter plusieurs manifestes ordonnés (T1 puis T2). Un objet référencé d'un lot antérieur (variable, citation) est **résolu**, jamais réémis. Les espaces UUIDv5 `t1-*` restent inchangés ; T2 utilise `t2-*`. |
| `check_5c.py` | Paramétré par lot. Contrôles T1 maintenus tels quels, plus des contrôles T2 et des contrôles croisés (§ 7). |
| `semantic_5c.ts` | Plusieurs manifestes et fichiers de cas ; seules les relations `exception_of` sont exécutables, y compris entre lots. |
| `inventory_5c.py render` | Lit déjà tous les manifestes du lot ; la colonne Statut affichera « transcrit T2 ». |
| `run-5c` | Charge T1 puis T2, chacun deux fois. Il produit les résultats par lot dans `docs/step-5/results/5c/`. |

## 4. Opérateur booléen `is_true` (proposé pour R0115)

**Pas nécessaire pour T2.**

- Toutes les exigences documentaires de T2 se transcrivent avec une catégorie telle qu'écrite (motif R0154).
- Il ne débloquerait pas R0115 à lui seul. Son contenu cite l'article R. 312-4 du Code forestier, absent du corpus
  verrouillé (AMB-26). R0115 reste donc reportée.

**S'il devient nécessaire** (lot ultérieur, après décision) :

1. **Une seule migration de grammaire** (`0020_corpus_condition_boolean`), regroupant tout besoin de grammaire validé
   à ce moment-là, et pas une migration par règle.
2. **Syntaxe** : prédicat `{ "is_true": { "var": "<code>" } }`.
   - Il n'est admis que sur une variable `boolean` : variable `category` ou `quantity` → `TYPE_MISMATCH` ; paramètre,
     `fn` ou littéral refusés.
   - Il ne crée aucun littéral : la règle « aucune valeur dans une condition » reste intacte.
3. **Sémantique trivalente** : vrai → TRUE ; faux → FALSE ; inconnu → UNKNOWN, jamais FALSE.
   - `{not:{is_true}}` couvre le cas « faux ».
   - L'interpréteur reçoit une liaison `{ known: true, bool: boolean }`.
4. **Mêmes changements dans trois endroits** :
   - `corpus.validate_condition` (SQL, `CREATE OR REPLACE` dans 0020 ; 0016 n'est pas modifiée) ;
   - `validateCondition` et `PREDICATES` (TypeScript) ;
   - `interpret.ts`.
   Un test croisé vérifie que SQL et TS acceptent et refusent les mêmes conditions.
5. **Sans effet sur l'existant** :
   - le contenu haché est la condition canonique telle quelle, et aucune condition existante ne contient `is_true` ;
   - les empreintes 5A (`cde07f97…`), les vecteurs v2 et les 9 empreintes T1 restent identiques. Des tests le
     vérifient, et les tests 5A de refus d'opérateur inconnu restent PASS pour tout autre opérateur.

## 5. Règles volontairement reportées

| Règles | Motif du report |
| --- | --- |
| R0317 (conversion), R0322 (futaie irrégulière) | Même rédaction : « rotation réduite ou allongée justifiée ». À traiter ensemble (D4). R0322 dépend de R0321 (AMB-13). |
| R0305, R0348, R0351 | Valeurs indicatives (« généralement », « permettant de prélever ») : AMB-12 |
| R0315, R0320, R0321 | Capital objectif « résineux » / « résineux et mixtes » ; « en évitant de dépasser » : AMB-13 |
| R0302, R0311, R0312, R0313, R0347, R0370 | Groupes d'essences BLOCKED (AMB-10) |
| R0319, R0324, R0330, R0331, R0332 | Blocs « Travaux et coupes indispensables » non exécutables (AMB-11, décision T1) |
| R0156–R0158, R0202–R0204, R0328 | Seuils de capital à bases divergentes (AMB-06) : lot T3 |
| R0206, R0207, R0208 | Matrice des possibilités (AMB-09) : lot T5 |
| R0209, R0210 | Diamètres minimaux : 16 groupes, dont 8 BLOCKED, et AMB-14 : lot T5 |
| R0115 | AMB-26 (contenu du Code forestier hors corpus) ; booléen (§ 4) |
| R0155 | AMB-05 et phrase coupée |
| R0361, R0362 | AMB-27, AMB-01, AMB-19 |
| R0363–R0366, R0369, R0371, R0372 (fiches 7 à 9) | Pas des fourchettes : contrôle humain ou diamètres hors tableau. Lot séparé pour garder T2 homogène. |
| R0101–R0146, R0161, R0205, R0211 (partie générale) | Majoritairement humaines ou des renvois (AMB-21, AMB-23) : lot ultérieur à définir |
| Annexes vertes 3 à 7 | Lot T4 : AMB-15, AMB-18, AMB-19, AMB-22 |

## 6. Groupes d'essences à résoudre avant transcription (aucun pour T2)

| Groupes | Statut | Prérequis | Règles bloquées |
| --- | --- | --- | --- |
| 22 groupes BLOCKED : `annexe1_*`, `f11_essences_faible_densite`, `fiche12_*` (6), `fiche431_essences_nobles`, `fiche81_*` (3), `annexe7_indigenes`, `fig24_*` au rang du genre ou qualifiés (8) | BLOCKED | Nomenclature officielle (M5) verrouillée en 5B, puis décision humaine sur les listes ouvertes (AMB-10) et le signe « (X) » (AMB-20) | R0102, R0302, R0311–R0313, R0347, R0370, R0209 |
| 8 groupes `fig24_*` candidats (listes fermées) | candidate | Rattachement à une nomenclature validée (M5) | R0209 (avec AMB-14) |

## 7. Tests envisagés pour T2

Données entièrement synthétiques : aucune entrée Combes, aucune valeur réelle de PSG.

### Cas sémantiques (`fr-bfc-srgs-2023.t2.cases.json`, environ 110)

Pour chaque règle de base :

| Cas | Résultat |
| --- | --- |
| autre fiche ou autre type de coupe | NOT_APPLICABLE |
| fiche ou type inconnu | NOT_EVALUABLE |
| valeur dans la fourchette | SATISFIED |
| valeur hors fourchette | NOT_SATISFIED avec l'effet (AVIS, ARG ou EFFECT_NOT_ESTABLISHED) |
| valeur inconnue | NOT_EVALUABLE |

**Bornes, chacune testée selon la transcription** :

- 24,99 / 25 / 25,01 pour « < 25 % » (25 → NOT_SATISFIED) et pour « ≤ 25 % » (25 → SATISFIED) ;
- 3 / 6 ans inclusifs pour « 3 à 6 ans » ;
- 120 / 400 tiges/ha pour les classes de R0310.

**Variantes** :

- avec ou sans cloisonnements ;
- 1re intervention ou suivantes ;
- variante inconnue → NOT_EVALUABLE.

**Exceptions R0343 et R0357** :

| Exception | Résultat |
| --- | --- |
| vraie | EXCEPTION_APPLIES |
| fausse | la règle garde NOT_SATISFIED |
| inconnue | NOT_EVALUABLE / EXCEPTION_UNKNOWN |
| règle de base satisfaite | l'exception n'est pas examinée |

**Non-régression T1** : les 47 cas T1 sont rejoués à l'identique avec T2 chargé.

### Auto-contrôle du manifeste (`rules_5c.py selftest`, environ 8 nouveaux cas)

Chaque cas doit être refusé pour son motif :

- borne stricte transcrite en large ;
- `_min` / `_max` différents du `value_as_written` ;
- paramètre de fiche absent de la page ;
- effet AVIS sans citation P-SRGS-050 ;
- divergence d'effet non justifiée ;
- variable T1 réémise avec une nouvelle définition ;
- objet T2 dans un espace UUID `t1-*` ;
- exception plus large que sa règle (territoire ou période).

### Contrôles base (`check_5c.py`, environ 8 nouveaux)

- Empreintes des 9 versions T1 = **fichier figé** `fr-bfc-srgs-2023.t1.hashes.json`, avant et après le chargement de
  T2.
- UUID T1 inchangés, aucune ligne T1 modifiée.
- Le `t1-load.sql` régénéré par l'outillage généralisé est octet pour octet identique.
- Comptes T2 et idempotence T2.
- Citations = 5B + T1 + T2, rien d'autre.
- Variables partagées : une seule version.
- Relations `exception_of` = 1 (T1) + 2 (T2).
- Aucun objet T2 hors DRAFT / candidate.
- Données Combes et 5B inchangées (C22, C23 étendus).

### Base SQL

Aucun nouveau test sans migration ; les 452 tests locaux et les 502 Docker sont rejoués. Si `is_true` est un jour
ajouté, il aura sa série de tests dédiée (§ 4).

## 8. Décisions humaines demandées avant de coder

| N° | Question | Proposition |
| --- | --- | --- |
| D1 | « V ou G » : le taux s'applique-t-il à la base choisie par le document, ou aux deux s'il donne les deux ? | Ajouter à l'inventaire une fiche **AMB-29 « base V ou G »**. C'est une modification explicite, tracée et soumise à validation : identifiants inchangés, I70 intact. Variable « base retenue », inconnue → NOT_EVALUABLE ; aucune base choisie par l'outil. |
| D2 | Effet des « Règles à respecter » qui ne sont pas des fourchettes (R0301, R0310, R0318, R0326) | NULL / EFFECT_NOT_ESTABLISHED, comme R0303 |
| D3 | Durée de régénération de toute la surface (R0307, R0308) : limite de rotation au sens de la p. 74 ? | AVIS (ligne du tableau des coupes de régénération), justifiée dans la note. Alternative : effet NULL pour toute la règle. |
| D4 | R0317 et R0322 : exception de la fourchette ou procédure d'argumentaire (comme R0154) ? | Les reporter ensemble ; trancher en T3 avec AMB-13 |
| D5 | R0343 et R0357 : vraies exceptions (`exception_of`) à condition objective ? | Oui. Effet NULL (renvoi → NULL, précédent R0117). |
| D6 | R0310 : stade de mesure des tiges d'avenir | Lecture visuelle du tableau p. 77 avant transcription. Si le stade n'est pas lisible : report. |
| D7 | R0326 : « cultivars autorisés » et « 156 à 240 tiges/ha généralement » | Transcrire la seule densité (120 t/ha à 10 ans) ; le reste en note (aucune liste de cultivars au corpus ; AMB-12). |
| D8 | R0356 (taillis simple en coupe rase) face à R0151–R0153 | Aucune relation exécutable ; note croisée et AMB-24, sans arbitrage par l'outil |

## 9. Garanties de non-régression

- **Identifiants** :
  - les 21 identifiants T2 existent déjà dans `fr-bfc-srgs-2023.ids.json` (I70) ;
  - aucun identifiant n'est créé, renuméroté ou réutilisé ;
  - un découpage de règle demanderait un nouvel identifiant ajouté en fin de registre, jamais une renumérotation.
    Aucun n'est prévu.
- **UUID** : les espaces `t1-*` restent figés ; les objets T1 sont résolus, jamais réinsérés ni versionnés par T2.
- **Empreintes** :
  - rule-content-v1 et v2 sont inchangées ;
  - les empreintes T1 sont figées dans un fichier contrôlé par `run-5c` ;
  - aucune empreinte 5A ou 5B n'est touchée ;
  - aucune migration n'est prévue.
- **Inventaire** :
  - il n'est jamais modifié silencieusement ;
  - toute divergence passe par `transcription_decisions` ;
  - la seule modification proposée (AMB-29, D1) est soumise à validation.
- **Données Combes** : jamais lues comme entrée de règle. Seuls les contrôles d'empreinte C22 et C25 les touchent.
- **Statuts** : DRAFT / candidate seulement ; aucune ACTIVE ; aucune vérification ni validation simulée.

## 10. Proposition de volume

21 règles, environ 80 paramètres, environ 20 citations et 15 variables nouvelles, zéro migration.

C'est un peu plus du double de T1. Ce volume reste maîtrisable, car toutes les règles suivent le même schéma
(fiche → type de coupe → fourchette) et ne demandent aucun nouvel opérateur. Si tu préfères un pas plus court : T2a
avec les fiches 1.x à 3.x (11 règles), puis T2b avec les fiches 4.x à 6.x (10 règles).

## 11. Décisions de l'utilisateur et application (2026-10-04)

| N° | Décision | Application |
| --- | --- | --- |
| Volume | T2a (fiches 1.x à 3.x) d'abord, T2b après validation | T2a implémenté : 12 règles |
| D1 | AMB-29 ajoutée explicitement à l'inventaire ; base V \| G manuelle, inconnue → NOT_EVALUABLE ; aucune conversion | fait (révision tracée) |
| D2 | R0301, R0310, R0318, R0326 : effet NULL | fait |
| D3 | refus d'une règle mêlant rotation et durée de régénération sous un même effet | R0307 / R0308 = rotation seule (AVIS) ; **R0373 / R0374** = durée (NULL), nouveaux identifiants figés |
| D4 | R0317 / R0322 reportées ensemble | fait |
| D5 | R0357 vraie exception de la rotation de R0356 ; R0343 ne doit pas lever une R0342 composite | T2b : atomisation de R0342 proposée (R0375 taillis, R0376 rotation), **non attribuée** |
| D6 | lecture visuelle obligatoire p. 77 | faite, archivée ; stade démontré → R0310 transcrite |
| D7 | R0326 : densité seule | fait |
| D8 | pas de relation exécutable R0356 ↔ R0151–R0153 | à appliquer en T2b |

**Écart par rapport au plan T2a** : R0327 n'est pas transcrite. Son énoncé est dans un encadré « NB2 » hors du bloc
« Règles à respecter » (lecture visuelle p. 81), et la garde AMB-01 la refuse. Une décision humaine est demandée.

## 12. Micro-révision avant Docker T2a (décision 129)

- **R0301** couvre déjà la fiche 5.5.2 (consolidation d'une même obligation). T2b ne doit **pas** créer une seconde
  règle identique pour la fiche 5.5.2.
- **R0342 / R0343** :
  - AMB-30 est ouverte et rattachée aux deux règles ;
  - la lecture visuelle de la p. 86 est archivée et ne lève pas l'ambiguïté ;
  - R0375 et R0376 ne sont **pas** attribués ; l'hypothèse « 25 % par compartiment » n'est pas validée.
- **R0327** est rattachée à AMB-01 et reste non transcrite.

## 13. Correction finale (décision 130)

- **R0317 / R0322** relèvent désormais d'**AMB-31** (« Nature de la dérogation de rotation justifiée » : vraie exception
  ou procédure argumentée), et non plus d'AMB-13.
- Aucune relation `exception_of` exécutable n'est créée tant qu'AMB-31 n'est pas tranchée.
- AMB-13 retrouve ses passages historiques.
