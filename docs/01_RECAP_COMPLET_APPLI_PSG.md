# Appli PSG — Récapitulatif complet du projet

**Date : 7 décembre 2026.** Ce dossier de reprise remplace `docs/REPRISE_CHATGPT.md` du 10 octobre 2026, qui s'arrêtait
avant les lots D2b.1 et D2c.

Il **résume, sans remplacer les sources**. En cas de doute :
- la référence des statuts est `docs/step-5/STATUS.md` ;
- la référence des décisions sur les tarifs est `docs/step-5/5D_D2C_DECISIONS_METIER.md` ;
- la référence des résultats est le dossier de preuves `docs/step-5/evidence/…`.

Dernier état connu du dépôt : **7 décembre 2026** (lots C et D commités). Cette copie versionnée dans le dépôt
(`docs/01_RECAP_COMPLET_APPLI_PSG.md`) est tenue à jour à chaque lot en mode autonome.

**Mode autonome (demandé par François le 07/12/2026)** : l'assistant enchaîne C → D → G1 → E → F → H → G2, commite sur la
branche de chaque lot quand tous les contrôles locaux passent, et ne sollicite François que pour une question métier
bloquante, une idée hors périmètre, la campagne Docker officielle, et tout push / fusion / tag / suppression.

---

## A. Le projet

- **Appli PSG** : application française d'aide à l'élaboration d'un **Plan Simple de Gestion (PSG)** pour la forêt
  privée.
- **Utilisateur** : François, bûcheron (grume et bois de chauffage), gestionnaire forestier, en Bourgogne-Franche-Comté.
  Usage personnel aujourd'hui ; une commercialisation auprès d'autres professionnels est possible plus tard, sans
  décision prise.
- **Cas pilote** : le **Domaine des Combes** (Saône-et-Loire). Son PSG n'a jamais été déposé au CNPF.
- **Régions** : Bourgogne-Franche-Comté est le premier corpus de validation. L'objectif est d'intégrer **tous les SRGS de
  France**, sans rien coder en dur pour une région (`docs/step-5/SRGS_FRANCE_ROADMAP.md`).
- **Philosophie** : un outil métier **traçable**. Il repose sur des observations, des données sourcées, des calculs
  explicites, des diagnostics et des **décisions humaines**. Le moteur de règles SRGS / CNPF est déterministe ; l'IA ne
  sert qu'à assister.
- **Chaîne métier visée** :
  1. propriété et cadastre ;
  2. parcelles ;
  3. unités de gestion (UG) ;
  4. inventaires et dendrométrie ;
  5. diagnostic des peuplements ;
  6. sol, station et flore indicatrice ;
  7. contraintes environnementales et réglementaires ;
  8. objectifs du propriétaire ;
  9. SRGS / CNPF ;
  10. adéquation essences, stations et peuplements ;
  11. scénarios et itinéraires ;
  12. choix du gestionnaire ;
  13. coupes, travaux et calendrier ;
  14. **PSG** ;
  15. suivi.

## B. Principes non négociables

1. Ces catégories restent distinctes : observation, mesure, calcul, diagnostic, recommandation, règle réglementaire,
   décision humaine. La donnée brute est conservée ; ce qui est calculé, interprété ou décidé est stocké à part.
2. **Une donnée obligatoire absente donne `NON_EVALUABLE`** (ou `not_computable` / `NOT_COMPUTABLE`), toujours avec un
   motif. Jamais 0, jamais une valeur inventée.
3. **Aucune valeur sylvicole inventée.** Seuils, tarifs, classes, formules et conversions viennent d'une source versionnée.
   Les valeurs de test sont synthétiques et marquées comme telles.
4. **Aucune validation humaine, scientifique, pédologique, botanique, juridique ou réglementaire n'est simulée.** Les règles
   du corpus restent DRAFT / candidate tant qu'aucun humain habilité ne les a relues.
5. Pas de nombre nu : chaque résultat porte sa valeur, son unité, sa provenance et sa méthode versionnée.
6. **Multi-organisation dès la première migration** : RLS activée et forcée, contexte établi depuis une identité OIDC
   (`app.set_context_for_subject`), audit, immuabilité (une correction se fait par une nouvelle ligne).
7. Le **cœur pur** (moteurs) n'accède ni au réseau, ni à la base, ni à l'IA, ni à l'interface, ni à l'horloge ; c'est
   vérifié par `tooling/check-purity.ts`.
8. Les calculs se lancent **explicitement**. Aucun recalcul ni aucune recommandation automatique quand des données ou des
   validations manquent.

## C. Organisation technique

| Élément | Détail |
|---|---|
| Dépôt | `C:\Users\franc\Desktop\Foret2\foret-5DA_A1A2\foret` — monorepo pnpm, Node 22 (TypeScript natif), PostgreSQL 16 + PostGIS 3.4 |
| Paquets purs | `core-types`, `units`, `expression`, `inventory-protocol`, `dendro` (ancien moteur), `volume-tariff`, `geo-import`, `canonical` |
| Moteurs et modules | `inventory-engine` (4C), `rule-corpus`, `pedo-engine`, `pedo-restitution`, `slope-entry`, `measurement-engine` (D2b.1), `caliper-inventory` (compas), `cubage` (D2c) |
| Base | `packages/db/migrations/` : **47 migrations commitées** (0001 → 0036, dont les variantes spatiales `NNNNs_*`), plus **0037 (lot C) non commitée = 48** ; tests SQL `packages/db/test/` (harnais `th.*`) ; auto-contrôles par mutations `packages/db/scripts/selftest-*.sh` |
| Outillage | `tooling/` : corpus (5B, 5C, 5D-A), pédologie, bout en bout Combes, inventaire, garde dendro (`tooling/guard/`), contrôles (pureté, ordre des migrations, tests unitaires) |
| Docker | `docker-compose.yml` + `docker/runner/` ; commandes `run-4d` (base, migrations, auto-contrôles, Combes), `run-5b`, `run-5c`, `run-5da` |
| Données | `data/` : corpus, flore, Combes — **hors Git, intouchable** |
| Interface / API | **aucune** (`apps/` ne contient qu'un README) — volontairement |
| Stack visée plus tard | Next.js, Fastify, Kysely, MapLibre, PWA terrain |

**Commandes Docker** (PowerShell, à la racine du dépôt, **une à la fois**) :

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

Mode opératoire des preuves : `docs/step-5/DOCKER_PREUVES.md`.

## D. Git — branches et commits

| Référence | Contenu |
|---|---|
| tag `baseline-5d-d2b1-2026-10-12` (`27718dd`) | état après D2b.1 |
| branche `feat/inventaire-compas-cubage` (`1f8964d`, cité comme « code actuel » par les décisions) | D2c.1 → D2c.3 (0036) |
| branche `research/d2c-tarifs-reels` : `db09c4f` | audit scientifique et préparation des tarifs réels |
| même branche : `a51c532` | validation des 19 décisions métier et plan de développement (lot A) |
| branche `feat/d2c-dendro-guard` → `30ea52f` | **lot B** : garde contre la sélection automatique de tarif de `dendro` (Docker 4/4 PASS) |
| branche **`feat/d2c-catalogue-protocoles`** (`89456f2`) | **lot C commité le 07/12/2026** au-dessus de `30ea52f` (**Docker 4/4 PASS le 07/12**, campagne de François) |
| branche **`feat/d2c-mesures-supplementaires`** | **lot D commité le 07/12/2026** au-dessus de `89456f2` (`bf9b9e5` ; **Docker 4/4 PASS le 07/12**) ; `843948d` : preuves Docker C + D |
| branche **`feat/d2c-restitution-moteur`** (`59d0152`) | **lot G1 commité le 07/12/2026** au-dessus de `843948d` (**Docker 4/4 PASS le 07/12**) |
| branche **`feat/d2c-fiches-schaeffer`** | **lot E commité le 07/12/2026** au-dessus de `59d0152` (`93e74ca` ; **Docker 4/4 PASS le 07/12**) ; `404482c` : preuves Docker G1 + E |
| branche **`feat/d2c-liaison-base-moteur`** (`cef29c0`) | **lot F, partie F1, commitée le 07/12/2026** (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| branche **`feat/d2c-orchestrateur`** | **lot F, partie F2 (orchestrateur, 0041), commitée le 08/12/2026** (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| branche **`feat/d2c-baremes-personnels`** | **lot H (barèmes personnels depuis Excel, origine déclarée, 0042), commité le 08/12/2026** (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| branche **`feat/d2c-fichiers-excel`** | **lot G2 (fichiers CSV et texte pour Excel en français), commité le 08/12/2026** (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| `main` | fusion des lots C → G2 (`169e4a8`), poussée le 08/12/2026 sur `github.com/Loumaye/foret` avec l'accord de François |
| branche **`feat/d2c-bareme-depuis-mesures`** | **lot H2 (construire un barème depuis ses propres mesures, moyenne par classe), commité le 08/12/2026** (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| `main` | avance rapide jusqu'au lot H2 (`9f633f7`), poussée le 08/12/2026 sur `github.com/Loumaye/foret` (règle de François : lot validé sous Docker → fusion et envoi) |
| branche **`feat/d2c-martelage-steres`** | **lot M1 (fiche de martelage avec l'échelle de qualité du gestionnaire) puis lot G2b (stères dans les fichiers pour Excel), commités le 08/12/2026** au-dessus de `9f633f7`, avec la documentation (`d2fb00e`) et le runner sans réseau (`e59b881`) (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| `main` | avance rapide jusqu'aux lots M1 et G2b, poussée le 08/12/2026 sur `github.com/Loumaye/foret` (règle de François : lot validé sous Docker → fusion et envoi) |
| branche **`feat/d2c-suggestions-0011`** | **lot F3 (groupes 0011 confirmés présentés comme suggestions à côté du rattachement 0040), commité le 08/12/2026** au-dessus de `46eba10` (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| branche **`feat/d2c-martelage-en-base`** | **lot M2 (échelle de qualité et notes par arbre en base, migration 0043 ; fiche de martelage avec les volumes de la méthode choisie), commité le 08/12/2026** au-dessus du lot F3 (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| `main` | avance rapide jusqu'aux lots F3 et M2, poussée le 08/12/2026 sur `github.com/Loumaye/foret` (règle de François : lot validé sous Docker → fusion et envoi) |
| branche **`feat/d2c-martelage-pratique`** | **lot M3 (modèles d'échelle facultatifs, feuille Excel de notation préremplie, import des notes), commité le 08/12/2026** au-dessus de `0b7f76e` (contrôles locaux PASS ; validé sous Docker par François le 08/12/2026, 4/4 PASS) |
| `main` | avance rapide jusqu'au lot M3, poussée le 08/12/2026 sur `github.com/Loumaye/foret` (règle de François : lot validé sous Docker → fusion et envoi) |
| branche `feat/5da-cadrage-16-guides-cnpf` | lot 5D-A1 bis (cadrage puis verrouillage documentaire des 16 autres guides CNPF), commité le 08/12/2026 au-dessus de `22b6fd0` et validé sous Docker par François le même jour |
| `main` | avance rapide jusqu'au lot 5D-A1 bis (verrouillage des 16 guides CNPF), poussée le 08/12/2026 sur `github.com/Loumaye/foret` (règle de François : lot validé sous Docker → fusion et envoi) |

Toujours présents et à ne pas toucher : 46 fichiers de résultats Docker régénérés (suivis par Git) et 2 rapports
`dendro-guard` non suivis. Ce ne sont **pas** des modifications du lot C, et ils ne doivent pas entrer dans ses commits.

L'état de `main` (fusions éventuelles) est à vérifier avec `git log` avant toute fusion.

## E. Historique de tous les lots

Sauf mention contraire, « VALIDÉ » signifie **validé pour le périmètre technique testé sous Docker, non validé
juridiquement ni scientifiquement**.

| Lot | Objet | Statut |
|---|---|---|
| Étapes 1 → 4 | socle, foncier et cartographie, inventaire et dendrométrie, moteur 4C, automatisation, bout en bout Combes | socle en place, Combes 26/26 à chaque passage Docker (détails : `docs/step-3/STATUS.md`, `docs/step-4/CLOTURE_ETAPE4.md`) |
| 5A | schéma `corpus` : territoires, règles, circuit de relecture | VALIDÉ (Docker, 04/10) |
| 5B | premier lot documentaire réel : SRGS BFC, 21 documents, citations | VALIDÉ : 290/290, **BLOCKED 2 (B16, B34)**, INFO 20, auto-contrôle 13/13 |
| 5C | 41 règles SRGS (T1, T2a, T2b, T2c), clôture documentaire | VALIDÉ ; **DRAFT / candidate, aucune ACTIVE** ; **12 empreintes figées** ; 142 candidats classés et non transcrits |
| 5D-A1 / A2 | références techniques CNPF Douglas et Chênes blancs : 632 relevés, 18 itinéraires | VALIDÉ ; 25 ambiguïtés ouvertes ; 5D-A3 non commencé |
| 5D-ARCH | architecture métier forestière (rév. 3) | VALIDÉ POUR L'ARCHITECTURE MÉTIER |
| 5D-D1a / D1b | versions d'UG, successions, visites terrain, rattachements (0020) | VALIDÉ |
| 5D-D1-16 | durcissement des références aux pièces jointes (0025) | VALIDÉ |
| 5D-D2a | observations de peuplement (0021) | VALIDÉ |
| 5D-C1 | observations brutes de sol et de topographie (0022) | VALIDÉ ; structure de saisie seulement |
| 5D-C2 → C2e | pédologie : socle (0023), référentiels sûrs (0024), paramètres (0026), moteur de pente C2c, restitution C2d, saisie et correction de pente C2e (0027 → 0029) | VALIDÉ ; **C2b2b EN COURS** : D-19, Bruand 2004 et RP 2008 bloqués ; 4 courriels de demande de droits **non envoyés** |
| 5D-S1 | sécurité transversale entre organisations (0030 → 0033) | VALIDÉ ; ne vaut pas audit de sécurité complet |
| Flore 5D-B0 (B0a → B0e) | corpus flore : format, TAXREF 18.0, méthodes écologiques, multi-sources, droits | conception sous conditions ; **pilote incomplet (≈ 290 fiches, tome 1, pas d'herbacées)** ; B1 non commencé |
| **5D-D2b.1** | protocole de mesure étendu (0034, 0035), `measurement-engine` | Docker 4/4 PASS (base 1730/1730) ; aucun protocole réel activé ; D2b.2 → D2b.5 non commencés |
| **5D-D2c.1 → D2c.3** | inventaire au compas + module de cubage indépendant (0036) | Docker 4/4 PASS (base 1821/1821) ; **aucun tarif réel** ; D2c.4 (liaison base → moteurs) non commencé |
| **D2c lot A** | audit des tarifs réels + **19 décisions métier validées** + plan des lots A → H | commité (`db09c4f`, `a51c532`) |
| **D2c lot B** | garde dendro (Q-T5) | Docker 4/4 PASS ; commité `30ea52f` |
| **D2c lot C** | catalogue scientifique, écorce, campagnes, protocoles (0037) | **commité le 07/12/2026** ; contrôles locaux complets PASS (conteneur lancé par l'assistant, pas la validation Docker) ; **Docker 4/4 PASS le 07/12 (François)** (voir § G) |
| **D2c lot D** | mesures supplémentaires Q-T3 : hauteur de découpe / marchande, circonférence, DMM, provenance (0038) | **commité le 07/12/2026** ; base 1944/1944, mutations 22/22 et 18/18, Combes 26/26, empreintes 12/12, unitaires 410/410 (contrôles locaux) ; **Docker 4/4 PASS le 07/12 (François)** ; `docs/step-5/5D_D2C_LOT_D_MESURES_SUPPLEMENTAIRES.md` |

Non commencés : C3 (guides, catalogues, unités stationnelles), B1 (flore), D2b.2 (relascope), D2b.3 (pente),
D2b.4 (campagnes), D2b.5 (métriques), D3, 5D-A3, 5D-E, 5D-F, 5E, moteur sylvicole, interface, génération du PSG.

## F. Le chantier en cours : tarifs de cubage réels (D2c)

### F1. Les 19 décisions validées par François (13/10/2026)

| Id | Décision (résumé fidèle) |
|---|---|
| D2C-D1 | Seuil de précomptage **obligatoire** pour toute nouvelle campagne, choisi explicitement (valeur, unité, hauteur de référence, convention à la borne, protocole). Les campagnes historiques sans seuil sont conservées, sans seuil inventé ; les extrapolations sont bloquées. |
| D2C-D2 | Conserver le diamètre, la hauteur nominale, la hauteur réelle, le motif et le protocole d'exception ; **jamais de conversion silencieuse vers 1,30 m** ; sans règle applicable, le calcul est bloqué. |
| D2C-D3 | Classes de 5 cm centrées (classe 20 = [17,5 ; 22,5[) ; un seuil sur une borne ne crée pas de chevauchement ; un seuil qui traverse une classe est détecté et appelle une règle de protocole, sinon NON_EVALUABLE. |
| D2C-D4 | Le diamètre individuel reste prioritaire ; un diamètre représentatif de classe n'est admis qu'avec une convention ACTIVE, une acceptation explicite, et marqué comme estimation. |
| D2C-D5 | Tarifs choisis explicitement : par essence, par groupe, par ensemble d'arbres, ou pour le « reste des arbres » ; pas de double comptage ; pas de substitution silencieuse. |
| D2C-D6 | **5 exigences** avant VALIDÉ : source vérifiée, définition du volume, domaine de validité, contrôles numériques, provenance et droits. Statuts BROUILLON, EXPÉRIMENTAL, VALIDÉ. |
| D2C-D7 | **Écorce choisie une fois par campagne** : profil habituel (feuillus sur écorce, résineux sous écorce), IGN (tout sur écorce) ou personnalisé. Le tarif doit être compatible ; **aucune conversion inventée**. |
| D2C-D8 | Agrégat incomplet = résultat **partiel** affiché comme tel (arbres cubés, non cubés, motifs) ; aucune extrapolation injustifiée ; inconnu ≠ 0. |
| D2C-D9 | Volumes affichés avec **exactement 3 décimales** (1 254,320 m³) ; précision interne conservée ; totaux calculés avant arrondi. |
| D2C-D10 | m³ ≠ stère ; conversion seulement avec un coefficient choisi, justifié et conservé. |
| D2C-D11 | Liaison base → moteur contrôlée ; surface **horizontale** ; inventaire en plein ≠ échantillonnage ; tableau des correspondances avant D2c.4. |
| D2C-D12 | Numéro de tarif Schaeffer **toujours choisi par le gestionnaire** ; plages selon le barème documenté. |
| D2C-D13 | Arbres limites : statut, décision retenu / exclu, justification, protocole ; jamais d'arbre ajouté ou retiré silencieusement. |
| Q-T1 | La définition du volume appartient à la fiche du tarif (nature, écorce, découpe, source, calage). |
| Q-T2 | Schaeffer intermédiaire conservé dans le catalogue, **non activé** (anomalie vers 45 cm). |
| Q-T3 | Prévoir hauteur marchande, circonférence, DMM, provenance des mesures : champs facultatifs, obligatoires seulement si la méthode l'exige (**lot D**). |
| Q-T4 | Barèmes personnels autorisés, avec traçabilité complète ; l'auto-vérification est visible et ne vaut pas validation scientifique. |
| Q-T5 | Ancien moteur `dendro` conservé pour l'historique ; sélection automatique interdite dans les nouveaux parcours (**fait au lot B**). |
| Q-T6 | Tarifs intégrés seulement avec une base juridique ; bibliothèque personnelle sous droits ; acheter un livre ≠ droit de reproduire. |

### F2. Questions R (registre, § 4 et § 4 bis du document des décisions)

| Id | Sujet | État |
|---|---|---|
| R-01 | Règles de comparaison « B + C » (écart chiffré interdit si l'écorce n'est pas précisée ; définitions affichées côte à côte) | **VALIDÉE le 07/12** : retenues |
| R-02 | Profil habituel : aucun tarif résineux « sous écorce » documenté, donc les résineux sont non cubables, à confirmer | **ouverte** |
| R-03 | Seuil égal à une borne avec l'opérateur « strictement supérieur » | **ouverte** |
| R-04 | Total partiel ramené à l'hectare pour les seuls arbres cubés ? | **VALIDÉE le 07/12** : aucune valeur à l'hectare dès qu'un arbre n'est pas cubé ; total partiel en m³, libellé « partiel » |
| R-05 | Comment relier une placette (ou une strate) à une UG ou un peuplement | **ouverte** (lot F) |
| R-06 | Statuts scientifiques | **VALIDÉE le 15/10** : trois dimensions distinctes (statut scientifique, état technique, droits) ; EXPÉRIMENTAL = simulations internes seulement, jamais officiel ni PSG |
| R-07 | Nouvelle campagne | **VALIDÉE le 15/10** : nouvelle acquisition terrain ≠ date de création ; un import historique reste historique ; reprise traçable ; une correction n'est pas une acquisition |
| R-08 | Nature du volume des fiches Schaeffer | **ouverte** : Schaeffer reste non activé |
| R-09 | Arrondis | **VALIDÉE le 15/10** : arrondis scientifiques versionnés et sourcés, au bon stade ; affichage à 3 décimales séparé du calcul |
| R-10 | Le stère dans le référentiel d'unités | **VALIDÉE le 07/12** : unité propre (volume empilé), jamais convertie automatiquement ; coefficient choisi, sourcé, conservé |
| R-11 | Gel du catalogue 0010 pour les tarifs réels | **ouverte** ; recommandation (non appliquée) : geler 0010, faire de 0036 + 0037 le seul catalogue |

### F3. Plan des lots D2c (`5D_D2C_PLAN_INTEGRATION_TARIFS.md`)

| Ordre | Lot | Contenu | État |
|---|---|---|---|
| 1 | A — Inscription des décisions | 19 décisions, écarts, points ouverts | **fait** |
| 2 | B — Protection de l'ancien moteur | garde statique contre `computeVolume` / `selectTariff` | **fait, commité** |
| 3 | C — Catalogue scientifique et conventions | statuts, 5 exigences, écorce, seuil, protocoles, arrondis | **commité (07/12) ; Docker 4/4 PASS (07/12)** |
| 4 | D — Mesures supplémentaires | hauteur marchande, DMM, provenance (Q-T3) | **commité (07/12) ; Docker 4/4 PASS (07/12)** |
| 5 | G1 — Restitution (moteur) | total partiel, unités m³ / stère, comparaisons | **commité (07/12) ; Docker 4/4 PASS (07/12)** |
| 6 | E — Premières fiches vérifiées | Schaeffer rapide et lent en **BROUILLON**, intermédiaire `NOT_LOADED` ; aucune activation sans R-08 | **commité (07/12) ; Docker 4/4 PASS (07/12)** |
| 7 | F — D2c.4 liaison base → moteur | correspondances, lien placette → UG (R-05), agrégats sans double comptage | **F1 et F2 commitées (07-08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 8 | H — Barèmes personnels | saisie de tables (Excel, une ou deux entrées) du gestionnaire, origine et droits déclarés ; formules : par le catalogue existant | **commité (08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 9 | G2 — Restitution PSG | fichiers CSV et texte pour Excel en français (décision du 07/12 : ni écran ni API) ; stères en fichier et en base : suite proposée (G2b) | **commité (08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 10 | H2 — Barème depuis les mesures | moyenne arithmétique par classe déclarée, effectif affiché, aucun minimum (décision du 08/12) ; résultat importé par le lot H en BROUILLON | **commité (08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 11 | M1 — Fiche de martelage | nombre et volume par essence × classe × qualité, échelle de qualité déclarée par chaque gestionnaire et jamais interprétée (décision du 08/12) ; volumes NON ÉVALUABLES dans l'outil tant que le lot M2 n'existe pas | **commité (08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 12 | G2b — Stères dans les fichiers Excel | colonnes en stères et `conversion-steres.csv` seulement avec un coefficient choisi et sourcé ; aucun coefficient par défaut ; pas encore en base | **commité (08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 13 | F3 — Suggestions 0011 | groupes d'affectation 0011 confirmés comparés au rattachement 0040 (concordante, divergente, sans rattachement) ; 0040 seul sert aux volumes (décision du 08/12) | **commité (08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 14 | M2 — Martelage en base | échelle de qualité par campagne et notes par arbre (0043), remplacement d'échelle sans conversion ; fiche de martelage avec les volumes de la méthode choisie | **commité (08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 15 | M3 — Martelage pratique | modèles d'échelle facultatifs (codes et référence de la norme, aucun critère recopié) ; feuille Excel préremplie, import à blanc puis réel, tout ou rien ; fiche de martelage avec les notes importées | **commité (08/12)** ; validé sous Docker par François le 08/12/2026, 4/4 PASS |
| 16 | 5D-A1 bis — 16 guides CNPF | un lot par fichier ; verrouillage documentaire (empreinte, provenance « fournie par l'utilisateur », 83 citations de métadonnées), aucune valeur ni règle ; inventaire (étape B) ensuite, en commençant par le hêtre (accord du 08/12) | **commité (08/12)** ; validé sous Docker par François le 08/12/2026 (run-5da PASS, run-5b 290/290 et 13/13) |
| 17 | 5D-A2 bis — inventaire du guide hêtre | 621 relevés sur 34 pages, 17 itinéraires, ambiguïtés DA-26 à DA-34 ouvertes ; aucune règle ni valeur interprétée ; 15 autres guides à inventorier | **commité (08-09/12)** ; validé sous Docker par François le 09/12/2026 (run-5da PASS, hêtre 12/12, 24/24 ; run-5b 290/290 et 13/13) |
| 18 | 5D-A2 ter, lot 1 — guides cèdre, chêne rouge, châtaignier | 718 relevés sur 31 pages, 16 itinéraires, ambiguïtés DA-35 à DA-41 ouvertes ; aucune règle ni valeur interprétée ; 12 guides restants (lots 2 et 3) | **commité (09/12)** ; validé sous Docker par François le 09/12/2026 (run-5da PASS, CE/CA/CR 12/12, 24/24 ; run-5b 290/290 et 13/13) |
| 19 | 5D-A2 ter, lot 2 — guides feuillus précieux, pin sylvestre, pins noirs | 630 relevés sur 28 pages, 14 itinéraires, ambiguïtés DA-35 (étendue) et DA-42 ouvertes ; texte invisible déclaré ; aucune règle ni valeur interprétée ; 9 guides restants (lot 3) | **commité (09/12)** ; validé sous Docker par François le 09/12/2026 (run-5da PASS, FP/PS/PN 12/12, 26/26 ; run-5b 290/290 et 13/13) |
| 20 | 5D-A2 ter, lot 3 — guides peuplier, épicéa de Sitka, pin maritime, noyers, pin d'Alep, sapins, mélèzes, épicéa commun, robinier | 1 049 relevés sur 37 pages, 19 itinéraires, ambiguïtés DA-43 à DA-56 ouvertes ; contrôle D11 corrigé (mot du PDF contenant des espaces) ; aucune règle ni valeur interprétée ; les 15 guides sont inventoriés | **commité (09/12)** ; validé sous Docker par François le 09/12/2026 (run-5da PASS, 16 guides 12/12, 26/26 ; run-5b 290/290 et 13/13) |
| 21 | 5D-C3a, étape A — verrouillage des 14 guides de stations et de choix des essences fournis | 14 lots `other_technical` / `catalogue_stations`, 17 citations, A01 par préfixe de lot ; rien d'inventorié ; DC3-01 (guide applicable aux Combes) ouvert | **commité (09/12)** ; validé sous Docker par François le 09/12/2026 (run-5da PASS, 10/10, 26/26 ; run-5b 290/290 et 13/13) |

## G. Lot C — état exact (au 15/10/2026)

**Développé et testé localement par Claude. NON commité. Docker NON exécuté.** Document :
`docs/step-5/5D_D2C_LOT_C_CATALOGUE_PROTOCOLS.md`.

### Contenu

- **Migration 0037** `scientific_catalogue_campaign_protocols.sql` :
  - qualification scientifique (BROUILLON, EXPÉRIMENTAL, VALIDÉ), avec preuves écrites, vérificateur et auto-vérification
    visible ;
  - arrondis de méthode ;
  - profils d'écorce (habituel et IGN chargés ; personnalisé possible) et choix unique par campagne ;
  - déclaration de campagne (acquisition terrain ou import historique) ;
  - protocole de campagne versionné ;
  - garde des relevés de terrain ;
  - exceptions de hauteur et décisions d'arbre limite ;
  - désignation du volume de référence : **le seul chemin vers des volumes officiels**.
- **Moteurs** :
  - `@foret/cubage` : modules `qualification`, `rounding` (arithmétique décimale exacte), `display` (3 décimales), `official` ;
  - `@foret/caliper-inventory` : module `campaign`, exceptions de hauteur, arbres limites.
- **Spécification des entrées** `cubage-input/d2c-lot-c.1` (et non `/2`, qu'un test historique utilise comme exemple
  inconnu).
- **Aucun tarif activé.** Aucune formule ni conversion inventée. `dendro` n'est pas modifié.

### Tests locaux (pas Docker)

| Contrôle | Résultat |
|---|---|
| Typage / pureté | 0 erreur |
| Tests unitaires | 396/396 |
| Base | 1898/1898 (dont 77 nouveaux) |
| Mutations | base 32/32, moteurs 28/28 |
| Garde dendro | sans violation |
| Combes / empreintes figées | 26/26 / 12/12 |
| 5B / 5C / 5D-A | identiques à la référence |

### Reprise du 07/12/2026

Le PC de François n'a ni PostgreSQL, ni pnpm, ni TypeScript. Avec son accord, l'assistant a lancé les quatre commandes du
conteneur comme **contrôles locaux** (`docs/step-5/evidence/local-5d-d2c-lotc-docker-2026-12-07/`) : base 1898/1898, lot C
32/32 et 28/28, Combes 26/26, 5B 290/290, empreintes figées 12/12, 5D-A PASS, tsc 0 erreur, unitaires 396/396. Le lot C est
commité sur sa branche. Pour les tests unitaires sur le PC : jonctions `node_modules/@foret/*` et
`node --experimental-strip-types` (Node 22.16).

### Reste à faire pour clore le lot C

1. François lance les **4 commandes Docker** (validation officielle).
2. **Décider la limite connue** : un arbre ajouté tardivement à une placette déjà relevée, après un changement de protocole,
   n'est pas bloqué en base. Le bloquer changerait l'empreinte de deux tests historiques (D2B1-00d, D2C-00e).
   - Soit on accepte la limite ;
   - soit on autorise une mise à jour documentée de ces empreintes.
3. Confirmer qu'une exécution contenant des **volumes saisis manuellement** n'est jamais désignable comme référence.
4. ~~Commiter par chemins explicites~~ : **fait le 07/12/2026**. Les points 2 et 3 ont été posés à François le même
   jour (recommandation pour le 2 : accepter la limite en base et détecter ces arbres dans le moteur au lot F) ; réponse en
   attente.

## H. Garde-fous à ne jamais perdre

1. **Les 12 empreintes historiques 5C sont figées** (`tooling/corpus/frozen_5c.py`).
2. **Garde du périmètre 5C** (`tooling/corpus/rules_5c.py`) : toute migration après 0019 qui touche le corpus est refusée.
   Seule exception : `0030_corpus_access_scope.sql`, épinglée par son SHA-256.
3. **Les migrations existantes sont immuables** (`migrate.sh` refuse une migration modifiée) ; une correction se fait par
   une nouvelle migration.
4. **Garde dendro** (lot B) : aucun nouvel usage de la sélection automatique de tarif ; 13 exceptions historiques
   listées.
5. Méthodes pédologiques Bruand, D-19 et RP 2008 non exécutables sans paramètres sourcés et sans droits.
6. **Hydromorphie observée ≠ qualification juridique d'une zone humide.**
7. Pas d'interface ni d'API prématurées. Aucune recherche externe ni prise de contact sans demande de François.
8. `data/` reste hors Git et intouchable ; pas de contournement des droits.
9. Tests de pente PE21 : le nombre de migrations attendu doit être mis à jour à chaque nouvelle migration (48 avec 0037).
10. Les auto-contrôles des lots antérieurs excluent de leur préalable les migrations postérieures (déjà fait pour 0037
    dans `selftest-d2b1` et `selftest-d2c`).

## I. Limites et blocages connus

- **B16 / B34** : correspondance officielle SER ↔ communes non établie (couche géographique officielle manquante).
- **Règles SRGS** : DRAFT / candidate, aucune relecture humaine, aucune validation juridique.
- **Pédologie** : C2b2b en cours ; D-19, Bruand et RP 2008 bloqués ; les demandes de droits ne sont pas envoyées.
- **Flore** : pilote très incomplet (herbacées manquantes) ; licences TAXREF et CNPF à confirmer ; GRECO / SER vectoriels
  bloqués ; aucune validation botanique.
- **Cubage** :
  - aucun tarif réel chargé ;
  - D2c.4 non fait ;
  - avec le profil habituel, les résineux ne sont pas cubables tant qu'aucun tarif « sous écorce » validé n'existe (R-02) ;
    le message prévu est « Aucun tarif validé compatible avec la convention d'écorce choisie n'est disponible. »
- **5D-C2e** : création non idempotente ; aucune interface.
- **5D-S1** : périmètre de sécurité non exhaustif ; l'UUID d'une pièce confidentielle est visible dans les lignes lisibles
  qui la référencent.
- Aucune affirmation de sécurité complète, de mise en production ni de conformité réglementaire.

## J. Méthode de travail

1. **Cadrage dans ce projet Claude** (à la place de ChatGPT) : choix du lot, périmètre, décisions, critères, puis prompt.
2. **Exécution par Claude (Cowork, relié au PC)** : lecture et modification du dépôt local, tests locaux, rapport A à E.
   Les fichiers sont copiés dans le dépôt ; **aucun commit sans accord**.
3. **Docker par François**, depuis PowerShell, une commande à la fois. La sortie est conservée dans
   `docs/step-5/evidence/docker-…/` (`Tee-Object`). Les journaux d'échec sont conservés ; une relance prend un nouveau nom.
4. **Relecture dans ce projet**, puis message de validation et autorisation de commit, par chemins explicites.
5. Règles Git : pas de `reset --hard`, pas de suppression sans accord, pas de merge / push / tag sans demande. Un verrou
   Git laissé par un outil est renommé `.git/*-stale-claude*`, jamais supprimé.
6. Ne jamais demander à François de modifier le code à la main.

## K. Point de reprise et suites possibles

**Prochaine action** : lot F (C, D, G1 et E validés sous Docker par François le 07/12). Nouvelles
décisions du 07/12 au soir : § 4 quater de `5D_D2C_DECISIONS_METIER.md` (R-05 A, volumes par UG, R-02, R-03, R-11, droits Schaeffer,
G2 en fichiers ; seule R-08 reste ouverte ; François utilise les tarifs Chaudé 11 à 14 et corrige déjà la pente). Décisions du 07/12 (§ 4 ter de
`5D_D2C_DECISIONS_METIER.md`) : arbre tardif détecté au lot F ; volumes saisis jamais de référence ; provenance décidée par la
fiche ; R-01, R-04, R-10 validées ; fiches Schaeffer en BROUILLON avec droits inconnus (statut de droits encore ouvert).

Ensuite, dans l'ordre du plan :
1. ~~Lot D~~ (fait le 07/12) ;
2. ~~G1~~ (fait le 07/12, 0039 : référentiel du stère) ;
3. ~~E~~ (fait le 07/12, fiches en BROUILLON) ;
4. **F / D2c.4** (liaison base → moteur, avec R-05) ;
5. H, puis G2.

**Décisions utiles à prendre bientôt** : R-02 (résineux sous écorce), R-05 (lien placette → UG), R-08 (Schaeffer),
R-11 (catalogue 0010), R-04 (total partiel à l'hectare).

Autres chantiers à reprendre plus tard (non décidés) :
- D2b.2 → D2b.5 (relascope, pente, campagnes, métriques) ;
- 5D-A3 (schéma des références techniques) ;
- C2b2b, puis C3 (station / sol) ;
- **B1 (flore : à compléter massivement)** ;
- D3, 5D-E, 5D-F, puis le moteur sylvicole et la génération du PSG.

## L. Documents de référence (dans le dépôt, `docs/`)

| Thème | Fichier |
|---|---|
| Statuts de tous les lots | `step-5/STATUS.md` |
| Architecture métier | `step-5/5D_ARCHITECTURE_METIER_FORESTIERE.md`, `step-5/5D_MATRICE_DONNEES_METIER.md`, `step-5/5D_GAPS_SOURCES.md` |
| Décisions de la phase A | `phase-a/DECISIONS.md` |
| Cubage D2c | `step-5/5D_D2C_COMPAS_CUBAGE.md`, `5D_D2C_CLOTURE.md`, `5D_D2C_AUDIT_TARIFS_REELS.md`, `5D_D2C_DECISIONS_METIER.md`, `5D_D2C_PLAN_INTEGRATION_TARIFS.md`, `5D_D2C_LOT_B_GARDE_DENDRO.md`, `5D_D2C_LOT_C_CATALOGUE_PROTOCOLS.md` |
| Mesure D2b.1 | `step-5/5D_D2B1_CLOTURE.md` |
| SRGS | `step-5/5C_CLOTURE.md`, `step-5/SRGS_FRANCE_ROADMAP.md` |
| Pédologie | `step-5/5D_C2B2B_PEDO_BLOCKERS_RESOLUTION.md` (et `5D_C*`) |
| Flore | `step-5/5D_B0_CORPUS_FLORE.md` (et `5D_B0A` → `5D_B0E`) |
| Docker | `step-5/DOCKER_PREUVES.md` |
| Ancien dossier de reprise | `REPRISE_CHATGPT.md` (10/10, dépassé) |
