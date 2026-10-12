# apps/ — Phase B

Aucune application n'est créée en Phase A : Next.js, Fastify et MapLibre ne sont pas installables sans accès npm, et aucun module de substitution n'est fourni.

Structure prévue (architecture v2, section K) :

```text
apps/
├─ web/     Next.js (App Router) — écrans, carte MapLibre, brouillon local IndexedDB
├─ api/     Fastify + contrats OpenAPI — authentification OIDC, TenantTransactionRunner (packages/db/src/ports.ts)
└─ worker/  tâches longues (pg-boss) — génération PSG, exports, imports, partitions d'audit
```

Contrats déjà fixés pour l'API : `packages/db/src/ports.ts` (contexte d'organisation, transaction, journal d'accès).
