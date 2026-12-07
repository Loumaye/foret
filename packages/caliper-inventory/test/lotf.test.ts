/**
 * 5D-D2c lot F — tests LFP-* : détection des arbres ajoutés tardivement à un relevé après un changement de protocole de
 * campagne (décision 1 de François du 2026-12-07 : limite acceptée en base, détection dans le moteur). Dates de test.
 */
import { describe, it, check } from '@foret/testing';
import { lateAddedTrees, type ProtocolVersionEffective, type RecordedTree } from '@foret/caliper-inventory';

const V: ProtocolVersionEffective[] = [{ sequence: 1, effectiveAt: '2026-01-01T00:00:00Z' }, { sequence: 2, effectiveAt: '2026-03-01T00:00:00Z' }];
const t = (treeId: string, seq: number | null, recordedAt: string): RecordedTree => ({ treeId, revisionProtocolSequence: seq, recordedAt });

describe('5D-D2c lot F — arbres ajoutés tardivement', () => {
  it('LFP-01 arbre ajouté après le changement de protocole : signalé', () => {
    const r = lateAddedTrees([t('a', 1, '2026-02-01T00:00:00Z'), t('b', 1, '2026-04-01T00:00:00Z'), t('c', 2, '2026-04-01T00:00:00Z')], V);
    check({ id: 'LFP-01', title: 'Relevé sous la version 1 : arbre a (février) régulier, arbre b (avril, après la version 2) signalé ; arbre c sous la version 2 régulier', input: 'versions 1 et 2',
      expected: { late: [{ treeId: 'b', revisionSequence: 1, laterSequence: 2 }], undetermined: [] }, obtained: r });
  });
  it('LFP-02 même instant que l’entrée en vigueur : signalé (la nouvelle version est déjà en vigueur)', () => {
    const r = lateAddedTrees([t('d', 1, '2026-03-01T00:00:00Z'), t('d2', 1, '2026-04-01 10:00:00+01'), t('d3', 1, '2026-02-28 23:59:59+00')], V);
    check({ id: 'LFP-02', title: 'Arbre enregistré à l’instant d’entrée en vigueur de la version 2 : signalé ; horodatage au format de PostgreSQL lu avec son fuseau', input: 'ISO et PostgreSQL',
      expected: ['d', 'd2'], obtained: r.late.map((x) => x.treeId) });
  });
  it('LFP-03 situation indéterminée : jamais supposée régulière', () => {
    const r = lateAddedTrees([t('e', null, '2026-04-01T00:00:00Z'), t('f', 1, 'avril 2026')], V);
    const badV = lateAddedTrees([t('g', 1, '2026-04-01T00:00:00Z')], [{ sequence: 2, effectiveAt: 'mars' }]);
    check({ id: 'LFP-03', title: 'Protocole du relevé inconnu, date illisible (arbre ou version) : indéterminé avec motif, aucun arbre supprimé ni déplacé', input: '—',
      expected: { u: [{ treeId: 'e', reason: 'REVISION_PROTOCOL_UNKNOWN' }, { treeId: 'f', reason: 'DATE_UNREADABLE' }], late: [], badV: [{ treeId: 'g', reason: 'DATE_UNREADABLE' }] },
      obtained: { u: r.undetermined, late: r.late, badV: badV.undetermined } });
  });
});
