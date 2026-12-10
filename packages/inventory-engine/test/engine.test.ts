import { createHash } from 'node:crypto';
import { describe, it, check } from '@foret/testing';
import { buildCalculationInput, canonicalJson, computeInventory, normalizeDecimal, sha256Hex, type ResultRow } from '@foret/inventory-engine';
import { HAND, REQ, find, synth, type SynthPlot } from './helpers.ts';

const close = { kind: 'close', relTol: 1e-9 } as const;
const run = (plots: SynthPlot[], o = {}, req = REQ) => computeInventory(buildCalculationInput(synth(plots, o), req).input);
const v = (r: ResultRow) => (r.status === 'COMPUTED' ? r.value : r.reason);

describe('4C — empreinte et forme canonique', () => {
  it('IE01 SHA-256 pur conforme', () => {
    const samples = ['', 'abc', 'Châtel-Moron « Douglas sec » 🌲', 'x'.repeat(1000), '{"spec":"inputs-v1"}'];
    check({ id: 'IE01', title: 'SHA-256 pur = node:crypto (vides, accents, emoji, multi-blocs)', input: samples.map((s) => s.slice(0, 30)), expected: samples.map((s) => createHash('sha256').update(s, 'utf8').digest('hex')), obtained: samples.map(sha256Hex) });
  });
  it('IE02 forme canonique', () => {
    check({ id: 'IE02a', title: 'Clés triées, sans espace, décimaux normalisés', input: { b: 1, a: [normalizeDecimal('0.1000'), normalizeDecimal('017.840')] }, expected: '{"a":["0.1","17.84"],"b":1}', obtained: canonicalJson({ b: 1, a: [normalizeDecimal('0.1000'), normalizeDecimal('017.840')] }) });
    let refused = false;
    try { canonicalJson({ x: 0.1 }); } catch { refused = true; }
    check({ id: 'IE02b', title: 'Nombre flottant refusé dans l’entrée canonique (décimal en chaîne obligatoire)', input: { x: 0.1 }, expected: true, obtained: refused });
  });
});

describe('4C — placettes (cohortes, sans faux arbres)', () => {
  const rows = run(HAND);
  it('IE03 N/ha par placette, libellé, classe', () => {
    const got = [v(find(rows, 'P1', 'n_ha', 'total')), v(find(rows, 'P1', 'n_ha', 'L:A')), v(find(rows, 'P1', 'n_ha', 'L:B')), v(find(rows, 'P1', 'n_ha', 'LC:A:10')), v(find(rows, 'P1', 'n_ha', 'C:10')), v(find(rows, 'P2', 'n_ha', 'total')), v(find(rows, 'P2', 'n_ha', 'L:B')), v(find(rows, 'P3', 'n_ha', 'total'))];
    check({ id: 'IE03', title: 'P1 6 tiges/0,1 ha = 60 ; A 50 ; B 10 ; A×10 30 ; classe 10 40 ; P2 40 ; B imprimé vide sur P2 = 0 (D1) ; P3 2/0,05 = 40', input: HAND, expected: [60, 50, 10, 30, 40, 40, 0, 40], obtained: got, compare: close });
  });
  it('IE04 surface par formule et pente', () => {
    const r = run([
      { ref: 'F1', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '0', fraction: '0.8', printed: ['A'], tallies: [['A', '5', 8]] },
      { ref: 'F2', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '5', fraction: '0.9', printed: ['A'], tallies: [['A', '5', 8]] },
    ]);
    const a = find(r, 'F1', 'area', 'total');
    check({ id: 'IE04a', title: 'Placette plate : π × 17,84² × 0,8 / 10 000 = 0,0799889 ha (π × 318,2656 × 0,8 = 799,8887 m²)', input: { R: 17.84, slope: 0, f: 0.8 }, expected: [0.07998886967, 'area_circle_radius_fraction'], obtained: [a.value, a.method], compare: { kind: 'close', relTol: 1e-9 } });
    const b = find(r, 'F2', 'area', 'total');
    check({ id: 'IE04b', title: 'Placette en pente (5 %), correction inconnue : PLOT_AREA_UNDETERMINED, N/ha non calculable', input: { slope: 5, slopeCorrection: 'unknown' }, expected: ['PLOT_AREA_UNDETERMINED', 'SLOPE_CORRECTION_UNKNOWN', 'PLOT_AREA_UNDETERMINED'], obtained: [b.reason, b.provenance['detail'], find(r, 'F2', 'n_ha', 'total').reason] });
  });
  it('IE04 bis surface d’une placette en pente, rayon mesuré le long du sol (projected_area_cosine)', () => {
    const plots: SynthPlot[] = [
      { ref: 'F1', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '0', fraction: '0.8', printed: ['A'], tallies: [['A', '5', 8]] },
      { ref: 'F2', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '5', fraction: '0.9', printed: ['A'], tallies: [['A', '5', 8]] },
    ];
    const r = run(plots, { slopeCorrection: 'projected_area_cosine' });
    const b = find(r, 'F2', 'area', 'total');
    check({ id: 'IE04c', title: 'Pente 5 %, rayon le long du sol : π × 17,84² × 0,9 × cos(atan 0,05) / 10 000 = 899,87478 m² × 0,99875234 (= 1/√1,0025) = 0,0898752 ha ; 8 tiges → 89,0123 /ha', input: { R: 17.84, slope: 5, f: 0.9, slopeCorrection: 'projected_area_cosine' },
      expected: [0.0898752044982801, 'area_circle_radius_fraction_slope_projected', 89.01231484989937], obtained: [b.value, b.method, find(r, 'F2', 'n_ha', 'total').value], compare: close });
    const a = find(r, 'F1', 'area', 'total');
    check({ id: 'IE04d', title: 'Même convention, placette plate : surface et méthode inchangées (π × 17,84² × 0,8 / 10 000, area_circle_radius_fraction)', input: { R: 17.84, slope: 0, f: 0.8, slopeCorrection: 'projected_area_cosine' },
      expected: [0.07998886967, 'area_circle_radius_fraction'], obtained: [a.value, a.method], compare: close });
    const x = find(run(plots, { slopeCorrection: 'excel_radius_plus_slope_pct' }), 'F2', 'area', 'total');
    check({ id: 'IE04e', title: 'Formule du classeur (rayon × (1 + pente)) jamais appliquée : PLOT_AREA_UNDETERMINED, SLOPE_CORRECTION_NOT_IMPLEMENTED', input: { slope: 5, slopeCorrection: 'excel_radius_plus_slope_pct' },
      expected: ['PLOT_AREA_UNDETERMINED', 'SLOPE_CORRECTION_NOT_IMPLEMENTED'], obtained: [x.reason, x.provenance['detail']] });
  });
  it('IE04 ter ruban le long du sol rallongé selon la pente (décision humaine)', () => {
    const plots: SynthPlot[] = [
      { ref: 'F1', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '0', fraction: '0.8', printed: ['A'], tallies: [['A', '5', 8]] },
      { ref: 'F3', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '20', fraction: '0.85', printed: ['A'], tallies: [['A', '5', 8]] },
    ];
    const r = run(plots, { slopeCorrection: 'along_ground_radius_lengthened_by_slope_pct' });
    const b = find(r, 'F3', 'area', 'total');
    check({ id: 'IE04f', title: 'Pente 20 %, ruban L = 17,84 × 1,20 = 21,408 m : π × 21,408² × 0,85 = 1 223,8297 m² le long du sol, × cos(atan 0,2) = 1/√1,04 → 0,1200064 ha à plat ; 8 tiges → 66,6631 /ha',
      input: { R: 17.84, slope: 20, f: 0.85, slopeCorrection: 'along_ground_radius_lengthened_by_slope_pct' },
      expected: [0.12000637599624629, 'area_circle_lengthened_radius_slope_projected', 66.66312463472968], obtained: [b.value, b.method, find(r, 'F3', 'n_ha', 'total').value], compare: close });
    const a = find(r, 'F1', 'area', 'total');
    check({ id: 'IE04g', title: 'Même décision, placette plate : aucun rallongement, surface et méthode inchangées (π × 17,84² × 0,8 / 10 000)', input: { R: 17.84, slope: 0, f: 0.8 },
      expected: [0.07998886967, 'area_circle_radius_fraction'], obtained: [a.value, a.method], compare: close });
  });
  it('IE04 quater rayon corrigé de la pente selon la formule de référence (décision humaine)', () => {
    const plots: SynthPlot[] = [{ ref: 'F3', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '20', fraction: '0.85', printed: ['A'], tallies: [['A', '5', 8]] }];
    const b = find(run(plots, { slopeCorrection: 'along_ground_radius_slope_corrected_equal_area' }), 'F3', 'area', 'total');
    check({ id: 'IE04h', title: 'Pente 20 %, rayon corrigé (R / √cos θ) : surface à plat = π × 17,84² × 0,85 / 10 000 = 0,0849882 ha, comme une placette plate', input: { R: 17.84, slope: 20, f: 0.85 },
      expected: [0.08498817402227955, 'area_circle_radius_fraction'], obtained: [b.value, b.method], compare: close });
  });
  it('IE04 quinquies placette ovale : ruban rallongé dans le sens de la pente seulement (décision humaine, lot 4C-D7)', () => {
    const plots: SynthPlot[] = [
      { ref: 'F1', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '0', fraction: '0.8', printed: ['A'], tallies: [['A', '5', 8]] },
      { ref: 'F3', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '20', fraction: '0.85', printed: ['A'], tallies: [['A', '5', 8]] },
      { ref: 'F4', stratum: 'Z', protocol: 'P2', radius: '17.84', slope: '-5', fraction: '1', printed: ['A'], tallies: [['A', '5', 8]] },
    ];
    const r = run(plots, { slopeCorrection: 'along_ground_radius_lengthened_by_slope_pct_along_slope_only' });
    const b = find(r, 'F3', 'area', 'total');
    // Python : math.pi * 17.84 * (17.84 * 1.2) * math.cos(math.atan(0.2)) * 0.85 / 10000
    check({ id: 'IE04i', title: 'Pente 20 % : ovale R = 17,84 m en travers, L = 17,84 × 1,20 = 21,408 m dans la pente ; π × 17,84 × 21,408 × 0,85 = 1 019,8581 m² le long du sol, × cos(atan 0,2) → 0,1000053 ha à plat ; 8 tiges → 79,9957 /ha',
      input: { R: 17.84, slope: 20, f: 0.85, slopeCorrection: 'along_ground_radius_lengthened_by_slope_pct_along_slope_only' },
      expected: [0.10000531333020525, 'area_oval_lengthened_along_slope_projected', 79.99574956167562], obtained: [b.value, b.method, find(r, 'F3', 'n_ha', 'total').value], compare: close });
    const a = find(r, 'F1', 'area', 'total');
    const n = find(r, 'F4', 'area', 'total');
    check({ id: 'IE04j', title: 'Même décision : placette plate inchangée (π × 17,84² × 0,8) ; pente négative refusée (PLOT_AREA_UNDETERMINED, SLOPE_NOT_POSITIVE), aucune valeur inventée', input: { plate: 'F1', negative: 'F4' },
      expected: [0.07998886967, 'area_circle_radius_fraction', 'NOT_COMPUTABLE', 'PLOT_AREA_UNDETERMINED', 'SLOPE_NOT_POSITIVE'], obtained: [a.value, a.method, n.status, n.reason, n.provenance['detail']], compare: close });
  });
  it('IE05 comptage énorme sans dépliage', () => {
    const big: SynthPlot[] = [{ ref: 'G', stratum: 'X', area: '0.1', printed: ['A'], tallies: [['A', '10', 2_000_000_000]] }];
    const small: SynthPlot[] = [{ ref: 'G', stratum: 'X', area: '0.1', printed: ['A'], tallies: [['A', '10', 1]] }];
    const rb = run(big);
    const rs = run(small);
    const input = buildCalculationInput(synth(big), REQ).input;
    check({ id: 'IE05', title: 'Effectif 2·10⁹ traité comme cohorte : même nombre de lignes et d’entrées qu’un effectif 1, N/ha = 2·10¹⁰', input: { count: 2e9 }, expected: [rs.length, 1, 2e10], obtained: [rb.length, input.plots[0]!.tallies.length, find(rb, 'G', 'n_ha', 'total').value] });
  });
  it('IE06 pas de lignes à zéro créées dans l’entrée', () => {
    const input = buildCalculationInput(synth(HAND), REQ).input;
    check({ id: 'IE06', title: 'Entrée canonique : seuls les 6 comptages bruts (aucune cellule vide matérialisée en 0)', input: 'HAND', expected: 6, obtained: input.plots.reduce((s, p) => s + p.tallies.length, 0) });
  });
  it('IE08 règle de total non établie', () => {
    const r = run(HAND, { totalRule: false });
    check({ id: 'IE08', title: 'Sans règle « total = Σ colonnes imprimées » : totaux, classes et parts NOT_COMPUTABLE ; libellés calculés', input: { plot_total_semantics: null },
      expected: ['PLOT_TOTAL_RULE_NOT_ESTABLISHED', 'PLOT_TOTAL_RULE_NOT_ESTABLISHED', 'PLOT_TOTAL_RULE_NOT_ESTABLISHED', 50, 'INSUFFICIENT_COVERAGE', 40, 'PLOT_TOTAL_RULE_NOT_ESTABLISHED'],
      obtained: [find(r, 'P1', 'n_ha', 'total').reason, find(r, 'P1', 'n_ha', 'C:10').reason, find(r, 'P1', 'share_n', 'L:A').reason, find(r, 'P1', 'n_ha', 'L:A').value, find(r, 'X', 'n_ha', 'total', 'RATIO@1').reason, find(r, 'X', 'n_ha', 'L:A', 'RATIO@1').value, find(r, 'X', 'n_ha', 'total', 'RATIO@1').coverage!.details[0]!.reason], compare: close });
  });
  it('IE07 sémantique des cellules vides inconnue', () => {
    const r = run(HAND, { emptyCell: null });
    check({ id: 'IE07', title: 'Sans décision D1 : N/ha EMPTY_CELL_SEMANTICS_UNKNOWN (placette et strate)', input: { decision: null }, expected: ['EMPTY_CELL_SEMANTICS_UNKNOWN', 'INSUFFICIENT_COVERAGE', 'EMPTY_CELL_SEMANTICS_UNKNOWN'], obtained: [find(r, 'P1', 'n_ha', 'total').reason, find(r, 'X', 'n_ha', 'total', 'RATIO@1').reason, find(r, 'X', 'n_ha', 'total', 'RATIO@1').coverage!.details[0]!.reason] });
  });
});

describe('4C — strates, deux estimateurs', () => {
  const rows = run(HAND);
  it('IE10 estimateur par le rapport', () => {
    const t = find(rows, 'X', 'n_ha', 'total', 'RATIO@1');
    check({ id: 'IE10', title: 'Rapport Σn/Σs = 12/0,25 = 48 ; erreur-type 7,33212 ; A 40 ; B 8 ; A×10 28 ; classe 10 36', input: HAND, expected: [48, 7.332121111929344, 40, 8, 28, 36], obtained: [t.value, t.uncertainty.standardError, find(rows, 'X', 'n_ha', 'L:A', 'RATIO@1').value, find(rows, 'X', 'n_ha', 'L:B', 'RATIO@1').value, find(rows, 'X', 'n_ha', 'LC:A:10', 'RATIO@1').value, find(rows, 'X', 'n_ha', 'C:10', 'RATIO@1').value], compare: close });
  });
  it('IE11 moyenne des densités', () => {
    const t = find(rows, 'X', 'n_ha', 'total', 'MEAN@1');
    check({ id: 'IE11', title: 'Moyenne (60 + 40 + 40)/3 = 46,667 ; erreur-type 6,667 ; A 36,667 ; B 10', input: HAND, expected: [140 / 3, 20 / 3, 110 / 3, 10], obtained: [t.value, t.uncertainty.standardError, find(rows, 'X', 'n_ha', 'L:A', 'MEAN@1').value, find(rows, 'X', 'n_ha', 'L:B', 'MEAN@1').value], compare: close });
  });
  it('IE12 parts en effectif', () => {
    check({ id: 'IE12', title: 'Part de A : 40/48 = 0,8333 (rapport), 36,667/46,667 = 0,7857 (moyenne)', input: HAND, expected: [40 / 48, 110 / 140], obtained: [find(rows, 'X', 'share_n', 'L:A', 'RATIO@1').value, find(rows, 'X', 'share_n', 'L:A', 'MEAN@1').value], compare: close });
  });
  it('IE13 couverture complète déclarée', () => {
    const c = find(rows, 'X', 'n_ha', 'total', 'RATIO@1').coverage!;
    check({ id: 'IE13', title: 'Couverture : 3 attendues, 3 utilisées, 0 inutilisable, statut complete', input: HAND, expected: ['strict', 'complete', 3, 3, 0, 0, 0], obtained: [c.policy, c.status, c.expected, c.used, c.unusable, c.excluded, c.details.length] });
  });
  it('IE14 une seule placette : pas d’erreur-type', () => {
    const r = run([HAND[0]!]);
    const t = find(r, 'X', 'n_ha', 'total', 'RATIO@1');
    check({ id: 'IE14', title: 'n = 1 : valeur 60, incertitude not_computed (FEWER_THAN_TWO_PLOTS)', input: 'P1 seule', expected: [60, 'not_computed', 'FEWER_THAN_TWO_PLOTS'], obtained: [t.value, t.uncertainty.status, t.uncertainty.reason] });
  });
});

describe('4C — placettes inutilisables et politique de couverture', () => {
  const plots: SynthPlot[] = [
    ...HAND,
    { ref: 'P4', stratum: 'X', protocol: 'P2', radius: '17.84', slope: '10', fraction: '1', printed: ['A'], tallies: [['A', '5', 5]] },
  ];
  it('IE20 strict : placette à surface indéterminée → NOT_COMPUTABLE', () => {
    const t = find(run(plots), 'X', 'n_ha', 'total', 'RATIO@1');
    check({ id: 'IE20', title: 'Strict : 4 attendues, 3 utilisables, P4 PLOT_AREA_UNDETERMINED → INSUFFICIENT_COVERAGE (aucune disparition silencieuse)', input: 'HAND + P4 en pente', expected: ['NOT_COMPUTABLE', 'INSUFFICIENT_COVERAGE', 'insufficient', 4, 3, 1, 'P4', 'PLOT_AREA_UNDETERMINED'], obtained: [t.status, t.reason, t.coverage!.status, t.coverage!.expected, t.coverage!.used, t.coverage!.unusable, t.coverage!.details[0]!.plot, t.coverage!.details[0]!.reason] });
  });
  it('IE21 usable_plots_only explicite → partiel tracé', () => {
    const t = find(run(plots, {}, { ...REQ, coveragePolicy: 'usable_plots_only' }), 'X', 'n_ha', 'total', 'RATIO@1');
    check({ id: 'IE21', title: 'Demande explicite « usable_plots_only » : 48 sur 3 placettes, couverture partial, P4 listée', input: 'idem, politique usable_plots_only', expected: [48, 'partial', 'usable_plots_only', 1, 'P4'], obtained: [t.value, t.coverage!.status, t.coverage!.policy, t.coverage!.unusable, t.coverage!.details[0]!.plot], compare: close });
  });
  it('IE22 colonne non imprimée', () => {
    const p: SynthPlot[] = [
      { ref: 'Q1', stratum: 'Y', area: '0.1', printed: ['A'], tallies: [['A', '10', 2]] },
      { ref: 'Q2', stratum: 'Y', area: '0.1', printed: ['A', 'B'], tallies: [['B', '10', 1]] },
    ];
    const s = find(run(p), 'Y', 'n_ha', 'L:B', 'RATIO@1');
    const u = find(run(p, {}, { ...REQ, coveragePolicy: 'usable_plots_only' }), 'Y', 'n_ha', 'L:B', 'RATIO@1');
    check({ id: 'IE22', title: 'Libellé B non imprimé sur Q1 : inconnu (pas 0) → strict NOT_COMPUTABLE ; usable_plots_only 10/ha sur Q2', input: p, expected: ['INSUFFICIENT_COVERAGE', 'COLUMN_NOT_PRINTED', 10, 'partial'], obtained: [s.reason, s.coverage!.details[0]!.reason, u.value, u.coverage!.status] });
  });
  it('IE23 exclusion humaine', () => {
    const t = find(run(plots, { exclude: ['P4'] }), 'X', 'n_ha', 'total', 'RATIO@1');
    check({ id: 'IE23', title: 'P4 exclue par décision humaine : strict calculé (48), couverture complete, exclue comptée et motivée', input: { exclude: ['P4'] }, expected: [48, 'complete', 1, 'PLOT_EXCLUDED_BY_DECISION'], obtained: [t.value, t.coverage!.status, t.coverage!.excluded, t.coverage!.details[0]!.reason], compare: close });
  });
  it('IE24 grilles de classes mélangées', () => {
    const p: SynthPlot[] = [HAND[0]!, { ref: 'V2', stratum: 'X', protocol: 'P2', radius: '17.84', slope: '0', fraction: '1', printed: ['A'], tallies: [['A', '10', 1]] }];
    const r = run(p);
    check({ id: 'IE24', title: 'Strate mêlant grilles 10→ et 5→ : total calculé, classes NOT_COMPUTABLE (DBH_CLASS_SCHEME_DIFFERS)', input: p.map((x) => x.ref), expected: ['COMPUTED', 'INSUFFICIENT_COVERAGE', 'DBH_CLASS_SCHEME_DIFFERS'], obtained: [find(r, 'X', 'n_ha', 'total', 'RATIO@1').status, find(r, 'X', 'n_ha', 'C:10', 'RATIO@1').reason, find(r, 'X', 'n_ha', 'C:10', 'RATIO@1').coverage!.details[0]!.reason] });
  });
  it('IE25 invariants de couverture', () => {
    const all = [...run(plots), ...run(plots, {}, { ...REQ, coveragePolicy: 'usable_plots_only' })].filter((r) => r.scope.kind === 'stratum');
    const bad = all.filter((r) => {
      const c = r.coverage!;
      return c.used + c.unusable + c.excluded !== c.expected || c.details.length !== c.unusable + c.excluded || (c.policy === 'strict' && r.status === 'COMPUTED' && c.status !== 'complete') || (c.status === 'insufficient' && r.status === 'COMPUTED');
    });
    check({ id: 'IE25', title: 'Toutes les lignes de strate : attendues = utilisées + inutilisables + exclues ; un détail par placette non utilisée ; strict ⇒ calculé seulement si complet', input: { rows: all.length }, expected: 0, obtained: bad.length });
  });
});

describe('4C — non calculables', () => {
  it('IE30 G, Dg, Hdom, volume', () => {
    const r = run(HAND);
    const got = ['g_ha', 'dg', 'dm', 'share_g'].map((m) => find(r, 'X', m, 'total', 'RATIO@1').reason).concat([find(r, 'X', 'hdom', 'total').reason!, find(r, 'X', 'v_ha', 'total').reason!, find(r, 'P1', 'g_ha', 'total').reason!]);
    check({ id: 'IE30', title: 'Sans convention : G/ha, Dg, Dm, part G non calculables ; Hdom NO_HEIGHT_DATA ; volume NO_ACTIVE_TARIFF', input: 'HAND', expected: ['DBH_CLASS_CONVENTION_NOT_VALIDATED', 'DBH_CLASS_CONVENTION_NOT_VALIDATED', 'DBH_CLASS_CONVENTION_NOT_VALIDATED', 'DBH_CLASS_CONVENTION_NOT_VALIDATED', 'NO_HEIGHT_DATA', 'NO_ACTIVE_TARIFF', 'DBH_CLASS_CONVENTION_NOT_VALIDATED'], obtained: got });
    check({ id: 'IE30b', title: 'Aucune ligne G/Dg/Hdom/volume calculée', input: 'HAND', expected: 0, obtained: r.filter((x) => ['g_ha', 'dg', 'dm', 'share_g', 'hdom', 'v_ha'].includes(x.metric) && x.status === 'COMPUTED').length });
  });
  it('IE31 avec une convention validée (synthétique)', () => {
    const r = computeInventory(buildCalculationInput(synth(HAND, { convention: true }), { ...REQ, dbhClassConvention: { code: 'CONV', version: 1 } }).input);
    check({ id: 'IE31', title: 'Convention synthétique (10/15/20 cm) : P1 G = π(4·0,05² + 2·0,075²)/0,1 = 0,66759 m²/ha ; Dg = √(850/6) = 11,9024 cm', input: 'P1', expected: [Math.PI * 0.02125 / 0.1, Math.sqrt(850 / 6)], obtained: [find(r, 'P1', 'g_ha', 'total').value, find(r, 'P1', 'dg', 'total').value], compare: close });
  });
  it('IE31b une convention par grille (deux types de fiches dans une strate)', () => {
    // Q1 grille S10 (convention CONV : 10, 15, 20 cm) ; Q2 grille S5 (convention CONV5 : 5, 10, 15 cm), surfaces 0,1 ha.
    const MIX: SynthPlot[] = [
      { ref: 'Q1', stratum: 'Y', area: '0.1', printed: ['A'], tallies: [['A', '10', 2], ['A', '20', 1]] },
      { ref: 'Q2', stratum: 'Y', protocol: 'P2', area: '0.1', printed: ['A'], tallies: [['A', '5', 4], ['A', '15', 2]] },
    ];
    const both = [{ code: 'CONV', version: 1 }, { code: 'CONV5', version: 1 }];
    const b = buildCalculationInput(synth(MIX, { convention: true, extraConventions: ['CONV5'] }), { ...REQ, dbhClassConvention: [...both].reverse() });
    const r = computeInventory(b.input);
    const g1 = (Math.PI * (2 * 100 + 400)) / 40000 / 0.1, g2 = (Math.PI * (4 * 25 + 2 * 225)) / 40000 / 0.1;
    check({ id: 'IE31b', title: 'Deux conventions (une par grille) : G placette par sa propre convention, G strate = Σ G / Σ surfaces = π·1150/40000/0,2 ; Dg = √(1150/9) ; Dm = 90/9 ; clés triées dans l’entrée',
      input: 'Q1 (S10) + Q2 (S5)', expected: [g1, g2, (Math.PI * 1150) / 40000 / 0.2, Math.sqrt(1150 / 9), 10, 'COMPUTED', ['CONV5@1', 'CONV@1'].sort()],
      obtained: [find(r, 'Q1', 'g_ha', 'total').value, find(r, 'Q2', 'g_ha', 'total').value, find(r, 'Y', 'g_ha', 'total', 'RATIO@1').value, find(r, 'Y', 'dg', 'total', 'RATIO@1').value,
        find(r, 'Y', 'dm', 'total', 'RATIO@1').value, find(r, 'Y', 'g_ha', 'total', 'RATIO@1').status, b.input.request.dbhClassConvention], compare: { kind: 'close', relTol: 1e-12 } });
    const only10 = computeInventory(buildCalculationInput(synth(MIX, { convention: true, extraConventions: ['CONV5'] }), { ...REQ, dbhClassConvention: { code: 'CONV', version: 1 } }).input);
    check({ id: 'IE31c', title: 'Convention de la seule grille S10 : placette S5 CONVENTION_SCHEME_MISMATCH, strate stricte non calculée (couverture incomplète)', input: 'CONV seule',
      expected: ['COMPUTED', 'CONVENTION_SCHEME_MISMATCH', 'NOT_COMPUTABLE'], obtained: [find(only10, 'Q1', 'g_ha', 'total').status, find(only10, 'Q2', 'g_ha', 'total').reason, find(only10, 'Y', 'g_ha', 'total', 'RATIO@1').status] });
    const refused = (f: () => unknown) => { try { f(); return false; } catch { return true; } };
    check({ id: 'IE31d', title: 'Refus : deux conventions pour la même grille, convention demandée deux fois, convention absente', input: ['CONV+CONVB', 'CONV×2', 'CONV5 absente'], expected: [true, true, true],
      obtained: [refused(() => buildCalculationInput(synth(MIX, { convention: true, extraConventions: ['CONVB'] }), { ...REQ, dbhClassConvention: [{ code: 'CONV', version: 1 }, { code: 'CONVB', version: 1 }] })),
        refused(() => buildCalculationInput(synth(MIX, { convention: true }), { ...REQ, dbhClassConvention: [{ code: 'CONV', version: 1 }, { code: 'CONV', version: 1 }] })),
        refused(() => buildCalculationInput(synth(MIX, { convention: true }), { ...REQ, dbhClassConvention: both }))] });
    const single = buildCalculationInput(synth(HAND, { convention: true }), { ...REQ, dbhClassConvention: { code: 'CONV', version: 1 } });
    const asList = buildCalculationInput(synth(HAND, { convention: true }), { ...REQ, dbhClassConvention: [{ code: 'CONV', version: 1 }] });
    check({ id: 'IE31e', title: 'Une seule convention, en liste ou non : même entrée canonique (forme historique, clé seule)', input: 'CONV', expected: [single.hash, 'CONV@1'], obtained: [asList.hash, asList.input.request.dbhClassConvention] });
  });
  it('IE32 composition canonique', () => {
    const r = run(HAND);
    const c = run(HAND, { confirmed: [['A', 'quercus_petraea'], ['B', 'fagus_sylvatica']] });
    check({ id: 'IE32', title: 'Sans interprétation confirmée : composition NOT_COMPUTABLE ; avec A, B confirmés : part quercus 0,8333 (rapport)', input: 'HAND', expected: ['NO_CONFIRMED_SPECIES_INTERPRETATION', 40 / 48], obtained: [find(r, 'X', 'share_n', 'SP:null', 'RATIO@1').reason, find(c, 'X', 'share_n', 'SP:quercus_petraea', 'RATIO@1').value], compare: close });
  });
  it('IE32b morts sur pied laissés à part', () => {
    const sh = (r: readonly ResultRow[], code: string | null) => r.find((x) => x.scope.kind === 'stratum' && x.metric === 'share_n' && x.estimator === 'RATIO@1' && x.quantity.kind === 'species' && x.quantity.speciesCode === code);
    const a = run(HAND, { confirmed: [['A', 'quercus_petraea'], ['B', 'fagus_sylvatica']], dead: ['B'] });
    const b = run(HAND, { confirmed: [['A', 'quercus_petraea']], dead: ['B'] });
    const c = run(HAND, { dead: ['B'] });
    check({ id: 'IE32b', title: 'B confirmé mort sur pied : jamais attribué à une essence (même confirmée), part de quercus = 40/48 sur toutes les tiges (aucune renormalisation), B listé à part',
      input: 'HAND, B mort', expected: [40 / 48, undefined, ['B'], 40 / 48, 'NO_CONFIRMED_SPECIES_INTERPRETATION', ['A']],
      obtained: [sh(a, 'quercus_petraea')?.value, sh(a, 'fagus_sylvatica'), (sh(a, 'quercus_petraea')?.provenance as { deadStandingLabelsApart?: string[] }).deadStandingLabelsApart, sh(b, 'quercus_petraea')?.value,
        sh(c, null)?.reason, (sh(c, null)?.provenance as { labelsWithoutConfirmedSpecies: string[] }).labelsWithoutConfirmedSpecies], compare: { kind: 'close', relTol: 1e-12 } });
  });
  it('IE33 estimateur non implémenté', () => {
    const raw = synth(HAND);
    const raw2 = { ...raw, estimators: raw.estimators.map((e) => (e.code === 'RATIO' ? { ...e, definition: { ...e.definition, finitePopulationCorrection: { applied: true } } } : e)) };
    const r = computeInventory(buildCalculationInput(raw2, REQ).input);
    check({ id: 'IE33', title: 'Estimateur avec correction de population finie : ESTIMATOR_OPTION_NOT_IMPLEMENTED (validation partagée)', input: 'fpc applied', expected: 'ESTIMATOR_OPTION_NOT_IMPLEMENTED', obtained: find(r, 'X', 'n_ha', 'total', 'RATIO@1').reason });
    let refused = false;
    try { buildCalculationInput(raw, { ...REQ, estimators: [] }); } catch { refused = true; }
    const raw3 = { ...raw, estimators: raw.estimators.map((e) => (e.code === 'RATIO' ? { ...e, definition: { ...e.definition, kind: 'mean_per_plot' } } : e)) };
    const r3 = computeInventory(buildCalculationInput(raw3, REQ).input);
    check({ id: 'IE34', title: 'Non-régression : rapport déguisé en mean_per_plot (pondération par surface) refusé, ESTIMATOR_OPTION_INCONSISTENT', input: { kind: 'mean_per_plot', weighting: 'plot_area', nEstimator: 'ratio_estimator' }, expected: ['NOT_COMPUTABLE', 'ESTIMATOR_OPTION_INCONSISTENT', 'COMPUTED'], obtained: [find(r3, 'X', 'n_ha', 'total', 'RATIO@1').status, find(r3, 'X', 'n_ha', 'total', 'RATIO@1').reason, find(r3, 'X', 'n_ha', 'total', 'MEAN@1').status] });
    const raw4 = { ...raw, estimators: raw.estimators.map((e) => (e.code === 'RATIO' ? { ...e, definition: { ...e.definition, kind: 'census' } } : e)) };
    check({ id: 'IE35', title: 'Type incompatible avec la méthode de placettes : ESTIMATOR_METHOD_MISMATCH', input: { kind: 'census' }, expected: 'ESTIMATOR_METHOD_MISMATCH', obtained: find(computeInventory(buildCalculationInput(raw4, REQ).input), 'X', 'n_ha', 'total', 'RATIO@1').reason });
    check({ id: 'IE33b', title: 'Aucun estimateur demandé : refus (aucun estimateur implicite)', input: [], expected: true, obtained: refused });
  });
});

describe('4C — empreinte des entrées', () => {
  const h = (plots: SynthPlot[], o = {}, req = REQ) => buildCalculationInput(synth(plots, o), req).hash;
  const base = h(HAND);
  it('IE40 invariance', () => {
    const variants = [h(HAND, { idp: 'autre-uuid' }), h(HAND, { author: 'user-2', date: '2027-01-01T00:00:00Z', note: 'autre justification' }), h(HAND, { reverse: true }), h([...HAND].reverse())];
    check({ id: 'IE40', title: 'Mêmes données métier, UUID, auteurs, dates, notes et ordres différents : même empreinte', input: ['uuid', 'auteur/date/note', 'ordre interne', 'ordre des placettes'], expected: [base, base, base, base], obtained: variants });
  });
  it('IE41 sensibilité', () => {
    const mod = (i: number, f: (p: SynthPlot) => SynthPlot) => HAND.map((p, j) => (j === i ? f(p) : p));
    const variants: Record<string, string> = {
      effectif: h(mod(0, (p) => ({ ...p, tallies: [['A', '10', 4], ['A', '15', 2], ['B', '10', 1]] }))),
      surface: h(mod(2, (p) => ({ ...p, area: '0.06' }))),
      classe: h(mod(0, (p) => ({ ...p, tallies: [['A', '20', 3], ['A', '15', 2], ['B', '10', 1]] }))),
      colonne_imprimee: h(mod(1, (p) => ({ ...p, printed: ['A'] }))),
      strate: h(mod(1, (p) => ({ ...p, stratum: 'W' }))),
      decision_cellules_vides: h(HAND, { emptyCell: 'not_recorded' }),
      exclusion: h(HAND, { exclude: ['P3'] }),
      interpretation: h(HAND, { confirmed: [['A', 'quercus_petraea']] }),
      mort_sur_pied: h(HAND, { dead: ['B'] }),
      regle_total: h(HAND, { totalRule: false }),
      protocole_pente: h(HAND, { slopeCorrection: 'horizontal_distances_measured' }),
      protocole_pente_ovale: h(HAND, { slopeCorrection: 'along_ground_radius_lengthened_by_slope_pct_along_slope_only' }),
      politique: h(HAND, {}, { ...REQ, coveragePolicy: 'usable_plots_only' }),
      estimateurs: h(HAND, {}, { ...REQ, estimators: [{ code: 'RATIO', version: 1 }] }),
      convention: h(HAND, { convention: true }, { ...REQ, dbhClassConvention: { code: 'CONV', version: 1 } }),
      conventions_deux_grilles: h(HAND, { convention: true, extraConventions: ['CONV5'] }, { ...REQ, dbhClassConvention: [{ code: 'CONV', version: 1 }, { code: 'CONV5', version: 1 }] }),
    };
    const raw = synth(HAND);
    variants['definition_estimateur'] = buildCalculationInput({ ...raw, estimators: raw.estimators.map((e) => (e.code === 'MEAN' ? { ...e, definition: { ...e.definition, standardError: 'none' } } : e)) }, REQ).hash;
    const same = Object.entries(variants).filter(([, x]) => x === base).map(([k]) => k);
    const distinct = new Set([base, ...Object.values(variants)]).size;
    check({ id: 'IE41', title: 'Toute modification mathématiquement pertinente change l’empreinte (17 variantes, toutes distinctes)', input: Object.keys(variants), expected: { identicalToBase: [], distinct: Object.keys(variants).length + 1 }, obtained: { identicalToBase: same, distinct } });
  });
  it('IE42 version du moteur dans l’empreinte', () => {
    const b = buildCalculationInput(synth(HAND), REQ);
    const changed = sha256Hex(canonicalJson({ ...b.input, engine: { ...b.input.engine, version: '4c.999' } }));
    check({ id: 'IE42', title: 'Changer la version du moteur change l’empreinte ; empreinte = SHA-256 de la forme canonique', input: b.input.engine, expected: [true, b.hash], obtained: [changed !== b.hash, sha256Hex(b.canonical)] });
  });
  it('IE43 provenance hors empreinte', () => {
    const b = buildCalculationInput(synth(HAND), REQ);
    check({ id: 'IE43', title: 'La forme canonique ne contient ni UUID ni auteur ni date ; la provenance les conserve', input: 'HAND', expected: [false, false, 'id-rev-P1'], obtained: [b.canonical.includes('id-'), b.canonical.includes('user-1') || b.canonical.includes('2026-10-03'), b.provenance.plots['P1']!.revisionId] });
  });
  it('IE45 empreinte figée du cas de référence', () => {
    const b = buildCalculationInput(synth(HAND), REQ);
    // Moteurs 4c.3 (lot 4C-D3), 4c.4 (lot 4C-D5, une convention par grille), 4c.5 (lot 4C-D6, morts sur pied à part), 4c.6 (lot 4C-D7, placette ovale), 2026-12-10 : seule la version change dans la forme canonique ; remise à 4c.2, l'entrée
    // redonne exactement l'empreinte figée historique (structure de l'entrée inchangée).
    const as42 = canonicalJson({ ...b.input, engine: { ...b.input.engine, version: '4c.2' } });
    check({ id: 'IE45', title: 'Rétrocompatibilité : empreinte d’entrée du cas synthétique de référence figée (moteur 4c.2, avant et après extraction de @foret/canonical ; même entrée sous 4c.5 : seule la version diffère)', input: 'HAND',
      expected: ['4c.6', 'f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b', 2230, 2230], obtained: [b.input.engine.version, sha256Hex(as42), as42.length, b.canonical.length] });
  });
  it('IE44 déterminisme', () => {
    const a = JSON.stringify(run(HAND));
    const b = JSON.stringify(computeInventory(buildCalculationInput(synth([...HAND].reverse(), { reverse: true, idp: 'z' }), REQ).input));
    check({ id: 'IE44', title: 'Même contenu, ordres et identifiants différents : résultats identiques au bit près', input: 'HAND', expected: a, obtained: b });
  });
});
