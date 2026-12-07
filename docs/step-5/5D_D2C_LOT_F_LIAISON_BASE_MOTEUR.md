# 5D-D2c — Lot F (D2c.4) : liaison base → moteurs — première partie F1 (rattachement placette → UG, volumes par UG, arbres tardifs)

Date : 2026-12-07. Branche : `feat/d2c-liaison-base-moteur` (au-dessus de `404482c` : lots C, D, G1, E validés sous Docker par
François le 2026-12-07). Décisions appliquées : **D2C-D11** (liaison contrôlée, plein ≠ échantillonnage, aucun double
comptage), **R-05 option A** et la règle « volumes par UG » (§ 4 quater de `5D_D2C_DECISIONS_METIER.md`), **D2C-D8 / R-04**
(total partiel), **décision 1** du 2026-12-07 (arbres ajoutés tardivement : détection dans le moteur). Mode autonome.

## 1. Découpage du lot F

Le lot F est le plus gros du plan. Il est découpé en deux parties livrées séparément :

- **F1 (ce document)** : le **rattachement placette → UG** en base (décision humaine), le calcul pur des **volumes par UG**
  (échantillonnage et plein) sans double comptage, et la **détection des arbres ajoutés tardivement** ;
- **F2 (à suivre)** : l'**orchestrateur** qui lit une campagne en base (arbres, détails de mesure, mesures supplémentaires,
  essences confirmées, placettes, surfaces, protocole de campagne, profil d'écorce, choix de méthodes, rattachements) et appelle
  les moteurs, avec le tableau des correspondances revérifié et un test de bout en bout ; enregistrement des exécutions.

## 2. F1 — contenu

| Élément | Code | Règle |
|---|---|---|
| Rattachement placette → UG | migration **0040** : `inv.plot_management_unit_assignment` + vue `_current` | décision humaine par placette (version d'UG en vigueur de la même propriété, motif, auteur et date posés par la base) ; application à une strate = une décision par placette, placette appartenant à la strate ; `map_suggestion_shown` trace une suggestion de carte, jamais un lien automatique ; une décision en vigueur par placette ; correction = nouvelle décision ; immuable, RLS forcée, audit, garde de portée |
| Volumes par UG | `@foret/cubage` `units.ts` : `unitVolumes` | **échantillonnage** : volume à l'hectare = estimateur du protocole (celui de 4C, réutilisé) sur les seules placettes de l'UG ; nombre de placettes restitué ; erreur-type non calculable sous deux placettes (signalé) ; volume **total** = à l'hectare × surface **validée** par François, sinon non évaluable. **Plein** : somme des arbres de l'UG, aucune valeur à l'hectare. **Partiel** : volume des arbres cubés seulement, ni à l'hectare ni total. Placette rattachée deux fois, décision absente, arbre sans placette, surface validée invalide, autre inventaire : refus. Placettes sans UG listées, jamais réparties |
| Arbres ajoutés tardivement | `@foret/caliper-inventory` `campaign.ts` : `lateAddedTrees` | arbre enregistré à partir de l'entrée en vigueur d'une version de protocole plus récente que celle de son relevé : signalé (jamais supprimé ni déplacé) ; protocole du relevé inconnu ou horodatage illisible : indéterminé, jamais supposé régulier ; horodatages ISO 8601 ou au format de PostgreSQL, avec fuseau |

Aucun seuil (nombre minimal de placettes) n'est inventé : seule la limite statistique de l'erreur-type (au moins deux
placettes) est signalée. Aucune surface n'est supposée.

## 3. Fichiers

| Fichier | Nature |
|---|---|
| `packages/db/migrations/0040_plot_management_unit_assignment.sql` | **nouvelle** migration (aucune ancienne modifiée ; `inv.plot`, `inv.tree_measurement` inchangées) |
| `packages/db/test/step5d_d2c_lotf_plot_unit_assignment.test.sql` | tests SQL LFS-00 à LFS-05 (20 contrôles) |
| `packages/db/scripts/selftest-lotf-mutations.sh` | auto-contrôle par mutations de la base (9 mutations) |
| `packages/cubage/src/units.ts`, `index.ts` | volumes par UG |
| `packages/caliper-inventory/src/campaign.ts` | `lateAddedTrees` (ajout en fin de fichier ; règles du lot C inchangées) |
| `packages/cubage/test/lotf.test.ts`, `packages/caliper-inventory/test/lotf.test.ts` | tests LF-01 à LF-05, LFP-01 à LFP-03 |
| `tooling/inventory/selftest-lotf-engine-mutations.sh` | auto-contrôle par mutations des moteurs (13 mutations) |
| `packages/db/scripts/selftest-{d2b1,d2c,lotc,lotd,lotg1}-mutations.sh` | préalable : exclusion de 0040 |
| `tooling/pedo/slope-entry-e2e.sh` | PE21 : 51 migrations |
| `docker/runner/run-db-tests.sh` | ajout des deux auto-contrôles du lot F |

## 4. Tests

| Groupe | Contenu |
|---|---|
| LF-01 → LF-05 | estimateur restreint aux placettes de l'UG, total seulement si surface validée ; total partiel ; double comptage et placettes sans UG ; refus ; inventaire en plein |
| LFP-01 → LFP-03 | arbre tardif signalé ; instant d'entrée en vigueur ; format PostgreSQL ; situations indéterminées |
| LFS-00 → LFS-05 (20) | structure, RLS, immuabilité, empreinte de `inv.plot` et `inv.tree_measurement` inchangée ; décisions par placette et par strate ; refus (double décision, strate, base, UG d'une autre propriété, motif, campagne) ; corrections ; cloisonnement ; non-régression |
| Mutations base (9), moteurs (13) | chaque garde ou règle retirée → au moins un test en échec |

## 5. Limites

- L'orchestrateur base → moteurs (F2) n'est pas encore écrit : `unitVolumes` et `lateAddedTrees` sont prêts à être appelés.
- La surface validée d'une UG n'a pas encore de place en base : elle sera ajoutée avec F2 (décision de François, tracée).
- R-08 reste ouverte. Le module flore reste très loin d'être terminé.

## 6. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lotf-docker-2026-12-07/` (conteneur lancé par l'assistant, PAS la validation Docker
de François) : run-4d base **1972/1972**, lot F **9/9** (base) et **13/13** (moteurs), tous les autres auto-contrôles PASS, PE21
(51 migrations), Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires
**436/436**. Validation Docker par François : à lancer.
