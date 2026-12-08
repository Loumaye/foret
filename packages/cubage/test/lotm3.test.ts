/**
 * 5D-D2c lot M3 — tests LM3-* : modèles d'échelle facultatifs (codes et référence seulement), échelle déclarée depuis Excel,
 * feuille de notation et plan d'import des notes (tout ou rien). Arbres, identifiants, notes et remarques FICTIFS écrits pour le test.
 */
import { describe, it, check } from '@foret/testing';
import {
  checkQualityScale, findScaleTemplate, gradingSheetCsv, parseQualityScaleCsv, planGradeImport, QUALITY_SCALE_TEMPLATES, templateScaleCsv,
  type GradedTree,
} from '@foret/cubage';

const BOM = '﻿';
const csv = (...lines: string[]) => BOM + lines.join('\r\n') + '\r\n';
const HEAD = 'identifiant;placette;arbre;essence;diametre_cm;note;remarque';
const S1 = 'echelle-1';
const S0 = 'echelle-0';
const SCALE = { id: S1, grades: [{ code: 'A', label: 'a' }, { code: 'B', label: 'b' }, { code: 'BC', label: 'bc' }, { code: 'C', label: 'c' }] };
const T = (id: string, sheet: string, ref: string, current: GradedTree['current'] = null): GradedTree => ({ id, sheet, ref, species: 'CHS', dCm: 40, current });
const TREES: GradedTree[] = [
  T('t1', 'P1', '1'),
  T('t2', 'P1', '2', { gradeId: 'g2', scaleId: S1, code: 'B', note: null }),
  T('t3', 'P2', '1', { gradeId: 'g3', scaleId: S1, code: 'A', note: 'fourche (test)' }),
  T('t4', 'P2', '2', { gradeId: 'g4', scaleId: S0, code: 'A', note: null }),
];

describe('5D-D2c lot M3 — modèles d’échelle', () => {
  it('LM3-01 deux modèles, codes A à D et référence seulement', () => {
    check({ id: 'LM3-01', title: 'Modèles NF EN 1316-1 et NF EN 1927 : échelle valide, codes A, B, C, D, libellé « Classe X (norme) » sans critère, mise en garde bois abattus',
      input: 'QUALITY_SCALE_TEMPLATES',
      expected: 'NF_EN_1316_1:A,B,C,D:0:true:true|NF_EN_1927:A,B,C,D:0:true:true',
      obtained: QUALITY_SCALE_TEMPLATES.map((t) => [t.id, t.grades.map((g) => g.code).join(','), checkQualityScale(t).length,
        t.grades.every((g) => g.label === `Classe ${g.code} (${t.id === 'NF_EN_1316_1' ? 'NF EN 1316-1' : 'NF EN 1927'})`),
        t.caveat.includes('ABATTUS') && t.caveat.includes('non reproduits')].join(':')).join('|') });
  });
  it('LM3-02 fichier du modèle : relu à l’identique', () => {
    const t = findScaleTemplate('NF_EN_1316_1')!;
    const text = templateScaleCsv(t);
    const p = parseQualityScaleCsv(text, t.name);
    check({ id: 'LM3-02', title: 'Fichier du modèle (BOM, « ; », CRLF) relu : mêmes codes et libellés dans le même ordre ; modèle inconnu : null', input: 'NF_EN_1316_1',
      expected: { bom: true, crlf: true, same: true, unknown: null },
      obtained: { bom: text.startsWith(BOM), crlf: text.includes('\r\n'), same: p.ok && JSON.stringify(p.scale.grades) === JSON.stringify(t.grades), unknown: findScaleTemplate('NF_EN_9999') } });
  });
  it('LM3-03 modèle complété par le gestionnaire : son ordre est conservé', () => {
    const p = parseQualityScaleCsv(csv('code;libellé', 'A;Classe A (NF EN 1316-1)', 'B;Classe B (NF EN 1316-1)', 'BC;Entre B et C (test)', 'C;Classe C (NF EN 1316-1)', 'D;Classe D (NF EN 1316-1)', 'E;Chauffage (test)'), 'Mon échelle (test)');
    check({ id: 'LM3-03', title: 'BC inséré après B et E ajouté à la fin : ordre du fichier conservé, en-tête « libellé » accentué admis', input: 'A, B, BC, C, D, E',
      expected: 'A,B,BC,C,D,E', obtained: p.ok ? p.scale.grades.map((g) => g.code).join(',') : p.issues.join(',') });
  });
});

describe('5D-D2c lot M3 — échelle déclarée depuis Excel : refus', () => {
  const issues = (text: string, name = 'Échelle (test)') => { const p = parseQualityScaleCsv(text, name); return p.ok ? 'ACCEPTÉ' : p.issues.join(','); };
  it('LM3-04 refus motivés, rien n’est corrigé', () => {
    check({ id: 'LM3-04', title: 'En-tête faux, libellé vide, « Non notée » réservé (toute casse), code en double, code entouré d’espaces, échelle vide, nombre de colonnes, nom vide : refusés',
      input: 'huit fichiers',
      expected: ['CSV_HEADER_INVALID:note;libelle', 'QUALITY_LABEL_MISSING:2', 'QUALITY_CODE_RESERVED:2', 'QUALITY_CODE_DUPLICATE:A', 'QUALITY_CODE_INVALID: B', 'QUALITY_SCALE_EMPTY', 'CSV_COLUMN_COUNT:3', 'QUALITY_SCALE_NAME_MISSING'],
      obtained: [issues(csv('note;libelle', 'A;a')), issues(csv('code;libelle', 'A;')), issues(csv('code;libelle', 'Non notée;x')), issues(csv('code;libelle', 'A;a', 'A;b')),
        issues(csv('code;libelle', ' B;b')), issues(csv('code;libelle')), issues(csv('code;libelle', 'A;a', 'B;b;c')), issues(csv('code;libelle', 'A;a'), ' ')] });
  });
  it('LM3-05 cellules d’Excel entre guillemets et protection des formules', () => {
    const p = parseQualityScaleCsv(csv('code;libelle', 'A;"Belle bille; droite (test)"', 'B;"Dit ""B"" (test)"', `C;'-moins bonne (test)`), 'Échelle (test)');
    check({ id: 'LM3-05', title: '« ; » et guillemets dans un libellé entre guillemets ; apostrophe de protection devant « - » retirée (inverse exact de l’export)', input: 'trois lignes',
      expected: 'Belle bille; droite (test)|Dit "B" (test)|-moins bonne (test)', obtained: p.ok ? p.scale.grades.map((g) => g.label).join('|') : p.issues.join(',') });
  });
});

describe('5D-D2c lot M3 — feuille de notation et import', () => {
  it('LM3-06 feuille de notation', () => {
    const lines = gradingSheetCsv([...TREES].reverse(), S1).replace(BOM, '').split('\r\n');
    check({ id: 'LM3-06', title: 'En-tête ; ordre placette puis arbre ; note préremplie seulement selon l’échelle EN VIGUEUR (t4, noté selon l’ancienne : case vide)',
      input: '4 arbres', expected: [HEAD, 't1;P1;1;CHS;40;;', 't2;P1;2;CHS;40;B;', 't3;P2;1;CHS;40;A;fourche (test)', 't4;P2;2;CHS;40;;', ''], obtained: lines });
  });
  it('LM3-07 plan d’import', () => {
    const p = planGradeImport(csv(HEAD, 't1;P1;1;CHS;40;BC;', 't2;P1;2;CHS;40;B;', 't3;P2;1;CHS;40;A;fourche et roulure (test)', 't4;P2;2;CHS;40;A;'), SCALE, TREES);
    check({ id: 'LM3-07', title: 'Nouvelle note (t1) ; note identique non réécrite (t2) ; remarque modifiée : remplace (t3) ; note selon l’ancienne échelle, même code : renotée et remplace (t4)',
      input: 'feuille remplie',
      expected: { ok: true, writes: 't1:BC::-|t3:A:fourche et roulure (test):g3|t4:A::g4', unchanged: 1, empty: 0, replaced: 2 },
      obtained: p.ok ? { ok: true, writes: p.writes.map((w) => `${w.treeId}:${w.code}:${w.note ?? ''}:${w.supersedesId ?? '-'}`).join('|'), unchanged: p.unchanged, empty: p.empty, replaced: p.replaced }
        : { ok: false, writes: p.issues.join(','), unchanged: -1, empty: -1, replaced: -1 } });
  });
  it('LM3-08 case vide : aucune note effacée', () => {
    const p = planGradeImport(csv(HEAD, 't2;P1;2;CHS;40;;', 't3;P2;1;CHS;40;;'), SCALE, TREES);
    check({ id: 'LM3-08', title: 'Cases de note vides (arbres déjà notés) : aucune écriture, rien n’est effacé', input: 'deux cases vides',
      expected: '0|2', obtained: p.ok ? `${p.writes.length}|${p.empty}` : p.issues.join(',') });
  });
  it('LM3-09 tout ou rien', () => {
    const p = planGradeImport(csv(HEAD, 't1;P1;1;CHS;40;A;', 'inconnu;P9;9;CHS;40;A;', 't1;P1;1;CHS;40;B;', 't2;P1;2;CHS;40;E;', 't3;P2;1;CHS;40;bc;',
      't4;P2;2;CHS;40;;remarque seule (test)', 't5;P1'), SCALE, TREES);
    check({ id: 'LM3-09', title: 'Arbre inconnu, en double, code absent, casse différente (jamais rapprochée), remarque sans note, colonnes manquantes : fichier refusé, aucune écriture',
      input: 'une ligne valide et six fautives',
      expected: 'REFUS:TREE_UNKNOWN:3,TREE_DUPLICATE:4,GRADE_NOT_IN_SCALE:5:E,GRADE_CASE_MISMATCH:6:bc,REMARK_WITHOUT_GRADE:7,CSV_COLUMN_COUNT:8',
      obtained: p.ok ? `ACCEPTÉ:${p.writes.length}` : `REFUS:${p.issues.join(',')}` });
  });
  it('LM3-10 aller-retour sans modification', () => {
    const p = planGradeImport(gradingSheetCsv(TREES, S1), SCALE, TREES);
    const h = planGradeImport(csv('identifiant;placette;arbre;essence;diametre;note;remarque'), SCALE, TREES);
    check({ id: 'LM3-10', title: 'Feuille exportée puis réimportée telle quelle : aucune écriture (2 identiques, 2 vides) ; en-tête modifié : refus', input: 'feuille exportée',
      expected: '0|2|2|CSV_HEADER_INVALID', obtained: `${p.ok ? `${p.writes.length}|${p.unchanged}|${p.empty}` : p.issues.join(',')}|${h.ok ? 'ACCEPTÉ' : h.issues[0]!.split(':')[0]}` });
  });
});
