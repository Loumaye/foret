/**
 * 5D-D2c lot F (partie F2, D2c.4) — correspondance CONTRÔLÉE entre l'export d'une campagne lu en base
 * (tooling/inventory/export-cubage-campaign.sql) et les entrées des moteurs purs (@foret/caliper-inventory, @foret/cubage).
 *
 * Module pur : il reçoit des lignes déjà lues (JSON), ne lit ni la base ni le disque, et ne suppose AUCUNE valeur absente.
 * Chaque correspondance qui ne peut pas être établie est restituée comme constat (`issues`), et la donnée reste absente : le
 * moteur produit alors NON_EVALUABLE avec son motif. Tableau des correspondances : docs/step-5/5D_D2C_LOT_F_LIAISON_BASE_MOTEUR.md.
 *
 * Règles de correspondance décidées par François le 2026-12-07 :
 * - pente : seules les corrections déclarées « distances horizontales mesurées » ou « surface projetée (cosinus) » donnent une
 *   surface HORIZONTALE ; toute autre déclaration (aucune, rayon Excel + pente, inconnue) donne une base de surface INCONNUE ;
 * - inventaire en plein : la surface parcourue est la somme des surfaces saisies des relevés actifs (toujours notée) ; une
 *   seule surface manquante la rend inconnue ;
 * - surface d'UG : seulement la surface VALIDÉE (inv.management_unit_area_validation_current).
 */
import type { AreaBasis, CaliperInventoryInput, CaliperTree, HeightExceptionRule, ProtocolVersionEffective, RecordedTree, SupplementaryMeasurements } from '@foret/caliper-inventory';
import type { EstimatorStructure } from '@foret/inventory-protocol';
import type { CampaignBarkProfile, ManualVolume, MethodAssignment, MethodInput, MethodQualification, RoundingRule, ScientificRounding, VolumeMethodVersion } from './types.ts';
import type { PlotUnitAssignment, UnitArea } from './units.ts';

export const CAMPAIGN_EXPORT_SPEC = 'cubage-campaign-export/1';

/** Ligne d'unité du référentiel (facteur vers l'unité canonique de sa grandeur). */
export interface ExportUnit { readonly code: string; readonly kind: string; readonly factor: number }

export interface CampaignExport {
  readonly spec: string;
  readonly campaign: { readonly id: string; readonly code: string; readonly acquisition: string | null };
  readonly protocol: {
    readonly protocol_version_id: string | null;
    readonly protocol_ref: string | null;
    readonly source: 'CAMPAIGN_PROTOCOL' | 'PRIMARY_PROTOCOL' | 'REVISIONS' | 'NONE';
    readonly sampling_method: string | null;
    readonly slope_correction: string | null;
    readonly mixed_protocols: boolean;
  };
  readonly profile: {
    readonly ref: string | null;
    readonly nominal_height_status: string | null;
    readonly nominal_height_value: number | null;
    readonly nominal_height_unit: string | null;
    readonly thresholds: readonly { readonly value: number | null; readonly quantity: string; readonly unit: string | null; readonly operator: string }[];
    readonly ambiguous: boolean;
  };
  readonly exception_rules: readonly { readonly ref: string; readonly reason: string; readonly min_height_m: number; readonly max_height_m: number; readonly applies_to: readonly string[] }[];
  readonly estimator: { readonly ref: string; readonly definition: Record<string, unknown> } | null;
  readonly plots: readonly { readonly plot_id: string; readonly revision_id: string; readonly area_ha: number | null; readonly protocol_sequence: number | null }[];
  readonly trees: readonly {
    readonly id: string;
    readonly plot_id: string;
    readonly species_code: string | null;
    readonly species_label: string;
    readonly dbh_cm: number | null;
    readonly height_status: string | null;
    readonly dbh_measure_height_m: number | null;
    readonly non_standard_reason: string | null;
    readonly total_height_m: number | null;
    readonly recorded_at: string | null;
    readonly borderline: { readonly status: string; readonly decision: string; readonly rule_ref: string; readonly justification: string } | null;
    readonly supplementary: readonly {
      readonly quantity: string; readonly value: number; readonly value_unit: string; readonly per_length_unit: string | null; readonly cut_kind: string | null;
      readonly cut_diameter_value: number | null; readonly cut_diameter_unit: string | null; readonly cut_description: string | null;
      readonly provenance: string; readonly method_description: string | null; readonly source_reference: string | null;
    }[];
  }[];
  readonly species: readonly { readonly code: string; readonly group: string | null }[];
  readonly units: readonly ExportUnit[];
  readonly bark_choice: { readonly id: string; readonly profile_code: string; readonly profile_version: number; readonly profile_kind: string; readonly broadleaf_bark: string; readonly conifer_bark: string; readonly species_exceptions: Record<string, string> } | null;
  readonly methods: readonly Record<string, unknown>[];
  readonly qualifications: readonly Record<string, unknown>[];
  readonly assignments: readonly { readonly id: string; readonly scope_kind: string; readonly species_codes: readonly string[] | null; readonly tree_group_code: string | null; readonly tree_measurement_ids: readonly string[] | null; readonly method_version_id: string; readonly parameters: Record<string, number>; readonly reason: string; readonly decided_by: string | null; readonly decided_at: string }[];
  readonly manual_volumes: readonly { readonly tree_id: string; readonly value: number; readonly unit: string; readonly volume_kind: string; readonly volume_source_label: string; readonly bark_convention: string; readonly top_cut_kind: string; readonly top_cut_value_cm: number | null; readonly top_cut_description: string | null; readonly note: string; readonly entered_by: string | null; readonly entered_at: string }[];
  readonly unit_assignments: readonly { readonly plot_id: string; readonly unit_ref: string; readonly decision_id: string }[];
  readonly unit_areas: readonly { readonly unit_ref: string; readonly area_ha: number }[];
  readonly protocol_versions: readonly { readonly sequence: number; readonly effective_at: string }[];
  /** Lot F3 : groupes 0011 en vigueur (placette, niveau UG ou version d'UG) et rattachement 0040 de la placette ; absent des exports antérieurs. */
  readonly unit_suggestions?: readonly {
    readonly plot_id: string; readonly group_id: string; readonly level: string; readonly status: string; readonly purpose: string;
    readonly target_unit_id: string | null; readonly target_unit_code: string | null; readonly target_version_id: string | null; readonly target_version_label: string | null;
    readonly decided_at: string | null; readonly decision_note: string | null;
    readonly link_version_id: string | null; readonly link_unit_id: string | null; readonly link_version_label: string | null;
  }[];
}

export interface CampaignInputs {
  readonly caliper: CaliperInventoryInput;
  readonly methods: readonly VolumeMethodVersion[];
  readonly qualifications: readonly MethodQualification[];
  readonly assignments: readonly MethodAssignment[];
  readonly manualVolumes: readonly ManualVolume[];
  readonly barkProfile: CampaignBarkProfile | null;
  readonly speciesCategories: Readonly<Record<string, 'broadleaf' | 'conifer'>>;
  readonly unitAssignments: readonly PlotUnitAssignment[];
  readonly unitAreas: readonly UnitArea[];
  readonly treePlot: Readonly<Record<string, string>>;
  readonly recordedTrees: readonly RecordedTree[];
  readonly protocolVersions: readonly ProtocolVersionEffective[];
  /** Correspondances non établies (la donnée reste absente : aucune valeur supposée). */
  readonly issues: readonly string[];
}

const HORIZONTAL_SLOPE_CORRECTIONS = new Set(['horizontal_distances_measured', 'projected_area_cosine']);

/** Base de la surface d'après la correction de pente DÉCLARÉE par le protocole (règle de François du 2026-12-07). */
export function areaBasisFromSlopeCorrection(slopeCorrection: string | null): AreaBasis {
  return slopeCorrection !== null && HORIZONTAL_SLOPE_CORRECTIONS.has(slopeCorrection) ? 'HORIZONTAL' : 'UNKNOWN';
}

/** Décimal exact d'un nombre (écriture la plus courte) : entier × 10^-échelle. */
function decimal(x: number): { readonly n: bigint; readonly scale: number } {
  const s = String(x);
  const m = /^(-?)(\d+)(?:\.(\d+))?(?:e([+-]\d+))?$/i.exec(s);
  if (m === null) throw new RangeError(`Nombre non décimal : ${s}`);
  const frac = m[3] ?? '';
  let n = BigInt(`${m[1]}${m[2]}${frac}`);
  let scale = frac.length - Number(m[4] ?? 0);
  if (scale < 0) { n *= 10n ** BigInt(-scale); scale = 0; }
  return { n, scale };
}

/**
 * Conversion par le référentiel d'unités (même grandeur), calculée en rationnel exact puis arrondie une seule fois au double
 * le plus proche (130 cm → 1,3 m exactement) ; `null` si l'unité est inconnue ou d'une autre grandeur.
 */
function convert(units: ReadonlyMap<string, ExportUnit>, value: number, from: string, to: string): number | null {
  const a = units.get(from);
  const b = units.get(to);
  if (a === undefined || b === undefined || a.kind !== b.kind || !Number.isFinite(value)) return null;
  const v = decimal(value), fa = decimal(a.factor), fb = decimal(b.factor);
  if (fb.n === 0n) return null;
  const num = v.n * fa.n * 10n ** BigInt(fb.scale);
  const den = fb.n * 10n ** BigInt(v.scale + fa.scale);
  const g = (x: bigint, y: bigint): bigint => (y === 0n ? (x < 0n ? -x : x) : g(y, x % y));
  const d = g(num, den);
  return Number(num / d) / Number(den / d);
}

const str = (x: unknown): string => (typeof x === 'string' ? x : '');
const num = (x: unknown): number | null => (typeof x === 'number' && Number.isFinite(x) ? x : typeof x === 'string' && x.trim() !== '' && Number.isFinite(Number(x)) ? Number(x) : null);

function mapInput(i: Record<string, unknown>): MethodInput {
  const out: Record<string, unknown> = { name: str(i['name']), quantity: str(i['quantity']), unit: typeof i['unit'] === 'string' ? i['unit'] : null };
  if (typeof i['parameter_code'] === 'string') out['parameterCode'] = i['parameter_code'];
  if (typeof i['per_unit'] === 'string') out['perUnit'] = i['per_unit'];
  if (typeof i['reference_height_m'] === 'number') out['referenceHeightM'] = i['reference_height_m'];
  const c = i['cut'] as Record<string, unknown> | undefined;
  if (c !== undefined && c !== null) out['cut'] = c['kind'] === 'TOP_DIAMETER' ? { kind: 'TOP_DIAMETER', valueCm: num(c['value_cm']) ?? Number.NaN } : { kind: str(c['kind']), description: str(c['description']) };
  if (Array.isArray(i['accepted_provenance'])) out['acceptedProvenance'] = i['accepted_provenance'];
  return out as unknown as MethodInput;
}

/** Ligne de ref.volume_method_version (+ arrondis) → version de méthode du moteur (aucune valeur ajoutée). */
export function mapMethod(m: Record<string, unknown>): VolumeMethodVersion {
  const rs = str(m['rounding_status']);
  const rounding: ScientificRounding = rs === 'NONE_PRESCRIBED'
    ? { status: 'NONE_PRESCRIBED', sourceLocator: str(m['rounding_source_locator']) }
    : rs === 'PRESCRIBED'
      ? { status: 'PRESCRIBED', sourceLocator: str(m['rounding_source_locator']), rules: ((m['rounding_rules'] as unknown[] | null) ?? []).map((r) => { const x = r as Record<string, unknown>; return { stage: str(x['stage']), target: str(x['target']), unit: typeof x['unit'] === 'string' ? x['unit'] : null, increment: str(x['increment']), mode: str(x['mode']), sourceLocator: str(x['source_locator']) } as RoundingRule; }) }
      : rs === 'PRESCRIBED_UNDOCUMENTED' ? { status: 'PRESCRIBED_UNDOCUMENTED', note: str(m['rounding_note']) } : { status: 'NOT_ASSESSED' };
  const ck = str(m['content_kind']);
  const topKind = str(m['top_cut_kind']);
  const domain = (m['validity_domain'] ?? {}) as Record<string, { min?: unknown; max?: unknown }>;
  return {
    id: str(m['id']), methodCode: str(m['code']), version: num(m['version']) ?? 0, name: str(m['name']), family: str(m['family']) as VolumeMethodVersion['family'],
    authorOrBody: str(m['author_or_body']), sourceDocument: str(m['source_document']), sourceEdition: typeof m['source_edition'] === 'string' ? m['source_edition'] : null,
    sourceDate: typeof m['source_date_as_written'] === 'string' ? m['source_date_as_written'] : null, lifecycle: str(m['status']) as VolumeMethodVersion['lifecycle'],
    rights: { status: str(m['rights_status']) as VolumeMethodVersion['rights']['status'], diffusion: str(m['diffusion_status']) as VolumeMethodVersion['rights']['diffusion'], note: str(m['rights_note']) },
    scientific: { status: str(m['scientific_status']) as VolumeMethodVersion['scientific']['status'], note: str(m['scientific_note']) },
    speciesScope: (m['species_scope'] as string[] | null) ?? [],
    territorialScope: str(m['territorial_scope_kind']) === 'TERRITORIES'
      ? { kind: 'TERRITORIES', codes: (m['territory_codes'] as string[] | null) ?? [], justification: str(m['territorial_justification']) }
      : { kind: 'NOT_RESTRICTED_BY_SOURCE', justification: str(m['territorial_justification']) },
    siteConditionLimits: typeof m['site_condition_limits'] === 'string' ? m['site_condition_limits'] : null,
    inputs: ((m['inputs'] as Record<string, unknown>[] | null) ?? []).map(mapInput),
    validityDomain: Object.fromEntries(Object.entries(domain).map(([k, b]) => [k, { min: num(b?.min), max: num(b?.max) }])),
    volumeDefinition: {
      kind: str(m['volume_kind']) as VolumeMethodVersion['volumeDefinition']['kind'], sourceLabel: str(m['volume_source_label']), bark: str(m['bark_convention']) as VolumeMethodVersion['volumeDefinition']['bark'],
      topCut: topKind === 'DIAMETER' ? { kind: 'DIAMETER', valueCm: num(m['top_cut_value_cm']) ?? Number.NaN } : topKind === 'OTHER' ? { kind: 'OTHER', description: str(m['top_cut_description']) } : { kind: 'NONE_DECLARED' },
      unit: str(m['output_unit']),
    },
    content: ck === 'FORMULA' ? { kind: 'FORMULA', expression: m['formula'] as never } : ck === 'TABLE' ? { kind: 'TABLE', axes: ((m['table_content'] as Record<string, unknown>)?.['axes'] ?? []) as never, cells: ((m['table_content'] as Record<string, unknown>)?.['cells'] ?? {}) as never } : { kind: 'NOT_LOADED', reason: str(m['content_not_loaded_reason']) },
    tests: ((m['tests'] as Record<string, unknown>[] | null) ?? []).map((t) => ({ inputs: (t['inputs'] ?? {}) as Record<string, number>, expected: num(t['expected']) ?? Number.NaN, tolerance: num(t['tolerance']) ?? Number.NaN, source: str(t['source']) })),
    scientificRounding: rounding,
  };
}

export function mapQualification(q: Record<string, unknown>): MethodQualification {
  const req = (ok: string, ev: string) => ({ satisfied: q[ok] === true, evidence: str(q[ev]) });
  return {
    id: str(q['id']), methodVersionId: str(q['method_version_id']), level: str(q['scientific_level']) as MethodQualification['level'],
    requirements: {
      sourceVerified: req('source_verified', 'source_verified_evidence'), volumeDefinition: req('volume_definition_complete', 'volume_definition_evidence'),
      validityDomain: req('validity_domain_documented', 'validity_domain_evidence'), numericalChecks: req('numerical_checks_ok', 'numerical_checks_evidence'),
      provenanceRights: req('provenance_rights_documented', 'provenance_rights_evidence'),
    },
    enteredBy: typeof q['entered_by'] === 'string' ? q['entered_by'] : null, verifiedBy: typeof q['verified_by'] === 'string' ? q['verified_by'] : null,
    qualifiedBy: str(q['qualified_by']), qualifiedAt: str(q['qualified_at']), selfVerified: q['self_verified'] === true, note: str(q['note']),
    supersedesId: typeof q['supersedes_id'] === 'string' ? q['supersedes_id'] : null,
  };
}

/** Correspondance complète export → entrées des moteurs. */
export function buildCampaignInputs(e: CampaignExport): CampaignInputs {
  const issues: string[] = [];
  if (e.spec !== CAMPAIGN_EXPORT_SPEC) issues.push(`EXPORT_SPEC_UNKNOWN:${e.spec}`);
  const units = new Map(e.units.map((u) => [u.code, u]));
  const p = e.protocol;
  if (p.mixed_protocols) issues.push('REVISIONS_UNDER_SEVERAL_PROTOCOLS');
  if (p.source === 'NONE') issues.push('PROTOCOL_NOT_DETERMINED');
  const basis = areaBasisFromSlopeCorrection(p.slope_correction);
  if (basis !== 'HORIZONTAL') issues.push(`AREA_BASIS_UNKNOWN:${p.slope_correction ?? 'NULL'}`);
  // Seuil : diamètre seulement (aucune conversion circonférence → diamètre supposée ici) ; opérateur GTE ou GT.
  let threshold: CaliperInventoryInput['threshold'] = { status: 'UNDECLARED' };
  if (e.profile.ambiguous) issues.push('MEASUREMENT_PROFILE_AMBIGUOUS');
  const dia = e.profile.thresholds.filter((t) => t.quantity === 'DIAMETER' && t.value !== null && t.unit !== null && (t.operator === 'GTE' || t.operator === 'GT'));
  if (!e.profile.ambiguous && dia.length === 1) {
    const v = convert(units, dia[0]!.value!, dia[0]!.unit!, 'cm');
    if (v === null) issues.push('THRESHOLD_UNIT_INVALID');
    else threshold = { status: 'DECLARED', valueCm: v, operator: dia[0]!.operator as 'GTE' | 'GT', sourceRef: e.profile.ref ?? '' };
  } else if (e.profile.thresholds.length > 0) issues.push(dia.length > 1 ? 'THRESHOLD_AMBIGUOUS' : 'THRESHOLD_NOT_USABLE_AS_DIAMETER');
  const nominal = e.profile.nominal_height_status === 'DECLARED' && e.profile.nominal_height_value !== null && e.profile.nominal_height_unit !== null
    ? convert(units, e.profile.nominal_height_value, e.profile.nominal_height_unit, 'm') : null;
  if (nominal === null) issues.push('NOMINAL_HEIGHT_UNDECLARED');

  let design: CaliperInventoryInput['design'];
  const sm = p.mixed_protocols ? 'mixed' : p.sampling_method;
  if (sm === 'full_census') {
    const areas = e.plots.map((x) => x.area_ha);
    const known = areas.length > 0 && areas.every((a) => a !== null);
    if (!known) issues.push('CENSUS_AREA_INCOMPLETE');
    design = { kind: 'full_census', inventoriedAreaHa: known ? areas.reduce((s: number, a) => s + (a as number), 0) : null, areaBasis: basis };
  } else if (sm === 'fixed_area_plot') {
    if (e.estimator === null) issues.push('ESTIMATOR_NOT_CHOSEN');
    design = {
      kind: 'fixed_area_plot', plots: e.plots.map((x) => ({ id: x.plot_id, areaHa: x.area_ha, areaBasis: basis })),
      estimator: e.estimator === null ? null : { ref: e.estimator.ref, structure: e.estimator.definition as unknown as EstimatorStructure },
    };
  } else {
    design = { kind: 'other', description: `sampling_method:${sm ?? 'NULL'}` };
  }
  const census = design.kind === 'full_census';
  const treePlot: Record<string, string> = {};
  const trees: CaliperTree[] = e.trees.map((t) => {
    if (census) treePlot[t.id] = t.plot_id;
    const hs = t.height_status;
    const measurementHeight: CaliperTree['measurementHeight'] = hs === 'NOMINAL' ? { status: 'NOMINAL' }
      : hs === 'ACTUAL' && t.dbh_measure_height_m !== null
        ? (t.non_standard_reason !== null ? { status: 'ACTUAL', valueM: t.dbh_measure_height_m, exceptionReason: t.non_standard_reason as 'FORK' } : { status: 'ACTUAL', valueM: t.dbh_measure_height_m })
        : hs === null && t.dbh_measure_height_m !== null ? { status: 'ACTUAL', valueM: t.dbh_measure_height_m } : { status: 'UNKNOWN' };
    const sup: Record<string, unknown> = {};
    for (const s of t.supplementary) {
      const prov = { provenance: s.provenance, method: s.method_description, sourceRef: s.source_reference };
      if (s.quantity === 'TOTAL_HEIGHT') sup['totalHeight'] = prov;
      else if (s.quantity === 'CUT_HEIGHT') {
        const v = convert(units, s.value, s.value_unit, 'm');
        const cut = s.cut_kind === 'TOP_DIAMETER' ? { kind: 'TOP_DIAMETER', valueCm: s.cut_diameter_value !== null && s.cut_diameter_unit !== null ? convert(units, s.cut_diameter_value, s.cut_diameter_unit, 'cm') : null } : { kind: 'DESCRIBED', description: s.cut_description ?? '' };
        if (v === null || (cut.kind === 'TOP_DIAMETER' && cut.valueCm === null)) issues.push(`SUPPLEMENTARY_UNIT_INVALID:${t.id}`);
        else sup['cutHeight'] = { valueM: v, cut, ...prov };
      } else if (s.quantity === 'DMM') {
        const numerator = convert(units, s.value, s.value_unit, 'cm');
        const den = s.per_length_unit === null ? null : convert(units, 1, s.per_length_unit, 'm');
        if (numerator === null || den === null || !(den > 0)) issues.push(`SUPPLEMENTARY_UNIT_INVALID:${t.id}`);
        else sup['dmm'] = { valueCmPerM: numerator / den, ...prov };
      }
    }
    const tree: CaliperTree = {
      id: t.id, plotId: census ? null : t.plot_id, speciesCode: t.species_code ?? t.species_label,
      diameter: t.dbh_cm !== null ? { kind: 'MEASURED', valueCm: t.dbh_cm } : { kind: 'NONE' }, measurementHeight, totalHeightM: t.total_height_m,
    };
    const withB = t.borderline === null ? tree : { ...tree, borderline: { status: t.borderline.status as 'PROTOCOL_LIMIT_TREE', decision: t.borderline.decision as 'RETAINED', ruleRef: t.borderline.rule_ref, justification: t.borderline.justification } };
    return Object.keys(sup).length === 0 ? withB : { ...withB, supplementary: sup as SupplementaryMeasurements };
  });
  const speciesWithoutConfirmation = e.trees.filter((t) => t.species_code === null).length;
  if (speciesWithoutConfirmation > 0) issues.push(`SPECIES_NOT_CONFIRMED:${speciesWithoutConfirmation}`);
  const unknownHeight = trees.filter((t) => t.measurementHeight.status === 'UNKNOWN').length;
  if (unknownHeight > 0) issues.push(`MEASUREMENT_HEIGHT_NOT_RECORDED:${unknownHeight}`);
  const caliper: CaliperInventoryInput = {
    inventoryRef: { campaign: e.campaign.code, stand: null, protocol: p.protocol_ref ?? '' },
    speciesCatalog: e.species.map((s) => s.code), design, threshold, nominalMeasurementHeightM: nominal, classScheme: null, representativeConvention: null, trees,
    heightExceptionRules: e.exception_rules.map((r): HeightExceptionRule => ({ ref: r.ref, reason: r.reason as 'FORK', minHeightM: r.min_height_m, maxHeightM: r.max_height_m, appliesTo: r.applies_to as HeightExceptionRule['appliesTo'] })),
  };
  const b = e.bark_choice;
  const barkProfile: CampaignBarkProfile | null = b === null ? null : {
    choiceRef: b.id, profileCode: b.profile_code, profileVersion: b.profile_version, kind: b.profile_kind as CampaignBarkProfile['kind'],
    broadleaf: b.broadleaf_bark as CampaignBarkProfile['broadleaf'], conifer: b.conifer_bark as CampaignBarkProfile['conifer'], speciesExceptions: b.species_exceptions as CampaignBarkProfile['speciesExceptions'],
  };
  const speciesCategories: Record<string, 'broadleaf' | 'conifer'> = {};
  for (const s of e.species) if (s.group === 'broadleaf' || s.group === 'conifer') speciesCategories[s.code] = s.group;
  const assignments: MethodAssignment[] = e.assignments.map((a) => ({
    id: a.id, methodVersionId: a.method_version_id, parameters: a.parameters, reason: a.reason, decidedBy: a.decided_by ?? '', decidedAt: a.decided_at,
    scope: a.scope_kind === 'SPECIES' ? { kind: 'SPECIES', codes: a.species_codes ?? [] } : a.scope_kind === 'TREE_GROUP' ? { kind: 'TREE_GROUP', code: a.tree_group_code ?? '', treeIds: a.tree_measurement_ids ?? [] } : { kind: 'ALL_TREES' },
  }));
  const manualVolumes: ManualVolume[] = e.manual_volumes.map((m) => ({
    treeId: m.tree_id, value: m.value, enteredBy: m.entered_by ?? '', enteredAt: m.entered_at, note: m.note,
    definition: { kind: m.volume_kind as never, sourceLabel: m.volume_source_label, bark: m.bark_convention as never, unit: m.unit,
      topCut: m.top_cut_kind === 'DIAMETER' ? { kind: 'DIAMETER', valueCm: m.top_cut_value_cm ?? Number.NaN } : m.top_cut_kind === 'OTHER' ? { kind: 'OTHER', description: m.top_cut_description ?? '' } : { kind: 'NONE_DECLARED' } },
  }));
  return {
    caliper, methods: e.methods.map(mapMethod), qualifications: e.qualifications.map(mapQualification), assignments, manualVolumes, barkProfile, speciesCategories,
    unitAssignments: e.unit_assignments.map((u) => ({ plotId: u.plot_id, unitRef: u.unit_ref, decisionRef: u.decision_id })),
    unitAreas: e.unit_areas.map((u) => ({ unitRef: u.unit_ref, validatedAreaHa: u.area_ha })),
    treePlot,
    recordedTrees: e.trees.map((t) => {
      const plot = e.plots.find((x) => x.plot_id === t.plot_id);
      return { treeId: t.id, revisionProtocolSequence: plot?.protocol_sequence ?? null, recordedAt: t.recorded_at ?? '' };
    }),
    protocolVersions: e.protocol_versions.map((v) => ({ sequence: v.sequence, effectiveAt: v.effective_at })),
    issues: [...new Set(issues)],
  };
}
