import { canonicalJson, decimalOrNull, sha256Hex } from '@foret/canonical';
import type { CalcConvention, CalcInput, CalcPlot, CalcProtocol, CalculationRequest, ProvenanceSnapshot, RawCampaignExport } from './types.ts';

export const ENGINE = { name: '@foret/inventory-engine', version: '4c.4' } as const;

const key = (code: string, version: number) => `${code}@${version}`;
const cmp = (a: string, b: string) => (a < b ? -1 : a > b ? 1 : 0);
const cmpTuple = (a: readonly (string | number)[], b: readonly (string | number)[]) => {
  for (let i = 0; i < Math.min(a.length, b.length); i++) {
    const x = a[i]!, y = b[i]!;
    if (x !== y) return x < y ? -1 : 1;
  }
  return a.length - b.length;
};

export interface BuiltInput {
  readonly input: CalcInput;
  readonly canonical: string;
  readonly hash: string;
  readonly provenance: ProvenanceSnapshot;
}

/**
 * Construit l'entrée canonique d'un calcul à partir de l'export brut d'une campagne.
 * Seul le contenu mathématiquement pertinent entre dans l'entrée : identifiants techniques,
 * auteurs, dates, notes de décision sont reportés dans le ProvenanceSnapshot (non haché).
 * Toute ambiguïté (référence absente, doublon) est une erreur : rien n'est deviné.
 */
export function buildCalculationInput(raw: RawCampaignExport, request: CalculationRequest): BuiltInput {
  const schemeById = new Map(raw.schemes.map((s) => [s.id, s]));
  const protoById = new Map(raw.protocols.map((p) => [p.id, p]));
  const schemeKey = (id: string | null) => {
    if (id === null) return null;
    const s = schemeById.get(id);
    if (s === undefined) throw new Error(`Schéma de classes ${id} absent de l'export`);
    return key(s.code, s.version);
  };

  const protocols: Record<string, CalcProtocol> = {};
  const protoProv: Record<string, { id: string; contentHash: string; decisions: RawCampaignExport['protocols'][number]['decisions'][number][] }> = {};
  for (const p of raw.protocols) {
    const k = key(p.code, p.version);
    if (protocols[k] !== undefined) throw new Error(`Version de protocole en double : ${k}`);
    const decisions: Record<string, string> = {};
    for (const d of p.decisions) {
      if (decisions[d.aspect] !== undefined) throw new Error(`Décisions concurrentes ${k} / ${d.aspect}`);
      decisions[d.aspect] = d.value;
    }
    protocols[k] = {
      measurementMode: p.measurementMode, samplingMethod: p.samplingMethod, slopeCorrection: p.slopeCorrection, areaFractionSemantics: p.areaFractionSemantics,
      heightMeasurement: p.heightMeasurement, dbhClassScheme: schemeKey(p.dbhClassSchemeId), decisions,
    };
    protoProv[k] = { id: p.id, contentHash: p.contentHash, decisions: [...p.decisions].sort((a, b) => cmp(a.aspect, b.aspect)) };
  }

  const schemes: Record<string, string[]> = {};
  const schemeProv: Record<string, { id: string; contentHash: string; classIds: Record<string, string> }> = {};
  for (const s of raw.schemes) {
    const k = key(s.code, s.version);
    const classes = [...s.classes].sort((a, b) => a.sortOrder - b.sortOrder);
    if (new Set(classes.map((c) => c.label)).size !== classes.length) throw new Error(`Schéma ${k} : libellés de classe en double`);
    schemes[k] = classes.map((c) => c.label);
    schemeProv[k] = { id: s.id, contentHash: s.contentHash, classIds: Object.fromEntries(classes.map((c) => [c.label, c.id])) };
  }

  // Estimateurs demandés explicitement, et eux seuls.
  if (request.estimators.length === 0) throw new Error('Aucun estimateur demandé : aucun estimateur implicite');
  const estimators: Record<string, Readonly<Record<string, unknown>>> = {};
  const estProv: Record<string, { id: string; contentHash: string }> = {};
  for (const r of request.estimators) {
    const k = key(r.code, r.version);
    const e = raw.estimators.find((x) => x.code === r.code && x.version === r.version);
    if (e === undefined) throw new Error(`Estimateur demandé ${k} absent ou non ACTIVE`);
    estimators[k] = normalizeJson(e.definition) as Record<string, unknown>;
    estProv[k] = { id: e.id, contentHash: e.contentHash };
  }

  const conventions: Record<string, CalcConvention> = {};
  const convProv: Record<string, { id: string; contentHash: string; validatedBy: string; validatedAt: string }> = {};
  // Une convention par grille de classes : une seule (forme historique, chaîne) ou plusieurs (liste triée, grilles distinctes).
  const requested = request.dbhClassConvention === null ? [] : Array.isArray(request.dbhClassConvention) ? request.dbhClassConvention : [request.dbhClassConvention as { code: string; version: number }];
  const convSchemes = new Set<string>();
  for (const r of requested) {
    const c = raw.conventions.find((x) => x.code === r.code && x.version === r.version);
    if (c === undefined) throw new Error(`Convention de classes ${key(r.code, r.version)} absente ou non ACTIVE`);
    const s = schemeById.get(c.schemeId);
    if (s === undefined) throw new Error('Schéma de la convention absent');
    const k = key(c.code, c.version);
    if (conventions[k] !== undefined) throw new Error(`Convention de classes ${k} demandée deux fois`);
    if (convSchemes.has(c.schemeId)) throw new Error(`Deux conventions demandées pour la grille ${key(s.code, s.version)} : ambiguïté refusée`);
    convSchemes.add(c.schemeId);
    const labelOf = new Map(s.classes.map((x) => [x.id, x.label]));
    const classes: Record<string, { minCm: string; maxCm: string | null; representativeDbhCm: string }> = {};
    for (const v of c.values) {
      const l = labelOf.get(v.classId);
      if (l === undefined) throw new Error('Classe de convention hors schéma');
      classes[l] = { minCm: decimalOrNull(v.minCm)!, maxCm: decimalOrNull(v.maxCm), representativeDbhCm: decimalOrNull(v.representativeDbhCm)! };
    }
    conventions[k] = { scheme: key(s.code, s.version), representativeRule: c.representativeRule, classes };
    convProv[k] = { id: c.id, contentHash: c.contentHash, validatedBy: c.validatedBy, validatedAt: c.validatedAt };
  }
  const convKeys = Object.keys(conventions).sort(cmp);
  const conventionKey: string | readonly string[] | null = convKeys.length === 0 ? null : convKeys.length === 1 ? convKeys[0]! : convKeys;

  const plots: CalcPlot[] = [];
  const plotProv: Record<string, ProvenanceSnapshot['plots'][string]> = {};
  const refs = new Set<string>();
  const labelIds: Record<string, string> = {};
  for (const p of raw.plots) {
    if (refs.has(p.ref)) throw new Error(`Référence de placette en double : ${p.ref}`);
    refs.add(p.ref);
    const proto = protoById.get(p.protocolVersionId);
    if (proto === undefined) throw new Error(`Protocole de la placette ${p.ref} absent`);
    const printed = [...new Set(p.columns.map((c) => c.label))].sort(cmp);
    for (const c of p.columns) labelIds[c.label] = c.labelId;
    const agg = new Map<string, number>();
    for (const t of p.tallies) {
      if (!Number.isSafeInteger(t.count) || t.count < 0) throw new Error(`Effectif invalide ${p.ref} ${t.label} ${t.classLabel}`);
      if (!printed.includes(t.label)) throw new Error(`Comptage ${p.ref} sur un libellé non imprimé : ${t.label}`);
      const k = JSON.stringify([t.label, t.classLabel]);
      if (agg.has(k)) throw new Error(`Comptage en double ${p.ref} ${t.label} ${t.classLabel}`);
      agg.set(k, t.count);
      labelIds[t.label] = t.labelId;
    }
    const tallies = [...agg.entries()].map(([k, n]) => {
      const [l, c] = JSON.parse(k) as [string, string];
      return [l, c, n] as const;
    });
    const sk = schemeKey(proto.dbhClassSchemeId);
    const order = sk === null ? [] : schemes[sk]!;
    tallies.sort((a, b) => cmpTuple([a[0], order.indexOf(a[1]), a[1]], [b[0], order.indexOf(b[1]), b[1]]));
    plots.push({
      ref: p.ref, stratum: p.stratum, protocol: key(proto.code, proto.version),
      areaEnteredHa: decimalOrNull(p.areaEnteredHa), radiusM: decimalOrNull(p.radiusM), slopePct: decimalOrNull(p.slopePct), areaFraction: decimalOrNull(p.areaFraction),
      printedLabels: printed, tallies, treeMeasurements: p.treeMeasurements,
    });
    plotProv[p.ref] = {
      plotId: p.plotId, revisionId: p.revisionId, revisionNo: p.revisionNo, stratumId: p.stratumId, protocolVersionId: p.protocolVersionId,
      tallyIds: p.tallies.map((t) => t.id).sort(cmp), columnIds: p.columns.map((c) => c.id).sort(cmp),
    };
  }
  plots.sort((a, b) => cmp(a.ref, b.ref));

  const refOfPlot = new Map(raw.plots.map((p) => [p.plotId, p.ref]));
  const excluded = raw.plotDecisions.filter((d) => d.decision === 'exclude').map((d) => {
    const r = refOfPlot.get(d.plotId);
    if (r === undefined) throw new Error(`Décision d'exclusion sur une placette hors campagne : ${d.plotId}`);
    return r;
  });

  const interp = raw.confirmedInterpretations.map((i) => [i.label, i.aspect, i.value] as const);
  interp.sort((a, b) => cmpTuple(a, b));
  for (let i = 1; i < interp.length; i++) {
    if (interp[i]![0] === interp[i - 1]![0] && interp[i]![1] === interp[i - 1]![1]) throw new Error(`Deux interprétations confirmées pour ${interp[i]![0]} / ${interp[i]![1]}`);
  }

  const input: CalcInput = {
    spec: 'inputs-v1',
    engine: { name: ENGINE.name, version: ENGINE.version },
    request: { coveragePolicy: request.coveragePolicy, estimators: Object.keys(estimators).sort(cmp), dbhClassConvention: conventionKey, hdomDefinition: null, tariffs: [] },
    protocols, schemes, estimators, conventions, plots,
    excludedPlots: [...new Set(excluded)].sort(cmp),
    speciesInterpretations: interp,
  };
  const canonical = canonicalJson(input);
  const provenance: ProvenanceSnapshot = {
    spec: 'provenance-v1', campaign: raw.campaign, plots: plotProv,
    strata: Object.fromEntries([...raw.strata].sort((a, b) => cmp(a.label, b.label)).map((s) => [s.label, s.id])),
    protocols: protoProv, schemes: schemeProv, estimators: estProv, conventions: convProv,
    plotDecisions: [...raw.plotDecisions].sort((a, b) => cmp(a.id, b.id)),
    interpretations: [...raw.confirmedInterpretations].sort((a, b) => cmp(a.id, b.id)),
    speciesLabels: Object.fromEntries(Object.entries(labelIds).sort((a, b) => cmp(a[0], b[0]))),
  };
  return { input, canonical, hash: sha256Hex(canonical), provenance };
}

/** Normalise un JSON de définition : nombres non entiers → chaîne décimale normalisée. */
function normalizeJson(v: unknown): unknown {
  if (typeof v === 'number') return Number.isSafeInteger(v) ? v : decimalOrNull(v);
  if (Array.isArray(v)) return v.map(normalizeJson);
  if (v !== null && typeof v === 'object') return Object.fromEntries(Object.entries(v as Record<string, unknown>).map(([k, x]) => [k, normalizeJson(x)]));
  return v;
}

/** Recalcule l'empreinte d'une entrée canonique (même définition que la contrainte SQL). */
export function hashInput(input: CalcInput): { canonical: string; hash: string } {
  const canonical = canonicalJson(input);
  return { canonical, hash: sha256Hex(canonical) };
}
