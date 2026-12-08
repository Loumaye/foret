/**
 * 5D-D2c lot M2 — tests LM2-* : note donnée selon une échelle depuis remplacée (motif fourni par l'appelant) : jamais convertie,
 * l'arbre est écarté avec son motif. Arbres, volumes et échelle FICTIFS écrits pour le test.
 */
import { describe, it, check } from '@foret/testing';
import { buildMarkingSheet, NOT_GRADED, type MarkedTree, type QualityScale } from '@foret/cubage';

const SCALE: QualityScale = { name: 'Échelle FICTIVE v2 (test)', grades: [{ code: 'A', label: 'a (test)' }, { code: 'B', label: 'b (test)' }] };
const V = (v: number) => ({ status: 'COMPUTED' as const, volumeM3: v });
const run = (trees: MarkedTree[]) => buildMarkingSheet({ trees, scale: SCALE, dClasses: [{ min: 17.5, max: 47.5 }], bounds: 'LOWER_INCLUDED_UPPER_EXCLUDED', volumeMethodText: 'Méthode FICTIVE (test)' });

describe('5D-D2c lot M2 — notes selon une échelle remplacée', () => {
  it('LM2-01 note d’une ancienne échelle : écartée avec le motif, jamais rapprochée', () => {
    const r = run([
      { ref: '1', species: 'CHS', dCm: 30, quality: 'A', volume: V(1), qualityIssue: 'QUALITY_GRADED_UNDER_SUPERSEDED_SCALE' },
      { ref: '2', species: 'CHS', dCm: 30, quality: 'A', volume: V(2) },
    ]);
    const rows = r.ok ? r.files['martelage-arbres.csv']!.split('\r\n') : [];
    check({ id: 'LM2-01', title: 'Arbre 1 (note A donnée selon l’ancienne échelle, même code) : ÉCARTÉ avec le motif ; arbre 2 retenu ; total 2 m³ (jamais 3)', input: 'deux arbres notés A',
      expected: { ex: '1:QUALITY_GRADED_UNDER_SUPERSEDED_SCALE', kept: '2', total: 2, row: true },
      obtained: { ex: r.ok ? r.excluded.map((e) => `${e.ref}:${e.reason}`).join(',') : 'REFUS', kept: r.ok ? r.retained.map((x) => x.tree.ref).join(',') : '',
        total: r.ok ? (() => { const c = r.cells.at(-1)!; return c.volume.status === 'COMPLETE' ? c.volume.value : -1; })() : -1,
        row: rows.some((l) => l.startsWith('1;') && l.endsWith('ÉCARTÉ;QUALITY_GRADED_UNDER_SUPERSEDED_SCALE')) } });
  });
  it('LM2-02 motif vide ou nul : aucun effet', () => {
    const r = run([
      { ref: '1', species: 'CHS', dCm: 30, quality: 'B', volume: V(1), qualityIssue: null },
      { ref: '2', species: 'CHS', dCm: 30, quality: null, volume: V(2), qualityIssue: '' },
    ]);
    check({ id: 'LM2-02', title: 'qualityIssue nul ou vide : arbres retenus normalement (B ; non notée)', input: 'deux arbres',
      expected: '1:B,2:' + NOT_GRADED, obtained: r.ok ? r.retained.map((x) => `${x.tree.ref}:${x.quality}`).join(',') : 'REFUS' });
  });
});
