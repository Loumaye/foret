# Étape 5C — Correspondance avec le modèle 5A et changements de schéma proposés

Statut : **M1 et M4 ACCEPTÉES par l'utilisateur et IMPLÉMENTÉES (migration 0019, lot pilote T1) avec ses corrections** : effet NULL permis en brouillon, contenu v2 explicite, exception plus étroite permise et jamais plus large ; le reste reste une proposition. Chaque changement est justifié par
la limite constatée, un exemple réel tiré du SRGS, la modification minimale et son impact. Les règles candidates sont
dans `5C_REGISTRE_REGLES.md`.

**Deux niveaux de source (correction T1).**

- **Inventaire** — `sources/corpus/inventory/fr-bfc-srgs-2023.5c.json` : analyse documentaire et règles **candidates**
  (SI / ALORS / SAUF, effet pressenti, classe d'évaluation, ambiguïtés, liens d'exception). Validé, il n'est **pas**
  modifié pour refléter une transcription.
- **Manifestes de lot** — `sources/corpus/rules/fr-bfc-srgs-2023.<lot>.json` : **transcription machine retenue**
  (condition AST, paramètres, citations, effet, relations). C'est ce qui est chargé en base.
- **Divergences.** Toute différence entre les deux sur `breach_effect`, `normative_force`, `rule_kind`, la classe
  d'évaluation, les exceptions (`exception_of`) ou une ambiguïté retirée est **refusée** par `rules_5c.py prepare`,
  sauf entrée `transcription_decisions` dans le manifeste : champ, valeur de l'inventaire, valeur transcrite,
  justification non vide. Une décision sans divergence réelle (périmée) est aussi refusée. Contrôles : auto-contrôle
  SC08, SC20–SC24 ; contrôle base C38.
- Le registre Markdown affiche **candidat** ou **transcrit Tn** et reprend chaque divergence justifiée.

## 1. Correspondance élément par élément (sans changement de schéma)

| Élément de 5C | Cible 5A / 5B | Remarques |
| --- | --- | --- |
| Règle atomique « SI … ALORS … SAUF … » | `corpus.rule` (code stable, `rule_family = regulatory`, portée `platform`) + `corpus.rule_version` | `statement_as_written` = extrait minimal ; `interpretation_note` = lecture retenue et renvoi AMB |
| Identifiant stable | `corpus.rule.code` (regex `^[A-Za-z0-9_.-]+$`) | `FR-BFC.SRGS.2023.Rnnnn` (corps), `FR-BFC.SRGS.2023.A0k.Rnnnn` (annexe verte k), aligné sur les codes documentaires de 5B (`FR-BFC.SRGS.2023`, `…ANNEXE-03`) |
| Nouvelle édition du même document | nouvelle `rule_version` (même code), `supersedes_version_id` | une rediffusion corrigée de la « version web » = nouvelle version, pas nouveau code |
| Nouveau SRGS | nouveaux codes, `rule_relation = supersedes` | jamais d'écrasement |
| Force | `normative_force ∈ {obligation, prohibition, conformity_condition}` (contrainte famille ↔ force) | « vigilance », « attention » → `conformity_condition` |
| Type | `rule_kind` | seuil, fourchette, éligibilité, rotation, exigence documentaire, autre |
| Condition | `condition` (AST : `var`, `param`, `cmp`, `between`, `in`, `is_known`, `and`, `or`, `not`) | aucune valeur numérique (contrainte SQL `rule_version_condition_shape`, vérifiée aussi par `validateCondition`) |
| Seuil, fourchette, liste | `corpus.rule_parameter` (nom, type, unité `@foret/units`, bornes et inclusivité, `value_as_written`, citation obligatoire) | 171 paramètres candidats ; unités utilisées : `ha`, `slope_pct`, `pct`, `m2_ha`, `stems_ha`, `year`, `cm`, `m`, `count` ; 9 paramètres catégoriels (« 200/300 m », « plus d'un tiers », périodes) |
| Paramètre réutilisé par plusieurs règles | un `rule_parameter` par version (modèle 5A) | le registre trace la réutilisation (colonne « Règles ») ; chaque copie garde sa citation |
| Citation | `corpus.citation` (`file_page_from/to`, `printed_page_from`, `section`, `locator`, `excerpt`) + `corpus.rule_citation` (rôles `statement`, `scope`, `definition`) | page fichier = page imprimée pour le SRGS et les annexes ; tableau sur deux pages (fig. 22) : `file_page_from = 72`, `file_page_to = 73` |
| Cellule de tableau | `citation.locator` selon la convention `table=<figure>;row=<ligne telle qu'écrite>;col=<colonne>` | pas de migration ; la ligne est vérifiée telle qu'écrite (fig. 24 : « Douglas 50 – 70 45 ») |
| Notice Légifrance sans fichier | citation de notice (localisateur seul, contrôles B12N de 5B) | métadonnées uniquement, jamais de texte prescriptif inventé |
| Territoire | `corpus.rule_territory` (clauses ET, OU intra-clause) | région BFC pour toutes les règles ; `intersects` n'élargit jamais ; relations communes ↔ SER restent BLOCKED |
| Zonage (site classé, AMH, SPR, APPB, cœur PNF, cible patrimoniale) | **variable** booléenne `manual_input` dans la condition | absente → `NOT_EVALUABLE`, jamais « faux » (AMB-19, AMB-23) |
| Portée procédurale (agrément L. 122-7, avenant, coupe extraordinaire, RTG) | **variable** catégorielle de contexte | voir M2 |
| Période | `effective_from` / `effective_to` | corps du SRGS : 2024-04-15 (vigueur de l'arrêté, 5B) ; annexes vertes : **vide** (AMB-15), autorisé en DRAFT, refusé à l'activation (`corpus.activation_check_rule_version`, appelée par `corpus.review`) |
| Essence / groupe | `rule_species`, `rule_species_group` + `ref.species_group` (`source_ref`) + `corpus.species_group_citation` | 30 groupes nécessaires : 22 BLOCKED, 8 candidats ; nomenclature du projet insuffisante (M5) |
| Type de peuplement, stade | `corpus.term` (`structure`, `treatment`, `stage`) + `rule_stage` | termes des figures 13 et 14, cités et versionnés |
| Station (annexe 7) | `corpus.term` `station` (catalogue obligatoire) | catalogues 2004 et 2021 hors corpus : BLOCKED |
| Classe d'évaluation | champ du manifeste, vérifié par `run-5c` | voir M3 |
| Exception | `rule_relation` | **pas de relation adaptée** : M4 |
| Effet d'un dépassement | — | **aucun champ** : M1 |
| Contradiction | `rule_relation = conflicts_with` (note obligatoire) | posée à la transcription, jamais tranchée (AMB-06, AMB-13, AMB-24) |
| Workflow | DRAFT / candidate, compte pilote transcripteur seulement | jamais ACTIVE ; aucun second humain simulé |
| Empreintes | `@foret/canonical`, `ruleVersionHash` (`rule-content-v1`) | M1 change le contenu haché : voir impact |

## 2. Changements proposés

### M1 — Effet d'un dépassement (`breach_effect`) — IMPLÉMENTÉ (0019, voir 5C_RAPPORT_CONTROLES.md § 2)

- **Limite.** `rule_version` porte la force (`obligation`, `prohibition`, `conformity_condition`) mais pas la
  conséquence. L'évaluateur rend `SATISFIED` / `NOT_SATISFIED`, qu'un lecteur prendra pour une non-conformité. Or le
  SRGS dit qu'une limite déclenche un **avis défavorable de l'instructeur** et que le Conseil de Centre décide (p. 44 et
  p. 74).
- **Exemples réels.**
  - R0151 : coupe rase > 2 ha en forte pente → avis défavorable (SRGS p. 65).
  - A03.R0031 : coupe rase > 0,5 ha en site de type 1 → **avis de la DREAL** demandé, pas un refus (annexe 3 p. 4).
  - A07.R0006 : prélèvement en cible patrimoniale au-delà du seuil → **autorisation** du PNF (annexe 7 p. 3).
  - R0116 : pression du gibier → refus d'agrément « possible ».
- **Modification minimale.**
  - Colonne `breach_effect text` sur `corpus.rule_version`, avec `CHECK` sur 8 valeurs : `avis_defavorable_instructeur`,
    `refus_agrement_possible`, `attention_conseil`, `argumentaire_requis`, `avis_externe_requis`,
    `autorisation_requise`, `non_conformite`, `renvoi`.
  - *Proposition initiale* : `NOT NULL` pour `regulatory`. **Décision finale (correction T1)** : l'effet n'est **pas**
    obligatoire en base, ni à l'activation (QP06 de 5A inchangé). Règle :
    - effet connu → il doit être sourcé (citation de rôle `effect`, exigée à l'activation) ;
    - effet inconnu ou non établi par la source → `NULL`, restitué `EFFECT_NOT_ESTABLISHED` ;
    - jamais de conséquence implicite : `NULL` n'est jamais lu comme `non_conformite`.
    Aucun outillage 5C n'exige non plus un effet. Effet réservé à la famille `regulatory`.
  - Vocabulaire implémenté : 9 valeurs, les 8 ci-dessus plus `exclusion_document_gestion` (« exclu du document de
    gestion », R0358) ; `non_conformite` reste réservé aux vraies non-conformités.
  - Ajout au contenu haché **seulement s'il est renseigné**, pour ne pas changer les empreintes existantes.
  - L'explication d'évaluation affiche l'effet au lieu de « non conforme ».
- **Impact.**
  - Migration 0019 de quelques lignes.
  - `ruleVersionContent` : un champ conditionnel ; la spécification reste `rule-content-v1` si l'absence vaut
    l'ancien contenu, à confirmer par un test d'empreinte.
  - Les règles synthétiques de 5A (`regulatory`) doivent recevoir une valeur : à décider.
  - Nouveaux tests QK et unitaires ; aucune donnée réelle touchée (zéro règle réelle en base).

### M2 — Portée procédurale — pas de migration

- **Limite.**
  - Les annexes vertes ne valent que pour l'agrément L. 122-7 : PSG, avenants, coupes extraordinaires dérogeant au PSG,
    RTG (p. 11).
  - Elles ne valent ni pour les autres documents de gestion, ni pour les autorisations de coupe.
- **Exemple.** A04.R0031 (avis de l'ABF) ne s'applique pas à une demande d'autorisation de coupe hors PSG.
- **Modification minimale proposée.**
  - Une variable `contexte_procedure` (`category`, origine `manual_input`), testée dans la condition (`in`).
  - Valeurs sourcées sur P-SRGS-002.
  - Aucune colonne nouvelle.
- **Impact.**
  - Une variable plateforme à créer à la transcription.
  - Contexte absent → `NOT_EVALUABLE`.

### M3 — Classe d'évaluation — pas de migration

- **Limite.** Le modèle ne dit pas si une règle est évaluable automatiquement.
- **Proposition.**
  - Champ `evaluation` dans le manifeste.
  - `run-5c` vérifie la cohérence : une règle déclarée `auto` ne lit que des variables d'origine `inventory_metric`,
    `property_attribute` ou `stand_attribute` ; une variable `manual_input` impose au moins `partial`.
- **Impact.** Contrôle d'outillage seulement.

### M4 — Lien d'exception (`exception_of`) — IMPLÉMENTÉ (0019, contrôles d'inclusion et non de portée identique)

- **Limite.** Les relations sont `derived_from`, `refines`, `supersedes`, `conflicts_with`, `deviates_from` et
  `contradicts_regulatory`. Aucune ne dit « la règle B lève la règle A dans tel cas ». Coder l'exception dans la
  condition de A ferait perdre la citation propre de l'exception et son explication. `refines` serait faux.
- **Exemples réels.**
  - ~~R0154 exception de R0151 à R0153~~ — **retiré (correction T1)** : une demande argumentée au-delà des limites
    n'est pas levée par l'argumentaire ; le Conseil de Centre décide (décision humaine externe, à modéliser plus
    tard). R0154 est une règle procédurale distincte (`argumentaire_requis`), reliée à R0151–R0153 par des relations
    documentaires `refines` non exécutables : « procédure applicable en cas de dépassement ; ne neutralise pas
    automatiquement la limite ».
  - R0117 (bracelets non satisfaits) est l'exception de R0116.
  - R0362 (aires de protection forte, convention) est l'exception de R0361.
  - A03.R0020 (dérogation après avis de l'inspecteur des sites) est l'exception des prescriptions A03.R0010 à R0019.
  - 12 règles candidates portent un lien d'exception.
- **Modification minimale.**
  - Ajouter `exception_of` au `CHECK` de `corpus.rule_relation.relation`.
  - Dans `corpus.check_relation()` : même famille `regulatory` des deux côtés, même portée, pas de lien d'une
    organisation vers la plateforme.
  - L'évaluateur ne lève jamais une règle sur une exception non évaluée : une exception inconnue donne
    `NOT_EVALUABLE`, et non `SATISFIED`.
- **Impact.** Migration 0019, tests QK, explication d'évaluation.
- **Contrôles implémentés.** À l'insertion de la relation, puis **à l'activation de chacune des deux versions** :
  l'activation d'une version revérifie toutes les relations `exception_of` **sortantes** (`from_version_id`, elle est
  l'exception) et **entrantes** (`to_version_id`, elle est la règle de base). Une règle de base restreinte après la
  pose de la relation (territoire, période…) ne peut donc pas être activée si l'exception devient plus large qu'elle
  (QX21 ; cas inverse valide QX22).
- **Limites assumées.**
  - Aucune preuve d'inclusion logique entre les **conditions** : la base vérifie seulement que la condition de
    l'exception est propre, non vide et différente. L'inclusion porte sur territoire, période, essences, stades et
    stations.
  - `evaluateWithExceptions` n'évalue une exception **qu'après** un résultat `NOT_SATISFIED` de la règle de base ;
    une exception ne rend jamais applicable ni satisfaite une règle qui ne l'est pas, et une exception inconnue donne
    `NOT_EVALUABLE` / `EXCEPTION_UNKNOWN`.
  - Seule `exception_of` est exécutable ; `refines` et les autres relations sont documentaires.

### M5 — Nomenclature des essences — prérequis documentaire, pas de migration

- **Limite.** `ref.species` contient 31 taxons « DEV_PROVISIONAL, non officielle ». L'annexe 1 cite une source
  officielle (IGN 2020, indigénat) qui n'est pas dans le corpus verrouillé.
- **Proposition.**
  - Ajouter la nomenclature retenue comme lot documentaire 5B : fichier, empreinte, statut `observed`.
  - Seulement ensuite, rattacher les groupes.
  - Ne rien reconstruire de mémoire.
- **Impact.** 22 groupes restent BLOCKED d'ici là ; 18 règles en dépendent.

### M6 — Périodes saisonnières et horaires — pas de changement

- **Constat.**
  - Annexe 7 : nids de mars à août, exploitation interdite de 21 h à 6 h, fossés d'octobre à mars.
  - `@foret/units` n'a ni jour de l'année ni heure.
- **Proposition.**
  - Paramètres catégoriels tels qu'écrits.
  - Règles `not_evaluable` sur un PSG, car ce sont des prescriptions d'exécution.

### M7 — Territoire des zonages — différé

- **Constat.**
  - `ref.territory.kind` ne connaît que pays, région, département, SER et commune.
  - Les sites et périmètres ne sont pas dans le corpus.
- **Proposition.**
  - Pour la première transcription, territoire = région, et appartenance au zonage = variable (voir § 1).
  - Un futur type de territoire « zonage » exigera des géométries sourcées : non justifié tant qu'aucune source
    géométrique n'est verrouillée.

## 3. Ce qui ne change pas

- Contrainte « aucune valeur dans une condition », règle d'activation (`effective_from` obligatoire), workflow et
  RLS de 5A : inchangés.
- Corpus 5B : inchangé, aucun fichier retéléchargé, aucune empreinte modifiée.

## 4. Constat du pilote T1 : variables booléennes

La grammaire 5A ne compare que des quantités et des catégories ; une variable booléenne n'est utilisable que par
`is_known`, qui confondrait « absent du document » et « non renseigné ». R0115 (contenu cynégétique du PSG) a donc été
retirée du pilote. Proposition, non écrite : un opérateur `is_true` sur variable booléenne, inconnu → UNKNOWN. À décider
avant T2.

## Lots successifs (T2a et suivants)

- **Pas de changement de schéma.** Un lot postérieur est un nouveau manifeste qui déclare `depends_on`.
- **Réutilisation sans duplication.** Variables, citations et règles d'un lot antérieur sont résolues par leur UUIDv5
  (espace du lot d'origine), jamais réémises. Une réémission est refusée.
- **T1 figé.** Les empreintes des versions T1 et les SHA-256 des sorties générées sont figés dans
  `sources/corpus/rules/fr-bfc-srgs-2023.t1.hashes.json`. `run-5c` les revérifie après chaque nouveau lot (C39–C41).
- **Énoncés tirés de tableaux.** Un tableau dont le localisateur d'inventaire ne nomme pas le bloc n'est admis qu'avec
  une preuve visuelle archivée (image, SHA-256, note) dans `block_evidence`. Ni l'inventaire ni la garde de bloc ne
  sont assouplis.
- **Bornes.** La valeur de chaque borne doit figurer dans le texte tel qu'écrit. L'inclusivité doit suivre les
  marqueurs explicites du texte :
  - bornes strictes : « < », « Supérieure à », « Inférieure à », « moins de » ;
  - bornes larges : « ≤ », « Au moins », « à partir de » (T2b), « jusqu'à », « maximal », « excéder », « X à Y », « entre X et Y ».
- **Base V ou G (AMB-29).** Une variable manuelle déclare la base, et le taux est lu dans des variables distinctes par
  base. Base inconnue → NOT_EVALUABLE ; aucune conversion.
- **Atomicité.** Une règle ne réunit plusieurs contraintes que si le même effet est sourcé pour chacune. Une exception
  (`exception_of`) ne vise jamais une règle composite dont elle ne lève qu'une partie (D3, D5).
- **Qualification connue (T2b).** Une variante choisie par une qualification humaine (« 1ère intervention » / suivantes,
  « avec cloisonnements ») entre dans l'applicabilité sous la forme `in(x, p) OU NON in(x, p)`. Cette expression est
  vraie si la qualification est connue et inconnue sinon, donc qualification inconnue → NOT_EVALUABLE. Aucune valeur non
  écrite par la source n'est créée.
