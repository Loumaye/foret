/**
 * 5D-D2c lot H — tests LH-* : barèmes personnels du gestionnaire (Q-T4, Q-T6). Tables FICTIVES écrites pour le test (volumes
 * inventés pour le contrôle du code, jamais un barème réel, jamais un extrait d'ouvrage protégé).
 */
import { describe, it, check } from '@foret/testing';
import { buildManagerTariff, evaluateContent, mapMethod, methodContentHash, parseTariffCsv, toVolumeMethodRow, validateMethodStructure, type ManagerTariffMeta, type VolumeMethodVersion } from '@foret/cubage';

const ONE = 'd_min;d_max;volume\r\n17,5;22,5;0,45\r\n22,5;27,5;0,72\r\n27,5;32,5;1,05\r\n';
const TWO = 'd_min;d_max;h_min;h_max;volume\n17,5;22,5;5;10;0,30\n17,5;22,5;10;15;0,42\n22,5;27,5;5;10;0,48\n22,5;27,5;10;15;0,66\n';
const META: ManagerTariffMeta = {
  id: 'bareme-test', code: 'BAREME_FICTIF', version: 1, name: 'Barème FICTIF de test', origin: 'OWN_MEASUREMENTS',
  sourceDocument: 'Carnet de mesures FICTIF (test)', author: 'gestionnaire-test', speciesScope: ['quercus_petraea'], bounds: 'LOWER_INCLUDED_UPPER_EXCLUDED',
  volumeDefinition: { kind: 'BOIS_FORT_TIGE', sourceLabel: 'Volume fictif (test)', bark: 'OVER_BARK', topCut: { kind: 'DIAMETER', valueCm: 7 }, unit: 'm3' },
  checks: [{ inputs: { d: 20 }, expected: 0.45, tolerance: 0, source: 'relecture du carnet (test)' }],
};
const build = (csv: string, o: Partial<ManagerTariffMeta> = {}) => buildManagerTariff(parseTariffCsv(csv), { ...META, ...o });
const issues = (r: ReturnType<typeof build>) => (r.ok ? [] : r.issues);
const ev = (m: VolumeMethodVersion, d: number, h?: number) => { const r = evaluateContent(m, new Map(h === undefined ? [['d', d]] : [['d', d], ['h', h]])); return r.ok ? r.value : `NE:${r.reason}`; };

describe('5D-D2c lot H — barèmes personnels', () => {
  it('LH-01 table à une entrée (Excel français) : lecture, structure, valeurs', () => {
    const r = build(ONE);
    const m = r.ok ? r.method : null;
    check({ id: 'LH-01', title: 'CSV « ; » et virgule décimale ; trois classes [17,5 ; 22,5[… ; 20 cm → 0,45 ; 22,5 cm → classe suivante (0,72, borne basse incluse) ; structure valide ; BROUILLON', input: ONE,
      expected: { ok: true, family: 'LOCAL_TARIFF', life: 'DRAFT', struct: [], d20: 0.45, d225: 0.72, dom: { min: 17.5, max: 32.5 } },
      obtained: { ok: r.ok, family: m?.family, life: m?.lifecycle, struct: m ? validateMethodStructure(m).map((x) => x.code) : null, d20: m ? ev(m, 20) : null, d225: m ? ev(m, 22.5) : null, dom: m?.validityDomain['d'] } });
  });
  it('LH-02 table à deux entrées : hauteur déclarée obligatoire, grille complète', () => {
    const ok = build(TWO, { height: { quantity: 'CUT_HEIGHT', cut: { kind: 'DESCRIBED', description: 'Longueur de grume (usage du gestionnaire)' } } });
    const m = ok.ok ? ok.method : null;
    const noH = build(TWO);
    const hole = build(TWO.split('\n').filter((l) => !l.startsWith('22,5;27,5;10')).join('\n'), { height: { quantity: 'TOTAL_HEIGHT' } });
    check({ id: 'LH-02', title: 'Diamètre 20 cm × hauteur 12 m → 0,42 ; hauteur non déclarée (totale ou de découpe) : refus ; cellule manquante : refus (aucune interpolation)', input: TWO,
      expected: { v: 0.42, hInput: 'CUT_HEIGHT', noH: ['HEIGHT_QUANTITY_UNDECLARED'], hole: ['CELL_MISSING:D22.5-27.5|H10-15'] },
      obtained: { v: m ? ev(m, 20, 12) : null, hInput: m?.inputs[1]?.quantity, noH: issues(noH), hole: issues(hole) } });
  });
  it('LH-03 classes : chevauchement, trou, bornes incohérentes, doublon', () => {
    check({ id: 'LH-03', title: 'Refus motivés, rien n’est corrigé', input: 'tables fautives',
      expected: { overlap: ['CLASSES_OVERLAP:D17.5-22.5/20-25'], gap: ['CLASSES_GAP:D22.5-25'], bounds: ['CLASS_BOUNDS_INVALID:D22.5-17.5'], dup: ['CELL_DUPLICATE:3'], neg: ['VOLUME_INVALID:2'] },
      obtained: {
        overlap: issues(build('d_min;d_max;volume\n17,5;22,5;0,4\n20;25;0,5\n')), gap: issues(build('d_min;d_max;volume\n17,5;22,5;0,4\n25;30;0,5\n')),
        bounds: issues(build('d_min;d_max;volume\n22,5;17,5;0,4\n')), dup: issues(build('d_min;d_max;volume\n17,5;22,5;0,4\n17,5;22,5;0,5\n')), neg: issues(build('d_min;d_max;volume\n17,5;22,5;-0,4\n')),
      } });
  });
  it('LH-04 fichier : en-têtes, nombres, colonnes', () => {
    check({ id: 'LH-04', title: 'En-tête inattendu, nombre illisible (unité écrite), colonne manquante, fichier vide : refus', input: 'CSV fautifs',
      expected: { head: ['CSV_HEADER_INVALID:diam;vol'], num: ['CSV_NUMBER_INVALID:2'], col: ['CSV_COLUMN_COUNT:2'], empty: ['CSV_EMPTY'] },
      obtained: { head: issues(build('diam;vol\n20;0,4\n')), num: issues(build('d_min;d_max;volume\n17,5;22,5;0,45 m3\n')), col: issues(build('d_min;d_max;volume\n17,5;0,45\n')), empty: issues(build('d_min;d_max;volume\n')) } });
  });
  it('LH-05 origine, droits et statut : jamais de validation simulée', () => {
    const own = build(ONE);
    const prot = build(ONE, { origin: 'THIRD_PARTY_PROTECTED', sourceDocument: 'Ouvrage acquis par le gestionnaire (titre, édition, tarif, page)' });
    const pub = build(ONE, { origin: 'PUBLIC_SOURCE' });
    const s = (r: typeof own) => (r.ok ? `${r.method.family}|${r.method.rights.status}|${r.method.rights.diffusion}|${r.method.scientific.status}|${r.method.lifecycle}` : 'REFUS');
    check({ id: 'LH-05', title: 'Mesures du gestionnaire : tarif local, données propres ; ouvrage protégé : usage interne, jamais diffusable, transcription à relire ; source publique : droits inconnus (inutilisable) ; toujours BROUILLON', input: 'origines',
      expected: { own: 'LOCAL_TARIFF|OWN_DATA|NOT_DIFFUSIBLE|PROVIDED_BY_MANAGER|DRAFT', prot: 'VOLUME_TABLE|INTERNAL_USE_GRANTED|NOT_DIFFUSIBLE|TRANSCRIBED_UNVERIFIED|DRAFT', pub: 'VOLUME_TABLE|UNKNOWN|NOT_DIFFUSIBLE|TRANSCRIBED_UNVERIFIED|DRAFT' },
      obtained: { own: s(own), prot: s(prot), pub: s(pub) } });
  });
  it('LH-06 renseignements obligatoires et convention de bornes déclarée', () => {
    check({ id: 'LH-06', title: 'Source, auteur, essences absents ; convention d’inclusion des bornes non déclarée : refus (aucune par défaut)', input: 'métadonnées',
      expected: { src: ['SOURCE_MISSING'], auth: ['AUTHOR_MISSING'], sp: ['SPECIES_SCOPE_EMPTY'], bounds: ['BOUNDS_CONVENTION_UNDECLARED'], upper: 0.45 },
      obtained: { src: issues(build(ONE, { sourceDocument: ' ' })), auth: issues(build(ONE, { author: '' })), sp: issues(build(ONE, { speciesScope: [] })),
        bounds: issues(build(ONE, { bounds: 'AUCUNE' as never })), upper: ((r) => (r.ok ? ev(r.method, 22.5) : null))(build(ONE, { bounds: 'LOWER_EXCLUDED_UPPER_INCLUDED' })) } });
  });
  it('LH-07 aller-retour base ↔ moteur : la ligne écrite relue donne la même méthode', () => {
    const one = build(ONE);
    const two = build(TWO, { height: { quantity: 'CUT_HEIGHT', cut: { kind: 'DESCRIBED', description: 'Longueur de grume (usage du gestionnaire)' } } });
    const rt = (r: typeof one) => {
      if (!r.ok) return 'REFUS';
      const row = toVolumeMethodRow(r.method, 'org-test');
      const back = mapMethod({ ...row, status: 'DRAFT' });
      return `${row['scope']}|${row['organization_id']}|${'status' in row}|${methodContentHash(back) === methodContentHash(r.method)}|${back.lifecycle}`;
    };
    check({ id: 'LH-07', title: 'Ligne d’organisation sans statut (BROUILLON posé par la base) ; relue par la correspondance de F2 : empreinte de contenu identique (une et deux entrées, découpe décrite)', input: 'ONE, TWO',
      expected: { one: 'organization|org-test|false|true|DRAFT', two: 'organization|org-test|false|true|DRAFT' }, obtained: { one: rt(one), two: rt(two) } });
  });
});
