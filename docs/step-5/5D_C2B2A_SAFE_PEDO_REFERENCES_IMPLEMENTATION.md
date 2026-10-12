# 5D-C2b2a — Référentiels sûrs et extensions pédologiques minimales

Date : 2026-10-07

**Statut : 5D-C2b2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Statut d'entrée :

- C1 et C2a : validés sous Docker pour leur périmètre technique ;
- C2b1 : audit partiel.

Les résultats Docker exécutés par l'utilisateur sont documentés au § N ; les sorties console ne sont pas reconstituées.

---

## A. Périmètre exécuté

1. Unité **g/cm³** (`g_cm3`, nature `mass_density`).
2. Table **additive** des couches organiques OL / OF / OH (option D de C2b1).
3. **Critère SOL** réglementaire des zones humides : arrêté du 24 juin 2008 modifié, annexe I.
4. Métadonnées WRB / Humusica et statut D-19 : **notes seulement**.
5. Bruand 2004 : **aucune méthode ajoutée** (§ E).

Non exécuté (consigne) :

- D-19 : aucune frontière, aucun polygone, aucune classification ;
- Bruand / SOLHYDRO : aucune table ;
- RP 2008 : aucun corpus structuré ;
- reste de C2b2, C3, B1, D2b, 5D-E ;
- dette `RUNNER_OFFLINE_HARDENING_CANDIDATE`.

## B. Arbitrages utilisateur appliqués

| Arbitrage | Application |
|---|---|
| D-19 : VARIANT_UNRESOLVED, SCIENTIFIC_SPEC_REQUIRED, NON_EXECUTABLE | note ajoutée à `aisne_jamagne_15@1` ; `texture_class_aisne_jamagne_15@1` reste METADATA_ONLY ; aucun code de triangle chargé (C2B2A-M01) |
| Bruand : deux variantes θ1,5 / θ2,0 futures, non exécutables | **non insérées** après audit (§ E) ; modèle à arbitrer |
| Tolérance : aucune universelle ; 2 % non adopté | inchangé (aucune tolérance ajoutée) |
| OL / OF / OH : option D | `core.soil_organic_horizon` (§ G) |
| g/cm³ : autorisé par nouvelle migration ; tests « 21 unités » adaptables | § F |
| Registre C2a (réponse du 2026-10-07) : réutiliser `ref.pedo_method_version` et l'adoption C2a ; C2A-S00 adaptable | méthode zones humides dans le registre C2a ; C2A-S00 adapté (§ H) |
| Encodage du test C2a : restaurer l'UTF-8 propre | § H.2 |

## C. Audit préalable

| Point | Constat |
|---|---|
| Numéro de migration | dernier : `0023_pedo_foundation.sql` → **0024** libre ; ordre des migrations OK (35 fichiers) |
| Migrations historiques | 0001 → 0023 non modifiées (empreintes contrôlées par C2B2A-U04 et § L) |
| Seed 0004b | **généré** depuis `@foret/units` par `tooling/gen-reference-seed.ts` (appelé par `tooling/phase-a-run-all.sh`) : ajouter `g_cm3` au catalogue aurait réécrit 0004b. Correction : champ `seededBy` sur l'unité ; le générateur exclut ces unités. Régénération vérifiée **identique octet pour octet** à 0004b |
| Dépendants du compte d'unités | R56 (`rls_audit.test.sql`), C1-43c (`step5d_c1_soil_observations.test.sql`), C2A-S09 (`step5d_c2a_pedo_foundation.test.sql`), R63 (cohérence seed ↔ catalogue, compare les listes sans compte fixe), U14 (une unité canonique par nature, sans compte fixe) |
| Dépendants du registre de méthodes | C2A-S00 (compte 13 + liste des exécutables) ; C2A-S06 (`ru_bruand_2004%`) ; C2A-H10 (une seule mise à jour auditée de `ref.pedo_method_version` attendue : **aucune mise à jour** de ce registre dans 0024) ; C2A-00b / 00c (tables `pedo_*` comptées : les nouvelles tables ne portent pas ce préfixe) |
| Gardes de nommage figées | C1-00d, C1-36, C1-29b, C1-38, C2A-00d, C2A-00g : noms et colonnes compatibles |

## D. Migration `0024_safe_pedo_references.sql`

| Objet | Nature |
|---|---|
| `ref.unit` + `g_cm3` | insertion |
| `core.soil_organic_horizon` (+ vue `core.soil_organic_horizon_current`, `core.before_soil_organic_horizon()`) | création |
| `ref.pedo_method_version` + `wetland_soil_criterion_arrete_2008@2009-11-25` | insertion (registre C2a) |
| `ref.wetland_soil_rule` | création (provenance des 6 conditions) |
| `core.wetland_soil_criterion_2008(...)` | fonction pure du critère sol |
| `core.wetland_soil_criterion_assessment` (+ `core.before_wetland_soil_criterion()`) | création |
| `core.check_attachment_link_org()` | remplacement additif (2 types ajoutés) |
| `ref.pedo_vocabulary` (notes de `aisne_jamagne_15`, `wrb`, `humusica`) | mise à jour des notes (seul champ autorisé par la garde) |

Mécanismes réutilisés :

- `core.stamp_recorded`, `core.stamp_pedo_decision` (décideur humain posé par la base) ;
- `core.guard_soil_record` (immuabilité, correction par nouvelle ligne) ;
- `core.pedo_method_is_adopted` (adoption C2a) ;
- `ref.guard_pedo_reference`, `audit.capture` ;
- patron RLS à 5 politiques.

## E. Bruand 2004 — audit des variantes et arrêt avant insertion

- Méthodes existantes (0023) : `ru_bruand_2004_texture_horizon@1` et `ru_bruand_2004_texture_horizon_bulk_density@1`.
  Elles varient selon les **entrées** (avec ou sans densité apparente).
- Variantes découvertes en C2b1 : RU haute θ1,5 − θ4,2 et RU basse θ2,0 − θ4,2. Elles varient selon la **définition de
  la capacité au champ** : c'est un axe orthogonal.
- Deux méthodes isolées `BRUAND_2004_RU_THETA_1_5` et `_THETA_2_0` croiseraient mal les deux méthodes existantes : chacune
  serait ambiguë sur la présence de la densité apparente, et l'ensemble compterait 4 méthodes Bruand pour 4 combinaisons
  réelles mal nommées.

**Conformément à la consigne : arrêt avant insertion. Catalogue = 14 méthodes (et non 16).**

Modèles proposés (décision utilisateur) :

| Modèle | Principe | Avantage | Limite |
|---|---|---|---|
| P1 | θ de capacité au champ = **paramètre obligatoire** de chaque méthode Bruand (`specification.fc_potential_options` = θ1,5 / θ2,0 ; valeur exigée dans `pedo_calculation_run.parameters` et figée dans les entrées du résultat) | aucune combinatoire ; registre inchangé | le choix devient une donnée d'exécution, à contrôler par le moteur |
| P2 | 4 versions croisées, ex. `ru_bruand_2004_texture_horizon@theta1.5` / `@theta2.0`, idem avec densité | chaque version est univoque | 4 lignes ; les 2 lignes existantes deviennent des identités sans θ |
| P3 | 2 nouvelles méthodes θ remplaçant (REPLACED) les 2 existantes | — | casse C2A-S06 et C2A-H10 (mise à jour du registre) ; déconseillé |

Recommandation : **P1**. Les deux variantes restent METADATA_ONLY, RIGHTS_REVIEW_REQUIRED et non exécutables dans tous
les cas.

## F. Unité g/cm³

- `g_cm3`, nature `mass_density`, unité canonique de sa nature, facteur 1, symbole `g/cm³` (code UCUM `g/cm3`).
- Aucune conversion vers une autre nature. `kg/m³` n'est pas ajouté : 1 g/cm³ = 1000 kg/m³ serait une conversion intra-nature
  triviale, à ajouter avec l'unité.
- Catalogue TypeScript : nature `mass_density` + unité (`seededBy: '0024_safe_pedo_references'`).
- Les mesures C1 saisies en `unit_as_written = 'g/cm3'` restent telles qu'écrites (aucune rétro-conversion).

## G. Couches organiques (option D)

`core.soil_organic_horizon` contient :

- organisation, propriété, sondage C1 ;
- lignée du sondage et version d'UG, **posées par la base** ;
- nature de la source, localisateur ;
- `designation_as_written` (brut, obligatoire), distinct de `normalized_code` (OL / OF / OH, facultatif, avec
  référentiel versionné) ;
- présence : PRESENT / ABSENT_OBSERVED / NOT_OBSERVED / UNKNOWN ;
- épaisseur (statut, valeur > 0, unité mm ou cm), continuité, confiance, notes ;
- correction par nouvelle ligne.

**Modèle vertical retenu** : référence explicite `ABOVE_MINERAL_SURFACE`. La surface minérale est le zéro.

- Chaque couche a un **rang vertical** : 1 = la plus haute, croissant vers la surface minérale ; un seul rang actif par
  sondage.
- Chaque couche a une **épaisseur positive**.
- Aucune profondeur négative ; les profondeurs C1 (≥ 0) ne sont ni réutilisées ni modifiées. Une profondeur cumulée
  au-dessus de la surface minérale peut se dériver (somme des épaisseurs), mais elle n'est pas stockée.

Après correction du sondage C1, les couches suivent la lignée : la vue `soil_organic_horizon_current` les rattache au
sondage actif.

Aucune forme d'humus n'est créée : pas de MULL / MODER / MOR / AMPHI, pas de normalisation ni d'interprétation
automatique.

## H. Adaptations des tests gelés (avant → après)

### H.1 Comptages

| Contrôle | Fichier | Avant | Après | Raison |
|---|---|---|---|---|
| R56 | `rls_audit.test.sql` | `'21'` | `'22'` | g/cm³ ajouté |
| C1-43c | `step5d_c1_soil_observations.test.sql` | `'NULL|g/cm3|21'` | `'NULL|g/cm3|22'` | idem ; le contrôle (mesure en `unit_as_written`) est inchangé : C1 n'est pas rouvert |
| C2A-S09 | `step5d_c2a_pedo_foundation.test.sql` | `'21|0'` (g/cm³ absent) | `'22|1'` (présent une fois) ; baseline en commentaire | idem |
| C2A-S00 | idem | `'11|13|slope_unit_conversion'`, `string_agg` sans ordre | `'11|14|slope_unit_conversion,wetland_soil_criterion_arrete_2008'`, `ORDER BY method_code COLLATE "C"` ; baseline en commentaire | méthode zones humides (autorisation utilisateur) ; le test vérifie toujours le compte exact et la liste exacte des exécutables |

Non modifiés : U14 (une unité canonique par nature : satisfait) et R63 (cohérence seed ↔ catalogue : listes, pas de compte
fixe).

### H.2 Restauration d'encodage du test C2a

| État | SHA-256 |
|---|---|
| Fichier de l'ordinateur après COLLATE "C" (mojibake, BOM UTF-8, ligne CRLF finale ajoutée) | `fe5ec6f4992e842b7d042236a0235009e70000ab7a9d2e5091cf281286ab1aaa` |
| Même contenu restauré en UTF-8 sans BOM, sans ligne ajoutée (COLLATE "C" conservé) | `6bc898e67858338e9abe419993499a42a4a11d71d15f2e9dfbbf3eeb39dcb298` |
| Final C2b2a (restauré + C2A-S00 + C2A-S09) | 4ab4c8654baca71b4bc923558ea70c99f2c94062a6348c9d17479d918da98969 |

Preuve d'équivalence (script Python, 2026-10-07) :

1. Décodage du fichier de l'ordinateur en UTF-8 avec BOM, réencodage cp1252, décodage UTF-8.
2. Le résultat, sans la ligne finale `\r\n` ajoutée, est **identique octet pour octet** à la version restaurée.

Aucune modification SQL fonctionnelle hors C2A-S00 et C2A-S09. La restauration n'est pas une modification métier.
Origine probable : réenregistrement par un outil Windows en cp1252 (constat, non vérifié).

## I. Critère SOL des zones humides

**Source revérifiée directement sur Légifrance le 2026-10-07** (LEGIARTI000021331766) :

- arrêté du 24 juin 2008 (NOR DEVO0813942A), modifié par l'arrêté du 1er octobre 2009 ;
- annexe I en vigueur depuis le 25 novembre 2009 ;
- points 1.1.1, 1.1.2 et 1.2.2.

Réutilisation : Licence Ouverte (jeu LEGI). Le diagramme GEPPA 1981 n'est pas reproduit (RIGHTS_REVIEW_REQUIRED) : le
moteur n'utilise que les conditions écrites.

| Règle | Classe citée | Condition (texte) | Seuils appliqués |
|---|---|---|---|
| H_HISTIC | H | horizons histiques « débutant à moins de 50 centimètres » de la surface du sol, « d'une épaisseur d'au moins 50 centimètres » | début < 50 ; épaisseur ≥ 50 |
| VI_REDUCTIC_LT_50 | VI c et d | traits réductiques « débutant à moins de 50 centimètres » | < 50 |
| V_REDOXIC_LT_25 | V a à d | traits rédoxiques débutant à moins de 25 cm, « se prolongeant ou s'intensifiant en profondeur » | < 25 et prolongement = OUI |
| IVD_REDOXIC_LT_50_REDUCTIC_80_120 | IV d | rédoxiques débutant à moins de 50 cm, se prolongeant ou s'intensifiant, et réductiques « apparaissant entre 80 et 120 centimètres » | rédoxique < 50 et OUI ; réductique strictement entre 80 et 120 |
| SPECIAL_1_1_2 | — | fluviosols, podzosols : expertise hydrogéomorphologique | EXPERT_REVIEW_REQUIRED |
| ABSENCE_1_2_2 | — | en l'absence des caractéristiques, examiner la végétation ; sondage d'environ 1,20 m | aucune conclusion sur la zone humide |

**Inclusivité des bornes** :

- « moins de » = strict ;
- « au moins » = inclusif ;
- « entre 80 et 120 » : intérieur strict accepté. 80 ou 120 exactement → **EXPERT_REVIEW_REQUIRED** (inclusivité non
  établie par le texte) ;
- réductique débutant entre 50 et 80 cm, avec rédoxique < 50 prolongé : non visé par le texte → EXPERT_REVIEW_REQUIRED.

**Résultats possibles** :

| Résultat | Condition |
|---|---|
| MEETS_SOIL_CRITERION | au moins une règle satisfaite |
| EXPERT_REVIEW_REQUIRED | la seule voie restante est un cas de borne ou d'expertise prévu par le texte |
| NON_EVALUABLE | une donnée nécessaire manque : non observé, inconnu, profondeur atteinte insuffisante pour établir une absence, prolongement inconnu, contexte 1.1.2 inconnu |
| DOES_NOT_MEET_SOIL_CRITERION | seulement si toutes les règles sont établies comme non satisfaites et que le contexte 1.1.2 est déclaré NON |

Distinction : EXPERT_REVIEW_REQUIRED = le texte (ou son ambiguïté) renvoie à un jugement d'expert ; NON_EVALUABLE = des
données manquent.

**Entrées.** Les traits (histiques, réductiques, rédoxiques, prolongement, contexte 1.1.2) sont des **interprétations
déclarées** par une personne : base `HUMAN_JUDGEMENT`, décideur posé par la base. Ils peuvent citer des preuves C1 de la
même propriété. Aucune conversion automatique taches / marbrures → trait rédoxique.

La profondeur atteinte est **copiée de C1** par la base (m → cm), jamais fournie par le client. Les profondeurs sont
déclarées par rapport à la « surface du sol » du texte (`SOIL_SURFACE_AS_DECLARED`). Les épaisseurs organiques ne sont
pas ajoutées automatiquement.

**Portée.** Le résultat ne qualifie ni ne délimite une zone humide : aucune colonne, table ou valeur de type « zone humide
confirmée ». Il est distinct de l'hydromorphie pédologique :

- la méthode produit `WETLAND_SOIL_CRITERION`, absent des sujets de `core.pedo_assessment` ;
- son usage comme interprétation pédologique est refusé (C2B2A-W13) ;
- aucune interprétation pédologique n'est créée ni modifiée.

**Historique.** Correction = nouvelle évaluation, recalculée ; l'ancienne reste conservée. Un sondage C1 remplacé ne peut
plus être cité ; les évaluations antérieures restent.

La méthode `geppa_wetland_assessment@1` de 0023 reste METADATA_ONLY et n'est pas utilisée par le moteur. La marquer
REPLACED aurait exigé une mise à jour du registre, interdite par C2A-H10.

## J. D-19, Bruand, RP 2008, WRB, Humusica

- D-19 : `aisne_jamagne_15` → note VARIANT_UNRESOLVED / SCIENTIFIC_SPEC_REQUIRED / NON_EXECUTABLE ; contenu inchangé
  (METADATA_ONLY, `source_status` BOUNDARIES_NOT_ESTABLISHED) ; aucune frontière.
- Bruand : 2 méthodes METADATA_ONLY / RIGHTS_REVIEW_REQUIRED, inchangées ; aucune table.
- RP 2008 : 4 référentiels METADATA_ONLY, aucun code.
- WRB : note « WRB 2022, 4e édition (IUSS, Vienne), version corrigée 2024 ; licence TO_VERIFY ».
- Humusica : note « Humusica 1, Applied Soil Ecology 122 (2018), articles 4, 5 et 7, DOI de l'article 5 ; licence
  non établie ».
- Aucune correspondance automatique RP 2008 ↔ WRB ↔ Humusica. Aucun nouveau référentiel : 11 référentiels.

## K. Tests et auto-contrôle

`packages/db/test/step5d_c2b2a_safe_pedo_references.test.sql` : **91 contrôles** (une transaction annulée, résidu
C2B2A-99), dont 33 `expect_error`.

| Groupe | Contrôles |
|---|---|
| U01–U04 | g/cm³, 22 unités, 21 unités historiques inchangées, migrations antérieures inchangées |
| M01–M04 | statuts D-19, Bruand, RP 2008, WRB / Humusica |
| W00a–e | méthode, règles et provenance, immuabilité, absence de verdict global et de validation fictive, RLS / audit / garde |
| F01–F26 | moteur : seuils, valeurs exactes aux bornes (24,9 / 25 / 25,1 ; 49,9 / 50 ; 79,9 / 80 / 80,1 / 120 / 120,1 ; épaisseur 49 / 50), traits absents, non observés, inconnus, profondeur insuffisante, expertise 1.1.2 |
| O01–O20 | OL, OF, OH tels qu'écrits ; ordre ; épaisseurs invalides ; absent ≠ non observé ; même organisation ; aucune forme d'humus ; horizons minéraux inchangés ; correction append-only |
| W01–W21 | méthode adoptée, résultat calculé par la base, NON_EVALUABLE, expertise, méthode METADATA_ONLY refusée, entrées incohérentes, preuves, hydromorphie ≠ critère réglementaire, corrections, source C1 corrigée, pièces jointes, audit |
| L01–L09 | RLS, autre organisation, collaboratrice, gardes propriétaire, décideur obligatoire |
| E2E-C2B2A-01 | aucune station, diagnostic, recommandation ; données de test seulement |

`packages/db/scripts/selftest-c2b2a-mutations.sh` (ajouté à `docker/runner/run-db-tests.sh`) : **19/19 mutations
détectées**, témoin 91 contrôles 0 FAIL. Mutations :

- 21 unités ; g/cm³ de mauvaise nature ;
- épaisseur invalide ; couche réécrite ; même organisation retirée ; fuite RLS ; forme d'humus déduite ;
- donnée manquante → négatif ; seuil rendu inclusif ; bornes 80 / 120 forcées ; contexte 1.1.2 ignoré ;
- hydromorphie fusionnée avec le critère réglementaire ; verdict global « zone humide » ;
- D-19 exécutable ; Bruand exécuté ; table Bruand chargée ;
- résultat client conservé ; méthode non adoptée acceptée ; profondeur fournie par le client.

## L. Non-régression locale

Base 1122/1122 (dont C2b2a 91 et les 4 contrôles adaptés) ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19 ; unitaires 245/245 ; Combes 26/26 ; 5B 290/290 (2 BLOCKED historiques, 20 INFO) ; 5C T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; 5D-A PASS. Spatial non exécuté (PostGIS absent). Preuves : `evidence/local-5d-c2b2a-2026-10-07/`.

## M. Droits

- Arrêté de 2008 : texte public, Licence Ouverte ; transcription non revue juridiquement
  (`OFFICIAL_SOURCE_TRANSCRIBED_UNREVIEWED`) ; aucun fichier archivé (pas d'empreinte de fichier).
- Diagramme GEPPA : non reproduit.
- RP 2008, Bruand, Humusica, WRB : aucun contenu reproduit ; licences non inventées.

## N. Validation Docker exécutée par l'utilisateur

Validation exécutée le 2026-10-07 depuis le dépôt canonique.

Premier `run-4d` : **1212/1213**, seul échec `C2B2A-U04` dû à un tri `ORDER BY version` dépendant de la collation. Les empreintes individuelles critiques de 0021, 0022, 0022s et 0023 étaient conformes ; seule l'empreinte agrégée variait. Correction de portabilité du test uniquement : les deux agrégations utilisent désormais `ORDER BY version COLLATE "C"`. Aucune migration historique ni règle métier modifiée.

Résultats finaux Docker :

- `run-4d` : **1213/1213 PASS**, spatial 21/21, search_path 18/18, positions 7/7, D1b spatial 26/26, C1 spatial 15/15 ; mutations D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a **19/19** ; Combes 26/26 ; harnais 4/4 ;
- `run-5b` : **290/290 PASS**, BLOCKED 2 historiques (B16, B34), INFO 20 ; auto-contrôle 13/13 ;
- `run-5c` : T1 **38/38**, T2a **44/44**, T2b **44/44**, T2c **52/52**, empreintes **12/12** ;
- `run-5da` : inventaire **12/12** (632 entrées), auto-contrôle **23/23**, 5D-A1 **10/10**, run-5c interne PASS, empreintes **12/12**.

Preuves : `evidence/docker-5d-c2b2a-2026-10-07/`.

Cette validation est strictement technique : **aucune validation pédologique ni juridique**.
## O. Points ouverts

| Sujet | Bloquant restant |
|---|---|
| D-19 | variante (n° 2 / n° 3 / Jamagne et al. 1977) et source primaire de géométrie |
| Bruand | choix du modèle P1 / P2 ; choix θ1,5 / θ2,0 ; droits AFES / auteurs / INRAE ; règle pour les effectifs < 5 et hors domaine |
| RP 2008 | autorisation d'extraction du minimum fonctionnel (AFES / Quæ) |
| Zones humides | relecture juridique humaine de la transcription ; règle d'inclusivité aux bornes 80 / 120 ; cas des réductiques débutant entre 50 et 80 cm |
| `geppa_wetland_assessment@1` | méthode de 0023 redondante, METADATA_ONLY ; son retrait demande d'adapter C2A-H10 |
| Unités | `kg/m³` non ajouté |
