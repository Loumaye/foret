# 5D-D2c — Lot D : mesures dendrométriques supplémentaires et provenance des mesures (Q-T3)

Date : 2026-12-07. Branche : `feat/d2c-mesures-supplementaires` (au-dessus du commit du lot C `89456f2`). Décision appliquée :
**Q-T3** (`5D_D2C_DECISIONS_METIER.md` § 2, validée le 2026-10-13). Mode autonome demandé par François le 2026-12-07.
Statut : **développé, contrôles locaux complets PASS (y compris les quatre commandes du conteneur lancées par l'assistant
comme contrôles locaux), commité sur la branche du lot** ; validation Docker **par François : EXÉCUTÉE le 2026-12-07, 4/4 PASS** (campagne commune C + D,
`evidence/docker-5d-d2c-lotcd-2026-12-07/`) — validé pour le périmètre technique testé, non validé scientifiquement ni juridiquement.

## 1. Objet et périmètre

Q-T3 demande de prévoir : la hauteur de découpe ou hauteur marchande, la circonférence réellement mesurée à 1,30 m, la
décroissance métrique (DMM) et la provenance des mesures (mesurée sur le terrain, estimée, calculée, importée), avec unités,
méthodes et informations de traçabilité. Ces champs restent **facultatifs** pour les inventaires ordinaires au compas et ne
deviennent obligatoires que lorsqu'une méthode de cubage sélectionnée en a besoin.

Le lot D livre :
- les **données** (moteur `@foret/caliper-inventory` et base, migration 0038) ;
- les **entrées correspondantes du moteur de cubage** (`@foret/cubage` : grandeurs `CUT_HEIGHT`, `CIRCUMFERENCE`, `DMM`,
  provenances admises par la source) ;
- la **fiche de méthode en base** : `ref.check_volume_method_version` admet ces grandeurs avec leurs précisions obligatoires.

Hors périmètre (non réalisé) : toute méthode réelle qui utiliserait ces entrées (lot E : Schaeffer ; DMM fixe CRPF en attente
de l'anomalie A-05) ; la lecture de ces données depuis la base par l'orchestrateur (lot F, D2c.4) ; toute correction de
hauteur, conversion d'écorce ou équivalence entre définitions de découpe. L'« arbre limite retenu / exclu », inscrit au lot D
par le plan, a été **livré au lot C** (D2C-D13) : il n'est pas repris ici.

**Aucune valeur sylvicole, aucun seuil, aucune formule ni conversion n'est introduit.** Les méthodes des tests sont fictives.

## 2. Fichiers

| Fichier | Nature |
|---|---|
| `packages/db/migrations/0038_tree_supplementary_measurements.sql` | **nouvelle** migration (aucune ancienne migration modifiée) |
| `packages/db/test/step5d_d2c_lotd_supplementary_measurements.test.sql` | nouveaux tests SQL LDS-00 à LDS-06 (46 contrôles, transaction annulée) |
| `packages/db/scripts/selftest-lotd-mutations.sh` | nouvel auto-contrôle par mutations de la base (22 mutations) |
| `packages/caliper-inventory/src/types.ts`, `engine.ts` | modifiés : `SupplementaryMeasurements`, provenances, contrôles |
| `packages/cubage/src/types.ts`, `catalogue.ts`, `engine.ts` | modifiés : nouvelles grandeurs d'entrée, provenances admises, traçabilité |
| `packages/caliper-inventory/test/lotd.test.ts`, `packages/cubage/test/lotd.test.ts` | nouveaux tests LDP-01 à LDP-04, LD-01 à LD-10 |
| `tooling/inventory/selftest-lotd-engine-mutations.sh` | nouvel auto-contrôle par mutations des moteurs purs (18 mutations) |
| `packages/db/scripts/selftest-d2b1-mutations.sh`, `selftest-d2c-mutations.sh`, `selftest-lotc-mutations.sh` | préalable : exclusion de 0038 (comme 0037 au lot C) |
| `tooling/pedo/slope-entry-e2e.sh` | PE21 : 49 migrations (note 0038) |
| `docker/runner/run-db-tests.sh` | ajout des deux auto-contrôles du lot D |
| `docs/step-5/5D_D2C_LOT_D_MESURES_SUPPLEMENTAIRES.md` | ce document |

## 3. Correspondances décision ↔ code

| Élément de Q-T3 | Base (0038) | Moteurs purs |
|---|---|---|
| Hauteur de découpe ou marchande | `inv.tree_supplementary_measurement` (`CUT_HEIGHT`) : valeur, unité de longueur, **définition de la découpe** (diamètre fin bout et son unité, ou critère écrit) ; au plus égale à la hauteur totale relevée | `SupplementaryMeasurements.cutHeight` (`valueM`, `cut`) ; entrée `CUT_HEIGHT` avec la découpe de la source : découpe différente → `CUT_DEFINITION_MISMATCH` (aucune équivalence) |
| Circonférence réellement mesurée | **déjà stockable** dans `inv.tree_measurement_detail` (0035 : grandeur `CIRCUMFERENCE`, valeur brute, unité, statut de hauteur) : pas de doublon | `SupplementaryMeasurements.circumference` (`valueCm`, `heightM`) ; entrée `CIRCUMFERENCE` avec la hauteur exigée par la source (`referenceHeightM`) : autre hauteur → `CIRCUMFERENCE_HEIGHT_MISMATCH` ; aucune hauteur de 1,30 m codée en dur |
| Décroissance métrique (DMM) | `DMM` : valeur, unité du diamètre, unité de longueur du dénominateur (aucune unité composée ajoutée : 22 unités) | `SupplementaryMeasurements.dmm` (cm/m) ; entrée `DMM` (`unit`, `perUnit`) : changement d'unités exact du numérateur et du dénominateur |
| Provenance des mesures | colonne `provenance` (`FIELD_MEASURED`, `ESTIMATED`, `CALCULATED`, `IMPORTED`) ; méthode obligatoire si estimée ou calculée ; source obligatoire si importée ; ligne `TOTAL_HEIGHT` = provenance de la hauteur totale **déjà relevée** (valeur égale exigée, jamais dupliquée) | `ProvenanceRecord` ; `acceptedProvenance` de l'entrée (restriction écrite par la source) ; provenance non déclarée = `UNDECLARED`, jamais admise par une restriction ; `TreeVolume.inputProvenance` ; signalement `INPUTS_NOT_FIELD_MEASURED` |
| Facultatif sauf si la méthode l'exige | aucune obligation à l'inventaire (LDS-01c) | inventaire calculé normalement sans ces données (LD-02) ; arbre `NON_EVALUABLE` avec motif seulement pour la méthode qui l'exige (`CUT_HEIGHT_REQUIRED_NOT_MEASURED`, `CIRCUMFERENCE_REQUIRED_NOT_MEASURED`, `DMM_REQUIRED_NOT_MEASURED`) ; jamais de zéro |
| Traçabilité, immuabilité | auteur et date posés par la base ; une seule valeur en vigueur par arbre et grandeur ; correction = nouvelle ligne motivée (`supersedes_id`, `correction_reason`) ; immuable ; audit ; RLS forcée ; garde de portée | empreinte de l'inventaire : inchangée sans données Q-T3 (champ absent), modifiée dès qu'elles existent |
| Fiche de méthode | `ref.check_volume_method_version` remplacée (texte identique, sauf les grandeurs) : `cut` exigé et réservé à `CUT_HEIGHT`, `reference_height_m` à `CIRCUMFERENCE`, `per_unit` (longueur) à `DMM` ; `accepted_provenance` valide et réservé aux grandeurs mesurées tracées ; `AGE` reste inconnu | `validateMethodStructure` : mêmes règles (`METHOD_INPUT_*`) |

Règles de cohérence ajoutées (contrôles d'intégrité, aucune valeur sylvicole) : valeurs strictement positives (DMM ≥ 0) ;
hauteur de découpe ≤ hauteur totale relevée ; deux circonférences différentes pour un même arbre à la même hauteur refusées
(moteur) ; provenance de hauteur totale sans hauteur relevée refusée.

### Correspondances pour le lot F (D2c.4), à revérifier alors

| Moteur | Base |
|---|---|
| `supplementary.totalHeight` | `inv.tree_supplementary_measurement_current` (`TOTAL_HEIGHT`) : `provenance`, `method_description`, `source_reference` |
| `supplementary.cutHeight` | idem (`CUT_HEIGHT`) : `valueM` = `value` × facteur de `value_unit` ; `cut` = `TOP_DIAMETER` (diamètre converti en cm par le référentiel d'unités) ou `DESCRIBED` |
| `supplementary.dmm` | idem (`DMM`) : `valueCmPerM` = valeur convertie (numérateur en cm, dénominateur en m) par le référentiel d'unités |
| `supplementary.circumference` | `inv.tree_measurement_detail` (`CIRCUMFERENCE`, valeur brute, unité, hauteur) : **provenance à établir au lot F** (aucune provenance supposée) |
| Entrées de méthode | JSON `inputs` de `ref.volume_method_version` : `cut` {`kind`, `value_cm`, `description`}, `reference_height_m`, `per_unit`, `accepted_provenance` ↔ `cut` {`kind`, `valueCm`, `description`}, `referenceHeightM`, `perUnit`, `acceptedProvenance` |

## 4. Compatibilité

- 0038 n'ajoute ni colonne, ni déclencheur, ni politique à `inv.tree_measurement` ou `inv.plot` : empreinte de définition
  `579e4ce9…` inchangée (D2B1-00d, D2C-00e, LCS-00d, LDS-00d) ; `ref.content_hash` inchangée ; 22 unités (D2C-00f).
- Les spécifications d'entrées (`caliper-inventory-input/1`, `cubage-input/d2c-lot-c.1`) ne changent pas : les nouveaux champs
  sont absents des relevés antérieurs, dont l'empreinte canonique reste identique à contenu égal (LDP-01). Les versions des
  moteurs passent à `5d-d2c.lot-d.1` (comme au lot C) : une même entrée recalculée porte la version qui l'a calculée.
- Les auto-contrôles antérieurs (D2b.1, D2c, lot C) excluent 0038 de leur préalable ; leurs mutations sur
  `ref.check_volume_method_version` (Z01 → Z06, Z20) s'appliquent toujours au texte remplacé (motifs conservés à l'identique).

## 5. Tests

| Groupe | Contenu |
|---|---|
| LD-01 → LD-10 (`cubage`) | hauteur de découpe (mesurée, absente, définition différente, critère écrit) ; provenance restreinte, libre, non déclarée, admissibilité inchangée ; circonférence (hauteur exigée) ; DMM (cm/m, mm/m, cm/cm) ; fiches de méthode |
| LDP-01 → LDP-04 (`caliper-inventory`) | absence sans effet (empreinte, N, G, aucun champ ajouté) ; provenance complète ; cohérence des valeurs ; deux circonférences |
| LDS-00 → LDS-06 (SQL, 46 contrôles) | structure, RLS forcée, audit, immuabilité, aucun SECURITY DEFINER ; compatibilité (empreintes, unités, règles du catalogue conservées) ; acceptations ; refus (valeur inventée, provenance incomplète, unités, découpe, DMM, zéro, double valeur, arbre inconnu) ; corrections ; catalogue ; cloisonnement ; non-régression |
| Mutations base (22) | chaque garde de 0038 retirée ou affaiblie → au moins un contrôle LDS ciblé en échec |
| Mutations moteurs (18) | chaque règle pure du lot D retirée ou affaiblie → au moins un test LD / LDP en échec |

## 6. Limites

- Aucune méthode réelle n'utilise encore ces entrées ; le lot D ne charge, n'active ni ne qualifie aucun tarif.
- La provenance de la circonférence lue dans `inv.tree_measurement_detail` et la lecture de ces données par l'orchestrateur
  relèvent du lot F.
- **Provenance et volume de référence — décidé par François le 2026-12-07** (décision 3, `5D_D2C_DECISIONS_METIER.md` § 4 ter) :
  la source décide (`acceptedProvenance`) ; sinon le volume est calculé, la provenance est tracée par arbre et le
  résultat porte le signalement `INPUTS_NOT_FIELD_MEASURED` ; l'admissibilité comme référence n'est pas modifiée (LD-07).
- Pas d'écran ni d'export.

## 7. Questions encore ouvertes

R-02, R-03, R-05, R-08, R-11 restent ouvertes ; le lot D n'en tranche aucune. R-01, R-04 et R-10, ainsi que les deux questions de
clôture du lot C, ont été tranchées par François le 2026-12-07 (`5D_D2C_DECISIONS_METIER.md` § 4 ter). Le cubage n'est qu'une partie de
l'application PSG ; **le module flore reste très loin d'être terminé**.

## 8. Résultats et commandes Docker

Voir `evidence/local-5d-d2c-lotd-docker-2026-12-07/` (contrôles locaux lancés par l'assistant dans le conteneur, PAS la
validation Docker de François) : run-4d base **1944/1944**, lot D **22/22** (base) et **18/18** (moteurs), lot C 32/32 et
28/28, PE21 (49 migrations), Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ;
unitaires **410/410**. Le README des preuves trace une correction de typage du test LDP-01 faite après les quatre commandes.

À lancer par François, une commande à la fois (validation officielle) :

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

Attendu dans `run-4d` : base sans FAIL (contrôles LDS compris), « AUTO-CONTRÔLE lot D (base) : PASS (… 22/22 mutations
détectées) », « AUTO-CONTRÔLE lot D (moteurs purs) : PASS (… 18/18 mutations détectées) », lot C 32/32 et 28/28, PE21 (49
migrations), Combes 26/26. `run-5b`, `run-5c`, `run-5da` identiques à la référence (empreintes figées 12/12).
