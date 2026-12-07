# 5D-D2c — Lot G1 : restitution des volumes par le moteur (total partiel, stère, comparaisons)

Date : 2026-12-07. Branche : `feat/d2c-restitution-moteur` (au-dessus de `843948d` : lots C et D validés sous Docker par
François le 2026-12-07). Décisions appliquées : **D2C-D8** (agrégats incomplets), **D2C-D9** (trois décimales), **D2C-D10**
(m³ ≠ stère), **R-04**, **R-10** (précisée : option A) et **R-01**, validées par François le 2026-12-07
(`5D_D2C_DECISIONS_METIER.md` § 4 ter). Mode autonome. Statut : voir `STATUS.md`.

## 1. Objet et périmètre

Le lot G1 donne au moteur `@foret/cubage` une **restitution** fidèle aux décisions, sans modifier aucun calcul :

1. **Total partiel** (D2C-D8, R-04) : quand une partie des arbres de la population n'est pas cubée, le volume des **seuls
   arbres cubés** est restitué en m³, libellé « PARTIEL — arbres cubés seulement », avec les effectifs (inventoriés, cubés,
   non cubés), les motifs par arbre et les limites de représentativité. **Aucune valeur à l'hectare** dès qu'un arbre n'est
   pas cubé. Un volume inconnu n'est jamais compté pour zéro. Les lignes officielles de `computeCubage` (agrégat incomplet
   `NON_EVALUABLE`) ne changent pas : le total partiel est une restitution à part.
2. **Stère** (D2C-D10, R-10 option A) : référentiel **propre** des unités de volume empilé (`ref.stacked_volume_unit`,
   migration 0039 ; miroir `STACKED_VOLUME_UNITS` dans le moteur), distinct de `ref.unit`, **sans facteur de conversion**.
   Conversion bois plein → stère seulement avec un coefficient choisi par le gestionnaire : valeur, **sens explicite**
   (stères par m³ ou m³ par stère), source, contexte, justification, auteur, date — conservé avec le résultat, ainsi que le
   volume d'origine et la marque « partiel » éventuelle. Une valeur à l'hectare n'est jamais convertie.
3. **Comparaisons** (R-01, règles « B + C ») : aucun écart chiffré quand l'écorce n'est pas précisée
   (`BARK_CONVENTION_UNSPECIFIED`), même entre deux définitions identiques ; les définitions sont restituées côte à côte dans
   toute ligne non comparable.
4. **Affichage** (D2C-D9) : trois décimales exactement pour tout volume, le stère compris (« 1 254,320 st »).

Hors périmètre : écrans, rapports, exports PSG (lot G2) ; enregistrement en base des conversions en stères (lot G2) ; lecture
base → moteur (lot F). **Aucun coefficient réel** n'est fourni : les tests emploient un coefficient fictif.

## 2. Fichiers

| Fichier | Nature |
|---|---|
| `packages/db/migrations/0039_stacked_volume_unit.sql` | **nouvelle** migration : référentiel du volume empilé (aucune ancienne migration modifiée) |
| `packages/db/test/step5d_d2c_lotg1_stacked_volume_unit.test.sql` | tests SQL LGS-00 à LGS-02 (8 contrôles) |
| `packages/db/scripts/selftest-lotg1-mutations.sh` | auto-contrôle par mutations de la base (4 mutations) |
| `packages/cubage/src/restitution.ts` | **nouveau** module pur : `volumeSummary`, `volumeSummaries`, `convertToStacked`, `STACKED_VOLUME_UNITS` |
| `packages/cubage/src/engine.ts` | `compareCubage` : règle R-01 et définitions côte à côte |
| `packages/cubage/src/display.ts`, `index.ts` | stère affiché « st » ; export du module |
| `packages/cubage/test/lotg1.test.ts` | tests LG-01 à LG-11 |
| `tooling/inventory/selftest-lotg1-engine-mutations.sh` | auto-contrôle par mutations du moteur (13 mutations) |
| `packages/db/scripts/selftest-{d2b1,d2c,lotc,lotd}-mutations.sh` | préalable : exclusion de 0039 |
| `tooling/pedo/slope-entry-e2e.sh` | PE21 : 50 migrations |
| `docker/runner/run-db-tests.sh` | ajout des deux auto-contrôles du lot G1 |

## 3. Correspondances décisions ↔ code

| Décision | Code | Tests |
|---|---|---|
| D2C-D8 effectifs, motifs, volume des cubés, limites | `volumeSummary` : `inventoried`, `cubed`, `notCubed`, `reasons`, `volume`, `limits`, `label` | LG-01, LG-03 |
| D2C-D8 « jamais un total complet », « inconnu ≠ 0 » | statut `PARTIAL` / `NONE` ; `NO_TREE_CUBED` sans valeur | LG-01, LG-03 |
| R-04 aucune valeur à l'hectare si partiel | `volumePerHa` = `PARTIAL_TOTAL_NO_PER_HA` | LG-01 |
| Totaux avant arrondi (D2C-D9) | somme des volumes internes, formatage ensuite | LG-01, LG-02 |
| Définitions hétérogènes | aucun total partiel (`VOLUME_DEFINITIONS_HETEROGENEOUS`) | LG-04 |
| D2C-D10 / R-10 stère | `ref.stacked_volume_unit` ; `convertToStacked` (coefficient complet exigé, sens explicite, conservé) | LG-06 à LG-09, LGS |
| R-01 comparaisons | `compareCubage` : `BARK_CONVENTION_UNSPECIFIED`, `definitions` côte à côte | LG-10, LG-11 |

## 4. Compatibilité

- `ref.unit` inchangé (22 unités) : tests historiques R56, C1, C2a, C2b2a (empreinte comprise), D2b.1, D2C-00f, LDS-00e
  inchangés. Aucune empreinte historique touchée.
- `computeCubage` inchangé (lignes, empreintes, admissibilité) ; seule `compareCubage` change pour une écorce non précisée
  (cas absent des tests historiques, CUB-30 et CUB-31 inchangés) et ajoute le champ `definitions` aux lignes non comparables.

## 5. Tests

| Groupe | Contenu |
|---|---|
| LG-01 → LG-11 | total partiel, complet, groupes, définitions hétérogènes, inventaire différent ; stère (conversion, refus, partiel, affichage) ; comparaisons R-01 |
| LGS-00 → LGS-02 (8) | structure, RLS forcée, lecture seule, immuabilité, audit ; `ref.unit` inchangé ; refus d'ajout, de modification, de suppression, d'une autre grandeur |
| Mutations moteur (13), base (4) | chaque règle retirée ou affaiblie → au moins un test LG / LGS en échec |

## 6. Limites et questions

- Les conversions en stères ne sont pas encore enregistrées en base (lot G2, avec les exports).
- R-02, R-03, R-05, R-08, R-11 restent ouvertes ; statut de droits des formules Schaeffer ouvert.
- Le cubage n'est qu'une partie de l'application PSG ; **le module flore reste très loin d'être terminé**.

## 7. Résultats

Contrôles locaux (conteneur lancé par l'assistant, PAS la validation Docker de François) :
`evidence/local-5d-d2c-lotg1-docker-2026-12-07/` : run-4d (relance) base **1952/1952**, lot G1 **4/4** (base) et **13/13** (moteur),
lots C et D toujours verts, PE21 (50 migrations), Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ;
tsc 0 erreur ; unitaires **421/421**. Un premier `run-4d` interrompu par la copie (documentation écrite pendant le passage)
et une erreur de typage d'un test sont tracés dans le README des preuves. Validation Docker par François : **EXÉCUTÉE le 2026-12-07, 4/4 PASS** (campagne commune G1 + E, `evidence/docker-5d-d2c-lotg1e-2026-12-07/`) ; mode d'emploi : (§ 8 de
`5D_D2C_LOT_D_MESURES_SUPPLEMENTAIRES.md` pour la marche à suivre ; mêmes quatre commandes).
