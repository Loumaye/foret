import { describe, it, check } from '@foret/testing';
import {
  checkSlope, isCalendarDate, planCorrection, planCreate, REFUSAL_MESSAGES,
  type EntryContext, type EntryPlan, type SlopeEntryInput,
} from '@foret/slope-entry';

const ORG = '00000000-0000-0000-0000-0000000000a1';
const PROP = '5c2e0000-0000-0000-0000-0000000000a1';
const MU = '5c2e0003-0000-0000-0000-0000000000a1';
const REV = '5c2e0007-0000-0000-0000-0000000000a1';
const VISIT = '5c2e0006-0000-0000-0000-0000000000a1';
const OBS = '5c2e1000-0000-0000-0000-000000000001';
const CTX: EntryContext = {
  organizationId: ORG, propertyVisible: true, propertyWritable: true,
  muVersion: { id: MU, code: 'U1', active: true, closed: false },
  revision: { id: REV, visitId: VISIT, revisionNo: 1, active: true },
  attachmentVisible: false, soilObservation: null, target: null,
};
const BASE: SlopeEntryInput = {
  propertyId: PROP, managementUnitVersionId: MU, fieldVisitRevisionId: REV, sourceKind: 'FIELD_MEASUREMENT',
  slopeValue: '12.5', slopeUnit: 'slope_pct', slopeMethod: 'CLINOMETER', confidence: 'MEDIUM', authorAsWritten: 'Opérateur (test)',
};
const codes = (p: EntryPlan): string[] => (p.status === 'INVALID' ? p.errors.map((e) => `${e.code}:${e.field}`) : [p.status === 'REFUSED' ? p.code : p.status]);
const row = (p: EntryPlan) => (p.status === 'READY' ? p.row : null);
const TARGET_ROW = {
  id: OBS, lineage_id: OBS, organization_id: ORG, property_id: PROP, management_unit_version_id: MU, field_visit_id: VISIT, field_visit_revision_id: REV,
  soil_observation_id: null, source_kind: 'FIELD_MEASUREMENT', source_locator: null, source_attachment_id: null, observed_on: null, date_as_written: null,
  author_as_written: 'Opérateur (test)', coordinate_crs_status: 'UNKNOWN', altitude_value: '312.0', slope_value: '12.5', slope_unit: 'slope_pct',
  slope_method: 'CLINOMETER', aspect_as_written: 'N-E', confidence: 'MEDIUM', recorded_at: '2026-10-08 10:00:00+00', recorded_by: 'u-alice',
  supersedes_id: null, supersede_reason: null, superseded_at: null,
};
const CORR_CTX: EntryContext = { ...CTX, target: { row: TARGET_ROW, active: true, currentId: OBS } };

describe('5D-C2e — saisie et correction contrôlées des observations brutes de pente', () => {
  it('C2EU-01 création nominale', () => {
    const p = planCreate(BASE, CTX);
    check({ id: 'C2EU-01', title: 'Création : ligne prête, valeur, unité et méthode telles que saisies, rattachements (organisation, propriété, UG, visite et révision), source, auteur tel qu\'écrit ; ni lignée, ni auteur de saisie, ni date d\'enregistrement fournis (posés par la base)',
      input: BASE, expected: ['READY', 'CREATE', ORG, PROP, MU, VISIT, REV, 'FIELD_MEASUREMENT', '12.5', 'slope_pct', 'CLINOMETER', 'MEDIUM', 'Opérateur (test)', [false, false, false, false]],
      obtained: [p.status, p.status === 'READY' ? p.operation : null, row(p)?.organization_id, row(p)?.property_id, row(p)?.management_unit_version_id, row(p)?.field_visit_id,
        row(p)?.field_visit_revision_id, row(p)?.source_kind, row(p)?.slope_value, row(p)?.slope_unit, row(p)?.slope_method, row(p)?.confidence, row(p)?.author_as_written,
        ['lineage_id', 'recorded_by', 'recorded_at', 'superseded_at'].map((k) => row(p) !== null && k in row(p)!)] });
  });
  it('C2EU-02 valeur absente : jamais zéro, jamais devinée', () => {
    const none = planCreate({ ...BASE, slopeValue: undefined }, CTX);
    const partial = planCreate({ ...BASE, slopeValue: '  ' }, CTX);
    const notObs = planCreate({ ...BASE, slopeValue: undefined, slopeUnit: undefined, slopeMethod: undefined, slopeNotObserved: true }, CTX);
    const conflict = planCreate({ ...BASE, slopeNotObserved: true }, CTX);
    check({ id: 'C2EU-02', title: 'Valeur absente refusée (pas de zéro) ; « non relevée » seulement si déclaré explicitement (valeur, unité, méthode nulles) ; déclaration contradictoire refusée',
      input: ['absente', 'blanche', 'non relevée', 'non relevée + valeur'],
      expected: [['MISSING_REQUIRED:slope_value', 'SLOPE_PARTIAL:slope'], ['MISSING_REQUIRED:slope_value', 'SLOPE_PARTIAL:slope'], ['READY'], [null, null, null], ['NOT_OBSERVED_CONFLICT:slope']],
      obtained: [codes(none), codes(partial), codes(notObs), [row(notObs)?.slope_value, row(notObs)?.slope_unit, row(notObs)?.slope_method], codes(conflict)] });
  });
  it('C2EU-03 valeurs : invalides, précision, domaine', () => {
    const c = (v: string, u = 'deg') => { const r = checkSlope(v, u, 'CLINOMETER', false); return r.slope?.value ?? r.errors.map((e) => e.code).join(); };
    check({ id: 'C2EU-03a', title: 'Valeurs lues sans arrondi : « 12,5 » = 12.5 ; zéros non significatifs retirés ; négative, illisible, plus d\'une décimale, trop grande : refusées',
      input: ['12,5', '012.50', '0', '-3', 'abc', '12.55', '1e3', '123456', '99999.9'],
      expected: ['12.5', '12.5', '0', 'VALUE_NEGATIVE', 'VALUE_NOT_A_NUMBER', 'VALUE_PRECISION_EXCEEDED', 'VALUE_NOT_A_NUMBER', 'VALUE_TOO_LARGE', '99999.9'],
      obtained: ['12,5', '012.50', '0', '-3', 'abc', '12.55', '1e3', '123456', '99999.9'].map((v) => c(v)) });
    const dom = checkSlope('95', 'deg', 'VISUAL_ESTIMATE', false), gon = checkSlope('100', 'gon', 'MAP', false), pct = checkSlope('250', 'slope_pct', 'DEM', false);
    check({ id: 'C2EU-03b', title: 'Hors domaine de calcul (≥ 90°, ≥ 100 gon) : enregistré tel quel avec avertissement, jamais refusé ni converti ; 250 % reste valide',
      input: ['95 deg', '100 gon', '250 slope_pct'], expected: ['95|OUT_OF_CALCULATION_DOMAIN', '100|OUT_OF_CALCULATION_DOMAIN', '250|'],
      obtained: [dom, gon, pct].map((r) => `${r.slope?.value}|${r.warnings.map((w) => w.code).join()}`) });
  });
  it('C2EU-04 unités et méthodes du modèle seulement', () => {
    check({ id: 'C2EU-04', title: 'Unités slope_pct, deg, gon ; méthodes de 0022 ; « pct », « rad », « % », « GPS » refusés ; unité et méthode exigées avec une valeur (aucune valeur par défaut)',
      input: ['slope_pct', 'deg', 'gon', 'pct', 'rad', '%', 'GPS', 'sans unité', 'sans méthode'],
      expected: ['ok', 'ok', 'ok', 'UNIT_NOT_SUPPORTED', 'UNIT_NOT_SUPPORTED', 'UNIT_NOT_SUPPORTED', 'METHOD_NOT_SUPPORTED', 'MISSING_REQUIRED', 'MISSING_REQUIRED'],
      obtained: [checkSlope('10', 'slope_pct', 'DEM', false), checkSlope('10', 'deg', 'MAP', false), checkSlope('10', 'gon', 'DECLARED', false),
        checkSlope('10', 'pct', 'DEM', false), checkSlope('10', 'rad', 'DEM', false), checkSlope('10', '%', 'DEM', false), checkSlope('10', 'deg', 'GPS', false),
        checkSlope('10', undefined, 'DEM', false), checkSlope('10', 'deg', undefined, false)].map((r) => (r.errors.length === 0 ? 'ok' : r.errors[0]!.code)) });
  });
  it('C2EU-05 provenance et rattachements', () => {
    const doc = planCreate({ ...BASE, fieldVisitRevisionId: undefined, sourceKind: 'DOCUMENT_TRANSCRIPTION', sourceLocator: 'fiche 12', observedOn: '2026-06-01' }, { ...CTX, revision: null });
    check({ id: 'C2EU-05a', title: 'Transcription de document : référence et date, sans visite ; terrain sans révision refusé ; transcription avec visite refusée ; sans référence refusée ; source, confiance, UG absentes refusées',
      input: 'variantes de source',
      expected: [['READY'], [null, null, 'fiche 12', '2026-06-01'],
        ['SOURCE_REQUIRES_VISIT:field_visit_revision_id', 'NOT_DATED:observed_on'], ['SOURCE_FORBIDS_VISIT:field_visit_revision_id'],
        ['SOURCE_REQUIRES_LOCATOR:source_locator'], ['MISSING_REQUIRED:source_kind', 'MISSING_REQUIRED:confidence', 'MISSING_REQUIRED:management_unit_version_id', 'NOT_DATED:observed_on'],
        ['VALUE_NOT_SUPPORTED:source_kind', 'VALUE_NOT_SUPPORTED:confidence', 'NOT_DATED:observed_on']],
      obtained: [codes(doc), [row(doc)?.field_visit_id, row(doc)?.field_visit_revision_id, row(doc)?.source_locator, row(doc)?.observed_on],
        codes(planCreate({ ...BASE, fieldVisitRevisionId: undefined }, { ...CTX, revision: null })),
        codes(planCreate({ ...BASE, sourceKind: 'DOCUMENT_TRANSCRIPTION', sourceLocator: 'fiche 12', observedOn: '2026-06-01' }, CTX)),
        codes(planCreate({ ...BASE, fieldVisitRevisionId: undefined, sourceKind: 'DOCUMENT_TRANSCRIPTION', observedOn: '2026-06-01' }, { ...CTX, revision: null })),
        codes(planCreate({ ...BASE, sourceKind: undefined, confidence: undefined, managementUnitVersionId: undefined }, { ...CTX, muVersion: null })),
        codes(planCreate({ ...BASE, sourceKind: 'GUESS', confidence: 'CERTAIN' }, CTX))] });
    check({ id: 'C2EU-05b', title: 'Éléments liés non visibles ou non en vigueur refusés : UG, révision, pièce jointe, observation de sol ; date invalide ; non datée ; identifiant mal formé',
      input: 'contexte', expected: [['MU_VERSION_NOT_ACCESSIBLE:management_unit_version_id'], ['MU_VERSION_NOT_ACTIVE:management_unit_version_id'],
        ['REVISION_NOT_ACCESSIBLE:field_visit_revision_id', 'NOT_DATED:observed_on'], ['REVISION_NOT_ACTIVE:field_visit_revision_id'], ['ATTACHMENT_NOT_ACCESSIBLE:source_attachment_id'],
        ['SOIL_OBSERVATION_NOT_ACCESSIBLE:soil_observation_id'], ['DATE_INVALID:observed_on'], ['NOT_DATED:observed_on'], ['INVALID_UUID:management_unit_version_id', 'MU_VERSION_NOT_ACCESSIBLE:management_unit_version_id'], true, 'MU_VERSION_CLOSED'],
      obtained: [codes(planCreate(BASE, { ...CTX, muVersion: null })), codes(planCreate(BASE, { ...CTX, muVersion: { ...CTX.muVersion!, active: false } })),
        codes(planCreate(BASE, { ...CTX, revision: null })), codes(planCreate(BASE, { ...CTX, revision: { ...CTX.revision!, active: false } })),
        codes(planCreate({ ...BASE, sourceAttachmentId: '5c2e9999-0000-0000-0000-000000000000' }, CTX)),
        codes(planCreate({ ...BASE, soilObservationId: '5c2e9999-0000-0000-0000-000000000000' }, CTX)),
        codes(planCreate({ ...BASE, observedOn: '2026-02-30' }, CTX)),
        codes(planCreate({ ...BASE, fieldVisitRevisionId: undefined, sourceKind: 'OTHER', sourceLocator: 'x' }, { ...CTX, revision: null })),
        codes(planCreate({ ...BASE, managementUnitVersionId: 'U1' }, { ...CTX, muVersion: null })), isCalendarDate('2024-02-29'),
        (() => { const p = planCreate(BASE, { ...CTX, muVersion: { ...CTX.muVersion!, closed: true } }); return p.status === 'READY' ? p.warnings[0]?.code : p.status; })()] });
  });
  it('C2EU-06 accès : refus uniformes sans fuite', () => {
    const inv = planCreate(BASE, { ...CTX, propertyVisible: false, propertyWritable: false, muVersion: null, revision: null });
    const ro = planCreate(BASE, { ...CTX, propertyWritable: false });
    const corrInv = planCorrection({ propertyId: PROP, observationId: OBS, reason: 'x', slopeValue: '14', slopeUnit: 'slope_pct', slopeMethod: 'CLINOMETER' }, { ...CTX, target: null });
    const corrBad = planCorrection({ propertyId: PROP, observationId: 'pas-un-uuid', reason: 'x' }, CORR_CTX);
    const corrOther = planCorrection({ propertyId: '5c2e0000-0000-0000-0000-0000000000b1', observationId: OBS, reason: 'x' }, CORR_CTX);
    const corrRo = planCorrection({ propertyId: PROP, observationId: OBS, reason: 'x', confidence: 'LOW' }, { ...CORR_CTX, propertyWritable: false });
    const msgs = [inv, ro, corrInv, corrBad, corrOther, corrRo].map((p) => (p.status === 'REFUSED' ? p.message : ''));
    check({ id: 'C2EU-06', title: 'Propriété invisible, lecture seule, observation invisible / mal formée / d\'une autre propriété : refus à message fixe ; aucun identifiant ni valeur saisie dans les messages',
      input: 'refus', expected: [['PROPERTY_NOT_ACCESSIBLE'], ['WRITE_NOT_AUTHORIZED'], ['OBSERVATION_NOT_ACCESSIBLE'], ['OBSERVATION_NOT_ACCESSIBLE'], ['OBSERVATION_NOT_ACCESSIBLE'], ['WRITE_NOT_AUTHORIZED'],
        [REFUSAL_MESSAGES.PROPERTY_NOT_ACCESSIBLE, REFUSAL_MESSAGES.WRITE_NOT_AUTHORIZED, REFUSAL_MESSAGES.OBSERVATION_NOT_ACCESSIBLE, REFUSAL_MESSAGES.OBSERVATION_NOT_ACCESSIBLE, REFUSAL_MESSAGES.OBSERVATION_NOT_ACCESSIBLE, REFUSAL_MESSAGES.WRITE_NOT_AUTHORIZED], false],
      obtained: [codes(inv), codes(ro), codes(corrInv), codes(corrBad), codes(corrOther), codes(corrRo), msgs, msgs.some((m) => /[0-9a-f]{8}-|12\.5|14/.test(m))] });
  });
  it('C2EU-07 correction : nouvelle version, motif, reprise intégrale', () => {
    const p = planCorrection({ propertyId: PROP, observationId: OBS, reason: 'erreur de lecture', slopeValue: '14', slopeUnit: 'slope_pct', slopeMethod: 'CLINOMETER' }, CORR_CTX);
    const r = row(p);
    check({ id: 'C2EU-07', title: 'Correction : cite la version remplacée et le motif ; pente corrigée ; toutes les autres colonnes reprises à l\'identique (UG, visite, auteur, altitude, exposition, confiance) ; ni id, ni lignée, ni auteur ou dates de saisie, ni clôture fournis',
      input: '12,5 % → 14 %', expected: ['READY', 'CORRECT', OBS, OBS, 'erreur de lecture', '14', 'slope_pct', 'CLINOMETER', MU, VISIT, REV, 'Opérateur (test)', '312.0', 'N-E', 'MEDIUM', [false, false, false, false, false]],
      obtained: [p.status, p.status === 'READY' ? p.operation : null, p.status === 'READY' ? p.supersedes : null, r?.supersedes_id, r?.supersede_reason, r?.slope_value, r?.slope_unit,
        r?.slope_method, r?.management_unit_version_id, r?.field_visit_id, r?.field_visit_revision_id, r?.author_as_written, r?.altitude_value, r?.aspect_as_written, r?.confidence,
        ['id', 'lineage_id', 'recorded_at', 'recorded_by', 'superseded_at'].map((k) => r !== null && k in r)] });
  });
  it('C2EU-08 correction : contrôles', () => {
    const base = { propertyId: PROP, observationId: OBS };
    check({ id: 'C2EU-08', title: 'Motif exigé ; aucune modification refusée (14.0 = 14) ; version déjà corrigée refusée avec la version en vigueur ; pente partielle refusée ; « non relevée » explicite accepté ; confiance seule acceptée',
      input: 'corrections',
      expected: [['REASON_REQUIRED:reason'], ['NO_CHANGE:slope'], ['NO_CHANGE:slope'], ['OBSERVATION_ALREADY_CORRECTED:observation_id'], true, ['MISSING_REQUIRED:slope_unit', 'MISSING_REQUIRED:slope_method'],
        ['READY'], [null, null, null], ['READY'], ['12.5', 'LOW']],
      obtained: [codes(planCorrection({ ...base, slopeValue: '14', slopeUnit: 'slope_pct', slopeMethod: 'CLINOMETER' }, CORR_CTX)),
        codes(planCorrection({ ...base, reason: 'r' }, CORR_CTX)),
        codes(planCorrection({ ...base, reason: 'r', slopeValue: '12.50', slopeUnit: 'slope_pct', slopeMethod: 'CLINOMETER' }, CORR_CTX)),
        codes(planCorrection({ ...base, reason: 'r', confidence: 'LOW' }, { ...CORR_CTX, target: { row: TARGET_ROW, active: false, currentId: '5c2e1000-0000-0000-0000-000000000099' } })),
        (() => { const p = planCorrection({ ...base, reason: 'r', confidence: 'LOW' }, { ...CORR_CTX, target: { row: TARGET_ROW, active: false, currentId: '5c2e1000-0000-0000-0000-000000000099' } });
          return p.status === 'INVALID' && p.errors[0]!.message.includes('5c2e1000-0000-0000-0000-000000000099'); })(),
        codes(planCorrection({ ...base, reason: 'r', slopeValue: '14' }, CORR_CTX)),
        codes(planCorrection({ ...base, reason: 'pente non relevée en réalité', slopeNotObserved: true }, CORR_CTX)),
        (() => { const r = row(planCorrection({ ...base, reason: 'r', slopeNotObserved: true }, CORR_CTX)); return [r?.slope_value, r?.slope_unit, r?.slope_method]; })(),
        codes(planCorrection({ ...base, reason: 'confiance revue', confidence: 'LOW' }, CORR_CTX)),
        (() => { const r = row(planCorrection({ ...base, reason: 'confiance revue', confidence: 'LOW' }, CORR_CTX)); return [r?.slope_value, r?.confidence]; })()] });
  });
  it('C2EU-09 aucune conversion, aucun calcul, aucun diagnostic', () => {
    const r = row(planCreate({ ...BASE, slopeValue: '30', slopeUnit: 'deg' }, CTX))!;
    check({ id: 'C2EU-09', title: 'Ligne préparée : aucune colonne calculée ni interprétée (pas de degrés/pourcentage dérivés, de diagnostic, de station ou de recommandation) ; valeur et unité d\'origine conservées',
      input: '30 deg', expected: ['30', 'deg', []],
      obtained: [r.slope_value, r.slope_unit, Object.keys(r).filter((k) => /pct|percent|degree|calcul|diagnos|station|recommand|essence|value_numeric/.test(k) && k !== 'slope_value')] });
  });
  it('C2EU-10 déterminisme', () => {
    const a = JSON.stringify(planCreate(BASE, CTX)), b = JSON.stringify(planCreate(JSON.parse(JSON.stringify(BASE)) as SlopeEntryInput, CTX));
    const before = JSON.stringify(CORR_CTX);
    planCorrection({ propertyId: PROP, observationId: OBS, reason: 'r', confidence: 'LOW' }, CORR_CTX);
    check({ id: 'C2EU-10', title: 'Même saisie → même plan ; contexte non modifié', input: 'BASE', expected: [true, true], obtained: [a === b, JSON.stringify(CORR_CTX) === before] });
  });
});
