# 5D-D2c — Lot C : catalogue scientifique, conventions d'écorce, campagnes d'inventaire et protocoles de mesure

Date : 2026-10-15. Branche : `feat/d2c-catalogue-protocoles` (au-dessus du commit du lot B `30ea52f`, non modifié). Décisions
appliquées : **R-06, R-07, R-09** (validées par François le 2026-10-15), **D2C-D7, D2C-D2, D2C-D13, D2C-D3, D2C-D5, D2C-D12,
Q-T4, Q-T6** (`5D_D2C_DECISIONS_METIER.md` § 1 et § 2). Statut au 2026-12-07 : **développé, contrôles locaux complets PASS
(y compris les quatre commandes du conteneur lancées par l'assistant comme contrôles locaux), COMMITÉ sur la branche du lot**
(mode autonome demandé par François le 2026-12-07) ; validation Docker **par François : EXÉCUTÉE le 2026-12-07, 4/4 PASS** (campagne commune C + D,
`evidence/docker-5d-d2c-lotcd-2026-12-07/`) — validé pour le périmètre technique testé, non validé scientifiquement ni juridiquement.

## 1. Objet et périmètre

Le lot C donne au catalogue de méthodes de cubage (0036) une **qualification scientifique** distincte de l'état technique et
des droits, fige les **arrondis scientifiques** avec la version de méthode, introduit le **profil d'écorce de campagne**
choisi une fois et figé, distingue les **nouvelles acquisitions de terrain** des archives importées, exige un **protocole de
campagne complet** avant la première mesure, enregistre les **exceptions de hauteur** et les **décisions d'arbre limite**, et
crée le **seul chemin** vers des volumes de référence (désignation explicite d'une exécution entièrement VALIDÉE).

Hors périmètre (non réalisé) : lots D (champs Q-T3 : hauteur marchande, DMM, provenance), E (activation de tarifs réels,
Schaeffer et autres : R-08), F (UG, peuplements, agrégats), G (comparaisons, stère), H (saisie de tarifs personnels). Aucun
tarif n'est activé ; aucune formule, aucune conversion d'écorce, aucune correction de hauteur n'est inventée ; l'ancien moteur
`@foret/dendro` n'est pas modifié ; la garde du lot B n'est pas contournée (elle est exécutée et passe).

## 2. Fichiers

| Fichier | Nature |
|---|---|
| `packages/db/migrations/0037_scientific_catalogue_campaign_protocols.sql` | **nouvelle** migration (aucune ancienne migration modifiée) |
| `packages/db/test/step5d_d2c_lotc_catalogue_protocols.test.sql` | nouveaux tests SQL LCS-00 à LCS-10 (77 contrôles, transaction annulée) |
| `packages/db/scripts/selftest-lotc-mutations.sh` | nouvel auto-contrôle par mutations de la base (32 mutations) |
| `packages/cubage/src/qualification.ts`, `rounding.ts`, `display.ts`, `official.ts` | nouveaux modules purs |
| `packages/cubage/src/types.ts`, `catalogue.ts`, `engine.ts`, `index.ts` | modifiés |
| `packages/caliper-inventory/src/campaign.ts` | nouveau module pur |
| `packages/caliper-inventory/src/types.ts`, `engine.ts`, `index.ts` | modifiés |
| `packages/cubage/test/lotc.test.ts`, `packages/caliper-inventory/test/lotc.test.ts` | nouveaux tests LC-01 à LC-28, LCP-01 à LCP-15 |
| `packages/cubage/test/cubage.test.ts` | **fixtures seulement** (aucune assertion modifiée) : arrondi `NOT_ASSESSED`, qualification EXPÉRIMENTALE des méthodes synthétiques |
| `tooling/inventory/selftest-lotc-engine-mutations.sh` | nouvel auto-contrôle par mutations des moteurs purs (28 mutations) |
| `tooling/inventory/demo-compas-cubage.ts` | démonstration adaptée (qualifications, affichage à 3 décimales) |
| `packages/db/scripts/selftest-d2c-mutations.sh`, `selftest-d2b1-mutations.sh` | préalable : exclusion de 0037 (dépend de 0034 à 0036) |
| `tooling/pedo/slope-entry-e2e.sh` | PE21 : 48 migrations (note 0037) |
| `docker/runner/run-db-tests.sh` | ajout des deux auto-contrôles du lot C |
| `docs/step-5/5D_D2C_LOT_C_CATALOGUE_PROTOCOLS.md` | ce document |
| `docs/step-5/5D_D2C_DECISIONS_METIER.md` | registre : R-06, R-07, R-09 marquées validées |

## 3. Correspondances décisions ↔ code

| Décision | Base (0037) | Moteurs purs |
|---|---|---|
| R-06 statut scientifique | `ref.volume_method_qualification` (BROUILLON / EXPERIMENTAL / VALIDE, 5 exigences D2C-D6 avec preuve écrite, `verified_by`, auteur de saisie, `self_verified`, remplacement explicite, immuable, audit) ; vue `_current` | `qualification.ts` : `validationGaps`, `assessScientificLevel` ; moteur : BROUILLON → non calculé, EXPÉRIMENTAL → calculé et marqué |
| R-06 usage EXPÉRIMENTAL | `inv.volume_reference_designation` refuse toute exécution dont une méthode n'est pas VALIDÉE ; vue `inv.volume_reference_value` | `engine.ts` : `referenceEligibility` ; `official.ts` : `officialVolumes` exige une désignation pour la même empreinte |
| R-06 trois dimensions | état technique `status` (0036, inchangé), droits `rights_status` / `diffusion_status` (0036, inchangés), statut scientifique (nouvelle table) | `methodSelectability` contrôle les trois séparément |
| R-09 arrondis | `ref.volume_method_rounding` (enfant de la version : modifiable seulement en DRAFT ; étapes INPUT et RESULT seulement ; pas décimal écrit ; mode ; localisation) | `rounding.ts` (arithmétique décimale exacte), `catalogue.ts` : arrondi INPUT avant le contrôle de domaine, RESULT avant conversion |
| R-09 affichage | — | `display.ts` : exactement 3 décimales, zéros conservés, virgule, espace insécable ; totaux calculés avant formatage |
| D2C-D7 écorce | `ref.bark_profile` (USUAL et IGN de plateforme chargés, CUSTOM d'organisation) ; `inv.campaign_bark_choice` (instantané posé par la base, un seul choix, changement refusé après la première mesure, « choisi après les mesures » marqué) | `checkBark` : profil absent → avertissement et inadmissibilité comme référence ; incompatibilité → non calculé, avec le message exigé |
| R-07 campagnes | `inv.campaign_acquisition` (FIELD_ACQUISITION / HISTORICAL_IMPORT ; une archive n'est jamais requalifiée) ; `inv.campaign_protocol_version` (séquence, justification dès la version 2, lacunes bloquantes) ; garde `plot_revision_y_field_acquisition` | `campaign.ts` : `fieldProtocolGaps`, `fieldAcquisitionReadiness`, `protocolHomogeneity` |
| D2C-D2 hauteur | `ref.measurement_exception_rule_set` (motif, bornes, usages couverts) rattaché au profil du protocole | `heightException` : diamètre accepté tel quel pour les seuls usages couverts ; aucune conversion vers 1,30 m |
| D2C-D13 arbres limites | `inv.tree_borderline_decision` (statut, RETENU / EXCLU, règle du protocole du relevé, justification, auteur) | décision absente → `UNRESOLVED` ; EXCLU → `EXCLUDED_BY_PROTOCOL` |
| D2C-D3 classes | — (0010 inchangé) | classes de 5 cm centrées : classe 20 = [17,5 ; 22,5[ (tests LCP) ; R-03 non tranchée |
| Q-T4 / Q-T6 | vérificateur et auto-vérification enregistrés ; droits inchangés (0036) | avertissement `SELF_VERIFIED_QUALIFICATION` |

Spécification des entrées canoniques du lot C : **`cubage-input/d2c-lot-c.1`** (qualifications, profil d'écorce et catégories
d'essences dans l'empreinte). L'identifiant `cubage-input/2` n'a **pas** été pris : le test historique D2C-05c (0036)
l'emploie comme exemple de spécification inconnue et doit continuer de la refuser. Les exécutions `cubage-input/1` restent
admises et lisibles, mais ne peuvent jamais être désignées comme référence.

## 4. Les trois dimensions (R-06)

1. **Statut scientifique** — acte humain tracé, jamais déduit d'un changement d'état : l'activation d'une version ne crée ni
   ne modifie aucune qualification (LCS-07g). Absence de qualification = BROUILLON (aucun usage professionnel).
   EXPÉRIMENTAL exige une version ACTIVE (contenu figé) et un contenu chargé. VALIDÉ exige en plus : statut de transcription
   vérifié (jamais une méthode synthétique), famille qualifiable, les cinq exigences prouvées par écrit, un vérificateur,
   écorce et découpe précisées, domaine de validité fermé, au moins 3 valeurs de contrôle, arrondis examinés et documentés.
   L'empreinte du contenu est enregistrée avec la qualification ; la désignation vérifie qu'elle est toujours identique.
2. **État technique** — `DRAFT → ACTIVE → ARCHIVED` (0036, inchangé).
3. **Droits** — `rights_status`, `diffusion_status` (0036, inchangés), vérifiés indépendamment.

Auto-vérification : permise et visible (`self_verified`), sans validation automatique. Aucune méthode existante n'est
requalifiée : 0037 ne crée aucune qualification, ne modifie aucune empreinte (préalable de l'auto-contrôle : 11 versions
non-DRAFT et lignes d'inventaire identiques avant et après 0037), et `ref.content_hash` est inchangée (LCS-00d).

## 5. Catalogues 0010 et 0036 ; recommandation sur R-11 (non appliquée)

- **0010 `ref.volume_tariff_version`** : catalogue historique, aucun tarif réel ; il alimente encore les gardes du calcul 4C
  (volumes à l'hectare `NOT_COMPUTABLE`) et les résultats figés. Le lot C n'y touche pas.
- **0036 `ref.volume_method_version`** : catalogue des méthodes de cubage du nouveau moteur `@foret/cubage` ; le lot C lui ajoute
  qualification et arrondis (0037). **Aucun troisième catalogue n'est créé** : profils d'écorce et règles d'exception sont des
  référentiels de campagne et de protocole, pas des catalogues de tarifs.
- **Recommandation (R-11, à arbitrer, NON appliquée)** : geler 0010 pour toute inscription nouvelle (aucun tarif réel n'y
  entre), le conserver en lecture pour les résultats historiques, et faire de 0036 + 0037 le seul catalogue des tarifs réels.
  Mise en œuvre possible plus tard : une garde SQL refusant toute nouvelle ligne ACTIVE dans 0010, après décision.

## 6. Campagnes et protocoles (R-07)

- Nouvelle campagne = **nouvelle acquisition sur le terrain** déclarée (`FIELD_ACQUISITION`), non la date de création. Une
  déclaration est unique et immuable. Une archive (`HISTORICAL_IMPORT`) ou une campagne non déclarée (antérieure au lot C)
  n'est soumise à aucune obligation rétroactive (LCS-02a : relevés de 1998 acceptés tels quels, seuil inconnu non inventé).
- Une campagne déjà pourvue de relevés ne peut pas être déclarée acquisition de terrain (LCS-02b).
- Avant le premier relevé de terrain : protocole de campagne en vigueur sans lacune (profil ACTIVE et DOCUMENTED, grandeur,
  hauteur de référence déclarée, seuil numérique, opérateur, version de protocole ACTIVE) **et** profil d'écorce choisi.
- Reprise / changement de seuil = nouvelle version justifiée ; les nouveaux relevés suivent la version en vigueur ; les
  anciens gardent la leur ; aucun mélange silencieux (le moteur signale `protocolHomogeneity`).
- Une correction (`supersedes_revision_id`) n'est pas une nouvelle acquisition : elle conserve le protocole du relevé corrigé.

## 7. Arrondis et affichage (R-09)

Arrondi scientifique : seulement celui que la source prescrit, à l'étape écrite (INPUT : entrée nommée, dans son unité ;
RESULT : sortie, dans l'unité de sortie), avec le pas décimal écrit et le mode (HALF_UP, HALF_EVEN, DOWN, UP). Aucune étape
intermédiaire, aucun arrondi par défaut. « Prescrit mais non documenté » → calcul sans arrondi, marqué `ROUNDING_NOT_APPLIED`,
jamais VALIDÉ. Affichage : exactement 3 décimales pour tout volume (`1 254,320 m³`), formatage séparé du calcul, totaux faits
sur les valeurs non arrondies. Les résultats historiques figés ne sont pas reformatés.

## 8. Tests

| Groupe | Contenu |
|---|---|
| LC-01 → LC-28 (`cubage`) | niveaux, preuves, synthétique jamais VALIDÉ, auto-vérification, écorce (compatibilité, profil absent, catégorie inconnue, exceptions par essence), arrondis (modes, demi exact, unités, étapes), affichage, référence, volumes officiels, empreinte |
| LCP-01 → LCP-15 (`caliper-inventory`) | classes centrées, seuil, R-03 laissée ouverte, exceptions de hauteur par usage, arbres limites, préparation de campagne, homogénéité |
| LCS-00 → LCS-10 (SQL, 77 contrôles) | structure, RLS forcée, audit, aucun SECURITY DEFINER, `search_path` ; empreintes de `ref.content_hash`, `inv.tree_measurement`, `inv.plot` ; profils d'écorce ; archives ; campagnes de terrain ; choix d'écorce ; protocoles ; exceptions ; arbres limites ; arrondis ; qualifications ; désignation ; cloisonnement entre organisations ; non-régression des données existantes |
| Mutations base (32) | chaque garde de 0037 retirée ou affaiblie → au moins un contrôle LCS ciblé en échec |
| Mutations moteurs (28) | chaque règle pure du lot C retirée ou affaiblie → au moins un test LC / LCP en échec |

Deux défauts trouvés et corrigés pendant les tests SQL : `inv.field_profile_gaps` concaténait des littéraux non typés à un
tableau (`22P02`) ; plusieurs contrôles étaient satisfaits par une garde voisine (mutations d'abord non détectées), renforcés.

## 9. Résultats et commandes Docker

**Environnement de l'assistant (copie de travail dont le code est identique à celui du dépôt de François, vérifié par
empreintes ; PostgreSQL 16 + PostGIS local, Node 22) — ce n'est PAS une validation Docker.** Résultats du 2026-10-15 :

| Contrôle | Code | Résultat |
|---|---|---|
| Vérification de types (`tsc`) | 0 | 0 erreur |
| Pureté du cœur | 0 | aucune violation (69 fichiers) |
| Ordre des migrations | 0 | OK (48 fichiers) — aussi sur la machine de François |
| Garde dendro | 0 | 128 fichiers, 13 exceptions historiques, aucune violation — aussi sur la machine de François |
| Tests unitaires | 0 | **396/396** (353 existants + 28 LC + 15 LCP) |
| Équivalent local de `run-4d` | 0 | base **1898/1898** (1821 existants + 77 LCS), spatial 21/21 ; tous les auto-contrôles historiques PASS (D2b.1 32/32, D2c 20/20, compas + cubage 29/29, garde 20/20…) ; lot C base **32/32**, moteurs **28/28** ; PE21 (48 migrations) PASS ; Combes **26/26** ; harnais 4/4 |
| Équivalent local de `run-5da` (enchaîne `run-5c`) | 0 | 5C 38/44/44/52, empreintes figées **12/12** ; 5D-A1 10/10 ; inventaire 12/12 ; 23/23 altérations ; empreintes 12/12 après chargement |
| Équivalent local de `run-5b` | 0 | **290/290**, BLOCKED 2 (B16, B34 préexistants), INFO 20 ; auto-contrôle 13/13 |

**Reprise du 2026-12-07, sur le PC de François** (preuves : `evidence/local-5d-d2c-lotc-docker-2026-12-07/`). Le PC n'a ni
PostgreSQL, ni pnpm, ni TypeScript ; avec l'accord de François, l'assistant a lancé lui-même les quatre commandes du
conteneur **comme contrôles locaux** — ce n'est PAS la validation Docker de François :

| Contrôle | Résultat |
|---|---|
| `run-4d` (conteneur) | base **1898/1898**, spatial 21/21, garde dendro sans violation, auto-contrôles historiques PASS, lot C base **32/32**, moteurs **28/28**, PE21 (48 migrations) PASS, Combes **26/26**, harnais 4/4 |
| `run-5b` (conteneur) | **290/290**, BLOCKED 2 (B16, B34), INFO 20, 13/13 |
| `run-5c` (conteneur) | 38/38, 44/44, 44/44, 52/52, empreintes figées **12/12** |
| `run-5da` (conteneur) | 10/10, 12/12, 23/23, empreintes 12/12 |
| `tsc` (conteneur, tsc 6.0.3) | 0 erreur |
| PC (Node 22.16) | unitaires **396/396**, pureté, garde dendro, ordre des migrations : PASS |

À lancer par François, une commande à la fois (validation officielle) :

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

Attendu dans `run-4d` : base sans FAIL (contrôles LCS compris), « AUTO-CONTRÔLE lot C (base) : PASS (… 32/32 mutations
détectées) », « AUTO-CONTRÔLE lot C (moteurs purs) : PASS (… 28/28 mutations détectées) », garde dendro sans violation,
Combes 26/26. `run-5b`, `run-5c`, `run-5da` identiques à la référence (empreintes figées 12/12). Ces passages réécrivent des
fichiers de résultats suivis par Git : ce sont des sorties, à distinguer du code du lot C.

## 10. Limites

- **Arbre ajouté tardivement** : un arbre ajouté à une révision de placette existante après un changement de protocole n'est
  pas bloqué en base. Le bloquer exigerait un déclencheur sur `inv.tree_measurement`, ce qui changerait l'empreinte de
  définition vérifiée par D2B1-00d et D2C-00e (tests historiques). **À décider** : accepter la limite (garde au niveau du
  relevé seulement) ou autoriser une mise à jour documentée de ces empreintes. **Décidé par François le 2026-12-07**
  (`5D_D2C_DECISIONS_METIER.md` § 4 ter, décision 1) : limite acceptée en base ; détection de ces arbres dans le moteur au lot F,
  sans toucher aux empreintes.
- **Volumes saisis manuellement** : ils restent possibles en simulation, mais une exécution qui en contient n'est jamais
  désignable comme référence (aucune qualification prévue pour eux). Vérifié le 2026-12-07 : refus dans le moteur
  (`MANUAL_VOLUMES_NOT_QUALIFIED`) et dans la base (0037, `manual_entry_ids` non vide). Règle **confirmée par François le
  2026-12-07** (décision 2).
- Le profil habituel rend les résineux non cubables tant qu'aucun tarif validé « sous écorce » n'existe (R-02 ouverte) :
  message « Aucun tarif validé compatible avec la convention d'écorce choisie n'est disponible. »
- La désignation de référence vérifie les entrées canoniques déclarées par l'exécution et la qualification en vigueur ; elle
  ne recalcule pas les volumes (le recalcul relève de l'orchestrateur D2c.4, non écrit).
- Aucun écran, aucun export PSG : les vues et contrats sont prêts pour les lots suivants.

## 11. Questions encore ouvertes

R-01, R-02, R-03, R-04, R-05, R-08, R-10, R-11 restent ouvertes ; le lot C n'en tranche aucune. Le cubage n'est qu'une partie
de l'application PSG ; stations, pédologie, SRGS, génération PSG restent à poursuivre, et **le module flore reste très loin
d'être terminé** (un très grand nombre d'espèces végétales manque au catalogue).
