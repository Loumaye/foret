# Forêt — système d'information de gestion forestière privée

Étapes 1 et 2 validées (+ ajustements v2.2). Étape 3 (foncier et cartographie) **en cours, non validée** : partie non spatiale testée, partie spatiale écrite mais bloquée par l'absence de PostGIS — voir [`docs/step-3/STATUS.md`](docs/step-3/STATUS.md).
Architecture de référence : document « Architecture v2 — Logiciel de gestion forestière & PSG » (sections A–N).
Compte rendu d'exécution réel : [`docs/phase-a/REPORT.md`](docs/phase-a/REPORT.md).

## Principes appliqués dans le code

- Cœur pur (`core-types`, `units`, `expression`, `inventory-protocol`, `dendro`, `volume-tariff`, `geo-import`) : aucun accès réseau, base, IA, UI ni horloge ; vérifié par `tooling/check-purity.ts`.
- Aucune valeur sylvicole inventée : surfaces de placette, BAF, classes, seuil de recensement, définition de Hdom et tarifs viennent d'une version de protocole ou de tarif **sourcée**. Les valeurs présentes dans `packages/testing` sont synthétiques et marquées comme telles.
- Pas de nombre nu : chaque résultat est une `Measure` (valeur, unité, provenance, méthode versionnée, incertitude éventuelle).
- Pas de résultat silencieux : toute donnée invalide ou absente renvoie `invalid` ou `not_computable` avec un code explicite.
- Multi-organisation dès la première migration : RLS activée **et forcée** sur toute table portant `organization_id`, contexte lié à la transaction et établi uniquement depuis une identité OIDC (`app.set_context_for_subject`) — voir [`docs/security/IDENTITY_BOUNDARY.md`](docs/security/IDENTITY_BOUNDARY.md).

## Lancer la Phase A localement

Prérequis : Node ≥ 22.18 (exécution native du TypeScript), pnpm 10, TypeScript (`tsc`), PostgreSQL 16 avec un rôle superutilisateur accessible par `psql` (variables `PGHOST`, `PGUSER`, `PGPASSWORD` si besoin). PostGIS est optionnel : sans lui, les migrations spatiales sont marquées `NOT_EXECUTED_MISSING_POSTGIS`.

```bash
pnpm install --offline          # lie les paquets du workspace (aucune dépendance externe)
bash tooling/phase-a-env.sh     # Phase A seulement : relie @types/node présent sur la machine
                                # (FORET_TYPES_NODE_DIR=/chemin/vers/@types/node si besoin)
pnpm ci:phase-a                 # typecheck + pureté + tests unitaires + tests base + rapport
```

Commandes séparées : `pnpm typecheck`, `pnpm check:purity`, `pnpm test:unit`, `pnpm test:db`, `pnpm report`, `pnpm gen:seed`.

## Phase B — dès que npm et PostGIS sont accessibles

```bash
# 1. Outillage
pnpm add -D -w typescript @types/node vitest
# 2. Basculer le lanceur de tests (une ligne) :
#    packages/testing/src/test-api.ts → export { describe, it } from 'vitest';
pnpm vitest run
# 3. Base spatiale (exemple Debian/Ubuntu) puis rejouer les tests base :
sudo apt-get install postgresql-16-postgis-3
pnpm test:db                    # applique 0001s/0004s/0005s et exécute spatial.test.sql
# 4. Stack applicative
pnpm add -F @foret/db pg kysely && pnpm add -D -F @foret/db @types/pg
pnpm create next-app apps/web --ts --app && pnpm add -F web maplibre-gl
pnpm add -F api fastify
```

Dépendances qui seront ajoutées : `vitest`, `@types/node`, `pg`, `kysely`, `@types/pg`, `fastify` (+ plugins OpenAPI et OIDC), `next`, `react`, `react-dom`, `maplibre-gl`, `pg-boss`, ESLint + `dependency-cruiser` (remplacent `check-purity.ts`), extension PostgreSQL `postgis`.
