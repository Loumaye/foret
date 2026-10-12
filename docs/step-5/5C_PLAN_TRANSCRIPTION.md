# Étape 5C — Plan de transcription réglementaire (première passe : analyse et plan)

Date : 2026-10-04. Statut : **analyse, inventaire et plan terminés ; aucune règle transcrite en base ; aucune migration.**
5D (`cnpf_technical`) et 5E (moteur) : NOT_STARTED. Arrêt ici pour validation.

## 1. Objectif et périmètre

- **Chaîne visée** : source réglementaire → règle atomique → conditions → paramètres → territoire → période →
  exceptions → citation → statut de relecture.
- **Famille unique** : `regulatory`.
- **Exclus** :
  - recommandation sylvicole ;
  - itinéraire CNPF ;
  - fiche par essence de l'utilisateur (5D) ;
  - optimisation, classement de scénarios ;
  - rédaction du PSG.
- **PSG des Combes** : jamais une source de règle (non déposé, non reçu, non instruit ; dépôt seulement prévu en juin 2026).

## 2. Documents analysés (fichiers verrouillés en 5B, SHA-256 vérifiés avant lecture, 19/19 VERIFIED)

| Document | Pages | Traitement |
| --- | --- | --- |
| SRGS BFC « version web » (`FR-BFC.SRGS.2023`) | 112 | lu intégralement page à page ; tableaux vérifiés sur rendu visuel (fig. 22 p. 72-73) |
| Annexe 1 (essences par GRECO) | 3 | structure du tableau, légende |
| Annexe 2 (Natura 2000, **non approuvée**) | 16 | inventoriée pour mémoire, aucune règle |
| Annexes vertes 3, 4, 5, 6, 7 | 12, 4, 4, 6, 8 | lues intégralement ; annexe 3 p. 4 vérifiée sur rendu visuel |
| Annexes 8, 9, 10, 12 | — | qualifiées (descriptives ; glossaire : termes nécessaires seulement) |
| Annexe 11, arrêtés, recueil n° 127 p. 203 | — | métadonnées et territoire (5B) ; aucune règle |

**Méthode de lecture.**

- Repérage du vocabulaire modal : « doit », « devra », « obligatoire », « interdit », « ne peut », « sauf »,
  « limiter », « au moins », « exclus ».
- Lecture en contexte : rubrique « Situation », « Recommandations » ou encadré « Limites » ; bloc « Règles à
  respecter » ou « points d'attention » des fiches.
- **Structure normative du SRGS (p. 44 et p. 74)** :
  - les **encadrés « Limites »** et les **fourchettes de prélèvement et de rotation des fiches** sont des limites ;
    leur dépassement déclenche un avis défavorable de l'instructeur, et le Conseil de Centre décide ;
  - les recommandations et les « points d'attention » ne sont pas des règles.
- Une nouvelle édition trouvée en ligne ne remplacerait pas le fichier verrouillé : aucune n'a été recherchée ni
  téléchargée.

## 3. Résultats (détail : inventaire, registre, ambiguïtés)

| | Nombre |
| --- | --- |
| Passages inventoriés | 208 (110 SRGS, 98 annexes), dont 23 exclus |
| Règles atomiques candidates | **177** : 94 SRGS (corps), 21 annexe 3, 13 annexe 4, 13 annexe 5, 4 annexe 6, 32 annexe 7 |
| Par force | 53 obligations, 47 interdictions, 77 conditions de conformité |
| Par évaluation | 7 automatiques, 111 partielles, 39 contrôle humain, 20 non évaluables |
| Liens d'exception | 12 règles |
| Paramètres | 171 (162 quantités, 9 catégoriels), tous sourcés sur un passage dont l'extrait et les valeurs sont vérifiés sur la page |
| Groupes d'essences nécessaires | 30, dont 22 BLOCKED |
| Ambiguïtés | 28 fiches, toutes ouvertes |

## 4. Source de vérité et chaîne prévue

1. **Inventaire documentaire** (fait, niveau **candidat**, non modifié après validation) :
   `sources/corpus/inventory/fr-bfc-srgs-2023.5c.json`.
   - Il contient les passages, les règles candidates en langage SI / ALORS / SAUF, les paramètres, les groupes et les
     ambiguïtés.
   - Les Markdown `5C_INVENTAIRE_NORMATIF.md`, `5C_REGISTRE_REGLES.md` et `5C_AMBIGUITES.md` sont **générés** à partir
     de ce fichier.
2. **Manifestes de lot** (niveau **transcription retenue**) : `sources/corpus/rules/fr-bfc-srgs-2023.<lot>.json`
   (T1 : `.t1.json`). Toute divergence avec l'inventaire sur l'effet, la force, le type, l'évaluation, les exceptions
   ou les ambiguïtés retirées est refusée sauf `transcription_decisions` justifiée (`5C_MAPPING_MODELE.md`).
   - Une entrée par règle retenue : condition AST (variables et paramètres seulement), citations (rôles statement,
     scope, definition, avec localisateur de cellule), territoire, période, relations.
   - Les identifiants et paramètres sont repris de l'inventaire.
3. **Import déterministe** sur le modèle de `corpus_lot.py prepare` :
   - identifiants UUIDv5 ;
   - contenu haché par `@foret/canonical` / `ruleVersionHash` ;
   - `load.sql` chargé en DRAFT / candidate par le compte pilote transcripteur, jamais au-delà ;
   - aucune valeur propre à la BFC dans le code.
4. Aucune transcription de tous les SRGS de France.

## 5. Ordre de transcription proposé (après ta validation)

| Lot | Contenu | Prérequis |
| --- | --- | --- |
| T1 (pilote, environ 10 règles) | coupes rases du § 7.3 (R0151–R0155), TCR (R0358), moindre intervention (R0361–R0363), contenu cynégétique du PSG (R0115) | décisions AMB-04, AMB-05 ; M1 et M4 acceptées ou refusées |
| T2 | fourchettes des fiches (R03xx) sans groupe d'essences BLOCKED | AMB-11, AMB-12, AMB-13 |
| T3 | seuils de capital (R0156–R0158, R0202–R0204, R0328) avec relations de conflit | AMB-06 (pas de résolution, seulement le choix de la représentation) |
| T4 | annexes vertes 3 à 7, `effective_from` vide | AMB-15, AMB-18 (lecture visuelle des tableaux), AMB-19 |
| T5 | matrice des possibilités, diamètres minimaux, règles par groupe d'essences | AMB-09 (cellules), M5 (nomenclature), AMB-14, AMB-20 |

## 6. Décisions demandées avant toute transcription

1. Accepter ou refuser les migrations **M1** (`breach_effect`) et **M4** (relation `exception_of`)
   (`5C_MAPPING_MODELE.md`).
2. Valider la convention d'identifiant `FR-BFC.SRGS.2023[.A0k].Rnnnn`.
3. Trancher, ou faire trancher par un juriste ou l'instructeur, au minimum AMB-01, AMB-04, AMB-05 et AMB-11 pour le
   lot T1–T2. Les autres ambiguïtés restent ouvertes.
4. Choisir une nomenclature officielle des essences (M5) : à ajouter comme lot 5B.

## 7. Stratégie de tests (préparée, non implémentée sauf l'inventaire)

### Contrôles structurels (futur `check_5c.py`, base)

- C01 : seulement `regulatory`, seulement DRAFT / candidate, aucun ACTIVE, aucun événement de relecture autre que la
  création.
- C02 : aucune règle depuis l'annexe 2 ni depuis un passage exclu.
- C03 : pour chaque règle, au moins une citation `statement` sur sa page, extrait retrouvé, page imprimée présente ;
  pour une cellule de tableau, ligne telle qu'écrite retrouvée.
- C04 : chaque `rule_parameter` a une citation, une unité connue et un `value_as_written` retrouvé dans la citation ;
  aucune valeur numérique dans les conditions (contrainte SQL et `validateCondition`).
- C05 : chaque variable `manual_input` impose au moins une évaluation `partial` (M3).
- C06 : territoire égal à la région BFC ; aucune règle étendue par `intersects` ; relations SER toujours BLOCKED.
- C07 : `effective_from` = 2024-04-15 pour le corps du SRGS ; vide pour les annexes vertes (AMB-15).
- C08 : exceptions et conflits posés tels que dans le registre, avec une note non vide.
- C09 : idempotence du chargement ; données 5A, 5B et Combes inchangées (empreintes avant et après).
- C10 : groupes BLOCKED jamais rattachés à une règle évaluable `auto`.

### Contrôles sémantiques (jeu synthétique, valeurs fictives)

- **Principe** : pour chaque règle `auto` ou `partial`, des entrées construites à la main, sans données réelles, donnent
  `SATISFIED`, `NOT_SATISFIED` et `NOT_EVALUABLE`.
- **Bornes** : cas sur les bornes (30 % de pente, 10 ha) avec l'inclusivité **telle que transcrite**.
- **Exceptions** : une exception inconnue ne rend jamais la règle satisfaite.

### Auto-contrôle du runner

- Mutations (extrait altéré, page décalée, valeur littérale, famille, statut, annexe non approuvée, groupe ouvert,
  unité, ambiguïté « résolue »), chacune devant échouer.
- Déjà en place pour l'inventaire : `inventory_5c.py selftest`, 12 cas.

### Runner `run-5c` (à écrire après validation)

- Commandes : `docker compose run --rm runner run-5c`.
- Étapes : vérification des fichiers (sans réseau si VERIFIED), contrôle de l'inventaire, préparation du manifeste,
  base Combes et 5B, chargement 5C (deux fois), `check_5c.py`, auto-contrôle.
- Sortie : `docs/step-5/results/5c/`.

### Futur `5C_RAPPORT_CONTROLES.md`

Décompte par contrôle (PASS / FAIL / BLOCKED / INFO), règles chargées par lot, paramètres, citations, BLOCKED
attendus (groupes, tableaux, territoire), commandes Docker et résultats attendus.

### Données d'explicabilité

Pour une évaluation, il faudra restituer :

- le code et la version de la règle, et son empreinte ;
- l'extrait cité, avec la page du fichier et la page imprimée ;
- chaque paramètre, avec sa valeur telle qu'écrite et sa citation ;
- les variables lues et leur origine, en indiquant celles qui sont inconnues ;
- les exceptions examinées ;
- l'effet du dépassement (avis défavorable, avis externe, autorisation…), jamais « non conforme » seul ;
- les ambiguïtés ouvertes liées à la règle.

## 8. Contrôles exécutés pour cette livraison (2026-10-04, local)

| Contrôle | Résultat |
| --- | --- |
| `inventory_5c.py check` (extraits et valeurs sur leur page, cohérence, Markdown générés à jour) | **830 PASS, 0 FAIL**, 28 INFO (extraits répétés sur plusieurs pages, à désambiguïser) |
| `inventory_5c.py selftest` | **12/12 PASS** |
| Fichiers du corpus contre le verrou | 19/19 VERIFIED ; lots et verrou inchangés ; `corpus_lot.py lint` 0 erreur |
| TypeScript, pureté, ordre des migrations | OK (27 fichiers, aucune migration ajoutée) |
| Tests unitaires | 220 tests node, 229 enregistrements, 0 échec |
| Contrôles base locaux (`test-db.sh`, sans PostGIS) | **409/409 PASS** |
| Combes de bout en bout | **26/26 PASS** |
| Auto-contrôle du harnais | **4/4 PASS** |
| Auto-contrôle de la chaîne 5B | **13/13 PASS** |
| Chaîne 5B réelle (`run-5b.sh`) | **NOT RE-RUN** dans cette livraison : lancement refusé. Le corpus 5B n'a pas été modifié (lots, verrou et fichiers inchangés). Dernier résultat validé : Docker 287/287. |
| `run-4d` / `run-5b` Docker | non exécutés ici (environnement sans Docker) ; aucune raison de changement, aucun fichier de schéma ou de chaîne modifié |

## 9. Lot pilote T1 (2026-10-04, après validation du plan)

- Réalisé : migration 0019 (M1, M4), manifeste `sources/corpus/rules/fr-bfc-srgs-2023.t1.json`, import déterministe
  (`rules_5c.py`), contrôles base (`check_5c.py`), `run-5c`, cas sémantiques synthétiques, rapport
  `5C_RAPPORT_CONTROLES.md`.
- 9 règles transcrites (au lieu d'une dizaine) : le pilote retire toute règle non représentable honnêtement (§ 1 du
  rapport). T2 : NOT_STARTED.
- **Correction T1 (révision 2)** :
  - R0154 n'est plus une exception (règle procédurale, `refines` documentaires) ;
  - applicabilité « coupe rase » explicite (R0151–R0154, révision 3 pour R0154) ;
  - effet `exclusion_document_gestion` (R0358) ; effet NULL pour R0303 et R0117 ;
  - revérification M4 entrante et sortante ;
  - divergences inventaire → manifeste tracées.
  - Résultats locaux : base 452/452, `run-5c` 38/38 (`5C_RAPPORT_CONTROLES.md`).
- **T1 VALIDÉ sous Docker** (2026-10-04, décision 122) : run-4d 502/502, run-5b 287/287, run-5c 38/38, sémantique 47/47.
- **Lot T2** : plan détaillé proposé, non implémenté (`5C_PLAN_T2.md`) : 21 règles des fiches 1.1 à 6.5, aucune
  migration, 8 décisions humaines demandées (D1–D8).
