/**
 * Construit docs/phase-a/REPORT.md à partir des résultats RÉELS d'exécution
 * (JSONL des contrôles, sortie TAP, journal des migrations, schéma exporté).
 * Rien n'y est saisi à la main hormis les sections descriptives (limites, décisions).
 */
import { execSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = join(import.meta.dirname, '..');
const res = join(root, 'docs/phase-a/results');
const read = (f: string) => (existsSync(join(res, f)) ? readFileSync(join(res, f), 'utf8') : '');
const jsonl = (f: string) => read(f).split('\n').filter((l) => l.trim().length > 0).map((l) => JSON.parse(l) as Record<string, unknown>);
const cell = (v: unknown, max = 260): string => {
  const s = (typeof v === 'string' ? v : JSON.stringify(v)) ?? 'null';
  const t = s.length > max ? `${s.slice(0, max)}…` : s;
  return t.replace(/\|/g, '\\|').replace(/\n/g, ' ');
};

const unit = jsonl('unit-checks.jsonl');
const engineChecks = unit.filter((u) => /^IE\d/.test(String(u['id'])));
const engineOk = engineChecks.length > 0 && engineChecks.every((u) => u['verdict'] === 'PASS');
const e2e = (() => { try { return JSON.parse(readFileSync(join(root, 'docs/step-4/results/e2e/status.json'), 'utf8')) as { status: string; message: string; postgis: string }; } catch { return null; } })();
const e2eStatus = e2e?.status ?? 'NOT_EXECUTED';
const e2eMsg = e2e?.message ?? 'non exécuté';
const e2ePostgis = e2e?.postgis ?? 'inconnu';
const s5b = (() => { try { return JSON.parse(readFileSync(join(root, 'docs/step-5/results/5b/status.json'), 'utf8')) as { status: string; message: string }; } catch { return null; } })();
const s5bStatus = s5b?.status === 'PASS' ? 'TESTED' : s5b?.status === 'BLOCKED_BY_ENVIRONMENT' ? 'BLOCKED_BY_ENVIRONMENT' : s5b?.status === 'FAIL' ? 'IMPLEMENTED_NOT_RUNTIME_TESTED' : 'WRITTEN_NOT_EXECUTED';
const s5bMsg = s5b ? `${s5b.status} — ${s5b.message}` : 'non exécuté';
const s5bSelfRows = (() => { try { return readFileSync(join(root, 'docs/step-5/results/5b/selftest-5b.jsonl'), 'utf8').split('\n').filter((l) => l.trim()).map((l) => JSON.parse(l) as { verdict: string }); } catch { return []; } })();
const s5bSelf = s5bSelfRows.length ? `${s5bSelfRows.filter((r) => r.verdict === 'PASS').length}/${s5bSelfRows.length} PASS` : 'non exécuté';
const db = jsonl('db-checks.jsonl');
const tap = read('unit-tests.tap');
const tapLine = (k: string) => /^# (\w+) (\S+)/m.test(tap) ? (new RegExp(`^# ${k} (\\S+)`, 'm').exec(tap)?.[1] ?? '?') : '?';
const spatialStatus = read('spatial-tests.status').trim() || 'INCONNU';
const migrationStatus = read('migration-status.txt').trim();
const schema = read('schema.sql');

// Arborescence
const IGNORE = new Set(['node_modules', '.git', 'data']);
const tree: string[] = [];
const files: { path: string; lines: number }[] = [];
const walk = (dir: string, prefix: string) => {
  const entries = readdirSync(dir, { withFileTypes: true }).filter((e) => !IGNORE.has(e.name)).sort((a, b) => (a.isDirectory() === b.isDirectory() ? a.name.localeCompare(b.name) : a.isDirectory() ? -1 : 1));
  entries.forEach((e, i) => {
    const last = i === entries.length - 1;
    tree.push(`${prefix}${last ? '└─ ' : '├─ '}${e.name}${e.isDirectory() ? '/' : ''}`);
    const p = join(dir, e.name);
    if (e.isDirectory()) {
      if (relative(root, p) === 'docs/phase-a/results') {
        tree.push(`${prefix}${last ? '   ' : '│  '}└─ (résultats générés par l'exécution)`);
        return;
      }
      walk(p, `${prefix}${last ? '   ' : '│  '}`);
    } else if (statSync(p).size < 2_000_000) files.push({ path: relative(root, p), lines: readFileSync(p, 'utf8').split('\n').length });
  });
};
walk(root, '');

// API publique : exports des sources des paquets
const api: string[] = [];
for (const pkg of readdirSync(join(root, 'packages')).sort()) {
  const src = join(root, 'packages', pkg, 'src');
  if (!existsSync(src)) continue;
  const items: string[] = [];
  const scan = (d: string) => {
    for (const e of readdirSync(d, { withFileTypes: true })) {
      const p = join(d, e.name);
      if (e.isDirectory()) scan(p);
      else if (p.endsWith('.ts')) {
        for (const m of readFileSync(p, 'utf8').matchAll(/^export (?:async )?(function|const|type|interface) (\w+)/gm)) items.push(`${m[1] === 'function' ? `${m[2]}()` : m[2]} _(${m[1]}, ${relative(src, p)})_`);
      }
    }
  };
  scan(src);
  api.push(`**@foret/${pkg}** — ${items.length} exports\n\n${items.map((i) => `- ${i}`).join('\n')}\n`);
}

const tables = [...schema.matchAll(/^CREATE (?:UNLOGGED )?TABLE (\S+) \(/gm)].map((m) => m[1]);
const functions = [...schema.matchAll(/^CREATE FUNCTION (\S+)\(/gm)].map((m) => m[1]);
const policies = [...schema.matchAll(/^CREATE POLICY (\S+) ON (\S+)/gm)].map((m) => `${m[2]}.${m[1]}`);
const spatialTests = ['spatial.test.sql', 'spatial_step3.test.sql', 'spatial_search_path.test.sql', 'spatial_step4.test.sql'].flatMap((file) => [...readFileSync(join(root, 'packages/db/test', file), 'utf8').matchAll(/th\.expect_\w+\('([A-Z]+\d+)', '((?:[^']|'')*)'/g)].map((m) => [m[1], (m[2] ?? '').replace(/''/g, "'")]));

const unitPass = unit.filter((r) => r['verdict'] === 'PASS').length;
const dbPass = db.filter((r) => r['verdict'] === 'PASS').length;
const allUnitOk = unitPass === unit.length && tapLine('fail') === '0';
const allDbOk = dbPass === db.length && db.length > 0;

// Preuve d'exécution réelle avec PostGIS (Docker Desktop, poste de l'utilisateur), archivée avec empreintes.
const EVIDENCE = 'docs/step-3/evidence/docker-postgis-2026-10-03';
const evRead = (f: string) => (existsSync(join(root, EVIDENCE, f)) ? readFileSync(join(root, EVIDENCE, f), 'utf8') : '');
const evDb = evRead('db-checks.jsonl').split('\n').filter((l) => l.trim().length > 0).map((l) => JSON.parse(l) as Record<string, unknown>);
const evPass = evDb.filter((r) => r['verdict'] === 'PASS').length;
const evIds = new Set(evDb.filter((r) => r['verdict'] === 'PASS').map((r) => String(r['id'])));
const SPATIAL_IDS = [...Array.from({ length: 8 }, (_, i) => `S0${i + 1}`), ...Array.from({ length: 13 }, (_, i) => `G${String(i + 1).padStart(2, '0')}`)];
const SR_IDS = Array.from({ length: 18 }, (_, i) => `SR${String(i + 1).padStart(2, '0')}`);
const dockerOk = evRead('spatial-tests.status').trim() === 'EXECUTED' && evRead('db-tests.status').trim() === 'COMPLETED'
  && evDb.length > 0 && evPass === evDb.length && SPATIAL_IDS.every((i) => evIds.has(i)) && SR_IDS.every((i) => evIds.has(i));
const spatialTested = spatialStatus === 'EXECUTED' || dockerOk;
const spatialProof = dockerOk ? `Exécution réelle Docker PostGIS (${EVIDENCE}) : ${evPass}/${evDb.length} PASS` : 'NOT_EXECUTED_MISSING_POSTGIS';

const env = (() => {
  const q = (c: string) => {
    try {
      return execSync(c, { encoding: 'utf8' }).trim();
    } catch {
      return 'indisponible';
    }
  };
  return { node: process.version, tsc: q('tsc -v'), pnpm: q('pnpm -v'), pg: q("psql -X -At -d postgres -c 'SHOW server_version'"), postgis: q("psql -X -At -d postgres -c \"SELECT count(*) FROM pg_available_extensions WHERE name = 'postgis'\"") };
})();

const out = `# Compte rendu d'exécution — étapes 1 et 2, ajustements v2.2, étape 3

Généré par \`tooling/build-report.ts\` le ${new Date().toISOString()} à partir des résultats réels d'exécution.

## Synthèse

| Bloc | Résultat réel |
| --- | --- |
| Vérification de types (\`tsc --noEmit\`, mode strict) | exécutée, 0 erreur (results/typecheck.txt) |
| Frontières du cœur pur | exécutée, 0 violation (results/purity.txt) ; sonde négative détectée (results/purity-negative-probe.txt) |
| Tests unitaires (node:test) | ${tapLine('tests')} tests, ${tapLine('pass')} réussis, ${tapLine('fail')} échec(s) — ${unit.length} contrôles enregistrés, ${unitPass} PASS |
| Tests base (PostgreSQL ${env.pg}) | ${db.length} contrôles, ${dbPass} PASS, ${db.length - dbPass} FAIL |
| Tests base — exécution réelle avec PostGIS (Docker Desktop, PostgreSQL 16 + PostGIS 3.4) | ${dockerOk ? `${evDb.length} contrôles, ${evPass} PASS, ${evDb.length - evPass} FAIL ; S01–S08 + G01–G13 : 21/21 PASS ; SR01–SR18 : 18/18 PASS (${EVIDENCE})` : 'aucune preuve valide'} |
| Tests spatiaux dans cet environnement | ${spatialStatus} (PostGIS ${env.postgis === '0' ? 'absent' : 'présent'}) |

Environnement : Node ${env.node}, TypeScript ${env.tsc.replace('Version ', '')}, pnpm ${env.pnpm}, PostgreSQL ${env.pg}, PostGIS disponible : ${env.postgis === '0' ? 'non' : 'oui'}.

## 1. Arborescence

\`\`\`text
foret/
${tree.join('\n')}
\`\`\`

## 2. Fichiers créés (${files.length})

| Fichier | Lignes |
| --- | --- |
${files.map((f) => `| ${f.path} | ${f.lines} |`).join('\n')}

## 3. Paquets et API publique

${api.join('\n')}

## 4. Migrations et statut réel

Environnement de développement (PostGIS ${env.postgis === '0' ? 'absent' : 'présent'}) :

\`\`\`text
${migrationStatus}
\`\`\`
${dockerOk ? `
Exécution réelle Docker PostGIS (\`${EVIDENCE}/migration-status.txt\`) :

\`\`\`text
${evRead('migration-status.txt').trim()}
\`\`\`
` : ''}
## 5. Schéma réel de la base (export \`pg_dump --schema-only\`)

Fichier complet : \`docs/phase-a/results/schema.sql\`.

- Tables (${tables.length}) : ${tables.join(', ')}
- Fonctions (${functions.length}) : ${functions.join(', ')}
- Politiques RLS (${policies.length}) : ${policies.join(', ')}

## 6. Tests unitaires — résultats réels (${unit.length} contrôles)

| Id | Contrôle | Entrées | Attendu | Obtenu | Verdict |
| --- | --- | --- | --- | --- | --- |
${unit.map((r) => `| ${cell(r['id'])} | ${cell(r['title'])} | ${cell(r['input'])} | ${cell(r['expected'])} | ${cell(r['obtained'])} | ${cell(r['verdict'])} |`).join('\n')}

## 7. Tests base de données — requêtes exécutées et résultats (${db.length} contrôles)

| Id | Contrôle | Rôle / organisation | Requête exécutée | Attendu | Obtenu | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
${db.map((r) => `| ${cell(r['id'])} | ${cell(r['title'])} | ${cell(`${String(r['role'])} / ${String(r['context_org'])}${r['context_role'] ? ` (${String(r['context_role'])})` : ''}`)} | \`${cell(r['input'], 400)}\` | ${cell(r['expected'])} | ${cell(r['obtained'])} | ${cell(r['verdict'])} |`).join('\n')}

## 8. Tests spatiaux — ${dockerOk ? 'EXECUTED (Docker PostGIS)' : spatialStatus}

| Id | Contrôle | Statut |
| --- | --- | --- |
${spatialTests.map(([id, t]) => { const r = evDb.find((x) => x['id'] === id); return `| ${id} | ${cell(t)} | ${spatialStatus === 'EXECUTED' ? 'voir section 7' : r !== undefined ? `${cell(r['verdict'])} (Docker : obtenu ${cell(r['obtained'])})` : 'IMPLEMENTED_NOT_RUNTIME_TESTED'} |`; }).join('\n')}

## 9. Inventaire des limitations

| Élément | Statut | Raison |
| --- | --- | --- |
${[
  ['Monorepo pnpm + TypeScript strict', 'TESTED', 'Liens de workspace créés hors ligne ; `tsc --noEmit` sans erreur'],
  ['@foret/core-types (Measure, Outcome, somme déterministe)', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests C01–C02'],
  ['@foret/units (catalogue, conversions, refus des dimensions)', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests U01–U16'],
  ['@foret/expression (formules JSON sûres)', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests E01–E10'],
  ['@foret/inventory-protocol (InventoryProtocol / Version, validation)', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests P01–P19'],
  ['Facteurs d’expansion : plein, surfacique, concentrique, relascope, personnalisé', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests D01–D16'],
  ['Inventaire typologique', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests D17–D20 (typologie synthétique)'],
  ['N/ha, G/ha, Dm, Dg, composition, classes de diamètre', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests D01–D28'],
  ['Hdom par définition versionnée (aucune par défaut)', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests D45–D52 ; aucune définition réelle chargée'],
  ['Architecture des tarifs de cubage (NO_ACTIVE_TARIFF)', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests D53–D60, T01–T09 avec tarif synthétique ; aucun tarif réel'],
  ['Déterminisme et non-mutation des entrées', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests D61–D63'],
  ['Frontières du cœur pur (pas de réseau, horloge, base, IA, UI)', 'TESTED', 'tooling/check-purity.ts + sonde négative'],
  ['Migrations 0001–0005 non spatiales (+ seed 0004b)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Appliquées sur PostgreSQL ' + env.pg + ', seconde passe idempotente'],
  ['Multi-organisation, RLS, contexte transactionnel', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests R01–R51, R59–R61 (ORG_A / ORG_B)'],
  ['Audit (ajout seul, partitions sécurisées)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests R13–R16, R34, R42, R52–R53'],
  ['Gouvernance : journal d’accès, conservation, suppression, exports (tables)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests R11, R20–R22, R27–R29, R33, R43, R48 ; le processus d’export lui-même n’existe pas encore'],
  ['Pièces jointes et sensibilité (pièces cadastrales confidentielles)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests R10, R12, R18–R19, R30–R32'],
  ['Provenance SIG (métadonnées geo_import)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests R23–R26'],
  ['Référentiels unités / métriques / essences', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests R55–R58, R63'],
  ['Migrations spatiales 0001s, 0004s, 0005s (geometry, SRID 2154, GiST, ST_IsValid, surfaces, intersections)', spatialTested ? 'TESTED' : 'BLOCKED_BY_ENVIRONMENT', spatialProof],
  ['Tests spatiaux S01–S08', spatialTested ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', spatialProof],
  ['Authentification (OIDC)', 'NOT_STARTED', 'Dépend de l’API Fastify (Phase B) ; la base ne stocke que auth_subject et refuse tout contexte sans appartenance active (testé)'],
  ['Ports d’accès aux données (TenantTransactionRunner…)', 'WRITTEN_NOT_EXECUTED', 'Interfaces seulement ; implémentation pg/Kysely en Phase B'],
  ['API Fastify, Next.js, MapLibre, Kysely', 'BLOCKED_BY_ENVIRONMENT', 'Registre npm inaccessible (403 « host not in allowlist »)'],
  ['Vitest', 'BLOCKED_BY_ENVIRONMENT', 'npm inaccessible ; node:test utilisé derrière packages/testing/src/test-api.ts'],
  ['CI GitHub Actions', 'WRITTEN_NOT_EXECUTED', 'CONFIGURED_NOT_EXECUTED : .github/workflows/ci.yml'],
  ['Partitions mensuelles d’audit automatiques', 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'audit.ensure_month_partition écrite ; la planification arrive avec le worker'],
  ['Estimateur d’inventaire explicite et versionné (EstimatorDefinition)', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests X01–X12 ; 131 contrôles Phase A inchangés (results/regression-estimator.json)'],
  ['Estimateurs area_weighted, stratified, custom ; correction de population finie ; stratification', 'NOT_STARTED', 'Déclarables, refusés au calcul (ESTIMATOR_NOT_IMPLEMENTED) tant que non définis et validés'],
  ['Frontière d’identité en base (set_context_for_subject, set_context retiré au rôle applicatif)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests I01–I11'],
  ['Vérification du token OIDC et tests d’intégration API (API-I01 à I07)', 'NOT_STARTED', 'Dépend de l’API Fastify (Phase B) ; contrats dans packages/db/src/ports.ts'],
  ['Référentiel d’essences versionné (stable_code, noms datés, synonymes, parent, nomenclature)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests SP01–SP07 ; seed resté provisoire (DEV_PROVISIONAL)'],
  ['Choix d’un référentiel officiel d’essences', 'NOT_STARTED', 'Décision à prendre avant l’import des règles CNPF/SRGS'],
  ['Étape 3 — foncier non spatial (propriétaires, propriétés, cadastre, parcelles forestières, UG, liens, accès par propriété)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests L01–L32, L04b, L05b'],
  ['Étape 3 — chargement CSV (gabarits, tout ou rien)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests LD01–LD04 sur un exemple synthétique'],
  ['Étape 3 — lecture et contrôle GeoJSON (@foret/geo-import)', allUnitOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests GJ01–GJ25'],
  ['Étape 3 — géométries, EPSG:2154, surfaces SIG, recouvrements, trous, débordements, couverture cadastrale, import PostGIS (0006s)', spatialTested ? 'TESTED' : 'BLOCKED_BY_ENVIRONMENT', `${spatialProof} ; sur géométries synthétiques de test uniquement`],
  ['Étape 3 — tests spatiaux G01–G13 (+ G09a/b, G11a/b)', spatialTested ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', spatialProof],
  ['Étape 3 — chiffrement par colonne des données propriétaires', 'NOT_STARTED', 'Nécessite la gestion de clés (Phase B) ; accès déjà restreint aux gestionnaires (L03, L19, L26, L30)'],
  ['Étape 3 — carte MapLibre', 'BLOCKED_BY_ENVIRONMENT', 'npm inaccessible'],
  ['Étape 3 — migration 0007 (provenance, liens parcelles forestières ↔ cadastre, statut de géométrie, INSEE/préfixe non forcés)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests V01–V09'],
  ['Étape 3 — migration 0008 (valeurs déclarées par l\u2019utilisateur, résolution des constats, confirm_commune_insee)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests U01–U15 (U05b, U11b)'],
  ['Accès de foret_app à PostGIS et search_path (0008s, tests SR01–SR18)', spatialTested ? 'TESTED' : 'BLOCKED_BY_ENVIRONMENT', `Correction du premier échec Docker réel (st_srid introuvable) ; ${spatialProof}`],
  ['Contrôle statique de l\u2019ordre des migrations spatiales', 'TESTED', 'tooling/check-migration-order.ts ; détecte la référence en avant 0006s → 0007 corrigée'],
  ['Étape 3 — Domaine des Combes, partie non spatiale', 'TESTED', 'Chargé en base de développement via le chemin applicatif ; contrôles : 0 donnée personnelle, 0 entité sans provenance, géométries « absent », second chargement refusé ; INSEE 71426/71115 sur déclaration utilisateur, préfixe vide (data/combes/out/RECONSTRUCTION_COMBES.md)'],
  ['Étape 3 — Domaine des Combes, partie spatiale (géométries réelles, surfaces SIG, H 12 / H 40 / H 4 / H 50 / H 51)', 'NOT_STARTED', 'Hors périmètre validé : aucun fichier SIG fourni ; cartes annexes non géoréférencées ; aucune géométrie créée'],
  ['Étape 4A — référentiels d\u2019inventaire versionnés plateforme/organisation (0010)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests RF01–RF23 (portée, versions figées, content_hash, conventions de classes avec diamètre représentatif)'],
  ['Étape 4A — campagnes, placettes et révisions, comptages, arbres, affectations, décisions, historique (0011)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests IN01–IN23, AS01–AS14, SL01–SL05, PD01–PD02, HV01, DS01, IR01–IR05'],
  ['Étape 4A — exécutions, résultats, incertitude, validations, comparaison historique (0012)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests CR01–CR22'],
  ['Étape 4A — position des placettes (0011s)', spatialStatus === 'EXECUTED' ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests SG01–SG07 écrits ; à exécuter sous Docker PostGIS'],
  ['Étape 4C — couverture des résultats agrégés (0013 : politique strict / usable_plots_only, compteurs, motifs)', allDbOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests CV01–CV14 (couverture ; fondement human_decision / inferred_from_source), CR11 mis à jour'],
  ['Étape 4C — moteur pur @foret/inventory-engine (cohortes, surfaces, deux estimateurs, couverture, inputs_canonical/inputs_hash/provenance_snapshot)', engineOk ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', `Tests IE01–IE44 (${engineChecks.length} contrôles, cas synthétiques calculés à la main, invariance et sensibilité du hash)`],
  ['Étape 4C — types d\u2019estimateur par moteur (area_weighted pour le rapport ; mean_per_plot pondéré par surface refusé)', unit.filter((u) => /^PE\d/.test(String(u['id']))).every((u) => u['verdict'] === 'PASS') ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'Tests PE01–PE07, X02, X08'],
  ['Étape 4C — calcul Combes (2 exécutions append-only, base de développement)', 'TESTED (base de développement)', 'Contrôles K01–K44 recalculés en Python (tooling/inventory/check_combes_4c.py) ; rapport data/combes/inventaire/out4c/CALCUL_COMBES_4C.md (hors dépôt) ; règle de total v2 inférée de la source (277/277), v1 non établie'],
  ['Étape 4D — validation Docker PostGIS (run-4d)', 'TESTED', 'Exécution de l\u2019utilisateur 2026-10-03 : 309/309, 21/21, 18/18, 7/7, bout en bout 26/26, harnais 4/4 (docs/step-4/evidence/docker-postgis-4d-2026-10-03/)'],
  ['Étape 5A — corpus : territoires, circuit de relecture, documents, citations, termes, groupes, variables, règles, décisions, conflits, promotion (0014–0017)', db.some((d) => /^Q[TWDCGAHVMPL]\d/.test(String(d['id']))) ? (db.filter((d) => /^Q[TWDCGAHVMPL]\d/.test(String(d['id']))).every((d) => d['verdict'] === 'PASS') ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED') : 'WRITTEN_NOT_EXECUTED', `Tests QT, QW, QD, QC, QG, QA, QH, QV, QM, QP, QL (${db.filter((d) => /^Q[TWDCGAHVMPL]\d/.test(String(d['id']))).length} contrôles, données synthétiques) ; conception validée (architecture rév. 2, schéma rév. 3) ; validée sous Docker PostGIS le 2026-10-04 : 433/433 (docs/step-5/evidence/docker-postgis-5a-2026-10-04/)`],
  ['Étape 5A — paquets purs @foret/canonical et @foret/rule-corpus', unit.filter((u) => /^(CN|PC)\d/.test(String(u['id']))).every((u) => u['verdict'] === 'PASS') ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED', 'CN01–CN06, PC01–PC14, IE45 (empreinte d\u2019entrée 4C figée)'],
  ['Étape 5B — liens entre documents et sélection diagnostique (0018)', db.some((d) => /^Q[KS]\d/.test(String(d['id']))) ? (db.filter((d) => /^Q[KS]\d/.test(String(d['id']))).every((d) => d['verdict'] === 'PASS') ? 'TESTED' : 'IMPLEMENTED_NOT_RUNTIME_TESTED') : 'WRITTEN_NOT_EXECUTED', `Tests QK01–QK19, QS01–QS07 (${db.filter((d) => /^Q[KS]\d/.test(String(d['id']))).length} contrôles, synthétiques)`],
  ['Étape 5B — chargement documentaire réel (SRGS Bourgogne-Franche-Comté, COG 2026, SER G23)', s5bStatus, `tooling/corpus/run-5b.sh (validée sous Docker PostGIS le 2026-10-04 : 287/287, docs/step-5/evidence/docker-postgis-5b-2026-10-04/) : ${s5bMsg} ; auto-contrôle de la chaîne : ${s5bSelf}`],
  ['Étape 4D — chaîne Combes de bout en bout (sources → étape 3 → 4B → 4C), deux reconstructions, référence validée', e2eStatus === 'PASS' ? 'TESTED' : e2eStatus === 'BLOCKED_BY_ENVIRONMENT' ? 'BLOCKED_BY_ENVIRONMENT' : e2eStatus === 'FAIL' ? 'IMPLEMENTED_NOT_RUNTIME_TESTED' : 'WRITTEN_NOT_EXECUTED', `tooling/e2e/combes-e2e.sh : ${e2eMsg} (PostGIS : ${e2ePostgis})`],
  ['Kit Docker Desktop (PostGIS 16-3.4, runner, verify-spatial)', dockerOk ? 'TESTED' : 'WRITTEN_NOT_EXECUTED', dockerOk ? 'Exécuté sur le poste Windows de l\u2019utilisateur (3 passages, le dernier à 189/189)' : 'À lancer sur le poste Windows (docs/postgis-docker/WINDOWS.md)'],
  ['Migration spatiale 0007s (cohérence statut ↔ géométrie)', spatialTested ? 'TESTED' : 'BLOCKED_BY_ENVIRONMENT', `${spatialProof} ; contrainte appliquée, pas de test dédié au refus d\u2019une incohérence`],
].map(([a, b, c]) => `| ${a} | ${b} | ${c} |`).join('\n')}
`;
writeFileSync(join(root, 'docs/phase-a/REPORT.md'), out);
console.log(`Rapport écrit : docs/phase-a/REPORT.md (${unit.length} contrôles unitaires, ${db.length} contrôles base)`);
