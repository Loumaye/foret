import type { CalculationRequest, RawCampaignExport, RawPlot, ResultRow } from '@foret/inventory-engine';

/** Export brut synthétique ; les identifiants sont des chaînes arbitraires préfixées (pour tester l'invariance). */
export function uid(prefix: string, n: string): string {
  return `${prefix}-${n}`;
}

export interface SynthPlot {
  ref: string; stratum: string; protocol?: 'P1' | 'P2';
  area?: string | null; radius?: string | null; slope?: string | null; fraction?: string | null;
  printed: string[]; tallies: [string, string, number][];
}

export const RATIO = { kind: 'area_weighted', weighting: 'plot_area', emptyPlots: 'include_as_zero', nEstimator: 'ratio_estimator', gEstimator: 'ratio_estimator', distributionEstimator: 'ratio_estimator', standardError: 'srs_between_plots', finitePopulationCorrection: { applied: false }, stratification: { kind: 'none' } };
export const MEAN = { ...RATIO, kind: 'mean_per_plot', weighting: 'equal_plots', nEstimator: 'mean_of_plot_values', gEstimator: 'mean_of_plot_values', distributionEstimator: 'mean_of_plot_values' };

export interface SynthOptions {
  idp?: string; author?: string; date?: string; note?: string;
  emptyCell?: string | null; slopeCorrection?: string; fractionSemantics?: string;
  exclude?: string[]; confirmed?: [string, string][]; convention?: boolean; reverse?: boolean;
  /** Libellés confirmés « morts sur pied » (stem_state dead_standing). */
  dead?: string[];
  /** Conventions supplémentaires : CONV5 (grille S5, ± 2,5 cm, centre) ; CONVB (seconde convention de la grille S10). */
  extraConventions?: ('CONV5' | 'CONVB')[];
  /** Règle « total = Σ colonnes imprimées » (par défaut : établie, inférée de la source). */
  totalRule?: boolean;
}

export function synth(plots: SynthPlot[], o: SynthOptions = {}): RawCampaignExport {
  const p = o.idp ?? 'id';
  const author = o.author ?? 'user-1';
  const date = o.date ?? '2026-10-03T10:00:00Z';
  const classes = (s: 'S10' | 'S5') => (s === 'S10' ? ['10', '15', '20'] : ['5', '10', '15']).map((l, i) => ({ id: uid(p, `${s}-c${l}`), label: l, sortOrder: i + 1 }));
  const decisions = [
    ...(o.emptyCell === null ? [] : [{ id: uid(p, 'd1'), aspect: 'empty_cell_semantics', value: o.emptyCell ?? 'zero', note: o.note ?? 'D1', decidedBy: author, decidedAt: date, basis: 'human_decision' }]),
    ...(o.totalRule === false ? [] : [{ id: uid(p, 'd3'), aspect: 'plot_total_semantics', value: 'sum_of_printed_columns', note: o.note ?? 'totaux Excel', decidedBy: author, decidedAt: date, basis: 'inferred_from_source', evidence: { matches: 1, at: date } }]),
  ];
  const proto = (code: 'P1' | 'P2', scheme: 'S10' | 'S5') => ({
    id: uid(p, code), code: 'PROTO', version: code === 'P1' ? 1 : 2, contentHash: uid(p, `h-${code}`), measurementMode: 'class_tally', samplingMethod: 'fixed_area_plot',
    slopeCorrection: o.slopeCorrection ?? 'unknown', areaFractionSemantics: o.fractionSemantics ?? 'retained_fraction', heightMeasurement: 'none', dbhClassSchemeId: uid(p, scheme),
    decisions: decisions.map((d) => ({ ...d, id: `${d.id}-${code}` })),
  });
  const rawPlots: RawPlot[] = plots.map((x) => {
    const scheme = x.protocol === 'P2' ? 'S5' : 'S10';
    return {
      plotId: uid(p, `plot-${x.ref}`), revisionId: uid(p, `rev-${x.ref}`), revisionNo: 1, ref: x.ref, stratumId: uid(p, `st-${x.stratum}`), stratum: x.stratum,
      protocolVersionId: uid(p, x.protocol ?? 'P1'), areaEnteredHa: x.area ?? null, radiusM: x.radius ?? null, slopePct: x.slope ?? null, areaFraction: x.fraction ?? null,
      columns: x.printed.map((l) => ({ id: uid(p, `col-${x.ref}-${l}`), labelId: uid(p, `lab-${l}`), label: l })),
      tallies: x.tallies.map(([l, c, n]) => ({ id: uid(p, `t-${x.ref}-${l}-${c}`), labelId: uid(p, `lab-${l}`), label: l, classId: uid(p, `${scheme}-c${c}`), classLabel: c, count: n })),
      treeMeasurements: 0,
    };
  });
  const rev = <T,>(a: T[]): T[] => (o.reverse === true ? [...a].reverse() : a);
  return {
    campaign: { id: uid(p, 'camp'), code: 'SYNTH', propertyId: uid(p, 'prop'), organizationId: uid(p, 'org') },
    strata: [...new Set(plots.map((x) => x.stratum))].map((s) => ({ id: uid(p, `st-${s}`), label: s })),
    protocols: rev([proto('P1', 'S10'), proto('P2', 'S5')]),
    schemes: rev([
      { id: uid(p, 'S10'), code: 'GRID10', version: 1, contentHash: uid(p, 'hs10'), classes: rev(classes('S10')) },
      { id: uid(p, 'S5'), code: 'GRID5', version: 1, contentHash: uid(p, 'hs5'), classes: rev(classes('S5')) },
    ]),
    conventions: [
      ...(o.convention === true
        ? [{ id: uid(p, 'conv'), code: 'CONV', version: 1, contentHash: uid(p, 'hc'), schemeId: uid(p, 'S10'), representativeRule: 'declared_per_class', validatedBy: author, validatedAt: date,
            values: [['10', '7.5', '12.5', '10'], ['15', '12.5', '17.5', '15'], ['20', '17.5', '22.5', '20']].map(([c, mi, ma, r]) => ({ classId: uid(p, `S10-c${c}`), minCm: mi!, maxCm: ma!, representativeDbhCm: r! })) }]
        : []),
      ...(o.extraConventions ?? []).map((k) => {
        const s = k === 'CONV5' ? 'S5' : 'S10';
        const vals = k === 'CONV5' ? [['5', '2.5', '7.5', '5'], ['10', '7.5', '12.5', '10'], ['15', '12.5', '17.5', '15']] : [['10', '7.5', '12.5', '11'], ['15', '12.5', '17.5', '16'], ['20', '17.5', '22.5', '21']];
        return { id: uid(p, `conv-${k}`), code: k, version: 1, contentHash: uid(p, `hc-${k}`), schemeId: uid(p, s), representativeRule: 'class_midpoint', validatedBy: author, validatedAt: date,
          values: vals.map(([c, mi, ma, r]) => ({ classId: uid(p, `${s}-c${c}`), minCm: mi!, maxCm: ma!, representativeDbhCm: r! })) };
      }),
    ],
    estimators: rev([
      { id: uid(p, 'e-ratio'), code: 'RATIO', version: 1, contentHash: uid(p, 'he1'), definition: RATIO },
      { id: uid(p, 'e-mean'), code: 'MEAN', version: 1, contentHash: uid(p, 'he2'), definition: MEAN },
    ]),
    plots: rev(rawPlots.map((x) => ({ ...x, columns: rev([...x.columns]), tallies: rev([...x.tallies]) }))),
    plotDecisions: (o.exclude ?? []).map((r) => ({ id: uid(p, `dec-${r}`), plotId: uid(p, `plot-${r}`), decision: 'exclude' as const, reason: o.note ?? 'test', decidedBy: author, decidedAt: date })),
    confirmedInterpretations: [
      ...(o.confirmed ?? []).map(([l, sp]) => ({ id: uid(p, `int-${l}`), labelId: uid(p, `lab-${l}`), label: l, aspect: 'species' as const, value: sp, decidedBy: author, decidedAt: date })),
      ...(o.dead ?? []).map((l) => ({ id: uid(p, `int-dead-${l}`), labelId: uid(p, `lab-${l}`), label: l, aspect: 'stem_state' as const, value: 'dead_standing', decidedBy: author, decidedAt: date })),
    ],
  };
}

export const REQ: CalculationRequest = { coveragePolicy: 'strict', estimators: [{ code: 'RATIO', version: 1 }, { code: 'MEAN', version: 1 }], dbhClassConvention: null };

/** Cas synthétique calculé à la main (voir 4C_ENGINE.md §5). */
export const HAND: SynthPlot[] = [
  { ref: 'P1', stratum: 'X', area: '0.1', printed: ['A', 'B'], tallies: [['A', '10', 3], ['A', '15', 2], ['B', '10', 1]] },
  { ref: 'P2', stratum: 'X', area: '0.10', printed: ['A', 'B'], tallies: [['A', '10', 4]] },
  { ref: 'P3', stratum: 'X', area: '0.05', printed: ['A', 'B'], tallies: [['A', '15', 1], ['B', '10', 1]] },
];

type Q = ResultRow['quantity'];
const qKey = (q: Q) => (q.kind === 'total' ? 'total' : q.kind === 'label' ? `L:${q.label}` : q.kind === 'class' ? `C:${q.classLabel}` : q.kind === 'label_class' ? `LC:${q.label}:${q.classLabel}` : `SP:${String(q.speciesCode)}`);

export function find(rows: readonly ResultRow[], scope: string, metric: string, q: string, estimator: string | null = null): ResultRow {
  const r = rows.find((x) => (x.scope.kind === 'plot' ? x.scope.plot : x.scope.stratum) === scope && x.metric === metric && qKey(x.quantity) === q && x.estimator === estimator);
  if (r === undefined) throw new Error(`Résultat absent : ${scope} ${metric} ${q} ${String(estimator)}`);
  return r;
}
