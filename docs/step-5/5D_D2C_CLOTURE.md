# 5D-D2c.1 → D2c.3 — Inventaire au compas et module de cubage : clôture technique (préparation, 2026-10-12)

**5D-D2c.1 → D2c.3 — IMPLÉMENTATION TECHNIQUE TERMINÉE POUR LE PÉRIMÈTRE TESTÉ ; CAMPAGNE DOCKER PASS (4/4) SUR CE
PÉRIMÈTRE ; MODULE DE CUBAGE NON OPÉRATIONNEL EN PRODUCTION (AUCUN TARIF RÉEL, LIAISON BASE → MOTEURS NON FAITE).**

Document de préparation : aucun commit, push, fusion ni tag. Branche `feat/inventaire-compas-cubage`, issue de `27718dd`
(tag `baseline-5d-d2b1-2026-10-12`). Conception et détail : [`5D_D2C_COMPAS_CUBAGE.md`](5D_D2C_COMPAS_CUBAGE.md).

## A. Sous-lots

| Sous-lot | Contenu | État |
|---|---|---|
| D2c.1 — inventaire au compas | `@foret/caliper-inventory` (pur) | implémenté, testé localement et sous Docker |
| D2c.2 — catalogue de cubage | `@foret/cubage` (catalogue, utilisabilité) + migration 0036 | implémenté, testé localement et sous Docker |
| D2c.3 — choix, calcul, comparaison | `@foret/cubage` (choix explicite, volumes, agrégats, comparaison, empreinte) | implémenté, testé localement et sous Docker |
| D2c.4 — liaison base → moteurs → enregistrement | orchestrateur, correspondance des relevés stockés | **REPORTÉ, non commencé** (décision D2C-D11) |

## B. Fonctionnalités effectivement implémentées

- **Compas** : inventaire en plein et placettes de surface fixe ; effectifs relevés ; effectifs de population par essence,
  classe, essence × classe ; surface terrière dans le périmètre ; statistiques de diamètre de l'échantillon ; N/ha, G/ha,
  Dg/ha seulement avec seuil déclaré, surface horizontale connue et estimateur explicite (estimateurs 4C réutilisés) ;
  diamètre utilisable seulement à la hauteur de référence ; **une classe lue n'est jamais une mesure** ; diamètre
  représentatif seulement par convention ACTIVE, marqué approximation ; essences absentes ou inconnues comptées à part.
- **Cubage** : méthodes versionnées (8 familles) avec source, droits, statut scientifique, essences, territoires,
  entrées, domaine, définition exacte du volume (nature, écorce, découpe), contenu formule ou table ; choix **explicite** et
  motivé (tous les arbres, essence, groupe) ; volumes saisis identifiés ; NON_EVALUABLE motivé (pas de choix, choix
  ambigu, essence non couverte, hors domaine, hauteur absente, droits ou statut insuffisants, contenu non chargé…) ;
  agrégats sans total partiel ni mélange de définitions ; comparaison de deux simulations d'un même inventaire seulement à
  définition identique ; empreintes de reproductibilité ; démonstration synthétique `tooling/inventory/demo-compas-cubage.ts`.

## C. Migration nouvelle

`0036_volume_method_catalogue.sql` (seule migration ajoutée ; 0001 → 0035 inchangées ; 47 fichiers) :
`ref.volume_method_version`, `inv.volume_method_assignment` (+ vue `volume_method_assignment_current`),
`inv.volume_manual_entry`, `inv.volume_calculation_run`, `inv.volume_calculated_value` ; RLS forcée, audit, immuabilité,
garde de portée SECURITY INVOKER, aucune fonction SECURITY DEFINER ; `ref.content_hash` inchangée ; aucune méthode chargée.

## D. Résultats Docker (exécution par François, 2026-10-12)

Preuves : [`evidence/docker-5d-d2c-2026-10-12/`](evidence/docker-5d-d2c-2026-10-12/) — copies des fichiers de résultats
régénérés par le runner, avec `SHA256SUMS.txt`. **Aucun journal console brut n'est présent dans le dépôt** ; les codes de
sortie 0 sont rapportés par l'utilisateur.

| Commande | Résultat lu dans les fichiers de résultats |
|---|---|
| `run-4d` | 47 migrations, `0036` APPLIED, seconde passe idempotente ; base **1821/1821** (dont 91 D2C) ; mutations SQL D2c **20/20** ; mutations moteurs compas + cubage **29/29** ; tous les auto-contrôles historiques PASS (dont D2b.1 32/32, CA-24) ; Combes **26/26** |
| `run-5b` | **290/290** PASS ; BLOCKED 2 préexistants (B16, B34, relations SER ↔ communes) ; INFO 20 ; auto-contrôle **13/13** |
| `run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées **12/12** (fichiers réécrits par le passage `run-5c` enchaîné dans `run-5da` : voir le README des preuves) |
| `run-5da` | 5D-A1 **10/10** ; inventaire 5D-A **12/12** ; **23/23** altérations détectées ; run-5c PASS ; empreintes figées **12/12** |

**« 4/4 Docker PASS » ne porte que sur le périmètre effectivement testé** : moteurs purs sur données synthétiques, gardes
de la base 0036 sur données synthétiques, non-régression des lots antérieurs.

## E. Non-régression

Tous les contrôles antérieurs repassent (1730 contrôles base antérieurs, 14 auto-contrôles SQL, moteurs pédologiques et de
mesure, 5D-C2c / C2d / C2e avec PE21 mis à jour à 47 migrations, D2b.1, Combes 26/26, 5B, 5C, 5D-A). Les 12 empreintes
figées 5C sont intactes (`frozen-5c.*`, `frozen-after-5da.jsonl` identiques à `27718dd`). Aucune donnée Combes, aucune
règle SRGS, aucun corpus botanique modifiés.

## F. Ce qui n'est PAS validé

- **Aucun tarif réel de cubage n'est intégré** ; Schaeffer, Algan, Chaudé, IGN, équations publiées et tarifs locaux restent
  NON CHARGÉS (sources, éditions, droits et définitions des volumes à acquérir).
- **Les tests de cubage utilisent des références synthétiques** (`SYNTHETIC_TEST_ONLY`), sans valeur sylvicole.
- Aucune validation scientifique, juridique ni humaine ; aucun audit indépendant du code.
- La base ne réévalue pas les formules de cubage : l'exactitude repose sur le moteur pur et ses tests.

## G. Limitations et points d'attention

- **D2c.4 (liaison base de données → moteurs) est reporté** : les tables 0036 ne sont pas encore alimentées depuis les
  relevés stockés.
- **Les décisions D2C-D1 à D2C-D13 restent à examiner** (`5D_D2C_COMPAS_CUBAGE.md` § I) ; les choix appliqués sont les plus
  prudents.
- **Le moteur historique `@foret/dendro` conserve son fonctionnement antérieur** : son volume sélectionne automatiquement
  un tarif ACTIVE (`selectTariff`) ; le nouveau moteur `@foret/cubage` impose un choix explicite. Les deux coexistent ;
  l'alignement ou le retrait du volume de `dendro` est à décider.
- **Le relascope reste prévu dans D2b.2** ; pente D2b.3, campagnes D2b.4, métriques génériques D2b.5 : non commencés.
- Pas de placettes concentriques, de classement en produits, de découpe, d'interface ni d'API.
- **Les autres modules forestiers ne sont pas déclarés terminés**, notamment le corpus botanique (pilote incomplet),
  la station, la pédologie, les diagnostics et la chaîne complète du PSG.

## H. Travaux restants

1. Arbitrer D2C-D1 → D2C-D13 (en priorité D2C-D11, préalable à D2c.4).
2. D2c.4 : orchestrateur base → compas → cubage → enregistrement, avec tests de bout en bout.
3. Acquisition, vérification et droits d'au moins une méthode de cubage réelle, puis activation humaine.
4. Décider du sort du volume automatique de `@foret/dendro`.
5. D2b.2 → D2b.5, puis 5D-D3 (diagnostics).
