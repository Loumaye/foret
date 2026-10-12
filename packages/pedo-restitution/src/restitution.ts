/**
 * 5D-C2d — construction de la restitution métier à partir de l'export en lecture seule (export-restitution.sql).
 * Fonction pure : aucune base, aucune horloge, aucun calcul pédologique. Elle REGROUPE et LIBELLE des données déjà
 * enregistrées ; elle ne recalcule rien, ne complète rien et n'interprète rien :
 *  - un résultat NON_EVALUABLE reste NON_EVALUABLE, avec le motif enregistré ; sa valeur reste absente (jamais 0) ;
 *  - un relevé sans résultat est signalé « calcul non lancé » : aucun résultat n'est fabriqué ;
 *  - les versions corrigées (relevés, horizons, résultats) restent visibles comme historiques, jamais effacées ;
 *  - la méthode et sa version sont celles de l'exécution d'origine, même si la méthode a été remplacée depuis.
 */
import {
  displayQuantity, labelBoundary, labelCalculationState, labelCarbonate, labelConfidence, labelDepthStatus, labelLifecycle, labelObservationType,
  labelPresence, labelQuantity, labelReason, labelRoots, labelSlopeMethod, labelSourceKind, labelStoppingReason, labelTextureMethod, labelUnit,
  labelValueStatus,
} from './labels.ts';
import type {
  CalculatedValueRecord, CalculationState, HorizonRecord, HorizonView, Json, Provenance, RecordState, RestitutionExport, RestitutionOutcome, ResultView,
  SoilObservationPointView, SoilObservationRecord, SoilObservationVersionView, TopographyPointView, TopographyRecord, TopographyVersionView,
} from './types.ts';

export const RESTITUTION_SPEC = 'pedo-restitution/1';

/** Message unique de refus : identique que la propriété n'existe pas ou qu'elle appartienne à une autre organisation. */
export const NOT_ACCESSIBLE_MESSAGE = 'PROPERTY_NOT_ACCESSIBLE : propriété absente ou non autorisée pour cet utilisateur dans cette organisation';

export const NOTICES: readonly string[] = [
  'Restitution en lecture seule : aucune donnée n\'est calculée, modifiée ou enregistrée par cette consultation.',
  'Les valeurs calculées sont des conversions mathématiques de la pente relevée (méthode slope_unit_conversion). '
    + 'Elles ne constituent ni un diagnostic pédologique, ni une interprétation de station forestière, ni une recommandation d\'essence ou de sylviculture.',
  'Aucune validation pédologique, scientifique ou juridique n\'est attestée par cette restitution.',
  'Les observations sont restituées telles qu\'enregistrées (textes « tels qu\'écrits » compris), sans normalisation ni interprétation.',
];

const stateOf = (supersededAt: string | null): RecordState => (supersededAt === null ? 'ACTIVE' : 'HISTORICAL');

/** Ordonne les versions d'une lignée en suivant la chaîne de corrections (supersedes_id), de l'initiale à la dernière. */
export function orderVersions<T extends { readonly id: string; readonly supersedesId: string | null; readonly recordedAt?: string }>(rows: readonly T[]): T[] {
  const ids = new Set(rows.map((r) => r.id));
  const next = new Map<string, T>();
  for (const r of rows) if (r.supersedesId !== null && ids.has(r.supersedesId)) next.set(r.supersedesId, r);
  const out: T[] = [];
  const seen = new Set<string>();
  const heads = rows.filter((r) => r.supersedesId === null || !ids.has(r.supersedesId));
  for (const h of heads) {
    let cur: T | undefined = h;
    while (cur !== undefined && !seen.has(cur.id)) {
      out.push(cur);
      seen.add(cur.id);
      cur = next.get(cur.id);
    }
  }
  for (const r of rows) if (!seen.has(r.id)) out.push(r);  // chaîne anormale : restituée quand même, rien n'est écarté
  return out;
}

function groupBy<T>(rows: readonly T[], key: (r: T) => string): Map<string, T[]> {
  const m = new Map<string, T[]>();
  for (const r of rows) {
    const k = key(r);
    const a = m.get(k);
    if (a === undefined) m.set(k, [r]);
    else a.push(r);
  }
  return m;
}

const raw = (pairs: readonly (readonly [string, string | null | undefined])[]): { label: string; value: string }[] =>
  pairs.filter((p): p is readonly [string, string] => p[1] !== null && p[1] !== undefined && p[1] !== '').map(([label, value]) => ({ label, value }));

function provenance(r: TopographyRecord | SoilObservationRecord, author: string | null): Provenance {
  return {
    sourceKind: labelSourceKind(r.sourceKind),
    sourceLocator: r.sourceLocator,
    hasSourceAttachment: r.hasSourceAttachment,
    recordedAt: r.recordedAt,
    recordedByName: r.recordedByName,
    observedOn: r.observedOn,
    dateAsWritten: r.dateAsWritten,
    authorAsWritten: author,
    managementUnit: r.managementUnitCode === null ? null : `${r.managementUnitCode}${r.managementUnitVersionNo === null ? '' : ` (version ${r.managementUnitVersionNo})`}`,
    visit: r.fieldVisitId === null ? null
      : { id: r.fieldVisitId, revisionNo: r.visitRevisionNo, observedOn: r.visitObservedOn, observerAsWritten: r.visitObserverAsWritten },
    confidence: labelConfidence(r.confidence),
  };
}

function topographyVersion(r: TopographyRecord, versionNo: number): TopographyVersionView {
  return {
    versionNo,
    id: r.id,
    state: stateOf(r.supersededAt),
    supersedesId: r.supersedesId,
    correctionReason: r.supersedeReason,
    supersededAt: r.supersededAt,
    provenance: provenance(r, r.authorAsWritten),
    recordNumberAsWritten: r.recordNumberAsWritten,
    locationAsWritten: r.locationAsWritten,
    slope: {
      valueAsRecorded: r.slopeValue,
      unit: labelUnit(r.slopeUnit),
      measurementMethod: labelSlopeMethod(r.slopeMethod),
      display: displayQuantity(r.slopeValue, r.slopeUnit, 'pente non relevée'),
    },
    otherRaw: raw([
      ['Altitude', r.altitudeValue === null ? null : `${displayQuantity(r.altitudeValue, r.altitudeUnit, '')}${r.altitudeMethod === null ? '' : ` (${r.altitudeMethod})`}`],
      ['Exposition (telle qu\'écrite)', r.aspectAsWritten],
      ['Azimut relevé', r.aspectAzimuthValue === null ? null : displayQuantity(r.aspectAzimuthValue, r.aspectAzimuthUnit, '')],
      ['Position sur le versant (telle qu\'écrite)', r.slopePositionAsWritten],
      ['Situation topographique (telle qu\'écrite)', r.topographicPositionAsWritten],
      ['Géologie (telle qu\'écrite)', r.geologyAsWritten],
      ['Remarques', r.remarksRaw],
    ]),
    soilObservationId: r.soilObservationId,
  };
}

const jsonString = (j: Json, key: string): string | null => {
  if (j === null || typeof j !== 'object' || Array.isArray(j)) return null;
  const v = (j as { readonly [k: string]: Json })[key];
  return typeof v === 'string' ? v : null;
};

function decimalsOf(v: string): number {
  const i = v.indexOf('.');
  return i < 0 ? 0 : v.length - i - 1;
}

function resultView(v: CalculatedValueRecord, versionNoOf: ReadonlyMap<string, number>): ResultView {
  const methodLabel = `${v.method.code} version ${v.method.version} — ${labelLifecycle(v.method.lifecycleStatus).label}`
    + (v.method.replacedBy === null ? '' : ` (remplacée par ${v.method.replacedBy} ; résultat conservé avec sa méthode d'origine)`);
  return {
    id: v.id,
    state: stateOf(v.supersededAt),
    quantity: labelQuantity(v.quantity),
    status: labelValueStatus(v.valueStatus),
    valueAsRecorded: v.valueNumeric,
    unit: labelUnit(v.unitCode),
    display: v.valueStatus === 'NON_EVALUABLE' || v.valueNumeric === null
      ? `NON_EVALUABLE — ${labelReason(v.reasonCode)?.label ?? 'motif non renseigné'}`
      : displayQuantity(v.valueNumeric, v.unitCode, ''),
    precision: v.valueNumeric === null ? null : `${decimalsOf(v.valueNumeric)} décimales enregistrées (arrondi technique du calcul)`,
    reason: labelReason(v.reasonCode),
    missingCriteria: v.missingCriteria,
    method: { ...v.method, label: methodLabel },
    engine: { name: v.run.engineName, version: v.run.engineVersion },
    run: { id: v.run.id, runAt: v.run.runAt, parameters: v.run.parameters },
    source: {
      entity: v.sourceEntity,
      recordId: v.sourceRecordId,
      lineageId: v.sourceLineageId,
      versionNo: versionNoOf.get(v.sourceRecordId) ?? null,
      isCurrent: v.sourceIsCurrent,
      valueAsRecorded: jsonString(v.inputsSnapshot, 'slope_value'),
      unitAsRecorded: jsonString(v.inputsSnapshot, 'slope_unit'),
      measurementMethod: jsonString(v.inputsSnapshot, 'slope_method'),
    },
    conversion: jsonString(v.intermediates, 'conversion'),
    calculationContext: v.calculationContext,
    inputsHash: v.inputsHash,
    calculationFingerprint: v.calculationFingerprint,
    supersedesId: v.supersedesId,
    correctionReason: v.supersedeReason,
    supersededAt: v.supersededAt,
    recordedAt: v.recordedAt,
  };
}

const QUANTITY_ORDER = ['SLOPE_DEGREE', 'SLOPE_PERCENT'];
const byQuantity = (a: ResultView, b: ResultView): number => {
  const ia = QUANTITY_ORDER.indexOf(a.quantity.code ?? ''), ib = QUANTITY_ORDER.indexOf(b.quantity.code ?? '');
  return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib) || (a.recordedAt < b.recordedAt ? -1 : a.recordedAt > b.recordedAt ? 1 : 0) || (a.id < b.id ? -1 : 1);
};

function calculationState(currentId: string | null, active: readonly ResultView[]): CalculationState {
  if (currentId === null) return 'NO_ACTIVE_VERSION';
  if (active.length === 0) return 'NOT_CALCULATED';
  if (active.some((r) => r.source.recordId !== currentId)) return 'SOURCE_CORRECTED_NOT_RECALCULATED';
  return 'UP_TO_DATE';
}

function horizonView(h: HorizonRecord): HorizonView {
  const unit = h.depthUnit;
  const depth = h.upperDepthValue === null && h.lowerDepthValue === null ? 'profondeurs non renseignées'
    : `${h.upperDepthValue === null ? '?' : displayQuantity(h.upperDepthValue, unit, '?')} – ${h.lowerDepthValue === null ? '?' : displayQuantity(h.lowerDepthValue, unit, '?')}`
      + ` (${labelBoundary(h.lowerBoundaryStatus).label})`;
  return {
    id: h.id,
    state: stateOf(h.supersededAt),
    order: h.horizonOrder,
    depth,
    raw: raw([
      ['Code d\'horizon (tel qu\'écrit)', h.horizonCodeAsWritten],
      ['Couleur (telle qu\'écrite)', h.colorAsWritten],
      ['Code Munsell', h.munsellCode],
      ['Texture (telle qu\'écrite)', h.textureAsWritten === null ? null : `${h.textureAsWritten} (${labelTextureMethod(h.textureMethod).label})`],
      ['Structure (telle qu\'écrite)', h.structureAsWritten],
      ['Éléments grossiers (tels qu\'écrits)', h.coarseFragmentsAsWritten],
      ['Éléments grossiers (valeur relevée)', h.coarseFragmentsValue === null ? null
        : `${displayQuantity(h.coarseFragmentsValue, h.coarseFragmentsUnit, '')}${h.coarseFragmentsBasis === null ? '' : ` (base ${h.coarseFragmentsBasis})`}`],
      ['Racines', labelRoots(h.rootPresence).label],
      ['Test carbonates', labelCarbonate(h.carbonateStatus).label],
      ['Humidité (telle qu\'écrite)', h.moistureAsWritten],
      ['Notes', h.notesRaw],
      ['Confiance', labelConfidence(h.confidence).label],
    ]),
    correctionReason: h.supersedeReason,
  };
}

function soilVersion(o: SoilObservationRecord, versionNo: number, horizons: readonly HorizonRecord[]): SoilObservationVersionView {
  return {
    versionNo,
    id: o.id,
    state: stateOf(o.supersededAt),
    correctionReason: o.supersedeReason,
    supersededAt: o.supersededAt,
    provenance: provenance(o, o.operatorAsWritten),
    observationType: o.observationType === 'OTHER' && o.observationTypeAsWritten !== null
      ? { code: 'OTHER', label: `autre : ${o.observationTypeAsWritten}` } : labelObservationType(o.observationType),
    labelAsWritten: o.labelAsWritten,
    raw: raw([
      ['Profondeur observée', o.observedDepthStatus === 'VALUE'
        ? displayQuantity(o.observedDepthValue, o.observedDepthUnit, '?') : labelDepthStatus(o.observedDepthStatus).label],
      ['Arrêt du sondage', o.stoppingReason === null && o.stoppingReasonAsWritten === null ? null
        : `${labelStoppingReason(o.stoppingReason).label}${o.stoppingReasonAsWritten === null ? '' : ` (« ${o.stoppingReasonAsWritten} »)`}`],
      ['Nappe d\'eau', `${labelPresence(o.waterTableStatus).label}${o.waterTableDepthValue === null ? '' : ` à ${displayQuantity(o.waterTableDepthValue, o.waterTableDepthUnit, '?')}`}`],
      ['Litière (telle qu\'écrite)', o.litterAsWritten],
      ['Humus (tel qu\'écrit)', o.humusAsWritten],
      ['Dénomination de sol (telle qu\'écrite dans la source, non validée)', o.classificationAsWritten],
      ['Source de la dénomination (telle qu\'écrite)', o.classificationSourceAsWritten],
      ['Remarques', o.remarksRaw],
    ]),
    horizons: horizons.filter((h) => h.soilObservationId === o.id).map(horizonView).sort((a, b) => a.order - b.order || (a.state === b.state ? 0 : a.state === 'ACTIVE' ? -1 : 1)),
  };
}

/** Construit la restitution ; refus sans détail si la propriété n'est pas visible par l'utilisateur. */
export function buildRestitution(x: RestitutionExport): RestitutionOutcome {
  if (!x.propertyVisible || x.property === null) return { status: 'PROPERTY_NOT_ACCESSIBLE', message: NOT_ACCESSIBLE_MESSAGE };

  const valuesByLineage = groupBy(x.values, (v) => v.sourceLineageId);
  const topographyPoints: TopographyPointView[] = [];
  for (const [lineageId, rows] of groupBy(x.topography, (t) => t.lineageId)) {
    const ordered = orderVersions(rows);
    const versionNoOf = new Map(ordered.map((r, i) => [r.id, i + 1] as const));
    const versions = ordered.map((r, i) => topographyVersion(r, i + 1));
    const current = ordered.find((r) => r.supersededAt === null) ?? null;
    const results = (valuesByLineage.get(lineageId) ?? []).map((v) => resultView(v, versionNoOf));
    const active = results.filter((r) => r.state === 'ACTIVE').sort(byQuantity);
    const historical = results.filter((r) => r.state === 'HISTORICAL').sort(byQuantity);
    const st = calculationState(current?.id ?? null, active);
    topographyPoints.push({
      lineageId, currentId: current?.id ?? null, versions,
      calculationState: { ...labelCalculationState(st), code: st },
      activeResults: active, historicalResults: historical,
    });
  }
  const firstRecorded = (p: TopographyPointView): string => p.versions[0]?.provenance.recordedAt ?? '';
  topographyPoints.sort((a, b) => (firstRecorded(a) < firstRecorded(b) ? -1 : firstRecorded(a) > firstRecorded(b) ? 1 : a.lineageId < b.lineageId ? -1 : 1));

  const soilObservationPoints: SoilObservationPointView[] = [];
  for (const [lineageId, rows] of groupBy(x.soilObservations, (o) => o.lineageId)) {
    const ordered = orderVersions(rows);
    soilObservationPoints.push({
      lineageId,
      currentId: ordered.find((r) => r.supersededAt === null)?.id ?? null,
      versions: ordered.map((o, i) => soilVersion(o, i + 1, x.horizons)),
    });
  }
  soilObservationPoints.sort((a, b) => {
    const ra = a.versions[0]?.provenance.recordedAt ?? '', rb = b.versions[0]?.provenance.recordedAt ?? '';
    return ra < rb ? -1 : ra > rb ? 1 : a.lineageId < b.lineageId ? -1 : 1;
  });

  const allActive = topographyPoints.flatMap((p) => p.activeResults);
  return {
    status: 'OK',
    restitution: {
      spec: RESTITUTION_SPEC,
      readOnly: true,
      property: x.property,
      notices: NOTICES,
      topographyPoints,
      soilObservationPoints,
      counts: {
        topographyPoints: topographyPoints.length,
        topographyVersions: x.topography.length,
        soilObservationPoints: soilObservationPoints.length,
        activeResults: allActive.length,
        historicalResults: topographyPoints.reduce((n, p) => n + p.historicalResults.length, 0),
        nonEvaluableActive: allActive.filter((r) => r.status.code === 'NON_EVALUABLE').length,
      },
    },
  };
}
