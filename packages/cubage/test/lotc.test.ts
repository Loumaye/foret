/**
 * 5D-D2c lot C — tests LC-* : statut scientifique (R-06), écorce de campagne (D2C-D7), arrondis scientifiques (R-09),
 * affichage à trois décimales (D2C-D9), volumes officiels.
 *
 * Toutes les méthodes sont FICTIVES (préfixe FICTIF / SYNTH, document « FIXTURE-FICTIVE ») : formules de calcul à la
 * main (v = d²/1000…) sans aucune valeur sylvicole ; elles n'existent qu'en mémoire, le temps du test. Aucun tarif réel.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import { computeCaliperInventory, type CaliperInventoryInput, type CaliperTree, type HeightExceptionRule } from '@foret/caliper-inventory';
import {
  computeCubage, findCubageRow, formatVolume, formatVolumeNumber, methodContentHash, methodSelectability, methodUsabilityReasons, officialVolumes,
  referenceAvailability, roundNumber, validateMethodStructure, validationGaps, assessScientificLevel, NO_COMPATIBLE_VALIDATED_TARIFF_MESSAGE,
  type CampaignBarkProfile, type CubageRequest, type CubageResult, type MethodQualification, type ScientificRounding, type VolumeMethodVersion,
} from '@foret/cubage';

const OAK = 'quercus_petraea';   // feuillu
const PINE = 'abies_alba'; // résineux (sapin pectiné)
const CAT = { [OAK]: 'broadleaf', [PINE]: 'conifer' } as const;
const d2 = { fn: 'mul' as const, args: [{ var: 'd' }, { var: 'd' }] };

/** Méthode fictive complète (tous les éléments exigés pour VALIDE sont présents) — jamais un tarif. */
const FICTIVE: VolumeMethodVersion = {
  id: 'm-fictif', methodCode: 'FICTIF_VALIDE_TEST', version: 1, name: 'Méthode fictive v = d²/1000 (test)', family: 'ONE_ENTRY_TARIFF',
  authorOrBody: 'Jeu de test', sourceDocument: 'FIXTURE-FICTIVE (test, aucune source réelle)', sourceEdition: null, sourceDate: null, lifecycle: 'ACTIVE',
  rights: { status: 'OWN_DATA', diffusion: 'INTERNAL_ONLY', note: 'Données de test' }, scientific: { status: 'SOURCE_VERIFIED', note: 'Fictif : transcription « vérifiée » pour le test seulement' },
  speciesScope: [OAK, PINE], territorialScope: { kind: 'NOT_RESTRICTED_BY_SOURCE', justification: 'Test' }, siteConditionLimits: null,
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }], validityDomain: { d: { min: 10, max: 80 } },
  volumeDefinition: { kind: 'BOIS_FORT_TIGE', sourceLabel: 'Volume fictif (test)', bark: 'OVER_BARK', topCut: { kind: 'DIAMETER', valueCm: 7 }, unit: 'm3' },
  content: { kind: 'FORMULA', expression: { fn: 'div', args: [d2, { literal: 1000 }] } },
  tests: [
    { inputs: { d: 20 }, expected: 0.4, tolerance: 1e-12, source: 'calcul à la main' },
    { inputs: { d: 30 }, expected: 0.9, tolerance: 1e-12, source: 'calcul à la main' },
    { inputs: { d: 40 }, expected: 1.6, tolerance: 1e-12, source: 'calcul à la main' },
  ],
  scientificRounding: { status: 'NONE_PRESCRIBED', sourceLocator: 'fixture, § aucun arrondi' },
};
const REQS = (ok: boolean): MethodQualification['requirements'] => Object.fromEntries(
  ['sourceVerified', 'volumeDefinition', 'validityDomain', 'numericalChecks', 'provenanceRights'].map((k) => [k, { satisfied: ok, evidence: ok ? `preuve de test ${k}` : '' }]),
) as MethodQualification['requirements'];
const Q = (methodVersionId: string, level: MethodQualification['level'], o: Partial<MethodQualification> = {}): MethodQualification => ({
  id: `q-${methodVersionId}-${level}`, methodVersionId, level, requirements: REQS(level === 'VALIDE'), enteredBy: 'saisie-test', verifiedBy: level === 'VALIDE' ? 'verif-test' : null,
  qualifiedBy: 'qualif-test', qualifiedAt: '2026-10-15', selfVerified: false, note: 'Qualification de test', supersedesId: null, ...o,
});
const USUAL: CampaignBarkProfile = { choiceRef: 'choix-1', profileCode: 'BARK_USUAL', profileVersion: 1, kind: 'USUAL', broadleaf: 'OVER_BARK', conifer: 'UNDER_BARK', speciesExceptions: {} };
const IGN: CampaignBarkProfile = { choiceRef: 'choix-2', profileCode: 'BARK_IGN', profileVersion: 1, kind: 'IGN', broadleaf: 'OVER_BARK', conifer: 'OVER_BARK', speciesExceptions: {} };

const tr = (id: string, sp: string, d: number, extra: Partial<CaliperTree> = {}): CaliperTree => ({
  id, plotId: null, speciesCode: sp, diameter: { kind: 'MEASURED', valueCm: d }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null, ...extra,
});
const INV_IN: CaliperInventoryInput = {
  inventoryRef: { campaign: 'CAMP-LC', stand: 'UG', protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES],
  design: { kind: 'full_census', inventoriedAreaHa: 0.5, areaBasis: 'HORIZONTAL' },
  threshold: { status: 'DECLARED', valueCm: 10, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: null, representativeConvention: null,
  trees: [tr('o1', OAK, 20), tr('o2', OAK, 30)],
};
const inv = (o: Partial<CaliperInventoryInput> = {}) => computeCaliperInventory({ ...INV_IN, ...o });
const req = (o: Partial<CubageRequest> = {}): CubageRequest => ({
  label: 'Lot C', inventory: inv(), methods: [FICTIVE], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false,
  assignments: [{ id: 'a1', scope: { kind: 'ALL_TREES' }, methodVersionId: FICTIVE.id, parameters: {}, reason: 'Choix explicite de test', decidedBy: 'gestionnaire-test', decidedAt: '2026-10-15' }],
  qualifications: [Q(FICTIVE.id, 'VALIDE')], barkProfile: IGN, speciesCategories: CAT, ...o,
});
const tv = (r: CubageResult, id: string): number | string => {
  if (r.status !== 'COMPUTED') return `INVALID:${r.issues.map((i) => i.code).join(',')}`;
  const t = r.trees.find((x) => x.treeId === id);
  return t === undefined ? 'ABSENT' : t.status === 'COMPUTED' ? t.volumeM3 : t.status === 'NON_EVALUABLE' ? `NE:${t.reason}` : t.status;
};
const elig = (r: CubageResult) => (r.status === 'COMPUTED' ? r.referenceEligibility : null);
const DESIG = (r: CubageResult) => ({ id: 'd-1', runInputsHash: r.status === 'COMPUTED' ? r.inputsHash : '', designatedBy: 'gestionnaire-test', designatedAt: '2026-10-15' });
const withRounding = (sr: ScientificRounding, o: Partial<VolumeMethodVersion> = {}): VolumeMethodVersion => ({ ...FICTIVE, ...o, scientificRounding: sr });

describe('5D-D2c lot C — R-06 trois dimensions distinctes', () => {
  it('LC-01 BROUILLON : refusé en simulation comme en référence', () => {
    const r = computeCubage(req({ qualifications: [] }));
    const r2 = computeCubage(req({ qualifications: [Q(FICTIVE.id, 'BROUILLON')] }));
    check({ id: 'LC-01', title: 'Méthode techniquement ACTIVE, droits OWN_DATA, mais BROUILLON (sans qualification ou qualifiée BROUILLON) : aucun volume', input: 'BROUILLON',
      expected: { usable: [], absent: 'NE:METHOD_SCIENTIFIC_LEVEL_BROUILLON', brouillon: 'NE:METHOD_SCIENTIFIC_LEVEL_BROUILLON', eligible: false },
      obtained: { usable: methodUsabilityReasons(FICTIVE), absent: tv(r, 'o1'), brouillon: tv(r2, 'o1'), eligible: elig(r)?.eligible } });
  });
  it('LC-02 EXPÉRIMENTAL : simulation traçable, jamais référence', () => {
    const r = computeCubage(req({ qualifications: [Q(FICTIVE.id, 'EXPERIMENTAL')] }));
    const row = r.status === 'COMPUTED' ? findCubageRow(r.rows, 'volume', { kind: 'total' }) : undefined;
    const t = r.status === 'COMPUTED' ? r.trees.find((x) => x.treeId === 'o1') : undefined;
    check({ id: 'LC-02', title: 'Volumes calculés et marqués EXPÉRIMENTAUX (arbre, total, résultat) ; méthode, niveau et statut conservés ; inadmissible comme référence', input: 'EXPERIMENTAL',
      expected: { o1: 0.4, treeLevel: 'EXPERIMENTAL', rowExp: true, resExp: true, eligible: false, reason: true, used: 'EXPERIMENTAL' },
      obtained: { o1: tv(r, 'o1'), treeLevel: t?.status === 'COMPUTED' ? t.scientificLevel : null, rowExp: row?.value.status === 'COMPUTED' ? row.value.experimental : null,
        resExp: r.status === 'COMPUTED' ? r.experimental : null, eligible: elig(r)?.eligible, reason: elig(r)?.reasons.includes('EXPERIMENTAL_METHOD_USED'),
        used: r.status === 'COMPUTED' ? r.methodsUsed[0]?.scientificLevel : null } });
  });
  it('LC-03 EXPÉRIMENTAL exclu des volumes et exports officiels, même désigné', () => {
    const r = computeCubage(req({ qualifications: [Q(FICTIVE.id, 'EXPERIMENTAL')] }));
    const o = officialVolumes(r, DESIG(r));
    check({ id: 'LC-03', title: 'Contrat des volumes officiels : un résultat expérimental n’en sort jamais (aucune ligne)', input: 'EXPERIMENTAL + désignation',
      expected: { status: 'NOT_OFFICIAL', exp: true }, obtained: { status: o.status, exp: o.status === 'NOT_OFFICIAL' && o.reasons.includes('EXPERIMENTAL_METHOD_USED') } });
  });
  it('LC-04 VALIDÉ sans droit applicable : refusé', () => {
    const m = { ...FICTIVE, rights: { status: 'NOT_GRANTED' as const, diffusion: 'NOT_DIFFUSIBLE' as const, note: 'Droits refusés (test)' } };
    const r = computeCubage(req({ methods: [m] }));
    const u = { ...FICTIVE, rights: { status: 'UNKNOWN' as const, diffusion: 'NOT_DIFFUSIBLE' as const, note: 'Droits inconnus (test)' } };
    check({ id: 'LC-04', title: 'Qualification VALIDE ne donne aucun droit : NOT_GRANTED et UNKNOWN interdisent tout calcul', input: 'VALIDE + droits',
      expected: ['NE:RIGHTS_INSUFFICIENT', 'NE:RIGHTS_INSUFFICIENT'], obtained: [tv(r, 'o1'), tv(computeCubage(req({ methods: [u] })), 'o1')] });
  });
  it('LC-05 droits accordés mais non validé scientifiquement : pas de référence', () => {
    const r = computeCubage(req({ qualifications: [Q(FICTIVE.id, 'EXPERIMENTAL')], methods: [{ ...FICTIVE, rights: { status: 'REDISTRIBUTION_GRANTED', diffusion: 'PUBLIC', note: 'test' } }] }));
    check({ id: 'LC-05', title: 'Un droit de redistribution ne rend pas la méthode fiable : simulation seulement', input: 'REDISTRIBUTION_GRANTED + EXPERIMENTAL',
      expected: { o1: 0.4, eligible: false, notValidated: true }, obtained: { o1: tv(r, 'o1'), eligible: elig(r)?.eligible, notValidated: elig(r)?.reasons.includes('METHOD_NOT_VALIDATED_FOR_REFERENCE') } });
  });
  it('LC-06 VALIDÉ hors domaine de validité : refusé', () => {
    const r = computeCubage(req({ inventory: inv({ trees: [tr('o1', OAK, 85)] }) }));
    check({ id: 'LC-06', title: 'La validation scientifique ne permet pas de calculer n’importe quel arbre : aucune extrapolation', input: 'd = 85 > 80', expected: 'NE:OUT_OF_VALIDITY_DOMAIN', obtained: tv(r, 'o1') });
  });
  it('LC-07 aucune validation par changement d’état technique', () => {
    const active = assessScientificLevel(FICTIVE, []);
    const draft = computeCubage(req({ methods: [{ ...FICTIVE, lifecycle: 'DRAFT' }] }));
    const archived = computeCubage(req({ methods: [{ ...FICTIVE, lifecycle: 'ARCHIVED' }] }));
    check({ id: 'LC-07', title: 'ACTIVE sans qualification = BROUILLON ; VALIDE sur une version DRAFT ou ARCHIVED : non disponible', input: 'états techniques',
      expected: { active: 'BROUILLON', draft: 'NE:METHOD_NOT_ACTIVE', archived: 'NE:METHOD_NOT_ACTIVE' }, obtained: { active: active.level, draft: tv(draft, 'o1'), archived: tv(archived, 'o1') } });
  });
  it('LC-08 VALIDE refusé si une preuve manque (cinq exigences D2C-D6, vérificateur, écorce, découpe, domaine, contrôles, arrondi)', () => {
    const lvl = (m: VolumeMethodVersion, q: MethodQualification) => assessScientificLevel(m, [q]).level;
    const noEvidence = Q(FICTIVE.id, 'VALIDE', { requirements: { ...REQS(true), numericalChecks: { satisfied: true, evidence: '  ' } } });
    const notSat = Q(FICTIVE.id, 'VALIDE', { requirements: { ...REQS(true), provenanceRights: { satisfied: false, evidence: 'x' } } });
    const noVerifier = Q(FICTIVE.id, 'VALIDE', { verifiedBy: null });
    const cases = {
      noEvidence: lvl(FICTIVE, noEvidence), notSatisfied: lvl(FICTIVE, notSat), noVerifier: lvl(FICTIVE, noVerifier),
      barkUnspecified: lvl({ ...FICTIVE, volumeDefinition: { ...FICTIVE.volumeDefinition, bark: 'UNSPECIFIED' } }, Q(FICTIVE.id, 'VALIDE')),
      topCutUndeclared: lvl({ ...FICTIVE, volumeDefinition: { ...FICTIVE.volumeDefinition, topCut: { kind: 'NONE_DECLARED' } } }, Q(FICTIVE.id, 'VALIDE')),
      openDomain: lvl({ ...FICTIVE, validityDomain: { d: { min: 10, max: null } } }, Q(FICTIVE.id, 'VALIDE')),
      twoChecks: lvl({ ...FICTIVE, tests: FICTIVE.tests.slice(0, 2) }, Q(FICTIVE.id, 'VALIDE')),
      roundingNotAssessed: lvl(withRounding({ status: 'NOT_ASSESSED' }), Q(FICTIVE.id, 'VALIDE')),
      humanValidatedOnly: lvl({ ...FICTIVE, scientific: { status: 'TRANSCRIBED_UNVERIFIED', note: 'x' } }, Q(FICTIVE.id, 'VALIDE')),
      synthetic: lvl({ ...FICTIVE, scientific: { status: 'SYNTHETIC_TEST_ONLY', note: 'x' } }, Q(FICTIVE.id, 'VALIDE')),
      complete: lvl(FICTIVE, Q(FICTIVE.id, 'VALIDE')),
    };
    check({ id: 'LC-08', title: 'Une qualification VALIDE contredite par la version ou par ses preuves est ramenée à BROUILLON ; la méthode fictive complète reste VALIDE', input: 'variantes',
      expected: { noEvidence: 'BROUILLON', notSatisfied: 'BROUILLON', noVerifier: 'BROUILLON', barkUnspecified: 'BROUILLON', topCutUndeclared: 'BROUILLON', openDomain: 'BROUILLON', twoChecks: 'BROUILLON', roundingNotAssessed: 'BROUILLON', humanValidatedOnly: 'BROUILLON', synthetic: 'BROUILLON', complete: 'VALIDE' },
      obtained: cases });
  });
  it('LC-09 historique des qualifications et identités conservés', () => {
    const q1 = Q(FICTIVE.id, 'EXPERIMENTAL', { id: 'q1' });
    const q2 = Q(FICTIVE.id, 'VALIDE', { id: 'q2', supersedesId: 'q1', selfVerified: true, enteredBy: 'same', verifiedBy: 'same' });
    const a = assessScientificLevel(FICTIVE, [q1, q2]);
    const amb = assessScientificLevel(FICTIVE, [q1, Q(FICTIVE.id, 'VALIDE', { id: 'q3' })]);
    const r = computeCubage(req({ qualifications: [q1, q2] }));
    check({ id: 'LC-09', title: 'La qualification en vigueur remplace la précédente (historique conservé) ; auto-vérification visible ; deux qualifications en vigueur = BROUILLON', input: 'q1 → q2',
      expected: { level: 'VALIDE', id: 'q2', self: true, info: true, ambiguous: 'BROUILLON', reason: 'QUALIFICATION_AMBIGUOUS' },
      obtained: { level: a.level, id: a.qualificationId, self: a.selfVerified, info: r.status === 'COMPUTED' && r.issues.some((i) => i.code === 'SELF_VERIFIED_QUALIFICATION'), ambiguous: amb.level, reason: amb.reasons[0] } });
  });
  it('LC-10 VALIDÉ + écorce compatible + choix explicite + désignation : volumes officiels', () => {
    const r = computeCubage(req());
    const off = officialVolumes(r, DESIG(r));
    const none = officialVolumes(r, null);
    const other = officialVolumes(r, { ...DESIG(r), runInputsHash: '0'.repeat(64) });
    check({ id: 'LC-10', title: 'Admissible et désigné : OFFICIAL ; non désigné ou désignation d’une autre exécution : NOT_OFFICIAL', input: 'VALIDE, IGN',
      expected: { eligible: true, off: 'OFFICIAL', none: 'NOT_DESIGNATED_AS_REFERENCE', other: 'DESIGNATION_FOR_ANOTHER_RUN' },
      obtained: { eligible: elig(r)?.eligible, off: off.status, none: none.status === 'NOT_OFFICIAL' ? none.reasons[0] : null, other: other.status === 'NOT_OFFICIAL' ? other.reasons[0] : null } });
  });
});

describe('5D-D2c lot C — D2C-D7 profil d’écorce de campagne', () => {
  it('LC-11 profil habituel : résineux sous écorce, tarif sur écorce → incompatibilité, aucune conversion', () => {
    const r = computeCubage(req({ inventory: inv({ trees: [tr('o1', OAK, 20), tr('p1', PINE, 20)] }), barkProfile: USUAL }));
    const t = r.status === 'COMPUTED' ? r.trees.find((x) => x.treeId === 'p1') : undefined;
    check({ id: 'LC-11', title: 'Feuillu : calculé ; résineux : BARK_CONVENTION_INCOMPATIBLE (exigé UNDER_BARK, tarif OVER_BARK), aucun volume converti', input: 'USUAL',
      expected: { o1: 0.4, p1: 'NE:BARK_CONVENTION_INCOMPATIBLE', missing: ['required:UNDER_BARK', 'method:OVER_BARK'] },
      obtained: { o1: tv(r, 'o1'), p1: tv(r, 'p1'), missing: t?.status === 'NON_EVALUABLE' ? t.missing : null } });
  });
  it('LC-12 profil IGN : feuillus et résineux sur écorce', () => {
    const r = computeCubage(req({ inventory: inv({ trees: [tr('o1', OAK, 20), tr('p1', PINE, 20)] }), barkProfile: IGN }));
    check({ id: 'LC-12', title: 'Profil IGN : tarif sur écorce compatible pour les deux catégories', input: 'IGN', expected: [0.4, 0.4], obtained: [tv(r, 'o1'), tv(r, 'p1')] });
  });
  it('LC-13 profil personnalisé : exception par essence', () => {
    const custom: CampaignBarkProfile = { ...USUAL, choiceRef: 'c3', profileCode: 'BARK_CUSTOM', kind: 'CUSTOM', speciesExceptions: { [PINE]: 'OVER_BARK' } };
    const r = computeCubage(req({ inventory: inv({ trees: [tr('p1', PINE, 20)] }), barkProfile: custom }));
    check({ id: 'LC-13', title: 'L’exception par essence l’emporte sur la catégorie', input: 'CUSTOM', expected: 0.4, obtained: tv(r, 'p1') });
  });
  it('LC-14 catégorie inconnue ou écorce du tarif non précisée : refus', () => {
    const r = computeCubage(req({ speciesCategories: {} }));
    const u = computeCubage(req({ methods: [{ ...FICTIVE, volumeDefinition: { ...FICTIVE.volumeDefinition, bark: 'UNSPECIFIED' } }], qualifications: [Q(FICTIVE.id, 'EXPERIMENTAL')] }));
    check({ id: 'LC-14', title: 'Aucune catégorie présumée ; un tarif à écorce non précisée ne satisfait aucun profil', input: '—',
      expected: ['NE:SPECIES_CATEGORY_UNKNOWN', 'NE:METHOD_BARK_UNSPECIFIED'], obtained: [tv(r, 'o1'), tv(u, 'o1')] });
  });
  it('LC-15 aucun profil choisi : simulation possible, jamais de référence', () => {
    const r = computeCubage(req({ barkProfile: null, inventory: inv({ trees: [tr('o1', OAK, 20), tr('p1', PINE, 20)] }) }));
    check({ id: 'LC-15', title: 'Inventaire historique sans profil : volumes calculés (aucun profil appliqué par défaut, résineux compris), signalés, inadmissibles comme référence', input: 'barkProfile = null',
      expected: { o1: 0.4, p1: 0.4, eligible: false, reason: true, warn: true },
      obtained: { o1: tv(r, 'o1'), p1: tv(r, 'p1'), eligible: elig(r)?.eligible, reason: elig(r)?.reasons.includes('BARK_PROFILE_NOT_CHOSEN'), warn: r.status === 'COMPUTED' && r.issues.some((i) => i.code === 'BARK_PROFILE_NOT_CHOSEN') } });
  });
  it('LC-16 aucune sélection automatique ; message explicite sans tarif validé compatible', () => {
    const rows = methodSelectability([FICTIVE], [Q(FICTIVE.id, 'VALIDE')], USUAL, CAT, PINE);
    const ok = methodSelectability([FICTIVE], [Q(FICTIVE.id, 'VALIDE')], USUAL, CAT, OAK);
    check({ id: 'LC-16', title: 'Sélectionnabilité restituée méthode par méthode, sans choix ; résineux sous écorce : « Aucun tarif validé compatible… »', input: 'USUAL',
      expected: { pineRef: false, pineReason: ['BARK_CONVENTION_INCOMPATIBLE'], message: NO_COMPATIBLE_VALIDATED_TARIFF_MESSAGE, oakRef: true },
      obtained: { pineRef: rows[0]?.forReference, pineReason: rows[0]?.reasons, message: referenceAvailability(rows).message, oakRef: ok[0]?.forReference } });
  });
});

describe('5D-D2c lot C — R-09 arrondis scientifiques', () => {
  it('LC-17 aucun arrondi déclaré : aucun arrondi appliqué', () => {
    const r = computeCubage(req({ inventory: inv({ trees: [tr('o1', OAK, 21.37)] }) }));
    const t = r.status === 'COMPUTED' ? r.trees[0] : undefined;
    check({ id: 'LC-17', title: 'NONE_PRESCRIBED : 21,37² / 1000 sans arrondi intermédiaire', input: 'd = 21,37',
      expected: { v: (21.37 * 21.37) / 1000, applied: [] }, obtained: { v: tv(r, 'o1'), applied: t?.status === 'COMPUTED' ? t.roundingApplied : null } });
  });
  it('LC-18 arrondi d’entrée documenté appliqué avant la formule et tracé', () => {
    const m = withRounding({ status: 'PRESCRIBED', sourceLocator: 'fixture § 2', rules: [{ stage: 'INPUT', target: 'd', unit: 'cm', increment: '1', mode: 'HALF_UP', sourceLocator: 'fixture § 2.1' }] });
    const r = computeCubage(req({ methods: [m], qualifications: [Q(m.id, 'EXPERIMENTAL')], inventory: inv({ trees: [tr('o1', OAK, 21.5), tr('o2', OAK, 21.49)] }) }));
    const t = r.status === 'COMPUTED' ? r.trees.find((x) => x.treeId === 'o1') : undefined;
    check({ id: 'LC-18', title: 'Diamètre arrondi au cm (moitié vers le haut) à l’étape INPUT : 21,5 → 22 ; 21,49 → 21 ; règle citée dans le résultat', input: 'INPUT:d:1 cm:HALF_UP',
      expected: { o1: 0.484, o2: 0.441, applied: ['INPUT:d:1 cm:HALF_UP'] }, obtained: { o1: tv(r, 'o1'), o2: tv(r, 'o2'), applied: t?.status === 'COMPUTED' ? t.roundingApplied : null }, compare: { kind: 'close', relTol: 1e-12 } });
  });
  it('LC-19 arrondi du résultat : modes explicitement testés sur une moitié exacte', () => {
    const half = 0.025;
    const modes = (['HALF_UP', 'HALF_EVEN', 'DOWN', 'UP'] as const).map((mode) => roundNumber(half, { increment: '0.01', mode }));
    const m = withRounding({ status: 'PRESCRIBED', sourceLocator: 'fixture § 3', rules: [{ stage: 'RESULT', target: 'RESULT', unit: 'm3', increment: '0.01', mode: 'HALF_EVEN', sourceLocator: 'fixture § 3.1' }] });
    const r = computeCubage(req({ methods: [m], qualifications: [Q(m.id, 'EXPERIMENTAL')], inventory: inv({ trees: [tr('o1', OAK, 15)] }) }));
    check({ id: 'LC-19', title: 'Moitié exacte 0,025 au centième : HALF_UP 0,03 ; HALF_EVEN 0,02 ; DOWN 0,02 ; UP 0,03 — résultat 15²/1000 = 0,225 arrondi HALF_EVEN au centième : 0,22', input: half,
      expected: { modes: [0.03, 0.02, 0.02, 0.03], o1: 0.22 }, obtained: { modes, o1: tv(r, 'o1') } });
  });
  it('LC-20 règle d’arrondi mal déclarée : structure invalide, aucun calcul', () => {
    const bad = (sr: ScientificRounding) => validateMethodStructure(withRounding(sr)).map((i) => i.code).filter((c) => c.startsWith('ROUNDING'));
    const rule = { stage: 'INPUT' as const, target: 'd', unit: 'cm', increment: '1', mode: 'HALF_UP' as const, sourceLocator: 's' };
    check({ id: 'LC-20', title: 'Unité, cible, pas, étape non prise en charge, règles vides, doublon : refusés', input: 'variantes',
      expected: [['ROUNDING_UNIT_MISMATCH'], ['ROUNDING_TARGET_UNKNOWN'], ['ROUNDING_INCREMENT_INVALID'], ['ROUNDING_STAGE_NOT_SUPPORTED'], ['ROUNDING_RULES_EMPTY'], ['ROUNDING_RULE_DUPLICATE'], 'NE:METHOD_STRUCTURE_INVALID'],
      obtained: [
        bad({ status: 'PRESCRIBED', sourceLocator: 's', rules: [{ ...rule, unit: 'mm' }] }),
        bad({ status: 'PRESCRIBED', sourceLocator: 's', rules: [{ ...rule, target: 'x' }] }),
        bad({ status: 'PRESCRIBED', sourceLocator: 's', rules: [{ ...rule, increment: '0' }] }),
        bad({ status: 'PRESCRIBED', sourceLocator: 's', rules: [{ ...rule, stage: 'INTERMEDIATE' as unknown as 'INPUT' }] }),
        bad({ status: 'PRESCRIBED', sourceLocator: 's', rules: [] }),
        bad({ status: 'PRESCRIBED', sourceLocator: 's', rules: [rule, rule] }),
        tv(computeCubage(req({ methods: [withRounding({ status: 'PRESCRIBED', sourceLocator: 's', rules: [{ ...rule, unit: 'mm' }] })], qualifications: [Q(FICTIVE.id, 'EXPERIMENTAL')] })), 'o1'),
      ] });
  });
  it('LC-21 arrondi prescrit mais non documenté : VALIDE impossible, simulation signalée', () => {
    const m = withRounding({ status: 'PRESCRIBED_UNDOCUMENTED', note: 'La source arrondit sans préciser la règle (test)' });
    const r = computeCubage(req({ methods: [m], qualifications: [Q(m.id, 'EXPERIMENTAL')] }));
    const t = r.status === 'COMPUTED' ? r.trees[0] : undefined;
    check({ id: 'LC-21', title: 'Insuffisamment documentée pour VALIDE ; en EXPÉRIMENTAL : arrondi non appliqué signalé, aucune référence', input: 'PRESCRIBED_UNDOCUMENTED',
      expected: { gap: true, valideLevel: 'BROUILLON', flag: true, warn: true, eligible: false },
      obtained: { gap: validationGaps(m, Q(m.id, 'VALIDE')).includes('ROUNDING_PRESCRIBED_UNDOCUMENTED'), valideLevel: assessScientificLevel(m, [Q(m.id, 'VALIDE')]).level,
        flag: t?.status === 'COMPUTED' ? t.roundingNotApplied : null, warn: r.status === 'COMPUTED' && r.issues.some((i) => i.code === 'ROUNDING_NOT_APPLIED'), eligible: elig(r)?.eligible } });
  });
  it('LC-22 la règle d’arrondi fait partie du contenu figé de la version', () => {
    const a = withRounding({ status: 'NONE_PRESCRIBED', sourceLocator: 'x' });
    const b = withRounding({ status: 'PRESCRIBED', sourceLocator: 'x', rules: [{ stage: 'RESULT', target: 'RESULT', unit: 'm3', increment: '0.001', mode: 'HALF_UP', sourceLocator: 'x' }] });
    check({ id: 'LC-22', title: 'Changer la règle change l’empreinte de contenu : une nouvelle version est nécessaire (la base refuse la modification d’une version figée)', input: '—',
      expected: true, obtained: methodContentHash(a) !== methodContentHash(b) });
  });
  it('LC-23 aucun arrondi d’affichage avant la sommation', () => {
    // Trois arbres de 1,0004 m³ (fictif : formule v = 1,0004 obtenue par une table) : total 3,0012 → « 3,001 », pas 3 × « 1,000 ».
    const TAB: VolumeMethodVersion = { ...FICTIVE, id: 'm-tab', family: 'VOLUME_TABLE', content: { kind: 'TABLE', axes: [{ input: 'd', classes: [{ code: 'A', lower: 10, lowerInclusive: true, upper: 80, upperInclusive: true }] }], cells: { A: 1.0004 } }, tests: [{ inputs: { d: 20 }, expected: 1.0004, tolerance: 0, source: 'table de test' }] };
    const r = computeCubage(req({ methods: [TAB], qualifications: [Q(TAB.id, 'EXPERIMENTAL')], assignments: [{ id: 'a1', scope: { kind: 'ALL_TREES' }, methodVersionId: TAB.id, parameters: {}, reason: 'test', decidedBy: 'g', decidedAt: '2026-10-15' }],
      inventory: inv({ trees: [tr('o1', OAK, 20), tr('o2', OAK, 21), tr('o3', OAK, 22)] }) }));
    const row = r.status === 'COMPUTED' ? findCubageRow(r.rows, 'volume', { kind: 'total' }) : undefined;
    const total = row?.value.status === 'COMPUTED' ? row.value.value : NaN;
    check({ id: 'LC-23', title: 'Total calculé sur les valeurs internes puis formaté : 3,001 m³ (la somme des affichages donnerait 3,000)', input: '3 × 1,0004',
      expected: { display: '3,001', naive: '3,000' }, obtained: { display: formatVolumeNumber(total), naive: formatVolumeNumber(3 * Number(formatVolumeNumber(1.0004).replace(',', '.'))) } });
  });
});

describe('5D-D2c lot C — D2C-D9 affichage à trois décimales', () => {
  it('LC-24 exactement trois décimales, zéros finaux conservés', () => {
    const NB = ' ';
    check({ id: 'LC-24', title: 'Exemples de la décision ; zéros conservés ; arrondi exact (1,0005 → 1,001) ; non fini refusé', input: 'valeurs',
      expected: [`1,847${NB}m³`, `24,365${NB}m³`, `456,789${NB}m³`, `1${NB}254,320${NB}m³`, `185,475${NB}m³/ha`, '0,000', '2,000', '1,001', `1${NB}000${NB}000,000`, 'ERR'],
      obtained: [formatVolume(1.847, 'm3'), formatVolume(24.365, 'm3'), formatVolume(456.789, 'm3'), formatVolume(1254.32, 'm3'), formatVolume(185.475, 'm3_ha'),
        formatVolumeNumber(0), formatVolumeNumber(2), formatVolumeNumber(1.0005), formatVolumeNumber(1e6), (() => { try { return formatVolumeNumber(Number.NaN); } catch { return 'ERR'; } })()] });
  });
});

describe('5D-D2c lot C — protocole et traçabilité dans le cubage', () => {
  it('LC-25 empreinte : qualifications, profil d’écorce et catégories entrent dans les entrées canoniques', () => {
    const h = (r: CubageResult) => (r.status === 'COMPUTED' ? r.inputsHash : '');
    const base = computeCubage(req());
    check({ id: 'LC-25', title: 'Changer la qualification, le profil ou les catégories change l’empreinte ; mêmes entrées = même empreinte', input: '—',
      expected: { same: true, q: true, bark: true, cat: true },
      obtained: { same: h(base) === h(computeCubage(req())), q: h(base) !== h(computeCubage(req({ qualifications: [Q(FICTIVE.id, 'EXPERIMENTAL')] }))),
        bark: h(base) !== h(computeCubage(req({ barkProfile: USUAL }))), cat: h(base) !== h(computeCubage(req({ speciesCategories: { [OAK]: 'broadleaf' } }))) } });
  });
  it('LC-26 exception de hauteur du protocole qui ne couvre pas le cubage : refus', () => {
    const rule: HeightExceptionRule = { ref: 'P@1#fourche', reason: 'FORK', minHeightM: 1, maxHeightM: 1.29, appliesTo: ['POPULATION', 'BASAL_AREA'] };
    const i = inv({ heightExceptionRules: [rule], trees: [tr('o1', OAK, 20, { measurementHeight: { status: 'ACTUAL', valueM: 1.1, exceptionReason: 'FORK' } })] });
    const all = inv({ heightExceptionRules: [{ ...rule, appliesTo: ['POPULATION', 'BASAL_AREA', 'CLASS', 'VOLUME'] }], trees: [tr('o1', OAK, 20, { measurementHeight: { status: 'ACTUAL', valueM: 1.1, exceptionReason: 'FORK' } })] });
    check({ id: 'LC-26', title: 'Diamètre accepté pour G mais pas pour le cubage : HEIGHT_EXCEPTION_NOT_APPLICABLE ; règle couvrant le cubage : diamètre utilisé tel quel', input: rule,
      expected: ['NE:HEIGHT_EXCEPTION_NOT_APPLICABLE', 0.4], obtained: [tv(computeCubage(req({ inventory: i })), 'o1'), tv(computeCubage(req({ inventory: all })), 'o1')] });
  });
  it('LC-27 arbre limite exclu selon le protocole : hors population, jamais cubé', () => {
    const i = inv({ trees: [tr('o1', OAK, 20), tr('o2', OAK, 30, { borderline: { status: 'FIXED_RADIUS_BOUNDARY', decision: 'EXCLUDED', ruleRef: 'P@1#limite', justification: 'centre hors placette (test)' } })] });
    check({ id: 'LC-27', title: 'o2 exclu : OUT_OF_POPULATION ; total = o1 seul', input: '—',
      expected: ['OUT_OF_POPULATION', 0.4], obtained: (() => { const r = computeCubage(req({ inventory: i })); const row = r.status === 'COMPUTED' ? findCubageRow(r.rows, 'volume', { kind: 'total' }) : undefined; return [tv(r, 'o2'), row?.value.status === 'COMPUTED' ? row.value.value : null]; })() });
  });
  it('LC-28 volumes saisis : non qualifiés pour la référence (point à arbitrer)', () => {
    const r = computeCubage(req({ assignments: [{ id: 'a1', scope: { kind: 'TREE_GROUP', code: 'G', treeIds: ['o1'] }, methodVersionId: FICTIVE.id, parameters: {}, reason: 'test', decidedBy: 'g', decidedAt: '2026-10-15' }],
      manualVolumes: [{ treeId: 'o2', value: 0.9, definition: FICTIVE.volumeDefinition, enteredBy: 'g', enteredAt: '2026-10-15', note: 'saisie de test' }] }));
    check({ id: 'LC-28', title: 'Un volume saisi n’est pas un tarif qualifié : résultat inadmissible comme référence', input: '—',
      expected: { eligible: false, reason: true }, obtained: { eligible: elig(r)?.eligible, reason: elig(r)?.reasons.includes('MANUAL_VOLUMES_NOT_QUALIFIED') } });
  });
});
