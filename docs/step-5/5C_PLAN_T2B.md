# Étape 5C — Plan du lot T2b (fiches 4.x à 6.x) — PROPOSÉ, NON CODÉ

Date : 2026-10-04. Statut : **plan VALIDÉ sous les décisions DB-1 à DB-7 (décisions 132–134) ; T2b implémenté en local (`5C_RAPPORT_T2B.md`)**. Texte d'origine ci-dessous ; corrections de l'utilisateur au § 15.

Statut d'origine : **plan soumis à validation**. Rien n'est codé : aucun manifeste T2b, aucun identifiant
attribué, aucune règle modifiée, aucune migration. 5D et 5E : NOT_STARTED.

**Base de départ** :

- T1 et T2a sont validés pour le périmètre technique testé sous Docker (décisions 122 et 131) ; cette validation
  n'est pas juridique ;
- inventaire : 836 contrôles PASS, 31 ambiguïtés ;
- sources : fichiers verrouillés en 5B.

Lectures faites pour ce plan :

- texte extrait (`pdftotext`) des pages 86, 89, 90, 91, 92, 94 et 95 ;
- rendu visuel des pages 86 (archivé en T2a : `evidence/visual-checks/srgs-p86-*.png`) et 92 (examiné, à archiver à la
  transcription).

## 1. Périmètre exact

| Fiche | Page | Candidats de l'inventaire |
| --- | --- | --- |
| 4.1 MFT, conversion en futaie régulière | 86 | R0342, R0343 |
| 4.2 MFT, conversion en futaie irrégulière | 86 | R0345 |
| 5.1 TAS/TAF, conversion en futaie régulière | 89 | R0353 |
| 5.3 TAS/TAF, conversion en futaie irrégulière | 90 | R0354 |
| 5.5.1 taillis fureté | 91 | R0355 |
| 5.5.2 taillis simple | 92 | R0356, R0357 |
| 6.2 ACC, conversion en futaie régulière (claire) | 94 | R0359 |
| 6.5 ACC, traitement en taillis | 95 | R0360 |

**Hors T2b, déjà couvert ou exclu** :

- **R0301** (T2a) couvre déjà la phrase « Renouvellement : dans un PSG les travaux de reconstitution sont obligatoires »
  de la fiche 5.5.2. **Aucun doublon** ne sera créé.
- **R0358** (T1, TCR exclus, fiche 5.5.2) est inchangée.
- **R0347, R0348, R0351** (fiches 4.3.x : groupes BLOCKED, AMB-10 et AMB-12) restent reportées (§ 12).

## 2. Analyse de la fiche 4.1 (p. 86) — R0342 / R0343 / AMB-30

**Texte** (bloc « RÈGLES À RESPECTER », en prose, lecture visuelle archivée) :

> « ► Coupe de préparation à la conversion : prélèvement < 25 % de V ou G de la futaie et du taillis.
> Pour la première intervention avec cloisonnement, prélèvement dans le taillis jusqu'à 50 % de V ou G.
> Rotations : 6 à 15 ans. Le couple prélèvement - rotation doit permettre d'augmenter progressivement le capital de la
> futaie. »

**Ce que le texte permet d'affirmer, quelle que soit la lecture** :

- le seuil (25 %), sa nature (strict, « < »), et la base de mesure V ou G, déclarée par le gestionnaire (AMB-29) ;
- la catégorie de coupe visée (« coupe de préparation à la conversion ») ;
- une rotation de 6 à 15 ans, phrase autonome ;
- pour la première intervention avec cloisonnement, un plafond **propre au taillis** (« dans le taillis ») de 50 %.

**Ce que le texte ne dit pas** : à quoi s'applique « de la futaie et du taillis ». La phrase n'emploie ni « chacun » ni
« total », et aucun tableau ne sépare les compartiments.

### Lecture 1 — plafond de 25 % pour la futaie ET 25 % pour le taillis, séparément

- **Texte** : grammaticalement admissible (« prélèvement < 25 % de V ou G de la futaie et [de V ou G] du taillis »).
- **Fiche 4.2 (même page)** : elle structure les mêmes peuplements MFT en deux puces, « futaie : prélèvement < 25 % » et
  « taillis : … les suivantes moins de 25 % ». Une parallèle exacte avec la lecture 1. C'est un indice fort, mais il
  vient d'une autre fiche, au traitement différent.
- **R0343** : sa phrase porte sur un compartiment (« dans le taillis »). Elle relève un plafond **propre au taillis** de
  25 % à 50 %, ce qui suppose que le taillis a un plafond propre. C'est cohérent, mais ce n'est pas une preuve : le
  texte de R0343 n'existe pas pour définir R0342.
- **Atomicité** :
  - trois contraintes indépendantes : prélèvement futaie < 25 %, prélèvement taillis < 25 %, rotation 6 à 15 ans ;
  - R0343 ne viserait que le prélèvement du taillis ;
  - une exception propre exige donc une règle « prélèvement du taillis » isolée.
- **Découpage nécessaire** : 3 règles atomiques. R0342 en garde une, et **2 nouveaux identifiants** seraient requis.

### Lecture 2 — plafond de 25 % sur le prélèvement global (futaie + taillis)

- **Texte** : également admissible (« de la futaie et du taillis » = le peuplement entier, composé des deux).
- **Fiches 5.1 et 6.2** : elles disent explicitement « de V ou G **total** » quand elles visent le peuplement entier. La
  fiche 4.1 ne le dit pas. C'est un indice **contre** la lecture 2, mais faible : il vient d'autres fiches.
- **R0343** : sous cette lecture, R0343 donne un plafond au **taillis seul** (50 % de son V ou G), alors que la règle de
  base est **globale**. Le texte ne dit pas comment les deux se combinent :
  - le plafond global est-il levé ?
  - la part du taillis sort-elle du calcul global ?
  - le global de 25 % continue-t-il de s'appliquer ?

  R0343 **n'est alors pas une exception représentable** sans inventer cette combinaison.
- **Atomicité** : deux contraintes (prélèvement global < 25 %, rotation). R0343 deviendrait une règle autonome à forme
  indéterminée.

### Lecture 3 — autres lectures soutenables

- **3a. « Plafond global, levé à la première intervention avec cloisonnement »** :
  - R0343 neutraliserait tout le plafond global pendant la première intervention et le remplacerait par une limite sur
    le taillis seul ;
  - c'est une exception qui neutralise une contrainte que son texte ne vise pas (le prélèvement de la futaie) :
    contraire à ton principe d'atomicité. **Écartée comme base de transcription**, même si elle est grammaticalement
    possible.
- **3b. « 25 % du V ou G du peuplement total, avec une limite par compartiment implicite »** : elle mélange les
  lectures 1 et 2. Aucun appui textuel.

### Conclusion sur AMB-30

Le corpus ne permet **pas** de trancher :

- la mise en page de la fiche 4.1 est neutre ;
- les indices (fiche 4.2, R0343, « total » des fiches 5.1 et 6.2) vont plutôt dans le sens de la lecture 1, mais
  viennent d'autres fiches ou de la règle d'exception elle-même.

AMB-30 reste **OPEN**, et je ne tranche pas.

**Options pour T2b** (décision DB-1) :

| Option | Contenu | Identifiants | Recommandation |
| --- | --- | --- | --- |
| **A** | R0342 et R0343 **entièrement reportées** jusqu'à la décision sur AMB-30 | aucun | **recommandée** : aucune identité de règle ne dépend d'une lecture non tranchée |
| B | **Transcription partielle** : R0342 réduite à la rotation 6 à 15 ans (indépendante d'AMB-30 dans toutes les lectures, effet p. 74) ; prélèvement et R0343 reportés | 1 nouvel identifiant pour le candidat « prélèvement fiche 4.1 », non transcrit ; sous la lecture 1, un second plus tard | possible, mais crée un identifiant dont la forme finale (1 ou 2 règles) dépend d'AMB-30 |

Avec A ou B, **R0343 n'est jamais reliée à une R0342 composite** ni à un prélèvement global.

## 3. Analyse des autres candidats

Conventions :

- **AVIS** = `avis_defavorable_instructeur`, sourcé par P-SRGS-050 (p. 74 : fourchettes de taux de prélèvement et
  rotations de coupes des itinéraires).
- Effet NULL = effet non établi.
- **Base V ou G** (AMB-29, logique T2a inchangée) :
  - choix manuel `base_calcul_prelevement` ;
  - taux V et taux G en variables séparées ;
  - aucune conversion ;
  - base inconnue → NOT_EVALUABLE.

### R0345 — fiche 4.2, p. 86 (P-SRGS-085)

- **Texte** : « ► Coupes d'amélioration (préparation de conversion) : | futaie : prélèvement < 25 % de V ou G ;
  rotations : 6 à 15 ans. | taillis : furetage, avec 1ère intervention pouvant prélever jusqu'à 50 % de V ou G, les
  suivantes moins de 25 % ».
- **Obligations atomiques** :
  - (a) futaie : prélèvement < 25 % ;
  - (b) rotation 6 à 15 ans (écrite dans la puce « futaie ») ;
  - (c) taillis, 1re intervention ≤ 50 % ;
  - (d) taillis, interventions suivantes < 25 %.
  - (c) et (d) sont deux branches exclusives d'une même contrainte, choisies par le rang de l'intervention.
- **Découpage d'identifiants nécessaire ? Non.**
  - Les quatre contraintes ont le **même effet sourcé** (p. 74 : prélèvements et rotations).
  - Aucune exception ne vise une partie (la 1re intervention du taillis est une **branche du texte même**, pas une
    exception d'une autre règle).
  - Aucune partie n'est bloquée par une ambiguïté propre.
  - Une seule règle, conjonction de (a), (b) et d'une branche selon le rang. C'est le même traitement que R0316 en T2a.
- **Applicabilité** : fiche « 4.2 » ET type de coupe « Coupes d'amélioration » ET base ∈ {V, G}.
- **Point à décider (DB-6)** : la rotation est écrite dans la puce « futaie ». Elle est transcrite comme rotation des
  coupes d'amélioration, ce qui doit être noté.
- **Variables** :
  - réutilisées : `fiche_itineraire_retenue` (T1) ; `base_calcul_prelevement`, `taux_prelevement_futaie_v/g`,
    `taux_prelevement_taillis_v/g`, `rotation_coupe_prevue` (T2a) ;
  - nouvelles : `type_coupe_programmee` (catégorie, termes des fiches), `rang_intervention` (catégorie : « 1ère
    intervention » / « suivantes »).
- **Paramètres** (tels qu'écrits) :
  - `srgs_fiche_42` « 4.2 » ;
  - type « Coupes d'amélioration » ;
  - V et G ;
  - `f42_futaie_prelevement_max` « < 25 % » (strict) ;
  - `f42_rotation_min` / `_max` « 6 à 15 ans » ;
  - `f42_taillis_premiere_max` « jusqu'à 50 % » (large) ;
  - `f42_taillis_suivantes_max` « moins de 25 % » (strict) ;
  - rangs « 1ère intervention » et « suivantes ».
- **Ambiguïtés** : AMB-29.
- **Effet** : AVIS.
- **Décision** : **transcrire**.

### R0353 — fiche 5.1, p. 89 (P-SRGS-090)

- **Texte** : « Coupe de détourage, balivage et d'amélioration : prélèvement < 30 % de V ou G total (< 50 % avec
  cloisonnements). Rotations : 4 à 15 ans. Le couple prélèvement - rotation doit permettre d'augmenter progressivement
  le capital de la futaie. »
- **Obligations atomiques** :
  - (a) prélèvement total < 30 % ;
  - (a') variante « avec cloisonnements » : < 50 % ;
  - (b) rotation 4 à 15 ans ;
  - (c) « le couple … doit permettre d'augmenter progressivement le capital » : **non inventorié comme candidat**, et
    qualitatif (§ 12, DB-5).
- **« avec cloisonnements » : branche ou exception ?**
  - C'est une **borne alternative** dans la même parenthèse, sur la même contrainte : une branche interne, pas une
    `exception_of`.
  - Mais le sens est **ambigu** : coupe qui *ouvre* des cloisonnements, ou peuplement déjà cloisonné ? À comparer
    avec la fiche 5.3, « 1ère intervention (dont cloisonnements) », et la fiche 4.1, « première intervention avec
    cloisonnement ».
  - Proposition : **nouvelle fiche AMB-32** (non créée). Variable manuelle qualifiée par un humain avec le terme de la
    source (« avec cloisonnements »), inconnue → NOT_EVALUABLE.
- **Découpage nécessaire ? Non** : même effet sourcé, pas d'exception externe.
- **Variables** : réutilisées ; nouvelles `taux_prelevement_total_v/g` (« de V ou G total »),
  `coupe_avec_cloisonnements` (catégorie), `type_coupe_programmee`.
- **Paramètres** :
  - `srgs_fiche_51` « 5.1 » ;
  - type « Coupe de détourage, balivage et d'amélioration » ;
  - V et G ;
  - `f51_prelevement_max` « < 30 % » (strict) ;
  - `f51_prelevement_max_cloisonnement` « < 50 % » (strict) ;
  - « avec cloisonnements » ;
  - `f51_rotation_min` / `_max` « 4 à 15 ans ».
- **Ambiguïtés** : AMB-29, AMB-32 (proposée).
- **Effet** : AVIS.
- **Décision** : **transcrire si DB-2 l'accepte** (AMB-32 ouverte et rattachée) ; sinon reporter.

### R0354 — fiche 5.3, p. 90 (P-SRGS-092)

- **Texte** : « Coupes d'amélioration : prélèvement avec 1ère intervention (dont cloisonnements) pouvant prélever
  jusqu'à 50 % de V ou G, les suivantes moins de 25 %. Rotation : 4 à 15 ans. »
- **Obligations atomiques** :
  - (a) 1re intervention ≤ 50 % ;
  - (b) suivantes < 25 % (branches exclusives selon le rang) ;
  - (c) rotation 4 à 15 ans.
  - « (dont cloisonnements) » précise que les 50 % **incluent** l'ouverture des cloisonnements : pas de variable
    supplémentaire.
- **« pouvant prélever jusqu'à »** : formulation permissive d'un plafond. La borne est large (50 % inclus). C'est un
  plafond, pas une valeur indicative : AMB-12 ne s'applique pas.
- **Découpage nécessaire ? Non.**
- **Base du taux** : non précisée (« de V ou G »). Lecture : le peuplement de taillis en conversion, d'où
  `taux_prelevement_total_v/g`, à noter.
- **Variables** : `rang_intervention`, `type_coupe_programmee` et réutilisées.
- **Paramètres** :
  - `srgs_fiche_53` « 5.3 » ;
  - type « Coupes d'amélioration » ;
  - `f53_premiere_max` « jusqu'à 50 % » (large) ;
  - `f53_suivantes_max` « moins de 25 % » (strict) ;
  - `f53_rotation_min` / `_max` « 4 à 15 ans » ;
  - rangs ;
  - V et G.
- **Ambiguïtés** : AMB-29.
- **Effet** : AVIS.
- **Décision** : **transcrire**.
- **Constat** : la fiche 5.3 répète l'exigence « visites diagnostic … planifiées dans le programme des travaux ». R0318
  (T2a, gelée) ne couvre que les fiches 1.3 et 3.1. Aucun doublon n'est proposé (DB-4).

### R0355 — fiche 5.5.1, p. 91 (P-SRGS-093)

- **Texte** : « Coupes : prélèvement < 50 % de V ou G. Rotation de 20 à 50 ans en fonction des enjeux, des stations et
  des essences. »
- **Obligations atomiques** :
  - (a) prélèvement < 50 % (taillis fureté : peuplement entier) ;
  - (b) rotation 20 à 50 ans.
  - « en fonction des enjeux… » module le choix **dans** la fourchette ; ce n'est pas une dérogation.
- **Découpage nécessaire ? Non.**
- **Variables** : `taux_prelevement_total_v/g` et réutilisées.
- **Paramètres** :
  - `srgs_fiche_551` « 5.5.1 » ;
  - `f551_prelevement_max` « < 50 % » (strict) ;
  - `f551_rotation_min` / `_max` « 20 à 50 ans » ;
  - V et G.
- **Ambiguïtés** : AMB-29.
- **Effet** : AVIS.
- **Décision** : **transcrire**.

### R0356 — fiche 5.5.2, p. 92 (P-SRGS-095)

- **Texte** : « ► Coupes : coupe rase dont la rotation de 20 à 50 ans selon la fertilité des sols. »
- **Obligation atomique** : rotation des coupes rases du taillis simple, de 20 à 50 ans. Une seule contrainte.
- **Variables** : `rotation_coupe_prevue` (T2a).
- **Paramètres** : `srgs_fiche_552` « 5.5.2 » ; `f552_rotation_min` / `_max` « 20 à 50 ans ».
- **Effet** : AVIS.
- **Ambiguïtés** : AMB-24, par note seulement (D8).
- **Relations** : **aucune relation exécutable** avec R0151–R0153. Les deux familles peuvent s'appliquer en même temps
  à une même coupe ; cela se vérifie par un cas sémantique.
- **Décision** : **transcrire**.

### R0357 — fiche 5.5.2, p. 92 (P-SRGS-095) — exception de R0356 ?

- **Texte**, lu sur le rendu visuel : dans le bloc « RÈGLES À RESPECTER », sous « ► Travaux », en **italique** :
  « Dans le cas d'une plantation destinée à être traitée en taillis et selon l'essence, possibilité d'avancer la
  première coupe à partir de 6 ans, afin d'obtenir des rejets de meilleure forme pour la génération suivante (puis
  rotation de coupe normale). »
- **Est-ce une vraie exception à la rotation de R0356 ?**
  - **Oui sur le fond.** Elle autorise, pour **la seule première coupe** d'une **plantation destinée au taillis**, un
    délai inférieur à la borne basse de R0356 (à partir de 6 ans au lieu de 20). Elle renvoie explicitement à la
    « rotation de coupe normale » pour la suite.
  - **Elle ne vise que la contrainte de rotation.** R0356 n'en a pas d'autre, donc `R0357 exception_of R0356` ne
    neutralise rien d'autre.
  - **Elle ne touche pas** :
    - R0358 (T1 : taillis à révolution < 15 ans exclus). La révolution déclarée reste la rotation normale. Cas prévu :
      première coupe à 6 ans avec révolution déclarée de 10 ans → R0358 reste NOT_SATISFIED / exclusion.
    - R0301 (reconstitution) ;
    - R0151–R0153 (coupe rase).
- **Trois réserves à trancher (DB-3)** :
  1. **Italique, sous « Travaux » et non sous « Coupes »** : la mise en forme peut signaler une remarque plutôt qu'une
     prescription. Le passage est dans le bloc « Règles à respecter », donc la garde AMB-01 ne le refuse pas, mais le
     statut d'une phrase en italique n'est défini nulle part.
  2. **« selon l'essence »** : aucune liste d'essences dans le corpus. Si la condition est omise, l'exception devient
     plus large que la source (toutes essences).
     - Proposition : nouvelle fiche **AMB-33** (non créée).
     - Variable manuelle de qualification humaine « avance admise selon l'essence » (terme de la source), inconnue →
       EXCEPTION_UNKNOWN.
     - Jamais de liste d'essences inventée.
  3. **« possibilité »** : c'est une permission. Elle se modélise par l'exception, sans effet propre : effet NULL, avec
     l'écart « renvoi → NULL » tracé (précédent R0117).
- **Condition proposée de l'exception** : `in(plantation_destinee_taillis, « plantation destinée à être traitée en
  taillis »)` ET `in(rang_coupe, « première coupe »)` ET `in(avance_admise_selon_essence, « selon l'essence »)` ET
  `rotation_coupe_prevue ≥ 6 ans` (« à partir de 6 ans », borne large).
- **Variables nouvelles** :
  - `plantation_destinee_taillis` ;
  - `rang_coupe_plantation` (« première coupe » / autre) ;
  - `avance_admise_selon_essence`.
  - Pour la première coupe, `rotation_coupe_prevue` est l'âge de la plantation à la coupe : à documenter dans sa
    définition T2a, sans la modifier.
  - Option : une variable dédiée `age_premiere_coupe_plantation`, plus explicite. Recommandée, car elle évite de
    changer le sens de la variable T2a.
- **Décision** : **transcrire comme `exception_of R0356` si DB-3 l'accepte** ; sinon reporter R0357. R0356 reste alors
  seule, et une première coupe à 6 ans donne NOT_SATISFIED, ce que la note signale.

### R0359 — fiche 6.2, p. 94 (P-SRGS-096)

- **Texte** : « Coupes de balivage / amélioration : prélèvement < 20 % de V ou G total (< 30 % avec cloisonnements).
  Rotations : 4 à 15 ans. »
- **Traitement** : identique à R0353.
  - Obligations : prélèvement total < 20 %, variante « avec cloisonnements » < 30 %, rotation 4 à 15 ans.
  - Ambiguïtés : AMB-29 et AMB-32 (proposée). Effet : AVIS.
  - La phrase « le couple prélèvement - rotation… » n'est pas un candidat (DB-5).
- **Décision** : transcrire si DB-2 l'accepte.

### R0360 — fiche 6.5, p. 95 (P-SRGS-097)

- **Texte** : « Coupes : rotation de 20 à 50 ans selon la fertilité des sols. Renouvellement et travaux : Voir Fiche
  5.5.1 ou Fiche 5.5.2 ».
- **Obligation atomique** : rotation 20 à 50 ans. Une seule contrainte.
- **Effet** : AVIS.
- **Renvoi** : il n'est **pas** transcrit. R0301 n'est pas étendue à la fiche 6.5 par renvoi : ce serait une
  interprétation.
- **Variables et paramètres** : `rotation_coupe_prevue` ; `srgs_fiche_65` « 6.5 » ; `f65_rotation_min` / `_max`
  « 20 à 50 ans ».
- **Décision** : **transcrire**.

## 4. Récapitulatif — règles proposées

| ID | Fiche | Contraintes (une règle) | Effet | Ambiguïtés | Relation | Proposition |
| --- | --- | --- | --- | --- | --- | --- |
| R0345 | 4.2 | futaie < 25 % ; rotation 6–15 ; taillis 1re ≤ 50 % / suivantes < 25 % | AVIS | AMB-29 | — | transcrire |
| R0353 | 5.1 | total < 30 % (< 50 % avec cloisonnements) ; rotation 4–15 | AVIS | AMB-29, AMB-32* | — | transcrire si DB-2 |
| R0354 | 5.3 | 1re ≤ 50 % / suivantes < 25 % ; rotation 4–15 | AVIS | AMB-29 | — | transcrire |
| R0355 | 5.5.1 | < 50 % ; rotation 20–50 | AVIS | AMB-29 | — | transcrire |
| R0356 | 5.5.2 | rotation 20–50 | AVIS | (AMB-24 en note) | — | transcrire |
| R0357 | 5.5.2 | première coupe d'une plantation pour taillis à partir de 6 ans | NULL | AMB-33* | `exception_of` R0356 | transcrire si DB-3 |
| R0359 | 6.2 | total < 20 % (< 30 % avec cloisonnements) ; rotation 4–15 | AVIS | AMB-29, AMB-32* | — | transcrire si DB-2 |
| R0360 | 6.5 | rotation 20–50 | AVIS | — | — | transcrire |
| R0342 | 4.1 | — | — | AMB-29, AMB-30 | — | **reporter** (option A) |
| R0343 | 4.1 | — | — | AMB-29, AMB-30 | jamais vers une R0342 composite | **reporter** |

\* fiche proposée, non créée.

**Volume** : 8 règles si DB-2 et DB-3 sont acceptées. Dans le cas le plus restrictif, 5 règles : R0345, R0354, R0355,
R0356 et R0360.

## 5. Découpage atomique et nouveaux identifiants

**Principe appliqué** : un découpage en identifiants n'est **nécessaire** que si l'une de ces conditions est remplie :

- (i) les contraintes ont des effets différents ou un effet non sourcé pour l'une d'elles (précédent D3) ;
- (ii) une exception ne vise qu'une partie (précédent D5) ;
- (iii) une partie est bloquée par une ambiguïté que les autres n'ont pas.

| Règle | (i) | (ii) | (iii) | Découpage |
| --- | --- | --- | --- | --- |
| R0345, R0353, R0354, R0355, R0359 | non (p. 74 pour tout) | non | non | **aucun** : conjonction interne ; « 1re / suivantes » et « avec cloisonnements » sont des branches du même texte |
| R0356, R0360 | — (une seule contrainte) | — | — | aucun |
| R0357 | — | elle **est** l'exception, et elle vise toute la seule contrainte de R0356 | — | aucun |
| R0342 | non | **oui** (R0343 ne vise que le taillis) | **oui** (le prélèvement dépend d'AMB-30, pas la rotation) | **nécessaire**, mais sa forme dépend d'AMB-30 → **aucun identifiant proposé à l'attribution** |

**R0375 / R0376** : **non proposés à l'attribution.**

- Le découpage de R0342 est démontré nécessaire, mais sa forme (2 ou 3 règles) dépend d'AMB-30.
- Après la décision sur AMB-30, les identifiants seraient ajoutés **en fin de registre** :
  - lecture 1 : 2 identifiants (prélèvement taillis, cible de R0343 ; rotation), R0342 gardant le prélèvement futaie ;
  - lecture 2 : 1 identifiant (rotation), R0342 gardant le prélèvement global ; R0343 serait à reformuler, et ne
    serait pas une exception.
- Option B (§ 2) : 1 identifiant immédiat pour le candidat « prélèvement 4.1 » non transcrit. Ce n'est pas recommandé.

## 6. Ambiguïtés

| Fiche | État | Règles |
| --- | --- | --- |
| AMB-29 base V ou G | ouverte, logique T2a | R0345, R0353, R0354, R0355, R0359 (et R0342, R0343) |
| AMB-30 portée de « futaie et taillis » | **ouverte**, indécidable sur le corpus | R0342, R0343 |
| AMB-24 coupe rase | ouverte | R0356 (note) |
| AMB-31 dérogation de rotation | ouverte | hors T2b (R0317, R0322) |
| **AMB-32** (proposée) « avec cloisonnements » : coupe d'ouverture ou peuplement cloisonné | à créer si DB-2 | R0353, R0359 |
| **AMB-33** (proposée) « selon l'essence » et statut d'une phrase en italique sous « Travaux » | à créer si DB-3 | R0357 |

Toute création de fiche se fera comme en T2a : révision explicite de l'inventaire (`meta.revisions`), sans identifiant
de règle modifié.

## 7. Décisions humaines demandées

| N° | Question | Proposition |
| --- | --- | --- |
| DB-1 | R0342 / R0343 tant qu'AMB-30 est ouverte | option A : report complet |
| DB-2 | « avec cloisonnements » (R0353, R0359) | ouvrir AMB-32 ; transcrire avec une variable manuelle qualifiée par un humain (terme de la source), inconnue → NOT_EVALUABLE |
| DB-3 | R0357 (italique sous « Travaux », « selon l'essence », permission) | ouvrir AMB-33 ; transcrire comme `exception_of R0356` avec une qualification humaine de l'essence ; effet NULL ; sinon reporter |
| DB-4 | « visites diagnostic » répétées en fiche 5.3 (R0318 gelée, fiches 1.3 et 3.1) | aucun doublon en T2b ; extension éventuelle par une **nouvelle version** de R0318, plus tard, après décision |
| DB-5 | « Le couple prélèvement - rotation doit permettre d'augmenter progressivement le capital de la futaie » (fiches 4.1, 5.1, 5.3, 6.2) | non inventorié ; à inventorier plus tard (contrôle humain), hors T2b |
| DB-6 | R0345 : rotation écrite dans la puce « futaie » | la transcrire comme rotation des coupes d'amélioration, avec une note |
| DB-7 | R0357 : âge de la première coupe | nouvelle variable `age_premiere_coupe_plantation` plutôt que réutiliser `rotation_coupe_prevue` |

## 8. Effets proposés

- **AVIS** (p. 74) pour toutes les contraintes de prélèvement et de rotation : R0345, R0353, R0354, R0355, R0356,
  R0359, R0360.
- **NULL** pour R0357. C'est une permission, modélisée par l'exception ; l'écart « renvoi → NULL » est tracé.
- Aucun effet par analogie, aucun `non_conformite`.

## 9. Relations `exception_of` potentielles

- **Unique** : `R0357 exception_of R0356`, si DB-3 l'accepte.
  - M4 : même document, même territoire et même période ; condition propre et différente.
  - Revérifiée à l'activation, en relation entrante et sortante.
- **Aucune** relation vers ou depuis R0342 / R0343 en T2b.
- **Aucune** relation exécutable entre R0356 et R0151–R0153, ni entre R0357 et R0358.

## 10. Variables et paramètres

**Réutilisés sans réémission** :

- T1 : `fiche_itineraire_retenue` ;
- T2a : `base_calcul_prelevement`, `taux_prelevement_futaie_v/g`, `taux_prelevement_taillis_v/g`,
  `rotation_coupe_prevue` ;
- citation T2a `c-limites-fourchettes` (p. 74), réutilisée par référence.

**Nouveaux (environ 9, tous `manual_input`)** :

- `type_coupe_programmee` ;
- `rang_intervention` ;
- `taux_prelevement_total_v`, `taux_prelevement_total_g` ;
- `coupe_avec_cloisonnements` (si DB-2) ;
- pour R0357 (si DB-3) : `plantation_destinee_taillis`, `rang_coupe_plantation`, `avance_admise_selon_essence`,
  `age_premiere_coupe_plantation`.

**Paramètres** :

- environ 45, tous tels qu'écrits et cités, avec les fourchettes éclatées en `_min` / `_max` ;
- bornes strictes : « < », « moins de » ; larges : « jusqu'à », « X à Y » ;
- « à partir de 6 ans » : marqueur de borne large **à ajouter** à la garde `bound_errors`, ce qui modifie l'outillage
  et non le schéma ;
- citations nouvelles : énoncés des pages 86, 89, 90, 91, 92, 94 et 95, plus les titres des fiches ;
- preuves visuelles archivées pour chaque page, avec la garde `block_evidence` seulement si un localisateur d'inventaire
  ne nomme pas le bloc.

## 11. Tests sémantiques prévus (environ 120, synthétiques, aucune donnée Combes)

**Pour chaque règle** :

| Cas | Résultat attendu |
| --- | --- |
| autre fiche ou type | NOT_APPLICABLE |
| fiche ou type inconnu | NOT_EVALUABLE |
| dans la plage | SATISFIED |
| hors plage | NOT_SATISFIED avec l'effet exact (AVIS) |
| valeur inconnue | NOT_EVALUABLE |
| bornes | testées juste dessous, sur la borne et juste dessus |

Bornes testées : 24,99 / 25 / 25,01 ; 49,99 / 50 / 50,01 ; 29,99 / 30 / 30,01 ; 19,99 / 20 / 20,01 ; 3,9 / 4 / 15 /
15,1 ; 5,9 / 6 / 15 / 15,1 ; 19,9 / 20 / 50 / 50,1.

**AMB-29**, comme en T2a :

- V connu → évaluation sur V ;
- G connu → évaluation sur G ;
- base inconnue → NOT_EVALUABLE, même si les deux taux sont hors plage ;
- base V avec seul G connu → NOT_EVALUABLE ; aucune conversion.

**Branches** :

- 1re intervention ou suivantes ; rang inconnu → NOT_EVALUABLE ;
- avec ou sans cloisonnements ; qualification inconnue → NOT_EVALUABLE ;
- 1re intervention à 50 % → SATISFIED, mais 50 % pour une intervention suivante → NOT_SATISFIED.

**R0357 / R0356** :

| Cas | Résultat attendu |
| --- | --- |
| exception vraie : 1re coupe, plantation pour taillis, avance admise, 6 ans | EXCEPTION_APPLIES |
| 5,9 ans | R0356 NOT_SATISFIED (l'exception est fausse) |
| essence non qualifiée | NOT_EVALUABLE / EXCEPTION_UNKNOWN |
| coupe suivante à 10 ans | R0356 NOT_SATISFIED (l'exception ne vise que la première coupe) |
| R0356 satisfaite | exception non examinée |
| R0358 (T1) avec révolution déclarée de 10 ans, en présence de l'exception | toujours NOT_SATISFIED / `exclusion_document_gestion` (aucune neutralisation) |

**Indépendance** :

- une coupe rase de taillis simple de 12 ha d'un seul tenant : R0356 SATISFIED et R0153 NOT_SATISFIED en même temps
  (D8), sans relation ;
- R0345 : futaie dans la plage et taillis hors plage → NOT_SATISFIED ; l'inverse aussi.

**Non-régression** : les 169 cas T1 + T2a sont rejoués à l'identique.

**Auto-contrôle du manifeste T2b** :

- réémission d'objets T1 ou T2a ;
- borne stricte transcrite large et l'inverse ;
- « à partir de » transcrit strict ;
- exception R0357 vers une règle composite ;
- relation vers R0342 ;
- AMB-32 ou AMB-33 retirée ;
- exclusion R0342 sans AMB-30 rattachée.

## 12. Impact sur T1 / T2a

- **Aucune modification** de règle, d'identifiant, de hash ou de SQL T1 / T2a.
- Les empreintes T2a seront **figées** comme celles de T1 (`fr-bfc-srgs-2023.t2a.hashes.json`), et `run-5c` vérifiera
  T1 et T2a après le chargement de T2b (C39–C44 étendus).
- Objets T1 / T2a réutilisés par référence (UUIDv5 de leur lot), espace d'identifiants `t2b-*`.
- **Outillage** : prise en charge d'une dépendance à deux lots (T1 + T2a) dans `depends_on`, déjà prévue ; marqueur
  « à partir de » dans la garde des bornes ; contrôles par lot inchangés.

## 13. Règles reportées

| Règles | Motif |
| --- | --- |
| R0342, R0343 | AMB-30 indécidable sur le corpus (DB-1) |
| R0357 | si DB-3 refusée (italique sous « Travaux », « selon l'essence ») |
| R0353, R0359 | si DB-2 refusée (« avec cloisonnements ») |
| R0347, R0348, R0351 | groupes d'essences BLOCKED (AMB-10) ; valeurs indicatives (AMB-12) |
| R0317, R0322 | AMB-31 (lot ultérieur) |
| « couple prélèvement - rotation… capital de la futaie » | non inventorié (DB-5) |
| Visites diagnostic de la fiche 5.3 | R0318 gelée ; nouvelle version éventuelle (DB-4) |
| Renvois des fiches 5.2, 5.4, 5.6, 6.3, 6.4, 6.6 (« Voir Fiche … ») | renvois, pas de nouvelles règles |

## 14. Migration

**Aucune migration nécessaire.**

- Grammaire : `between`, `cmp`, `in`, `and` / `or` / `not` suffisent pour les plages, les bornes strictes ou larges, les
  branches de rang et de cloisonnement, et l'exception R0357.
- Effets : AVIS et NULL appartiennent au vocabulaire 0019.
- M4 couvre `exception_of` avec ses contrôles d'activation.
- `is_true` n'est pas nécessaire : les qualifications humaines utilisent des catégories telles qu'écrites, comme en T2a.
- Les seules évolutions sont de l'outillage : marqueur « à partir de », dépendance à deux lots, fichier figé T2a.

## 15. Corrections de l'utilisateur appliquées à l'implémentation

- **AMB-33 et AMB-34 sont deux fiches distinctes**, et non une seule AMB-33 qui regrouperait les deux problèmes.
- **Fenêtre d'âge de R0357** : 6 ≤ âge < 20, avec deux paramètres sourcés p. 92. La condition « âge ≥ 6 » seule est
  refusée.
- **DB-4** : la fiche 5.3 est tracée dans l'inventaire comme source supplémentaire de R0318, sans élargir la version
  gelée.
- **DB-5** : l'obligation qualitative est inventoriée maintenant, avec une identité par fiche : R0377 à R0380.
