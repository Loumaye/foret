/**
 * 5D-D2c lot F (partie F2) — tests LF2-* : correspondance contrôlée export de campagne → entrées des moteurs
 * (buildCampaignInputs). Export SYNTHÉTIQUE écrit à la main ; méthode FICTIVE v = d²/1000 ; aucune donnée réelle.
 */
import { describe, it, check } from '@foret/testing';
import { computeCaliperInventory } from '@foret/caliper-inventory';
import { areaBasisFromSlopeCorrection, buildCampaignInputs, computeCubage, mapMethod, type CampaignExport } from '@foret/cubage';

const UNITS = [
  { code: 'mm', kind: 'length', factor: 0.001 }, { code: 'cm', kind: 'length', factor: 0.01 }, { code: 'm', kind: 'length', factor: 1 },
  { code: 'm3', kind: 'volume', factor: 1 }, { code: 'ha', kind: 'area', factor: 10000 },
];
const METHOD = {
  id: 'm-1', code: 'FICTIF_F2', version: 1, name: 'Méthode fictive (test)', family: 'ONE_ENTRY_TARIFF', author_or_body: 'Jeu de test', source_document: 'FIXTURE-FICTIVE',
  source_edition: null, source_date_as_written: null, status: 'ACTIVE', rights_status: 'OWN_DATA', diffusion_status: 'INTERNAL_ONLY', rights_note: 'test',
  scientific_status: 'SOURCE_VERIFIED', scientific_note: 'Fictif', species_scope: ['quercus_petraea'], territorial_scope_kind: 'NOT_RESTRICTED_BY_SOURCE', territory_codes: null,
  territorial_justification: 'Test', site_condition_limits: null,
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, { name: 'hc', quantity: 'CUT_HEIGHT', unit: 'm', cut: { kind: 'TOP_DIAMETER', value_cm: 7 }, accepted_provenance: ['FIELD_MEASURED'] }, { name: 'x', quantity: 'DMM', unit: 'cm', per_unit: 'm' }],
  validity_domain: { d: { min: 10, max: 80 } }, volume_kind: 'BOIS_FORT_TIGE', volume_source_label: 'Volume fictif', bark_convention: 'OVER_BARK', top_cut_kind: 'DIAMETER', top_cut_value_cm: 7,
  output_unit: 'm3', content_kind: 'FORMULA', formula: { fn: 'div', args: [{ fn: 'mul', args: [{ var: 'd' }, { var: 'd' }] }, { literal: 1000 }] }, table_content: null,
  content_not_loaded_reason: null, tests: [{ inputs: { d: 20 }, expected: 0.4, tolerance: 1e-12, source: 'calcul à la main' }],
  rounding_status: 'NONE_PRESCRIBED', rounding_rules: [], rounding_source_locator: 'fixture', rounding_note: null,
};
const SIMPLE_METHOD = { ...METHOD, inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }] };
const tree = (id: string, plot: string, o: Partial<CampaignExport['trees'][number]> = {}): CampaignExport['trees'][number] => ({
  id, plot_id: plot, species_code: 'quercus_petraea', species_label: 'Chêne', dbh_cm: 20, height_status: null, dbh_measure_height_m: 1.3, non_standard_reason: null,
  total_height_m: null, recorded_at: '2026-04-01T10:00:00+00:00', borderline: null, supplementary: [], ...o,
});
const EXP = (o: Partial<CampaignExport> = {}): CampaignExport => ({
  spec: 'cubage-campaign-export/1', campaign: { id: 'c', code: 'CAMP', acquisition: 'FIELD_ACQUISITION' },
  protocol: { protocol_version_id: 'pv', protocol_ref: 'PROTO@1', source: 'CAMPAIGN_PROTOCOL', sampling_method: 'full_census', slope_correction: 'horizontal_distances_measured', mixed_protocols: false },
  profile: { ref: 'PROF@1', nominal_height_status: 'DECLARED', nominal_height_value: 130, nominal_height_unit: 'cm', thresholds: [{ value: 175, quantity: 'DIAMETER', unit: 'mm', operator: 'GTE' }], ambiguous: false },
  exception_rules: [], estimator: null,
  plots: [{ plot_id: 'P1', revision_id: 'R1', area_ha: 0.6, protocol_sequence: 1 }, { plot_id: 'P2', revision_id: 'R2', area_ha: 0.4, protocol_sequence: 1 }],
  trees: [tree('t1', 'P1'), tree('t2', 'P2', { dbh_cm: 30 })],
  species: [{ code: 'quercus_petraea', group: 'broadleaf' }, { code: 'abies_alba', group: 'conifer' }], units: UNITS,
  bark_choice: { id: 'bc', profile_code: 'BARK_IGN', profile_version: 1, profile_kind: 'IGN', broadleaf_bark: 'OVER_BARK', conifer_bark: 'OVER_BARK', species_exceptions: {} },
  methods: [SIMPLE_METHOD], qualifications: [{ id: 'q', method_version_id: 'm-1', scientific_level: 'EXPERIMENTAL', source_verified: false, volume_definition_complete: false, validity_domain_documented: false,
    numerical_checks_ok: false, provenance_rights_documented: false, verified_by: null, note: 'test', supersedes_id: null, entered_by: null, self_verified: false, qualified_by: 'u', qualified_at: '2026-12-07T10:00:00+00:00' }],
  assignments: [{ id: 'a', scope_kind: 'ALL_TREES', species_codes: null, tree_group_code: null, tree_measurement_ids: null, method_version_id: 'm-1', parameters: {}, reason: 'test', decided_by: 'u', decided_at: '2026-12-07T10:00:00+00:00' }],
  manual_volumes: [], unit_assignments: [{ plot_id: 'P1', unit_ref: 'UG-A', decision_id: 'd1' }], unit_areas: [],
  protocol_versions: [{ sequence: 1, effective_at: '2026-01-01T00:00:00+00:00' }], ...o,
});

describe('5D-D2c lot F2 — correspondance export → moteurs', () => {
  it('LF2-01 pente : seules les corrections horizontales déclarées donnent une surface horizontale', () => {
    check({ id: 'LF2-01', title: 'Distances horizontales mesurées et surface projetée : HORIZONTAL ; aucune, rayon Excel + pente, inconnue, absente : INCONNUE (décision du 2026-12-07)', input: 'slope_correction',
      expected: ['HORIZONTAL', 'HORIZONTAL', 'UNKNOWN', 'UNKNOWN', 'UNKNOWN', 'UNKNOWN'],
      obtained: ['horizontal_distances_measured', 'projected_area_cosine', 'none', 'excel_radius_plus_slope_pct', 'unknown', null].map(areaBasisFromSlopeCorrection) });
  });
  it('LF2-02 plein : surface parcourue = somme des surfaces saisies ; une manquante la rend inconnue', () => {
    const ok = buildCampaignInputs(EXP());
    const miss = buildCampaignInputs(EXP({ plots: [{ plot_id: 'P1', revision_id: 'R1', area_ha: 0.6, protocol_sequence: 1 }, { plot_id: 'P2', revision_id: 'R2', area_ha: null, protocol_sequence: 1 }] }));
    const area = (i: typeof ok) => (i.caliper.design.kind === 'full_census' ? i.caliper.design.inventoriedAreaHa : 'AUTRE');
    check({ id: 'LF2-02', title: '0,6 + 0,4 = 1 ha ; une surface manquante : inconnue (CENSUS_AREA_INCOMPLETE), jamais complétée', input: 'surfaces',
      expected: { ok: 1, miss: null, issue: true, plotOf: { t1: 'P1', t2: 'P2' } }, obtained: { ok: area(ok), miss: area(miss), issue: miss.issues.includes('CENSUS_AREA_INCOMPLETE'), plotOf: ok.treePlot } });
  });
  it('LF2-03 seuil et hauteur nominale : conversions exactes par le référentiel d’unités', () => {
    const i = buildCampaignInputs(EXP());
    const circ = buildCampaignInputs(EXP({ profile: { ...EXP().profile, thresholds: [{ value: 55, quantity: 'CIRCUMFERENCE', unit: 'cm', operator: 'GTE' }] } }));
    const unk = buildCampaignInputs(EXP({ profile: { ...EXP().profile, thresholds: [{ value: 17.5, quantity: 'DIAMETER', unit: 'cm', operator: 'UNKNOWN' }] } }));
    check({ id: 'LF2-03', title: '175 mm ≥ → 17,5 cm ; 130 cm → 1,3 m exactement ; seuil en circonférence non converti ; opérateur inconnu non utilisé', input: 'profil',
      expected: { th: { status: 'DECLARED', valueCm: 17.5, operator: 'GTE', sourceRef: 'PROF@1' }, nominal: 1.3, circ: 'UNDECLARED', circIssue: true, unk: 'UNDECLARED' },
      obtained: { th: i.caliper.threshold, nominal: i.caliper.nominalMeasurementHeightM, circ: circ.caliper.threshold.status, circIssue: circ.issues.includes('THRESHOLD_NOT_USABLE_AS_DIAMETER'), unk: unk.caliper.threshold.status } });
  });
  it('LF2-04 essence non confirmée et hauteur de mesure non notée : jamais supposées', () => {
    const i = buildCampaignInputs(EXP({ trees: [tree('t1', 'P1', { species_code: null, species_label: 'Chêne ?' }), tree('t2', 'P2', { dbh_measure_height_m: null })] }));
    const inv = computeCaliperInventory(i.caliper);
    const t = (id: string) => (inv.status === 'COMPUTED' ? inv.trees.find((x) => x.id === id) : undefined);
    check({ id: 'LF2-04', title: 'Libellé non confirmé : essence inconnue (libellé conservé) ; hauteur de mesure non notée : inconnue → diamètre inutilisable, motif', input: 'données incomplètes',
      expected: { sp: { kind: 'SPECIES_UNKNOWN', raw: 'Chêne ?' }, dbh: 'MEASUREMENT_HEIGHT_UNKNOWN', issues: ['SPECIES_NOT_CONFIRMED:1', 'MEASUREMENT_HEIGHT_NOT_RECORDED:1'].every((x) => i.issues.includes(x)) },
      obtained: { sp: t('t1')?.species, dbh: ((d) => (d === undefined ? 'ABSENT' : d.status === 'NOT_AVAILABLE' ? d.reason : 'DISPONIBLE'))(t('t2')?.dbh), issues: true } });
  });
  it('LF2-05 mesures supplémentaires converties (découpe en cm → m, DMM en mm par m → cm par m)', () => {
    const i = buildCampaignInputs(EXP({ trees: [tree('t1', 'P1', { supplementary: [
      { quantity: 'CUT_HEIGHT', value: 950, value_unit: 'cm', per_length_unit: null, cut_kind: 'TOP_DIAMETER', cut_diameter_value: 70, cut_diameter_unit: 'mm', cut_description: null, provenance: 'FIELD_MEASURED', method_description: null, source_reference: null },
      { quantity: 'DMM', value: 15, value_unit: 'mm', per_length_unit: 'm', cut_kind: null, cut_diameter_value: null, cut_diameter_unit: null, cut_description: null, provenance: 'ESTIMATED', method_description: 'à l’œil', source_reference: null },
    ] })] }));
    const s = i.caliper.trees[0]!.supplementary;
    check({ id: 'LF2-05', title: '950 cm → 9,5 m, découpe 70 mm → 7 cm ; DMM 15 mm/m → 1,5 cm/m ; provenances conservées', input: 'supplémentaires',
      expected: { cut: { valueM: 9.5, cut: { kind: 'TOP_DIAMETER', valueCm: 7 }, provenance: 'FIELD_MEASURED', method: null, sourceRef: null }, dmm: { valueCmPerM: 1.5, provenance: 'ESTIMATED', method: 'à l’œil', sourceRef: null } },
      obtained: { cut: s?.cutHeight, dmm: s?.dmm } });
  });
  it('LF2-06 fiche de méthode : entrées de la base (snake_case) → moteur', () => {
    const m = mapMethod(METHOD);
    check({ id: 'LF2-06', title: 'Découpe, provenances admises et dénominateur de la DMM repris tels quels ; arrondi « aucun » sourcé', input: 'ref.volume_method_version',
      expected: { inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, { name: 'hc', quantity: 'CUT_HEIGHT', unit: 'm', cut: { kind: 'TOP_DIAMETER', valueCm: 7 }, acceptedProvenance: ['FIELD_MEASURED'] }, { name: 'x', quantity: 'DMM', unit: 'cm', perUnit: 'm' }], rounding: { status: 'NONE_PRESCRIBED', sourceLocator: 'fixture' } },
      obtained: { inputs: m.inputs, rounding: m.scientificRounding } });
  });
  it('LF2-07 placettes : estimateur jamais déduit ; protocoles mélangés signalés', () => {
    const plots = buildCampaignInputs(EXP({ protocol: { ...EXP().protocol, sampling_method: 'fixed_area_plot' } }));
    const mixed = buildCampaignInputs(EXP({ protocol: { ...EXP().protocol, mixed_protocols: true } }));
    check({ id: 'LF2-07', title: 'Par placettes sans estimateur choisi : ESTIMATOR_NOT_CHOSEN, aucun estimateur supposé ; relevés sous plusieurs protocoles : plan « autre »', input: 'plan',
      expected: { est: null, issue: true, mixed: 'other', mixedIssue: true },
      obtained: { est: plots.caliper.design.kind === 'fixed_area_plot' ? plots.caliper.design.estimator : 'AUTRE', issue: plots.issues.includes('ESTIMATOR_NOT_CHOSEN'),
        mixed: mixed.caliper.design.kind, mixedIssue: mixed.issues.includes('REVISIONS_UNDER_SEVERAL_PROTOCOLS') } });
  });
  it('LF2-08 chaîne complète sur l’export : volumes calculés par les moteurs', () => {
    const i = buildCampaignInputs(EXP());
    const inventory = computeCaliperInventory(i.caliper);
    const r = computeCubage({ label: 'F2', inventory, methods: i.methods, assignments: i.assignments, manualVolumes: i.manualVolumes, territoryCode: null, acceptClassRepresentativeDiameter: false,
      qualifications: i.qualifications, barkProfile: i.barkProfile, speciesCategories: i.speciesCategories });
    const total = r.status === 'COMPUTED' ? r.rows.find((x) => x.metric === 'volume' && x.group.kind === 'total')?.value : undefined;
    const ha = r.status === 'COMPUTED' ? r.rows.find((x) => x.metric === 'volume_ha' && x.group.kind === 'total')?.value : undefined;
    check({ id: 'LF2-08', title: '0,4 + 0,9 = 1,3 m³ sur 1 ha parcouru (horizontal) : 1,3 m³/ha ; aucune correspondance manquante', input: 'export complet',
      expected: { total: 1.3, ha: 1.3, issues: [] },
      obtained: { total: total?.status === 'COMPUTED' ? Math.round(total.value * 1e9) / 1e9 : null, ha: ha?.status === 'COMPUTED' ? Math.round(ha.value * 1e9) / 1e9 : null, issues: i.issues } });
  });
});
