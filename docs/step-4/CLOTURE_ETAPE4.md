# Clôture de l'étape 4 — Inventaire

Étape 4 **close** le 2026-10-03. Les quatre sous-étapes sont validées par l'utilisateur sur exécution Docker
(PostgreSQL 16 + PostGIS 3.4). Ce document résume ce qui est acquis, ce qui reste ouvert et ce qui est hors périmètre.

## 1. Bilan par sous-étape

| Sous-étape | Contenu | Preuve de validation |
| --- | --- | --- |
| **4A — schéma** | Migrations 0010 (référentiels versionnés plateforme/organisation : schémas et conventions de classes, protocoles et décisions de version, estimateurs, Hdom, tarifs), 0011 (campagnes, strates, placettes et révisions immuables, colonnes imprimées, comptages, mesures arbre par arbre, libellés et interprétations, groupes d'affectation, valeurs historiques, constats), 0011s (positions de placette, jamais inventées), 0012 (exécutions avec empreinte vérifiée en base, résultats avec méthode, provenance, incertitude, garde-fous G/Dg/Hdom/volume) | Docker 295/295, SG 7/7 |
| **4B — import réel Combes** | Classeur entier classé cellule par cellule ; 53 placettes (42 v1 grille 10→90, 11 v2 grille 5→85), 456 colonnes imprimées, 753 comptages, 2 702 tiges, 1 989 valeurs Excel historiques séparées, 108 constats ; libellés conservés tels qu'écrits ; rien de confirmé, aucune position, aucune fiche inventée | Concordance classeur ↔ base 23/23 |
| **4C — moteur de calcul** | Moteur pur `@foret/inventory-engine` : comptages traités comme cohortes, surfaces (saisie, π R² × fraction sans pente, sinon indéterminée), N/ha par placette/libellé/classe, deux estimateurs typés (`area_weighted` = Σn/Σs, référence Combes ; `mean_per_plot`), erreurs-types, couverture obligatoire (`strict` par défaut), règle de total de fiche, NOT_COMPUTABLE motivés ; `inputs_canonical` / `inputs_hash` / `provenance_snapshot` ; résultats append-only ; migration 0013 (couverture, fondement `human_decision` / `inferred_from_source`) ; comparaison Excel/PSG à sujet compatible | Docker 309/309, 21/21, 18/18, 7/7 ; contrôles Combes 33/33 |
| **4D — automatisation** | Chaîne unique sources → étape 3 → 4B → 4C ; non-régression sur deux reconstructions indépendantes contre une référence d'agrégats versionnée ; déterminisme ; invariance des données brutes ; RLS / audit / immuabilité sur la base réelle ; auto-contrôle du harnais par mutation ; runner Docker `run-4d` | Docker : bout en bout 26/26, harnais 4/4, reconstructions A et B 23/23 + 33/33 |

Résultats Combes de référence (politique `strict`, estimateur Σn/Σs, libellés tels qu'écrits) : par exemple
Doulgas 280,8 tiges/ha (Futaie douglas adulte), Chêne 175,6 tiges/ha (Jeune futaie de chêne chétif, identique à
la cellule Excel Z46). Aucun N/ha toutes essences n'est calculé en `strict` (voir § 2).

## 2. Décisions toujours ouvertes

| Sujet | État actuel | Effet | Ce qui la lèverait |
| --- | --- | --- | --- |
| **Pente** (8 placettes v2 à rayon : Aulnaie ×2, Futaie adulte de chêne ×2, robinier ×4) | `slope_correction = unknown` ; formule Excel non reprise | surfaces `PLOT_AREA_UNDETERMINED` ; Aulnaie, chêne adulte, robinier non calculables en `strict` | protocole écrit ou décision humaine sur la mesure (distance horizontale ou correction) |
| **Conventions de classes** (grilles 10→90 et 5→85) | aucune convention ACTIVE | G/ha, Dg, Dm, part en G `DBH_CLASS_CONVENTION_NOT_VALIDATED` | source établissant bornes et diamètre représentatif, validée par une personne |
| **Interprétations d'essences** (17 libellés, interprétations toutes `candidate`) | aucune `confirmed` | composition par essence canonique `NO_CONFIRMED_SPECIES_INTERPRETATION` ; comparaisons PSG `SUBJECT_UNCONFIRMED` | confirmation humaine libellé par libellé (ex. Doulgas, Douglas sec, Merisier BE/BO, Meurisier, Chêne) |
| **Total de fiche v1** (42 fiches) | `PLOT_TOTAL_RULE_NOT_ESTABLISHED` ; v2 `inferred_from_source` (277/277) ; aucune extrapolation v2 → v1 | totaux, classes, parts des fiches v1 non calculables | preuve sur la source v1 ou décision humaine explicite |
| **Hdom** | aucune hauteur mesurée | `NO_HEIGHT_DATA` | campagne de hauteurs et définition de Hdom |
| **Volume** | aucun tarif ACTIVE | `NO_ACTIVE_TARIFF` | tarif de cubage sourcé et validé |

Restent aussi non confirmés : les rattachements strate → type du PSG (dont le robinier, avec deux candidats) et
placette → parcelle / unité de gestion. Il n'y a ni position GPS de placette, ni surface de strate validée, donc
aucun total de strate ni de campagne.

## 3. Hors périmètre, explicitement

- Moteur sylvicole et règles CNPF / SRGS (phase suivante : corpus de règles, architecture soumise à validation).
- Données spatiales Combes : aucune géométrie réelle (pas de fichier SIG) ; cartes MapLibre (npm indisponible).
- Interface et API (Next.js, Fastify, Kysely) : non commencées ; tests sous `node:test`, pas Vitest.
- Identité réelle (OIDC) : comptes locaux de développement ; chiffrement de `owner_private` non fait (aucune donnée personnelle du propriétaire en base).
- Totaux de strate ou de campagne, extrapolation à la surface de strate : non calculés (surfaces Excel = comparaison seulement).
- Correction des anomalies du classeur Excel (décalages de lignes, regroupements de libellés) : relevées, jamais corrigées.
- Intégration continue hébergée : les exécutions Docker sont lancées à la main sur le poste de l'utilisateur.

## 4. Reproduire

```
docker compose build runner
docker compose run --rm runner run-4d      # tests base + chaîne Combes de bout en bout (sources dans data/combes)
```

Documents : `4A_SCHEMA_PROPOSE.md`, `../../data/combes/inventaire/out4b/IMPORT_COMBES_4B.md` (hors dépôt),
`4C_ENGINE.md`, `4D_AUTOMATION.md`, `STATUS.md`, preuves dans `evidence/`.
