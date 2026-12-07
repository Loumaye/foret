/**
 * 5D-D2c lot E — tests LE-* : premières fiches Schaeffer (rapide, lent ; intermédiaire documentaire), en BROUILLON.
 * Les fiches sont des DONNÉES versionnées (packages/cubage/fiches/schaeffer-2026-12.json), jamais calculées : état DRAFT,
 * droits UNKNOWN (décision 7 du 2026-12-07), statut scientifique non vérifié, aucune qualification. Les seuls calculs de ce
 * fichier rejouent les valeurs de contrôle de la source (K-01, K-02) ou utilisent une COPIE de test explicitement marquée.
 */
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import { computeCaliperInventory } from '@foret/caliper-inventory';
import {
  assessScientificLevel, computeCubage, evaluateContent, methodUsabilityReasons, runMethodTests, validateMethodStructure, validationGaps,
  type MethodQualification, type VolumeMethodVersion,
} from '@foret/cubage';

// Les auto-contrôles par mutations antérieurs copient seulement src/ et test/ (packages/cubage/.mut/<nom>/) : la fiche est alors lue
// dans le paquet d'origine ; l'auto-contrôle du lot E copie aussi fiches/ et lit donc sa copie mutée.
const FILE = [join(import.meta.dirname, '..', 'fiches', 'schaeffer-2026-12.json'), join(import.meta.dirname, '..', '..', '..', 'fiches', 'schaeffer-2026-12.json')].find((f) => existsSync(f))
  ?? join(import.meta.dirname, '..', 'fiches', 'schaeffer-2026-12.json');
const DATA = JSON.parse(readFileSync(FILE, 'utf8')) as { spec: string; fiches: VolumeMethodVersion[] };
const byCode = (c: string) => DATA.fiches.find((f) => f.methodCode === c)!;
const SCHR = byCode('SCHAEFFER_RAPIDE');
const SCHL = byCode('SCHAEFFER_LENT');
const SCHI = byCode('SCHAEFFER_INTERMEDIAIRE');
const OAK = 'quercus_petraea';
const v = (m: VolumeMethodVersion, D: number, N: number) => { const r = evaluateContent(m, new Map([['d', D], ['n', N]])); return r.ok ? r.value : `NE:${r.reason}`; };

describe('5D-D2c lot E — fiches Schaeffer en BROUILLON', () => {
  it('LE-01 fiches non utilisables : DRAFT, droits inconnus, non vérifiées, BROUILLON', () => {
    const state = (m: VolumeMethodVersion) => [m.lifecycle, m.rights.status, m.scientific.status, assessScientificLevel(m, []).level, methodUsabilityReasons(m).filter((r) => r !== 'METHOD_STRUCTURE_INVALID').join('+')].join('|');
    check({ id: 'LE-01', title: 'Trois fiches, toutes DRAFT, droits UNKNOWN (décision 7), statut non vérifié, niveau BROUILLON ; motifs d’inutilisabilité explicites', input: DATA.spec,
      expected: {
        n: 3,
        schr: 'DRAFT|UNKNOWN|TRANSCRIBED_UNVERIFIED|BROUILLON|METHOD_NOT_ACTIVE+RIGHTS_INSUFFICIENT+SCIENTIFIC_STATUS_INSUFFICIENT',
        schl: 'DRAFT|UNKNOWN|TRANSCRIBED_UNVERIFIED|BROUILLON|METHOD_NOT_ACTIVE+RIGHTS_INSUFFICIENT+SCIENTIFIC_STATUS_INSUFFICIENT',
        schi: 'DRAFT|UNKNOWN|NOT_ASSESSED|BROUILLON|METHOD_NOT_ACTIVE+RIGHTS_INSUFFICIENT+SCIENTIFIC_STATUS_INSUFFICIENT+METHOD_CONTENT_NOT_LOADED',
      },
      obtained: { n: DATA.fiches.length, schr: state(SCHR), schl: state(SCHL), schi: state(SCHI) } });
  });
  it('LE-02 valeurs de contrôle de la source rejouées (K-01, K-02)', () => {
    const ok = (m: VolumeMethodVersion) => runMethodTests(m).map((t) => `${t.expected}:${t.pass}`);
    check({ id: 'LE-02', title: 'SchR et SchL à 45 cm : 0,9 / 1,8 / 2,8 m³ pour les tarifs 1 / 10 / 20 (Massenet p. 19 et 21 ; convention V45) ; chaque contrôle cite sa source', input: 'D = 45',
      expected: { schr: ['0.9:true', '1.8:true', '2.8:true'], schl: ['0.9:true', '1.8:true', '2.8:true'], sourced: true },
      obtained: { schr: ok(SCHR), schl: ok(SCHL), sourced: [...SCHR.tests, ...SCHL.tests].every((t) => /Massenet|Gaudin/.test(t.source)) } });
  });
  it('LE-03 profil des courbes recalculé (audit § 3.1, valeurs imprimées à 0,001 près)', () => {
    const r3 = (x: number | string) => (typeof x === 'number' ? Math.round(x * 1000) / 1000 : x);
    check({ id: 'LE-03', title: 'Tarif 10 : D = 20 → SchR 0,193 < SchL 0,300 ; D = 60 → SchR 3,536 > SchL 3,300 (« rapide » croît plus vite)', input: 'N = 10',
      expected: { r20: 0.193, l20: 0.3, r60: 3.536, l60: 3.3 },
      obtained: { r20: r3(v(SCHR, 20, 10)), l20: r3(v(SCHL, 20, 10)), r60: r3(v(SCHR, 60, 10)), l60: r3(v(SCHL, 60, 10)) } });
  });
  it('LE-04 structure : seules lacunes déclarées (essences au calage), intermédiaire jamais chargé', () => {
    const codes = (m: VolumeMethodVersion) => validateMethodStructure(m).map((i) => i.code);
    check({ id: 'LE-04', title: 'Essences couvertes non déclarées par la source (adaptation par le numéro, au calage du gestionnaire) ; SchI : contenu non chargé avec motif (Q-T2, A-01), aucune valeur de contrôle', input: 'fiches',
      expected: { schr: ['SPECIES_SCOPE_EMPTY'], schl: ['SPECIES_SCOPE_EMPTY'], schi: ['SPECIES_SCOPE_EMPTY'], schiContent: 'NOT_LOADED', schiTests: 0, schiEval: 'NE:METHOD_CONTENT_NOT_LOADED' },
      obtained: { schr: codes(SCHR), schl: codes(SCHL), schi: codes(SCHI), schiContent: SCHI.content.kind, schiTests: SCHI.tests.length, schiEval: v(SCHI, 45, 10) } });
  });
  it('LE-05 jamais VALIDÉ en l’état, même avec une qualification', () => {
    const q: MethodQualification = {
      id: 'q-test', methodVersionId: SCHR.id, level: 'VALIDE', enteredBy: 's', verifiedBy: 'v', qualifiedBy: 'q', qualifiedAt: '2026-12-07', selfVerified: false, note: 'test', supersedesId: null,
      requirements: Object.fromEntries(['sourceVerified', 'volumeDefinition', 'validityDomain', 'numericalChecks', 'provenanceRights'].map((k) => [k, { satisfied: true, evidence: 'x' }])) as MethodQualification['requirements'],
    };
    const gaps = validationGaps(SCHR, q);
    check({ id: 'LE-05', title: 'Lacunes bloquantes : statut non vérifié, nature du volume (écorce, découpe) non précisée (R-08), domaine du diamètre ouvert, arrondis non examinés', input: 'qualification VALIDE fictive',
      expected: ['SCIENTIFIC_STATUS_INSUFFICIENT', 'VOLUME_BARK_UNSPECIFIED', 'VOLUME_TOP_CUT_UNDECLARED', 'VALIDITY_DOMAIN_OPEN:d', 'ROUNDING_NOT_ASSESSED'].map((g) => gaps.includes(g)),
      obtained: [true, true, true, true, true] });
  });
  it('LE-06 cubage : aucune fiche BROUILLON n’est calculée', () => {
    const inventory = computeCaliperInventory({
      inventoryRef: { campaign: 'CAMP-E', stand: null, protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES], design: { kind: 'full_census', inventoriedAreaHa: 1, areaBasis: 'HORIZONTAL' },
      threshold: { status: 'DECLARED', valueCm: 10, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: null, representativeConvention: null,
      trees: [{ id: 't1', plotId: null, speciesCode: OAK, diameter: { kind: 'MEASURED', valueCm: 45 }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null }],
    });
    const r = computeCubage({
      label: 'E', inventory, methods: [SCHR], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false, qualifications: [], barkProfile: null, speciesCategories: { [OAK]: 'broadleaf' },
      assignments: [{ id: 'a1', scope: { kind: 'ALL_TREES' }, methodVersionId: SCHR.id, parameters: { schaeffer_number: 10 }, reason: 'test', decidedBy: 'g', decidedAt: '2026-12-07' }],
    });
    const t = r.status === 'COMPUTED' ? r.trees[0] : undefined;
    check({ id: 'LE-06', title: 'Choix explicite de SchR n° 10 sur un chêne de 45 cm : non évaluable (fiche DRAFT), aucun volume', input: 'SchR n° 10',
      expected: 'NE:METHOD_NOT_ACTIVE', obtained: t?.status === 'NON_EVALUABLE' ? `NE:${t.reason}` : t?.status ?? r.status });
  });
  it('LE-07 numéro de tarif (D2C-D12) : choisi par le gestionnaire, dans la plage de la source — COPIE DE TEST', () => {
    // Copie de TEST seulement (jamais une activation) : la fiche rendue artificiellement utilisable pour vérifier le numéro.
    const testCopy: VolumeMethodVersion = { ...SCHR, id: 'copie-test-schr', lifecycle: 'ACTIVE', rights: { status: 'OWN_DATA', diffusion: 'NOT_DIFFUSIBLE', note: 'copie de test' },
      scientific: { status: 'SOURCE_VERIFIED', note: 'copie de test' }, speciesScope: [OAK] };
    const q: MethodQualification = { id: 'q-copie', methodVersionId: testCopy.id, level: 'EXPERIMENTAL', enteredBy: null, verifiedBy: null, qualifiedBy: 'test', qualifiedAt: '2026-12-07', selfVerified: false, note: 'copie de test', supersedesId: null,
      requirements: Object.fromEntries(['sourceVerified', 'volumeDefinition', 'validityDomain', 'numericalChecks', 'provenanceRights'].map((k) => [k, { satisfied: false, evidence: '' }])) as MethodQualification['requirements'] };
    const inventory = computeCaliperInventory({
      inventoryRef: { campaign: 'CAMP-E', stand: null, protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES], design: { kind: 'full_census', inventoriedAreaHa: 1, areaBasis: 'HORIZONTAL' },
      threshold: { status: 'DECLARED', valueCm: 10, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: null, representativeConvention: null,
      trees: [{ id: 't1', plotId: null, speciesCode: OAK, diameter: { kind: 'MEASURED', valueCm: 45 }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null }],
    });
    const vol = (parameters: Record<string, number>) => {
      const r = computeCubage({ label: 'E', inventory, methods: [testCopy], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false, qualifications: [q], barkProfile: null,
        speciesCategories: { [OAK]: 'broadleaf' }, assignments: [{ id: 'a1', scope: { kind: 'ALL_TREES' }, methodVersionId: testCopy.id, parameters, reason: 'test', decidedBy: 'g', decidedAt: '2026-12-07' }] });
      const t = r.status === 'COMPUTED' ? r.trees[0] : undefined;
      return t?.status === 'COMPUTED' ? Math.round(t.volumeM3 * 1e9) / 1e9 : t?.status === 'NON_EVALUABLE' ? `NE:${t.reason}` : 'ABSENT';
    };
    check({ id: 'LE-07', title: 'Numéro 10 → 1,8 m³ ; numéro absent → SELECTION_PARAMETER_MISSING ; numéro 25 hors de la plage 1 à 20 de la source → refusé', input: 'copie de test',
      expected: { n10: 1.8, none: 'NE:SELECTION_PARAMETER_MISSING', n25: 'NE:OUT_OF_VALIDITY_DOMAIN' }, obtained: { n10: vol({ schaeffer_number: 10 }), none: vol({}), n25: vol({ schaeffer_number: 25 }) } });
  });
});
