# Étape 4 — Inventaire : statut

**4A : VALIDÉE (Docker PostGIS, 295/295, SG 7/7). 4B : VALIDÉE. 4C : VALIDÉE (révision 2, Docker PostGIS 2026-10-03 : 309/309, spatial 21/21, search_path 18/18, spatial étape 4 7/7, 0013 appliquée, idempotence OK ; `docs/step-4/evidence/docker-postgis-4c-r2-2026-10-03/`). 4D : VALIDÉE (Docker PostGIS 2026-10-03 : 309/309, 21/21, 18/18, 7/7 ; bout en bout 26/26 ; harnais 4/4 ; `docs/step-4/evidence/docker-postgis-4d-2026-10-03/`). Étape 4 close : `docs/step-4/CLOTURE_ETAPE4.md`.**

Schéma : `docs/step-4/4A_SCHEMA_PROPOSE.md` (révision 3 ; le § 7 prévaut).

| Élément | Statut | Preuve |
| --- | --- | --- |
| 0010 — référentiels versionnés plateforme/organisation (schémas de classes, conventions avec diamètre représentatif, protocoles et décisions de version, estimateurs, Hdom, tarifs, typologies) ; descriptions déclarées PSG | TESTED | RF01–RF23, RF02b, RF13b, DS01 |
| 0011 — campagnes, lots, sessions, strates, placettes (identité + révisions immuables), colonnes imprimées, comptages, mesures arbre par arbre, interprétations de libellés, groupes d'affectation, décisions de calcul, valeurs historiques, constats | TESTED | IN01–IN23, AS01–AS14, SL01–SL05, PD01–PD02, HV01, IR01–IR05 |
| 0012 — exécutions (hash vérifié en base), résultats avec méthode, provenance et incertitude, garde-fous G/Dg/Hdom/volume, validations, comparaison historique | TESTED | CR01–CR22, CR04b |
| 0011s — position des placettes (Lambert-93, jamais inventée) | TESTED (Docker PostGIS) | SG01–SG07 |
| Contrôle d'ordre des migrations (colonnes des CREATE TABLE prises en compte) | TESTED | `tooling/check-migration-order.ts` |
| Construction de `inputs_canonical` (contenu métier, sans UUID/auteur/date), `inputs_hash`, `provenance_snapshot` ; invariance et sensibilité du hash | TESTED | IE40–IE44 ; K02–K05, K08 (deux reconstructions complètes de la base, même empreinte) |
| Import Combes 4B : 53 placettes, 753 comptages, 2 702 tiges, 1 989 valeurs historiques, 108 constats | TESTED (base de développement) | Contrôle de concordance classeur ↔ base 23/23 (`tooling/inventory/check_combes_concordance.py`) ; rapport `IMPORT_COMBES_4B.md` |
| Chaîne d'import (extracteur Python + openpyxl, chargeur SQL) | IMPLEMENTED_NOT_RUNTIME_TESTED en CI | Exécutée sur le jeu réel ; tests automatisés dans 4D. L'extracteur est un outil de développement hors pile cible (lecture .xlsx) |
| 0013 — couverture des résultats agrégés (politique strict / usable_plots_only) ; fondement des décisions de protocole (`human_decision` / `inferred_from_source` avec preuve) | TESTED (Docker PostGIS, 309/309) | CV01–CV14, CR11 |
| Moteur pur `@foret/inventory-engine` : cohortes, surfaces, N/ha, parts, deux estimateurs typés (`area_weighted`, `mean_per_plot`), erreurs-types, couverture, règle de total, NOT_COMPUTABLE | TESTED | IE01–IE44 (35 contrôles, cas calculés à la main) ; PE01–PE07 (types d'estimateur, non-régression) |
| Calcul Combes : 2 exécutions append-only (strict, usable_plots_only), 13 721 résultats chacune | TESTED (base de développement) | K01–K44 (33/33) recalculés en Python ; tables 4B inchangées (K06) ; comparaison à sujet compatible (K43–K44) ; rapport `CALCUL_COMBES_4C.md` |
| Règle de total de fiche | v2 : inferred_from_source (277/277) ; v1 : non établie | Le classeur ne porte aucun total de fiche v1 |
| G/ha, Dg, Dm, part en G sur Combes | NOT_COMPUTABLE (voulu) | Aucune convention de classes validée |
| Hdom, volume | NOT_COMPUTABLE (voulu) | Aucune hauteur, aucun tarif |

## Exécution Docker attendue

`docker compose run --rm runner run-db-tests` :

- 0 FAIL ;
- `Tests spatiaux : 21/21 PASS` ;
- `Non-régression search_path PostGIS : 18/18 PASS` ;
- `Tests spatiaux étape 4 (positions de placettes) : 7/7 PASS`.
- Après 0013 : **309/309 PASS** sous Docker (exécution de l'utilisateur, 2026-10-03).

## Décisions Combes en vigueur (4C validée)

- Règle de total de fiche : v2 `plot_total_semantics = sum_of_printed_columns` (`inferred_from_source`, 277/277) ; v1 `PLOT_TOTAL_RULE_NOT_ESTABLISHED` tant qu'aucune preuve ni décision humaine explicite n'existe ; aucune extrapolation v2 → v1.
- N/ha par libellé calculables quand les autres conditions le permettent ; total toutes essences v1 non calculable.
- Pente `unknown`, convention de classes inconnue, aucune interprétation d'essence confirmée, estimateur de référence Σn/Σs (`area_weighted`), `strict` par défaut.

## 4D — automatisation (VALIDÉE)

| Élément | Statut | Preuve |
| --- | --- | --- |
| Chaîne Combes paramétrée sans étape manuelle (sources → étape 3 → import 4B → calcul 4C) | TESTED (Docker PostGIS + local) | `tooling/e2e/combes-chain.sh` ; reconstructions A et B : import 23/23, calcul 33/33 |
| Non-régression de bout en bout : deux reconstructions indépendantes, référence validée (53 / 753 / 2 702, empreintes du brut, empreintes d'entrée et de résultats, NOT_COMPUTABLE, comparaison) | TESTED (Docker PostGIS + local) | `tooling/e2e/combes-e2e.sh`, CE01–CE21, CE90–CE94 : 26/26 PASS |
| Invariance des données brutes pendant le calcul | TESTED (Docker PostGIS + local) | CE18–CE19 |
| Hash déterministe sur deux reconstructions complètes | TESTED (Docker PostGIS + local) | CE90–CE91 |
| RLS / audit / immuabilité sur la base réelle | TESTED (Docker PostGIS + local) | CE21, CE92–CE94 |
| Auto-contrôle du harnais (sources absentes, source modifiée, brut modifié, résultat modifié) | TESTED (Docker PostGIS + local) | `tooling/e2e/selftest-e2e.sh`, ST01–ST04 : 4/4 PASS |
| Même chaîne sous Docker PostGIS (Python 3.11, poppler 22.12, openpyxl 3.1.5) | TESTED (Docker PostGIS, exécution de l'utilisateur 2026-10-03) | `run-4d` : 309/309, 21/21, 18/18, 7/7, 26/26, 4/4 ; pdftotext 22.12 identique à la référence |
| Moteur sylvicole, règles CNPF/SRGS | NOT_STARTED (hors 4D) | — |
