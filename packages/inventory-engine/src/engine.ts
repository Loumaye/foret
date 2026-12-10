/**
 * Moteur 4C : calcul sur comptages agrégés, traités nativement comme des cohortes
 * (placette × libellé × classe → effectif). Aucun comptage n'est déplié en arbres.
 * Le moteur ne lit que l'entrée canonique (CalcInput) : tout ce qui influence un résultat est haché.
 */
import { TALLY_ENGINE_ESTIMATORS, validateEstimatorStructure, type EstimatorStructure, type SamplingMethod } from '@foret/inventory-protocol';
import type { CalcConvention, CalcInput, CalcProtocol, Coverage, CoveragePolicy, Quantity, ResultRow, Uncertainty, UnusedPlot } from './types.ts';

const cmp = (a: string, b: string) => (a < b ? -1 : a > b ? 1 : 0);

// ---------------------------------------------------------------- surface de placette
/** Ruban tendu le long du sol, rallongé selon la pente : L = R × (1 + pente/100) (valeur de décision humaine). */
export const LENGTHENED = 'along_ground_radius_lengthened_by_slope_pct';
/** Rayon tendu le long du sol corrigé de la pente selon la formule de référence (R / √cos θ) : la placette couvre à plat
 *  exactement la surface visée π R² (valeur de décision humaine). */
export const SLOPE_CORRECTED = 'along_ground_radius_slope_corrected_equal_area';
/** Placette ovale : ruban rallongé selon la pente dans le sens de la pente seulement, L = R × (1 + pente/100), rayon R
 *  inchangé en travers de la pente (valeur de décision humaine : règle de terrain de l'utilisateur, lot 4C-D7). */
export const LENGTHENED_ALONG_SLOPE = 'along_ground_radius_lengthened_by_slope_pct_along_slope_only';
export type PlotArea =
  | { readonly ok: true; readonly ha: number; readonly method: 'area_entered' | 'area_circle_radius_fraction' | 'area_circle_radius_fraction_slope_projected' | 'area_circle_lengthened_radius_slope_projected' | 'area_oval_lengthened_along_slope_projected'; readonly parameters: Readonly<Record<string, string | null>> }
  | { readonly ok: false; readonly reason: 'PLOT_AREA_UNDETERMINED'; readonly detail: string; readonly parameters: Readonly<Record<string, string | null>> };

/** Valeur effective d'un aspect : décision humaine si elle existe, sinon colonne du protocole. */
export function effective(p: CalcProtocol, aspect: 'slope_correction' | 'area_fraction_semantics' | 'empty_cell_semantics' | 'plot_total_semantics'): string {
  const d = p.decisions[aspect];
  if (d !== undefined) return d;
  if (aspect === 'slope_correction') return p.slopeCorrection;
  if (aspect === 'area_fraction_semantics') return p.areaFractionSemantics;
  return 'unknown';
}

export function plotArea(pl: CalcInput['plots'][number], proto: CalcProtocol): PlotArea {
  const params = { areaEnteredHa: pl.areaEnteredHa, radiusM: pl.radiusM, slopePct: pl.slopePct, areaFraction: pl.areaFraction };
  const no = (detail: string): PlotArea => ({ ok: false, reason: 'PLOT_AREA_UNDETERMINED', detail, parameters: { ...params, slopeCorrection: effective(proto, 'slope_correction'), areaFractionSemantics: effective(proto, 'area_fraction_semantics') } });
  // 1. Surface saisie sur la fiche : prioritaire.
  if (pl.areaEnteredHa !== null) {
    const a = Number(pl.areaEnteredHa);
    return a > 0 ? { ok: true, ha: a, method: 'area_entered', parameters: params } : no('AREA_NOT_POSITIVE');
  }
  // 2. Placette circulaire : π R² × fraction, seulement si la pente ne pose pas de question.
  //    Pente non nulle : distances horizontales (aucune correction) ou rayon mesuré le long d'une pente plane
  //    (projected_area_cosine : identité géométrique, la projection horizontale du cercle est une ellipse
  //    d'aire π R² cos θ, θ = atan(pente/100)) ; ou ruban tendu le long du sol et rallongé selon la pente,
  //    L = R × (1 + pente/100) (along_ground_radius_lengthened_by_slope_pct : règle de terrain déclarée par une
  //    décision humaine), surface horizontale π L² cos θ ; ou rayon corrigé de la pente selon la formule de référence
  //    (along_ground_radius_slope_corrected_equal_area : surface horizontale = π R², comme à plat) ; ou placette ovale,
  //    ruban rallongé L = R × (1 + pente/100) dans le sens de la pente seulement, R en travers
  //    (along_ground_radius_lengthened_by_slope_pct_along_slope_only : surface horizontale π R L cos θ). Toute autre
  //    convention reste PLOT_AREA_UNDETERMINED.
  if (pl.radiusM === null) return no('NO_AREA_DATA');
  const r = Number(pl.radiusM);
  if (!(r > 0)) return no('RADIUS_NOT_POSITIVE');
  if (pl.slopePct === null) return no('SLOPE_NOT_RECORDED');
  const slope = Number(pl.slopePct);
  const sc = effective(proto, 'slope_correction');
  if (slope !== 0) {
    if (sc === 'unknown') return no('SLOPE_CORRECTION_UNKNOWN');
    if (sc !== 'horizontal_distances_measured' && sc !== SLOPE_CORRECTED && sc !== 'projected_area_cosine' && sc !== LENGTHENED && sc !== LENGTHENED_ALONG_SLOPE) return no('SLOPE_CORRECTION_NOT_IMPLEMENTED');
    if ((sc === LENGTHENED || sc === LENGTHENED_ALONG_SLOPE) && !(slope > 0)) return no('SLOPE_NOT_POSITIVE');
  }
  const fs = effective(proto, 'area_fraction_semantics');
  let f: number;
  if (pl.areaFraction === null) {
    if (fs !== 'not_applicable') return no('AREA_FRACTION_NOT_RECORDED');
    f = 1;
  } else {
    const x = Number(pl.areaFraction);
    if (!(x > 0 && x <= 1)) return no('AREA_FRACTION_OUT_OF_RANGE');
    if (fs === 'retained_fraction') f = x;
    else if (fs === 'lost_fraction') f = 1 - x;
    else return no('AREA_FRACTION_SEMANTICS_UNKNOWN');
    if (!(f > 0)) return no('AREA_FRACTION_OUT_OF_RANGE');
  }
  if (slope !== 0 && sc === LENGTHENED_ALONG_SLOPE) {
    const cos = Math.cos(Math.atan(slope / 100));
    const l = r * (1 + slope / 100);
    return { ok: true, ha: (Math.PI * r * l * cos * f) / 10000, method: 'area_oval_lengthened_along_slope_projected',
      parameters: { ...params, slopeCorrection: sc, areaFractionSemantics: fs } };
  }
  if (slope !== 0 && (sc === 'projected_area_cosine' || sc === LENGTHENED)) {
    const cos = Math.cos(Math.atan(slope / 100));
    const l = sc === LENGTHENED ? r * (1 + slope / 100) : r;
    return { ok: true, ha: (Math.PI * l * l * cos * f) / 10000, method: sc === LENGTHENED ? 'area_circle_lengthened_radius_slope_projected' : 'area_circle_radius_fraction_slope_projected',
      parameters: { ...params, slopeCorrection: sc, areaFractionSemantics: fs } };
  }
  return { ok: true, ha: (Math.PI * r * r * f) / 10000, method: 'area_circle_radius_fraction', parameters: { ...params, slopeCorrection: sc, areaFractionSemantics: fs } };
}

// ---------------------------------------------------------------- placette préparée
interface Plot {
  readonly ref: string; readonly stratum: string; readonly protocolKey: string; readonly proto: CalcProtocol; readonly scheme: string | null;
  readonly area: PlotArea; readonly dataReason: string | null; readonly excluded: boolean;
  /** Règle « total de fiche = Σ des colonnes imprimées » établie (décision ou inférence de la source), sinon motif. */
  readonly totalReason: string | null;
  readonly printed: ReadonlySet<string>; readonly classes: readonly string[];
  /** libellé → classe → effectif (cellules imprimées vides = 0 sous la décision D1) */
  readonly counts: ReadonlyMap<string, ReadonlyMap<string, number>>;
}

function preparePlots(input: CalcInput): Plot[] {
  const excluded = new Set(input.excludedPlots);
  return input.plots.map((pl) => {
    const proto = input.protocols[pl.protocol];
    if (proto === undefined) throw new Error(`Protocole ${pl.protocol} absent de l'entrée`);
    const scheme = proto.dbhClassScheme;
    const classes = scheme === null ? [] : (input.schemes[scheme] ?? []);
    let dataReason: string | null = null;
    if (proto.measurementMode !== 'class_tally') dataReason = 'MEASUREMENT_MODE_NOT_SUPPORTED';
    else if (pl.treeMeasurements > 0) dataReason = 'TREE_MEASUREMENTS_NOT_SUPPORTED';
    else if (scheme === null) dataReason = 'NO_DBH_CLASS_SCHEME';
    else if (effective(proto, 'empty_cell_semantics') !== 'zero') dataReason = 'EMPTY_CELL_SEMANTICS_UNKNOWN';
    const counts = new Map<string, Map<string, number>>();
    for (const l of pl.printedLabels) counts.set(l, new Map());
    for (const [l, c, n] of pl.tallies) {
      if (!classes.includes(c)) throw new Error(`${pl.ref} : classe « ${c} » hors du schéma ${String(scheme)}`);
      counts.get(l)!.set(c, n);
    }
    const totalReason = effective(proto, 'plot_total_semantics') === 'sum_of_printed_columns' ? null : 'PLOT_TOTAL_RULE_NOT_ESTABLISHED';
    return { ref: pl.ref, stratum: pl.stratum, protocolKey: pl.protocol, proto, scheme, area: plotArea(pl, proto), dataReason, totalReason, excluded: excluded.has(pl.ref), printed: new Set(pl.printedLabels), classes, counts };
  });
}

/** Effectif de la placette pour une quantité (la placette est supposée utilisable pour cette quantité). */
function stems(p: Plot, q: Quantity, w: (cls: string) => number = () => 1): number {
  let s = 0;
  for (const [l, byClass] of p.counts) {
    if ((q.kind === 'label' || q.kind === 'label_class') && l !== q.label) continue;
    for (const [c, n] of byClass) {
      if ((q.kind === 'class' || q.kind === 'label_class') && c !== q.classLabel) continue;
      s += n * w(c);
    }
  }
  return s;
}

// ---------------------------------------------------------------- estimateurs
type EstKind = 'ratio' | 'mean';
interface Est { readonly key: string; readonly kind: EstKind | null; readonly reason: string | null; readonly issues: readonly string[]; readonly se: boolean }

/**
 * Résolution d'un estimateur pour une strate : validation structurelle partagée avec @foret/inventory-protocol
 * (type, options, compatibilité avec la méthode d'échantillonnage de chaque placette de la strate), puis
 * correspondance type → calcul : `area_weighted` → rapport Σy/Σa ; `mean_per_plot` → moyenne des y/a.
 */
function resolveEstimator(key: string, def: Readonly<Record<string, unknown>>, methods: readonly string[]): Est {
  const issues: string[] = [];
  for (const m of methods) {
    for (const i of validateEstimatorStructure(def as unknown as EstimatorStructure, m as SamplingMethod, TALLY_ENGINE_ESTIMATORS)) issues.push(`${i.code}: ${i.message}`);
  }
  // Propre au moteur sur comptages : les placettes sans tige comptent pour zéro (aucune exclusion implémentée).
  if (def['emptyPlots'] !== 'include_as_zero') issues.push(`ESTIMATOR_OPTION_NOT_IMPLEMENTED: emptyPlots = ${String(def['emptyPlots'])}`);
  if (issues.length > 0) return { key, kind: null, reason: issues[0]!.split(':')[0]!, issues: [...new Set(issues)], se: false };
  const kind: EstKind = def['kind'] === 'area_weighted' ? 'ratio' : 'mean';
  return { key, kind, reason: null, issues: [], se: def['standardError'] === 'srs_between_plots' };
}

interface Obs { readonly ref: string; readonly y: number; readonly a: number }

/** Estimation par hectare : rapport Σy/Σa ou moyenne des y/a, avec erreur-type entre placettes (sans correction de population finie). */
export function estimate(kind: EstKind, obs: readonly Obs[], withSe: boolean): { value: number; uncertainty: Uncertainty; sums: Record<string, number> } {
  const n = obs.length;
  const sy = obs.reduce((s, o) => s + o.y, 0);
  const sa = obs.reduce((s, o) => s + o.a, 0);
  let value: number;
  let se: number | null = null;
  if (kind === 'ratio') {
    value = sy / sa;
    if (n >= 2) {
      const abar = sa / n;
      const ss = obs.reduce((s, o) => s + (o.y - value * o.a) ** 2, 0);
      se = Math.sqrt(ss / ((n - 1) * n * abar * abar));
    }
  } else {
    const d = obs.map((o) => o.y / o.a);
    value = d.reduce((s, x) => s + x, 0) / n;
    if (n >= 2) se = Math.sqrt(d.reduce((s, x) => s + (x - value) ** 2, 0) / (n - 1) / n);
  }
  const sums = { n, sumY: sy, sumAreaHa: sa };
  if (!withSe) return { value, uncertainty: { status: 'not_computed', reason: 'NOT_REQUESTED_BY_ESTIMATOR' }, sums };
  if (se === null) return { value, uncertainty: { status: 'not_computed', reason: 'FEWER_THAN_TWO_PLOTS' }, sums };
  return {
    value, sums,
    uncertainty: {
      status: 'computed', standardError: se,
      method: kind === 'ratio' ? 'srs_ratio_estimator_linearized' : 'srs_mean_of_plot_values',
      parameters: { n, df: n - 1, fpc: false, formula: kind === 'ratio' ? 'sqrt(sum((y_i - R*a_i)^2) / ((n-1) * n * abar^2))' : 'sqrt(sum((d_i - dbar)^2) / (n-1) / n)' },
    },
  };
}

// ---------------------------------------------------------------- couverture
interface Split { readonly used: Plot[]; readonly details: UnusedPlot[]; readonly unusable: number; readonly excluded: number; readonly expected: number }

function split(plots: readonly Plot[], q: Quantity, extra: (p: Plot) => string | null = () => null): Split {
  const used: Plot[] = [];
  const details: UnusedPlot[] = [];
  let unusable = 0;
  let excluded = 0;
  for (const p of plots) {
    if (p.excluded) {
      excluded++;
      details.push({ plot: p.ref, reason: 'PLOT_EXCLUDED_BY_DECISION', reasons: ['PLOT_EXCLUDED_BY_DECISION'] });
      continue;
    }
    const rs: string[] = [];
    if (!p.area.ok) rs.push('PLOT_AREA_UNDETERMINED');
    if (p.dataReason !== null) rs.push(p.dataReason);
    if ((q.kind === 'total' || q.kind === 'class') && p.totalReason !== null) rs.push(p.totalReason);
    if ((q.kind === 'class' || q.kind === 'label_class') && p.scheme !== q.scheme) rs.push('DBH_CLASS_SCHEME_DIFFERS');
    if ((q.kind === 'label' || q.kind === 'label_class') && !p.printed.has(q.label)) rs.push('COLUMN_NOT_PRINTED');
    const x = extra(p);
    if (x !== null) rs.push(x);
    if (rs.length > 0) {
      unusable++;
      details.push({ plot: p.ref, reason: rs[0]!, reasons: rs });
    } else used.push(p);
  }
  return { used, details, unusable, excluded, expected: plots.length };
}

function coverageOf(s: Split, policy: CoveragePolicy): Coverage {
  const status = s.used.length === 0 ? 'insufficient' : s.unusable === 0 ? 'complete' : policy === 'strict' ? 'insufficient' : 'partial';
  return { policy, status, expected: s.expected, used: s.used.length, unusable: s.unusable, excluded: s.excluded, details: s.details };
}

/** Raison bloquante liée à la couverture, ou null si le calcul peut avoir lieu. */
function coverageBlock(s: Split, policy: CoveragePolicy): string | null {
  if (s.unusable > 0 && policy === 'strict') return 'INSUFFICIENT_COVERAGE';
  if (s.used.length === 0) return 'NO_USABLE_PLOT';
  return null;
}

// ---------------------------------------------------------------- moteur
const UNC_NA: Uncertainty = { status: 'not_applicable' };
const UNC_NC: Uncertainty = { status: 'not_computed' };

export function computeInventory(input: CalcInput): ResultRow[] {
  if (input.spec !== 'inputs-v1') throw new Error(`Spécification d'entrée non prise en charge : ${String(input.spec)}`);
  const policy = input.request.coveragePolicy;
  const plots = preparePlots(input);
  const conventionKey = input.request.dbhClassConvention;
  const convKeys: readonly string[] = conventionKey === null ? [] : typeof conventionKey === 'string' ? [conventionKey] : conventionKey;
  // Une convention par grille de classes ; une placette dont la grille n'a pas de convention demandée : CONVENTION_SCHEME_MISMATCH.
  const convByScheme = new Map<string, { key: string; conv: CalcConvention }>();
  for (const k of convKeys) {
    const c = input.conventions[k];
    if (c === undefined) throw new Error(`Convention ${k} absente de l'entrée`);
    if (convByScheme.has(c.scheme)) throw new Error(`Deux conventions pour la grille ${c.scheme}`);
    convByScheme.set(c.scheme, { key: k, conv: c });
  }
  const convention = convKeys.length === 0 ? null : convByScheme;
  const convOf = (p: Plot) => convByScheme.get(p.scheme ?? '')!;
  const repDbh = (p: Plot) => (c: string) => Number(convOf(p).conv.classes[c]!.representativeDbhCm);
  const basal = (p: Plot) => (c: string) => Math.PI * (repDbh(p)(c) / 200) ** 2; // m² par tige
  const sq = (p: Plot) => (c: string) => repDbh(p)(c) ** 2;
  const convBlock = (p: Plot) => (convention !== null && (p.scheme === null || !convByScheme.has(p.scheme)) ? 'CONVENTION_SCHEME_MISMATCH' : null);
  const out: ResultRow[] = [];

  // ------------------------------------------------ placettes
  for (const p of plots) {
    const scope = { kind: 'plot', plot: p.ref } as const;
    const row = (r: Omit<ResultRow, 'scope' | 'estimator' | 'coverage' | 'nPlots'>): void => {
      out.push({ ...r, scope, estimator: null, coverage: null, nPlots: 1 });
    };
    const base = { plot: p.ref, protocol: p.protocolKey };
    if (p.area.ok) row({ metric: 'area', quantity: { kind: 'total' }, status: 'COMPUTED', value: p.area.ha, unit: 'ha', reason: null, method: p.area.method, provenance: { ...base, parameters: p.area.parameters }, uncertainty: UNC_NA });
    else row({ metric: 'area', quantity: { kind: 'total' }, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: p.area.reason, method: 'plot_area_determination', provenance: { ...base, detail: p.area.detail, parameters: p.area.parameters }, uncertainty: UNC_NA });

    const quantities: Quantity[] = [{ kind: 'total' }];
    const labels = [...p.printed].sort(cmp);
    for (const l of labels) quantities.push({ kind: 'label', label: l });
    if (p.scheme !== null) {
      for (const c of p.classes) quantities.push({ kind: 'class', scheme: p.scheme, classLabel: c });
      for (const l of labels) for (const c of p.classes) quantities.push({ kind: 'label_class', label: l, scheme: p.scheme, classLabel: c });
    }
    const ncDensity = !p.area.ok ? 'PLOT_AREA_UNDETERMINED' : p.dataReason;
    const areaProv = p.area.ok ? { areaHa: p.area.ha, areaMethod: p.area.method } : {};
    for (const q of quantities) {
      const totalBlock = (q.kind === 'total' || q.kind === 'class') ? p.totalReason : null;
      if (ncDensity === null && totalBlock !== null) {
        row({ metric: 'n_ha', quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: totalBlock, method: 'plot_count_over_area', provenance: base, uncertainty: UNC_NA });
        continue;
      }
      if (ncDensity !== null) {
        row({ metric: 'n_ha', quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: ncDensity, method: 'plot_count_over_area', provenance: { ...base, ...(p.area.ok ? {} : { areaDetail: p.area.detail }) }, uncertainty: UNC_NA });
        continue;
      }
      const s = stems(p, q);
      row({ metric: 'n_ha', quantity: q, status: 'COMPUTED', value: s / (p.area as { ha: number }).ha, unit: 'stems_ha', reason: null, method: 'plot_count_over_area', provenance: { ...base, stems: s, ...areaProv, emptyCellSemantics: 'zero' }, uncertainty: UNC_NA });
    }
    const total = stems(p, { kind: 'total' });
    for (const l of labels) {
      const q: Quantity = { kind: 'label', label: l };
      const shareBlock = p.dataReason ?? p.totalReason;
      if (shareBlock !== null) row({ metric: 'share_n', quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: shareBlock, method: 'plot_count_share', provenance: base, uncertainty: UNC_NA });
      else if (total === 0) row({ metric: 'share_n', quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: 'NO_STEMS', method: 'plot_count_share', provenance: base, uncertainty: UNC_NA });
      else row({ metric: 'share_n', quantity: q, status: 'COMPUTED', value: stems(p, q) / total, unit: 'ratio', reason: null, method: 'plot_count_share', provenance: { ...base, stems: stems(p, q), totalStems: total }, uncertainty: UNC_NA });
    }
    // Diamètres : G/ha, Dg, Dm, part en G exigent une convention de classes validée (diamètre représentatif).
    if (convention === null) {
      for (const m of ['g_ha', 'dg', 'dm', 'share_g'] as const) {
        row({ metric: m, quantity: { kind: 'total' }, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: 'DBH_CLASS_CONVENTION_NOT_VALIDATED', method: 'requires_dbh_class_convention', provenance: { ...base, scheme: p.scheme }, uncertainty: UNC_NA });
      }
    } else {
      const block = p.dataReason ?? convBlock(p);
      const prov = { ...base, convention: convBlock(p) === null ? convOf(p).key : conventionKey, scheme: p.scheme };
      const nc = (m: ResultRow['metric'], q: Quantity, reason: string, method: string) => row({ metric: m, quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason, method, provenance: prov, uncertainty: UNC_NA });
      const gTotal = block === null ? stems(p, { kind: 'total' }, basal(p)) : 0;
      for (const q of [{ kind: 'total' } as Quantity, ...labels.map((l): Quantity => ({ kind: 'label', label: l }))]) {
        if (block !== null) nc('g_ha', q, block, 'plot_basal_area_from_class_representative');
        else if (!p.area.ok) nc('g_ha', q, 'PLOT_AREA_UNDETERMINED', 'plot_basal_area_from_class_representative');
        else row({ metric: 'g_ha', quantity: q, status: 'COMPUTED', value: stems(p, q, basal(p)) / p.area.ha, unit: 'm2_ha', reason: null, method: 'plot_basal_area_from_class_representative', provenance: { ...prov, ...areaProv, basalAreaM2: stems(p, q, basal(p)) }, uncertainty: UNC_NA });
        const n = block === null ? stems(p, q) : 0;
        if (block !== null) {
          nc('dg', q, block, 'plot_quadratic_mean_dbh_from_class_representative');
          nc('dm', q, block, 'plot_mean_dbh_from_class_representative');
        } else if (n === 0) {
          nc('dg', q, 'NO_STEMS', 'plot_quadratic_mean_dbh_from_class_representative');
          nc('dm', q, 'NO_STEMS', 'plot_mean_dbh_from_class_representative');
        } else {
          row({ metric: 'dg', quantity: q, status: 'COMPUTED', value: Math.sqrt(stems(p, q, sq(p)) / n), unit: 'cm', reason: null, method: 'plot_quadratic_mean_dbh_from_class_representative', provenance: { ...prov, stems: n }, uncertainty: UNC_NA });
          row({ metric: 'dm', quantity: q, status: 'COMPUTED', value: stems(p, q, repDbh(p)) / n, unit: 'cm', reason: null, method: 'plot_mean_dbh_from_class_representative', provenance: { ...prov, stems: n }, uncertainty: UNC_NA });
        }
        if (q.kind === 'label') {
          if (block !== null || p.totalReason !== null) nc('share_g', q, block ?? p.totalReason!, 'plot_basal_area_share');
          else if (gTotal === 0) nc('share_g', q, 'NO_STEMS', 'plot_basal_area_share');
          else row({ metric: 'share_g', quantity: q, status: 'COMPUTED', value: stems(p, q, basal(p)) / gTotal, unit: 'ratio', reason: null, method: 'plot_basal_area_share', provenance: prov, uncertainty: UNC_NA });
        }
      }
    }
    row({ metric: 'hdom', quantity: { kind: 'total' }, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: p.proto.heightMeasurement === 'none' ? 'NO_HEIGHT_DATA' : 'NO_HDOM_DEFINITION', method: 'requires_height_data', provenance: { ...base, heightMeasurement: p.proto.heightMeasurement }, uncertainty: UNC_NA });
    row({ metric: 'v_ha', quantity: { kind: 'total' }, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: 'NO_ACTIVE_TARIFF', method: 'requires_volume_tariff', provenance: base, uncertainty: UNC_NA });
  }

  // ------------------------------------------------ strates
  const strata = [...new Set(plots.map((p) => p.stratum))].sort(cmp);
  for (const k of input.request.estimators) if (input.estimators[k] === undefined) throw new Error(`Estimateur ${k} absent de l'entrée`);
  const confirmedSpecies = new Map(input.speciesInterpretations.filter((x) => x[1] === 'species').map((x) => [x[0], x[2]]));
  // Libellés confirmés « morts sur pied » (lot 4C-D6) : jamais attribués à une essence dans la composition, laissés à part
  // (leur part reste celle de leur libellé) ; le dénominateur reste toutes les tiges, rien n'est renormalisé.
  const deadStanding = new Set(input.speciesInterpretations.filter((x) => x[1] === 'stem_state' && x[2] === 'dead_standing').map((x) => x[0]));

  for (const st of strata) {
    const sp = plots.filter((p) => p.stratum === st);
    const scope = { kind: 'stratum', stratum: st } as const;
    const labels = [...new Set(sp.flatMap((p) => [...p.printed]))].sort(cmp);
    const classKeys: { scheme: string; classLabel: string }[] = [];
    for (const s of [...new Set(sp.map((p) => p.scheme).filter((x): x is string => x !== null))].sort(cmp)) for (const c of input.schemes[s] ?? []) classKeys.push({ scheme: s, classLabel: c });
    const quantities: Quantity[] = [{ kind: 'total' }, ...labels.map((l): Quantity => ({ kind: 'label', label: l }))];
    for (const k of classKeys) quantities.push({ kind: 'class', ...k });
    for (const l of labels) for (const k of classKeys) quantities.push({ kind: 'label_class', label: l, ...k });

    const methods = [...new Set(sp.map((p) => p.proto.samplingMethod))].sort(cmp);
    const estimators = input.request.estimators.map((k) => resolveEstimator(k, input.estimators[k]!, methods));
    for (const e of estimators) {
      const row = (r: Omit<ResultRow, 'scope' | 'estimator'>): void => {
        out.push({ ...r, scope, estimator: e.key });
      };
      const method = e.kind === 'ratio' ? 'ratio_sum_y_over_sum_area' : 'mean_of_plot_densities';
      // Quantités N/ha
      for (const q of quantities) {
        const s = split(sp, q);
        const cov = coverageOf(s, policy);
        const blk = e.kind === null ? e.reason! : coverageBlock(s, policy);
        const prov = { estimator: e.key, usedPlots: s.used.map((p) => p.ref), ...(e.issues.length > 0 ? { estimatorIssues: e.issues } : {}) };
        if (blk !== null) {
          row({ metric: 'n_ha', quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: blk, method, provenance: prov, uncertainty: UNC_NC, coverage: cov, nPlots: s.used.length });
          continue;
        }
        const r = estimate(e.kind!, s.used.map((p) => ({ ref: p.ref, y: stems(p, q), a: (p.area as { ha: number }).ha })), e.se);
        row({ metric: 'n_ha', quantity: q, status: 'COMPUTED', value: r.value, unit: 'stems_ha', reason: null, method, provenance: { ...prov, ...r.sums }, uncertainty: r.uncertainty, coverage: cov, nPlots: s.used.length });
      }
      // Part en effectif par libellé : même jeu de placettes au numérateur et au dénominateur.
      for (const l of labels) {
        const q: Quantity = { kind: 'label', label: l };
        const s = split(sp, q, (p) => p.totalReason); // dénominateur = total de fiche
        const cov = coverageOf(s, policy);
        const blk = e.kind === null ? e.reason! : coverageBlock(s, policy);
        const m = 'share_of_estimates_same_plots';
        const prov = { estimator: e.key, usedPlots: s.used.map((p) => p.ref) };
        if (blk !== null) {
          row({ metric: 'share_n', quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: blk, method: m, provenance: prov, uncertainty: UNC_NC, coverage: cov, nPlots: s.used.length });
          continue;
        }
        const obs = (qq: Quantity) => s.used.map((p) => ({ ref: p.ref, y: stems(p, qq), a: (p.area as { ha: number }).ha }));
        const num = estimate(e.kind!, obs(q), false).value;
        const den = estimate(e.kind!, obs({ kind: 'total' }), false).value;
        if (den === 0) row({ metric: 'share_n', quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: 'NO_STEMS', method: m, provenance: prov, uncertainty: UNC_NC, coverage: cov, nPlots: s.used.length });
        else row({ metric: 'share_n', quantity: q, status: 'COMPUTED', value: num / den, unit: 'ratio', reason: null, method: m, provenance: { ...prov, numerator: num, denominator: den }, uncertainty: { status: 'not_computed', reason: 'NOT_IMPLEMENTED_FOR_RATIO_OF_ESTIMATES' }, coverage: cov, nPlots: s.used.length });
      }
      // Composition par essence canonique : seulement si chaque libellé porteur de tiges a une interprétation confirmée.
      {
        const s = split(sp, { kind: 'total' });
        const cov = coverageOf(s, policy);
        const withStemsAll = labels.filter((l) => s.used.some((p) => stems(p, { kind: 'label', label: l }) > 0));
        const apart = withStemsAll.filter((l) => deadStanding.has(l));
        const withStems = withStemsAll.filter((l) => !deadStanding.has(l));
        const missing = withStems.filter((l) => !confirmedSpecies.has(l));
        const m = 'share_by_confirmed_species_interpretation';
        const blk = e.kind === null ? e.reason! : coverageBlock(s, policy) ?? (missing.length > 0 ? 'NO_CONFIRMED_SPECIES_INTERPRETATION' : null);
        if (blk !== null) {
          row({ metric: 'share_n', quantity: { kind: 'species', speciesCode: null }, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: blk, method: m, provenance: { estimator: e.key, labelsWithoutConfirmedSpecies: missing }, uncertainty: UNC_NC, coverage: cov, nPlots: s.used.length });
        } else {
          const species = [...new Set(withStems.map((l) => confirmedSpecies.get(l)!))].sort(cmp);
          const yOf = (p: Plot, code: string) => withStems.filter((l) => confirmedSpecies.get(l) === code).reduce((t, l) => t + stems(p, { kind: 'label', label: l }), 0);
          const den = estimate(e.kind!, s.used.map((p) => ({ ref: p.ref, y: stems(p, { kind: 'total' }), a: (p.area as { ha: number }).ha })), false).value;
          for (const code of species) {
            const num = estimate(e.kind!, s.used.map((p) => ({ ref: p.ref, y: yOf(p, code), a: (p.area as { ha: number }).ha })), false).value;
            row({ metric: 'share_n', quantity: { kind: 'species', speciesCode: code }, status: 'COMPUTED', value: num / den, unit: 'ratio', reason: null, method: m, provenance: { estimator: e.key, labels: withStems.filter((l) => confirmedSpecies.get(l) === code), usedPlots: s.used.map((p) => p.ref), ...(apart.length > 0 ? { deadStandingLabelsApart: apart } : {}) }, uncertainty: { status: 'not_computed', reason: 'NOT_IMPLEMENTED_FOR_RATIO_OF_ESTIMATES' }, coverage: cov, nPlots: s.used.length });
          }
        }
      }
      // G/ha, Dg, Dm, part en G
      if (convention === null) {
        const s = split(sp, { kind: 'total' });
        for (const m of ['g_ha', 'dg', 'dm', 'share_g'] as const) {
          row({ metric: m, quantity: { kind: 'total' }, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: 'DBH_CLASS_CONVENTION_NOT_VALIDATED', method: 'requires_dbh_class_convention', provenance: { estimator: e.key }, uncertainty: UNC_NC, coverage: coverageOf(s, policy), nPlots: s.used.length });
        }
      } else {
        for (const q of [{ kind: 'total' } as Quantity, ...labels.map((l): Quantity => ({ kind: 'label', label: l }))]) {
          const s = split(sp, q, convBlock);
          const cov = coverageOf(s, policy);
          const blk = e.kind === null ? e.reason! : coverageBlock(s, policy);
          const prov = { estimator: e.key, convention: conventionKey, usedPlots: s.used.map((p) => p.ref) };
          const metrics = q.kind === 'label' ? (['g_ha', 'dg', 'dm', 'share_g'] as const) : (['g_ha', 'dg', 'dm'] as const);
          if (blk !== null) {
            for (const m of metrics) row({ metric: m, quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: blk, method: m === 'g_ha' ? method : 'ratio_of_estimates_same_plots', provenance: prov, uncertainty: UNC_NC, coverage: cov, nPlots: s.used.length });
            continue;
          }
          const obs = (f: (p: Plot) => number) => s.used.map((p) => ({ ref: p.ref, y: f(p), a: (p.area as { ha: number }).ha }));
          const g = estimate(e.kind!, obs((p) => stems(p, q, basal(p))), e.se);
          const n = estimate(e.kind!, obs((p) => stems(p, q)), false).value;
          const d2 = estimate(e.kind!, obs((p) => stems(p, q, sq(p))), false).value;
          const d1 = estimate(e.kind!, obs((p) => stems(p, q, repDbh(p))), false).value;
          const common = { coverage: cov, nPlots: s.used.length };
          row({ metric: 'g_ha', quantity: q, status: 'COMPUTED', value: g.value, unit: 'm2_ha', reason: null, method, provenance: { ...prov, ...g.sums }, uncertainty: g.uncertainty, ...common });
          const ncr = (m: ResultRow['metric']) => row({ metric: m, quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: 'NO_STEMS', method: 'ratio_of_estimates_same_plots', provenance: prov, uncertainty: UNC_NC, ...common });
          const ncrReason = (m: ResultRow['metric'], reason: string) => row({ metric: m, quantity: q, status: 'NOT_COMPUTABLE', value: null, unit: null, reason, method: 'ratio_of_estimates_same_plots', provenance: prov, uncertainty: UNC_NC, ...common });
          const unc: Uncertainty = { status: 'not_computed', reason: 'NOT_IMPLEMENTED_FOR_RATIO_OF_ESTIMATES' };
          if (n === 0) {
            ncr('dg');
            ncr('dm');
          } else {
            row({ metric: 'dg', quantity: q, status: 'COMPUTED', value: Math.sqrt(d2 / n), unit: 'cm', reason: null, method: 'ratio_of_estimates_same_plots', provenance: prov, uncertainty: unc, ...common });
            row({ metric: 'dm', quantity: q, status: 'COMPUTED', value: d1 / n, unit: 'cm', reason: null, method: 'ratio_of_estimates_same_plots', provenance: prov, uncertainty: unc, ...common });
          }
          if (q.kind === 'label' && s.used.some((p) => p.totalReason !== null)) ncrReason('share_g', 'PLOT_TOTAL_RULE_NOT_ESTABLISHED');
          else if (q.kind === 'label') {
            const gt = estimate(e.kind!, obs((p) => stems(p, { kind: 'total' }, basal(p))), false).value;
            if (gt === 0) ncr('share_g');
            else row({ metric: 'share_g', quantity: q, status: 'COMPUTED', value: g.value / gt, unit: 'ratio', reason: null, method: 'ratio_of_estimates_same_plots', provenance: prov, uncertainty: unc, ...common });
          }
        }
      }
    }
    // Hdom et volume : indépendants de l'estimateur, non calculables ici.
    const s = split(sp, { kind: 'total' });
    const cov = coverageOf(s, policy);
    const hReasons = [...new Set(sp.map((p) => (p.proto.heightMeasurement === 'none' ? 'NO_HEIGHT_DATA' : 'NO_HDOM_DEFINITION')))].sort(cmp);
    out.push({ scope, estimator: null, metric: 'hdom', quantity: { kind: 'total' }, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: hReasons.includes('NO_HEIGHT_DATA') ? 'NO_HEIGHT_DATA' : 'NO_HDOM_DEFINITION', method: 'requires_height_data', provenance: { reasons: hReasons }, uncertainty: UNC_NC, coverage: cov, nPlots: s.used.length });
    out.push({ scope, estimator: null, metric: 'v_ha', quantity: { kind: 'total' }, status: 'NOT_COMPUTABLE', value: null, unit: null, reason: 'NO_ACTIVE_TARIFF', method: 'requires_volume_tariff', provenance: {}, uncertainty: UNC_NC, coverage: cov, nPlots: s.used.length });
  }
  return out;
}
