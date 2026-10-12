import { describe, it, check } from '@foret/testing';
import {
  buildRestitution, NOT_ACCESSIBLE_MESSAGE, orderVersions, renderRestitutionText,
  type CalculatedValueRecord, type PedoRestitution, type RestitutionExport, type SoilObservationRecord, type TopographyRecord, type HorizonRecord,
} from '@foret/pedo-restitution';

// Données synthétiques reprenant la forme exacte de l'export (export-restitution.sql) ; valeurs du parcours 5D-C2c.
const PROP = { id: '5c2c0000-0000-0000-0000-0000000000a1', name: 'Propriété test' };
const topo = (id: string, lineageId: string, slope: string | null, unit: string | null, extra: Partial<TopographyRecord> = {}): TopographyRecord => ({
  id, lineageId, supersedesId: null, supersedeReason: null, supersededAt: null, recordedAt: '2026-10-08 10:00:00+00', recordedByName: 'Alice',
  sourceKind: 'FIELD_MEASUREMENT', sourceLocator: null, hasSourceAttachment: false, recordNumberAsWritten: null, locationAsWritten: null,
  observedOn: null, dateAsWritten: null, authorAsWritten: null, managementUnitCode: 'U1', managementUnitVersionNo: 1,
  fieldVisitId: 'visit-1', visitRevisionNo: 1, visitObservedOn: '2026-05-12', visitObserverAsWritten: 'Observateur (test)', soilObservationId: null,
  slopeValue: slope, slopeUnit: unit, slopeMethod: slope === null ? null : 'CLINOMETER', altitudeValue: null, altitudeUnit: null, altitudeMethod: null,
  aspectAsWritten: null, aspectAzimuthValue: null, aspectAzimuthUnit: null, slopePositionAsWritten: null, topographicPositionAsWritten: null,
  geologyAsWritten: null, remarksRaw: null, confidence: 'MEDIUM', ...extra,
});
const METHOD = { code: 'slope_unit_conversion', version: '1', title: 'Conversion de pente', kind: 'CALCULATION', contentStatus: 'SPECIFICATION_LOADED',
  lifecycleStatus: 'APPROVED_FOR_PROJECT', replacedBy: null };
const RUN = { id: 'run-1', runAt: '2026-10-08 10:05:00+00', engineName: '@foret/pedo-engine', engineVersion: 'c2c.1', parameters: {} };
const val = (id: string, src: TopographyRecord, quantity: string, status: string, value: string | null, unit: string | null,
  extra: Partial<CalculatedValueRecord> = {}): CalculatedValueRecord => ({
  id, lineageId: `l-${id}`, quantity, sourceEntity: 'site_topography_observation', sourceRecordId: src.id, sourceLineageId: src.lineageId, sourceIsCurrent: src.supersededAt === null,
  valueStatus: status, valueNumeric: value, unitCode: unit, reasonCode: null, missingCriteria: [],
  inputsSnapshot: { slope_value: src.slopeValue, slope_unit: src.slopeUnit, slope_method: src.slopeMethod }, inputsHash: `ih-${id}`,
  intermediates: { conversion: 'PCT_TO_DEG' }, assumptions: [], calculationContext: { method_code: 'slope_unit_conversion', parameters: {} },
  calculationFingerprint: `fp-${id}`, supersedesId: null, supersedeReason: null, supersededAt: null, recordedAt: '2026-10-08 10:05:00+00', run: RUN, method: METHOD, ...extra,
});
const ne = (id: string, src: TopographyRecord, quantity: string, reason: string, missing: string[]): CalculatedValueRecord =>
  val(id, src, quantity, 'NON_EVALUABLE', null, null, { reasonCode: reason, missingCriteria: missing, intermediates: {} });

// Scénario : T1 12,5 % corrigé en 14 % (recalculé) ; T2 30° ; T4 pente absente ; T5 90° ; T6 relevé jamais calculé.
const T1 = topo('t1', 't1', '12.5', 'slope_pct', { supersededAt: '2026-10-08 11:00:00+00' });
const T1b = topo('t1b', 't1', '14.0', 'slope_pct', { supersedesId: 't1', supersedeReason: 'erreur de lecture', recordedAt: '2026-10-08 11:00:00+00' });
const T2 = topo('t2', 't2', '30.0', 'deg');
const T4 = topo('t4', 't4', null, null, { sourceKind: 'FIELD_OBSERVATION', confidence: 'LOW' });
const T5 = topo('t5', 't5', '90.0', 'deg');
const T6 = topo('t6', 't6', '8.0', 'deg', { recordedAt: '2026-10-08 12:00:00+00' });
const VALUES: CalculatedValueRecord[] = [
  val('v1d', T1, 'SLOPE_DEGREE', 'COMPUTED', '7.1250', 'deg', { supersededAt: '2026-10-08 11:10:00+00' }),
  val('v1p', T1, 'SLOPE_PERCENT', 'COMPUTED', '12.5000', 'slope_pct', { supersededAt: '2026-10-08 11:10:00+00' }),
  val('v1bd', T1b, 'SLOPE_DEGREE', 'COMPUTED', '7.9696', 'deg', { supersedesId: 'v1d', supersedeReason: 'Relevé source corrigé', recordedAt: '2026-10-08 11:10:00+00' }),
  val('v1bp', T1b, 'SLOPE_PERCENT', 'COMPUTED', '14.0000', 'slope_pct', { supersedesId: 'v1p', supersedeReason: 'Relevé source corrigé', recordedAt: '2026-10-08 11:10:00+00' }),
  val('v2d', T2, 'SLOPE_DEGREE', 'COMPUTED', '30.0000', 'deg', { intermediates: { conversion: 'IDENTITY' } }),
  val('v2p', T2, 'SLOPE_PERCENT', 'COMPUTED', '57.7350', 'slope_pct', { intermediates: { conversion: 'DEG_TO_PCT' } }),
  ne('v4d', T4, 'SLOPE_DEGREE', 'SLOPE_NOT_OBSERVED', ['slope_value']),
  ne('v4p', T4, 'SLOPE_PERCENT', 'SLOPE_NOT_OBSERVED', ['slope_value']),
  ne('v5d', T5, 'SLOPE_DEGREE', 'SLOPE_ANGLE_OUT_OF_DOMAIN', ['slope_angle_below_90_degrees']),
  ne('v5p', T5, 'SLOPE_PERCENT', 'SLOPE_ANGLE_OUT_OF_DOMAIN', ['slope_angle_below_90_degrees']),
];
const SOIL: SoilObservationRecord = {
  id: 's1', lineageId: 's1', supersedesId: null, supersedeReason: null, supersededAt: null, recordedAt: '2026-10-08 09:00:00+00', recordedByName: 'Alice',
  sourceKind: 'FIELD_OBSERVATION', sourceLocator: null, hasSourceAttachment: false, labelAsWritten: 'Fosse F1', observationType: 'AUGER', observationTypeAsWritten: null,
  observedOn: null, dateAsWritten: null, operatorAsWritten: 'Opérateur (test)', managementUnitCode: 'U1', managementUnitVersionNo: 1,
  fieldVisitId: 'visit-1', visitRevisionNo: 1, visitObservedOn: '2026-05-12', visitObserverAsWritten: 'Observateur (test)',
  observedDepthStatus: 'VALUE', observedDepthValue: '60.00', observedDepthUnit: 'cm', stoppingReason: 'STONE', stoppingReasonAsWritten: 'cailloux',
  waterTableStatus: 'NOT_OBSERVED', waterTableDepthValue: null, waterTableDepthUnit: null, litterAsWritten: 'feuilles de chêne', humusAsWritten: 'mull ?',
  classificationAsWritten: 'brunisol (fiche)', classificationSourceAsWritten: 'fiche terrain', remarksRaw: null, confidence: 'MEDIUM',
};
const HZ = (id: string, order: number, extra: Partial<HorizonRecord> = {}): HorizonRecord => ({
  id, lineageId: id, soilObservationId: 's1', parentLineageId: 's1', supersedesId: null, supersedeReason: null, supersededAt: null, horizonOrder: order,
  upperDepthValue: order === 1 ? '0.00' : '20.00', lowerDepthValue: order === 1 ? '20.00' : null, depthUnit: 'cm',
  lowerBoundaryStatus: order === 1 ? 'OBSERVED' : 'NOT_REACHED', horizonCodeAsWritten: order === 1 ? 'A' : 'S', colorAsWritten: 'brun', munsellCode: null,
  textureAsWritten: 'limoneux', textureMethod: 'FIELD_TACTILE', structureAsWritten: null, coarseFragmentsAsWritten: '10 %', coarseFragmentsValue: null,
  coarseFragmentsUnit: null, coarseFragmentsBasis: null, rootPresence: 'PRESENT', carbonateStatus: 'NOT_TESTED', moistureAsWritten: null, notesRaw: null,
  confidence: 'MEDIUM', ...extra,
});
const EXPORT: RestitutionExport = {
  spec: 'pedo-restitution-export/1', propertyVisible: true, property: PROP,
  topography: [T1, T1b, T2, T4, T5, T6].map((t) => (t.id === 't6' ? t : { ...t, soilObservationId: t.id === 't2' ? 's1' : null })),
  soilObservations: [SOIL], horizons: [HZ('h1', 1), HZ('h2', 2)], values: VALUES,
};
const build = (x: RestitutionExport): PedoRestitution => {
  const o = buildRestitution(x);
  if (o.status !== 'OK') throw new Error(o.message);
  return o.restitution;
};
const R = build(EXPORT);
const point = (lineage: string) => R.topographyPoints.find((p) => p.lineageId === lineage)!;
const summary = (lineage: string) => point(lineage).activeResults.map((r) => `${r.quantity.code}=${r.display}|${r.status.code}|${r.reason?.code ?? '-'}`);

describe('5D-C2d — restitution métier pédologique (lecture seule)', () => {
  it('C2DU-01 consultation d\'une propriété, de ses relevés et de leurs résultats', () => {
    check({ id: 'C2DU-01', title: 'Propriété, 5 points de relevé (6 versions), 8 résultats actifs dont 4 NON_EVALUABLE, 2 historiques, 1 observation de sol ; lecture seule déclarée',
      input: 'EXPORT', expected: [PROP, 5, 6, 8, 4, 2, 1, true, 'pedo-restitution/1'],
      obtained: [R.property, R.counts.topographyPoints, R.counts.topographyVersions, R.counts.activeResults, R.counts.nonEvaluableActive, R.counts.historicalResults,
        R.counts.soilObservationPoints, R.readOnly, R.spec] });
  });
  it('C2DU-02 restitution fidèle des valeurs et des unités', () => {
    const d = point('t2').activeResults;
    check({ id: 'C2DU-02a', title: 'Valeurs telles qu\'enregistrées (texte numeric(14,4), sans arrondi) ; affichage français (virgule, ° et %) ; unités et précision',
      input: 'T2 30°', expected: [['30.0000', '30,0000°', 'deg', 'degrés (°)', '4 décimales enregistrées (arrondi technique du calcul)'],
        ['57.7350', '57,7350 %', 'slope_pct', 'pourcentage de pente (%)', '4 décimales enregistrées (arrondi technique du calcul)']],
      obtained: d.map((r) => [r.valueAsRecorded, r.display, r.unit.code, r.unit.label, r.precision]) });
    const v = point('t2').versions[0]!;
    check({ id: 'C2DU-02b', title: 'Observation d\'origine : valeur brute, unité et méthode de mesure ; visite, unité de gestion, auteur de la saisie, source',
      input: 'T2', expected: ['30.0', 'deg', 'clinomètre', '30,0°', 'visit-1', 1, '2026-05-12', 'U1 (version 1)', 'Alice', 'mesure de terrain', 's1'],
      obtained: [v.slope.valueAsRecorded, v.slope.unit.code, v.slope.measurementMethod.label, v.slope.display, v.provenance.visit?.id, v.provenance.visit?.revisionNo,
        v.provenance.visit?.observedOn, v.provenance.managementUnit, v.provenance.recordedByName, v.provenance.sourceKind.label, v.soilObservationId] });
    const r = d[1]!;
    check({ id: 'C2DU-02c', title: 'Méthode, version, moteur, exécution, paramètres, contexte, empreintes, données sources et conversion restitués',
      input: 'T2 SLOPE_PERCENT',
      expected: ['slope_unit_conversion', '1', '@foret/pedo-engine', 'c2c.1', 'run-1', {}, 'ih-v2p', 'fp-v2p', 't2', 1, true, '30.0', 'deg', 'CLINOMETER', 'DEG_TO_PCT',
        { method_code: 'slope_unit_conversion', parameters: {} }],
      obtained: [r.method.code, r.method.version, r.engine.name, r.engine.version, r.run.id, r.run.parameters, r.inputsHash, r.calculationFingerprint, r.source.recordId,
        r.source.versionNo, r.source.isCurrent, r.source.valueAsRecorded, r.source.unitAsRecorded, r.source.measurementMethod, r.conversion, r.calculationContext] });
  });
  it('C2DU-03 NON_EVALUABLE avec son motif réel, jamais remplacé par zéro', () => {
    check({ id: 'C2DU-03a', title: 'Pente absente et angle de 90° : statut NON_EVALUABLE, motif et critères enregistrés ; valeur absente (null), aucun « 0 »',
      input: ['T4', 'T5'],
      expected: [['SLOPE_DEGREE=NON_EVALUABLE — Pente non relevée|NON_EVALUABLE|SLOPE_NOT_OBSERVED', 'SLOPE_PERCENT=NON_EVALUABLE — Pente non relevée|NON_EVALUABLE|SLOPE_NOT_OBSERVED'],
        ['SLOPE_DEGREE=NON_EVALUABLE — Angle de 90° ou plus : conversion mathématiquement impossible|NON_EVALUABLE|SLOPE_ANGLE_OUT_OF_DOMAIN',
          'SLOPE_PERCENT=NON_EVALUABLE — Angle de 90° ou plus : conversion mathématiquement impossible|NON_EVALUABLE|SLOPE_ANGLE_OUT_OF_DOMAIN'],
        [null, null, null, null], [['slope_value'], ['slope_angle_below_90_degrees']], 'pente non relevée'],
      obtained: [summary('t4'), summary('t5'), [...point('t4').activeResults, ...point('t5').activeResults].map((r) => r.valueAsRecorded),
        [point('t4').activeResults[0]!.missingCriteria, point('t5').activeResults[0]!.missingCriteria], point('t4').versions[0]!.slope.display] });
    const odd = build({ ...EXPORT, values: [ne('vx', T4, 'SLOPE_DEGREE', 'MOTIF_FUTUR_X', [])] });
    check({ id: 'C2DU-03b', title: 'Motif inconnu du libellé : code restitué tel quel, jamais masqué ni remplacé', input: 'MOTIF_FUTUR_X',
      expected: ['MOTIF_FUTUR_X', 'MOTIF_FUTUR_X (libellé non défini)'],
      obtained: [odd.topographyPoints.find((p) => p.lineageId === 't4')!.activeResults[0]!.reason?.code, odd.topographyPoints.find((p) => p.lineageId === 't4')!.activeResults[0]!.reason?.label] });
  });
  it('C2DU-04 résultats actifs et historiques ; corrections sans écraser l\'observation initiale', () => {
    const p = point('t1');
    check({ id: 'C2DU-04', title: 'T1 : version 1 (12,5 %, HISTORIQUE) conservée, version 2 (14 %, EN VIGUEUR, motif de correction) ; 2 résultats actifs issus de la version 2, 2 historiques clos issus de la version 1',
      input: 'T1 corrigé',
      expected: [[1, 'HISTORICAL', '12.5', null], [2, 'ACTIVE', '14.0', 'erreur de lecture'], ['7.9696', '14.0000'], [2, 2], ['v1d', 'v1p'], ['7.1250', '12.5000'], [1, 1],
        ['HISTORICAL', 'HISTORICAL'], 'UP_TO_DATE'],
      obtained: [[p.versions[0]!.versionNo, p.versions[0]!.state, p.versions[0]!.slope.valueAsRecorded, p.versions[0]!.correctionReason],
        [p.versions[1]!.versionNo, p.versions[1]!.state, p.versions[1]!.slope.valueAsRecorded, p.versions[1]!.correctionReason],
        p.activeResults.map((r) => r.valueAsRecorded), p.activeResults.map((r) => r.source.versionNo), p.activeResults.map((r) => r.supersedesId),
        p.historicalResults.map((r) => r.valueAsRecorded), p.historicalResults.map((r) => r.source.versionNo), p.historicalResults.map((r) => r.state), p.calculationState.code] });
  });
  it('C2DU-05 état du calcul, sans recalcul ni résultat fabriqué', () => {
    const stale = build({ ...EXPORT, values: VALUES.filter((v) => !v.id.startsWith('v1b')).map((v) => (v.id === 'v1d' || v.id === 'v1p' ? { ...v, supersededAt: null } : v)) });
    const sp = stale.topographyPoints.find((p) => p.lineageId === 't1')!;
    check({ id: 'C2DU-05', title: 'Relevé jamais calculé : NOT_CALCULATED, aucun résultat ; relevé corrigé non recalculé : SOURCE_CORRECTED_NOT_RECALCULATED, anciens résultats restitués tels quels',
      input: ['T6', 'T1 corrigé sans recalcul'],
      expected: ['NOT_CALCULATED', 0, 0, 'SOURCE_CORRECTED_NOT_RECALCULATED', ['7.1250', '12.5000'], [false, false], [1, 1]],
      obtained: [point('t6').calculationState.code, point('t6').activeResults.length, point('t6').historicalResults.length, sp.calculationState.code,
        sp.activeResults.map((r) => r.valueAsRecorded), sp.activeResults.map((r) => r.source.isCurrent), sp.activeResults.map((r) => r.source.versionNo)] });
  });
  it('C2DU-06 propriété non autorisée : refus sans fuite', () => {
    const o = buildRestitution({ ...EXPORT, propertyVisible: false, property: null });
    const o2 = buildRestitution({ ...EXPORT, propertyVisible: false });
    check({ id: 'C2DU-06', title: 'Propriété invisible : PROPERTY_NOT_ACCESSIBLE, message unique, aucune donnée restituée même si l\'export en contenait (défense en profondeur)',
      input: ['propertyVisible = false, property = null', 'propertyVisible = false, données présentes'],
      expected: ['PROPERTY_NOT_ACCESSIBLE', NOT_ACCESSIBLE_MESSAGE, ['message', 'status'], 'PROPERTY_NOT_ACCESSIBLE', ['message', 'status']],
      obtained: [o.status, o.status === 'OK' ? null : o.message, Object.keys(o).sort(), o2.status, Object.keys(o2).sort()] });
  });
  it('C2DU-07 méthode historique remplacée depuis', () => {
    const repl = build({ ...EXPORT, values: VALUES.map((v) => ({ ...v, method: { ...v.method, lifecycleStatus: 'REPLACED', replacedBy: 'slope_unit_conversion@2' } })) });
    const r = repl.topographyPoints.find((p) => p.lineageId === 't2')!.activeResults[0]!;
    check({ id: 'C2DU-07', title: 'Méthode remplacée : résultats conservés avec la méthode et la version d\'origine, remplacement signalé', input: 'REPLACED',
      expected: [8, 'slope_unit_conversion', '1', 'REPLACED', 'slope_unit_conversion@2', true],
      obtained: [repl.counts.activeResults, r.method.code, r.method.version, r.method.lifecycleStatus, r.method.replacedBy, r.method.label.includes('remplacée par slope_unit_conversion@2')] });
  });
  it('C2DU-08 aucun diagnostic, station ou recommandation dans la restitution', () => {
    const keys: string[] = [];
    const walk = (o: unknown): void => {
      if (o !== null && typeof o === 'object') for (const [k, v] of Object.entries(o)) { keys.push(k); walk(v); }
    };
    walk(R);
    const text = renderRestitutionText(R).toLowerCase().split('\n').filter((l) => !l.startsWith('! '));
    check({ id: 'C2DU-08', title: 'Aucune clé ni ligne de diagnostic, station, recommandation, essence ou aptitude (hors avertissements) ; avertissements présents',
      input: 'restitution', expected: [[], [], true],
      obtained: [keys.filter((k) => /diagnos|station|recommand|essence|suitab|aptitude|assessment/i.test(k)),
        text.filter((l) => /diagnostic|station|recommand|essence|aptitude/.test(l)),
        R.notices.some((n) => n.includes('ni un diagnostic pédologique'))] });
  });
  it('C2DU-09 pureté et déterminisme', () => {
    const before = JSON.stringify(EXPORT);
    const a = JSON.stringify(build(EXPORT)), b = JSON.stringify(build(JSON.parse(before) as RestitutionExport));
    check({ id: 'C2DU-09', title: 'Même entrée → même restitution ; entrée non modifiée', input: 'EXPORT', expected: [true, true],
      obtained: [a === b, JSON.stringify(EXPORT) === before] });
  });
  it('C2DU-10 observations de sol et horizons bruts', () => {
    const s = R.soilObservationPoints[0]!.versions[0]!;
    check({ id: 'C2DU-10', title: 'Observation de sol : type, repère, profondeur, arrêt, humus tel qu\'écrit, dénomination « telle qu\'écrite, non validée » ; horizons ordonnés avec leurs profondeurs',
      input: 'S1', expected: ['sondage à la tarière', 'Fosse F1', 'Opérateur (test)',
        ['Profondeur observée : 60,00 cm', 'Arrêt du sondage : pierre (« cailloux »)', 'Nappe d\'eau : non observée', 'Litière (telle qu\'écrite) : feuilles de chêne',
          'Humus (tel qu\'écrit) : mull ?', 'Dénomination de sol (telle qu\'écrite dans la source, non validée) : brunisol (fiche)', 'Source de la dénomination (telle qu\'écrite) : fiche terrain'],
        ['0,00 cm – 20,00 cm (limite inférieure observée)', '20,00 cm – ? (limite inférieure non atteinte)']],
      obtained: [s.observationType.label, s.labelAsWritten, s.provenance.authorAsWritten, s.raw.map((x) => `${x.label} : ${x.value}`), s.horizons.map((h) => h.depth)] });
  });
  it('C2DU-11 rendu texte', () => {
    const t = renderRestitutionText(R);
    check({ id: 'C2DU-11', title: 'Texte : lecture seule, EN VIGUEUR / HISTORIQUE, NON_EVALUABLE avec motif, calcul non lancé ; aucune valeur nulle affichée « 0,0000 »',
      input: 'R', expected: [true, true, true, true, true, false],
      obtained: [t.startsWith('RESTITUTION PÉDOLOGIQUE — LECTURE SEULE'), t.includes('EN VIGUEUR') && t.includes('HISTORIQUE'),
        t.includes('NON_EVALUABLE — Pente non relevée [statut NON_EVALUABLE ; motif SLOPE_NOT_OBSERVED]'), t.includes('[NOT_CALCULATED]'),
        t.includes('Pente convertie en degrés : 7,9696°'), /: 0(,0+)?(°| %)/.test(t)] });
  });
  it('C2DU-12 ordre des versions par la chaîne de corrections', () => {
    const rows = [{ id: 'c', supersedesId: 'b' }, { id: 'a', supersedesId: null }, { id: 'b', supersedesId: 'a' }];
    check({ id: 'C2DU-12', title: 'Chaîne a → b → c restituée dans l\'ordre, quel que soit l\'ordre de lecture', input: rows, expected: ['a', 'b', 'c'],
      obtained: orderVersions(rows).map((r) => r.id) });
  });
});
