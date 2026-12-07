/**
 * 5D-D2c lot D — tests LDP-* (inventaire au compas) : mesures supplémentaires Q-T3 (hauteur de découpe ou marchande,
 * circonférence réellement mesurée, décroissance métrique) et provenance des mesures. Contrôles de cohérence et de
 * traçabilité seulement : aucune valeur sylvicole, aucun seuil, aucune conversion. Données de test synthétiques.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import {
  caliperInputsHash, computeCaliperInventory, validateCaliperInput,
  type CaliperInventoryInput, type CaliperTree, type SupplementaryMeasurements,
} from '@foret/caliper-inventory';

const OAK = 'quercus_petraea';
const FIELD = { provenance: 'FIELD_MEASURED' as const, method: null, sourceRef: null };
const tr = (id: string, d: number, extra: Partial<CaliperTree> = {}): CaliperTree => ({
  id, plotId: null, speciesCode: OAK, diameter: { kind: 'MEASURED', valueCm: d }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null, ...extra,
});
const sup = (s: SupplementaryMeasurements): Partial<CaliperTree> => ({ supplementary: s });
const INV_IN: CaliperInventoryInput = {
  inventoryRef: { campaign: 'CAMP-LD', stand: 'UG', protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES],
  design: { kind: 'full_census', inventoriedAreaHa: 0.5, areaBasis: 'HORIZONTAL' },
  threshold: { status: 'DECLARED', valueCm: 10, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: null, representativeConvention: null,
  trees: [tr('t1', 20, sup({ cutHeight: { valueM: 10, cut: { kind: 'TOP_DIAMETER', valueCm: 7 }, ...FIELD } }))],
};
const codes = (input: CaliperInventoryInput) => validateCaliperInput(input).map((i) => i.code);

describe('5D-D2c lot D — inventaire au compas : contrôle des mesures supplémentaires', () => {
  it('LDP-01 absentes : empreinte et calculs inchangés, aucun champ ajouté', () => {
    const plain = { ...INV_IN, trees: [tr('t1', 20)] };
    // Appelant JavaScript qui écrit le champ avec la valeur undefined (hors du typage strict) : même empreinte que le champ absent.
    const explicitUndef = { ...INV_IN, trees: [{ ...tr('t1', 20), supplementary: undefined }] } as unknown as CaliperInventoryInput;
    const i = computeCaliperInventory(plain);
    const withSup = computeCaliperInventory(INV_IN);
    const g = (x: typeof i) => (x.status === 'COMPUTED' ? x.rows.filter((r) => r.group.kind === 'total' && (r.metric === 'n' || r.metric === 'g')).map((r) => (r.value.status === 'COMPUTED' ? r.value.value : null)) : null);
    check({ id: 'LDP-01', title: 'Sans données Q-T3 : même empreinte que le champ absent, arbre normalisé sans champ supplémentaire ; avec : N et G inchangés, données transmises telles quelles', input: 'supplementary',
      expected: { sameHash: true, key: false, ng: g(i), passed: INV_IN.trees[0]!.supplementary, changedHash: true },
      obtained: { sameHash: caliperInputsHash(plain) === caliperInputsHash(explicitUndef), key: i.status === 'COMPUTED' && 'supplementary' in i.trees[0]!, ng: g(withSup),
        passed: withSup.status === 'COMPUTED' ? withSup.trees[0]!.supplementary : null, changedHash: caliperInputsHash(plain) !== caliperInputsHash(INV_IN) } });
  });
  it('LDP-02 provenance : méthode et source exigées selon la provenance', () => {
    const c = (p: Partial<SupplementaryMeasurements['dmm'] & object>) => codes({ ...INV_IN, trees: [tr('t1', 20, sup({ dmm: { valueCmPerM: 1, ...FIELD, ...p } }))] });
    check({ id: 'LDP-02', title: 'Estimée ou calculée sans méthode, importée sans source, provenance inconnue : refusées ; mesurée sans méthode : admise', input: 'provenances',
      expected: { est: ['PROVENANCE_METHOD_MISSING'], calc: ['PROVENANCE_METHOD_MISSING'], imp: ['PROVENANCE_SOURCE_MISSING'], unknown: ['PROVENANCE_INVALID'], field: [], impOk: [] },
      obtained: { est: c({ provenance: 'ESTIMATED' }), calc: c({ provenance: 'CALCULATED', method: '  ' }), imp: c({ provenance: 'IMPORTED' }), unknown: c({ provenance: 'DEVINE' as never }),
        field: c({}), impOk: c({ provenance: 'IMPORTED', sourceRef: 'Fichier de test.xlsx' }) } });
  });
  it('LDP-03 cohérence des valeurs', () => {
    const c = (t: CaliperTree) => codes({ ...INV_IN, trees: [t] });
    const cut = (valueM: number, cutDef: NonNullable<SupplementaryMeasurements['cutHeight']>['cut'] = { kind: 'TOP_DIAMETER', valueCm: 7 }) => ({ valueM, cut: cutDef, ...FIELD });
    check({ id: 'LDP-03', title: 'Provenance de hauteur sans hauteur ; découpe au-dessus de la hauteur totale ; découpe sans définition ; DMM négative ; circonférence nulle : refusées. DMM nulle et découpe = hauteur totale : admises', input: 'valeurs',
      expected: { provNoValue: ['PROVENANCE_WITHOUT_VALUE'], above: ['CUT_HEIGHT_ABOVE_TOTAL_HEIGHT'], equal: [], noDesc: ['CUT_DEFINITION_INVALID'], dmmNeg: ['DMM_INVALID'], dmmZero: [], circ0: ['CIRCUMFERENCE_INVALID'] },
      obtained: {
        provNoValue: c(tr('t1', 20, sup({ totalHeight: FIELD }))), above: c(tr('t1', 20, { totalHeightM: 12, ...sup({ cutHeight: cut(15) }) })), equal: c(tr('t1', 20, { totalHeightM: 12, ...sup({ cutHeight: cut(12) }) })),
        noDesc: c(tr('t1', 20, sup({ cutHeight: cut(5, { kind: 'DESCRIBED', description: ' ' }) }))), dmmNeg: c(tr('t1', 20, sup({ dmm: { valueCmPerM: -1, ...FIELD } }))),
        dmmZero: c(tr('t1', 20, sup({ dmm: { valueCmPerM: 0, ...FIELD } }))), circ0: c(tr('t1', 20, sup({ circumference: { valueCm: 0, heightM: 1.3, ...FIELD } }))),
      } });
  });
  it('LDP-04 deux circonférences pour un même arbre à la même hauteur', () => {
    const conv = (sc: number, h: number) => tr('t1', 20, { diameter: { kind: 'CONVERTED_FROM_CIRCUMFERENCE', valueCm: 20, circumferenceCm: 62.8, conversionRef: 'calc-1' }, ...sup({ circumference: { valueCm: sc, heightM: h, ...FIELD } }) });
    check({ id: 'LDP-04', title: 'Circonférence du diamètre converti et circonférence supplémentaire à la même hauteur : identiques exigées ; à une autre hauteur : admises', input: 'circonférences',
      expected: { differ: ['CIRCUMFERENCE_INCONSISTENT'], same: [], otherHeight: [] },
      obtained: { differ: codes({ ...INV_IN, trees: [conv(70, 1.3)] }), same: codes({ ...INV_IN, trees: [conv(62.8, 1.3)] }), otherHeight: codes({ ...INV_IN, trees: [conv(70, 1.5)] }) } });
  });
});
