import { describe, it, check } from '@foret/testing';
import { canonicalUnit, convertMeasure, convertValue, getUnit, METRICS, QUANTITY_KINDS, slopePercentToRadians, UNITS, unitsOfKind } from '@foret/units';

const conv = (v: number, a: string, b: string) => {
  const r = convertValue(v, a, b);
  return r.ok ? r.value : r.code;
};

describe('units — conversions', () => {
  it('U01 cm → m', () => check({ id: 'U01', title: '150 cm en m', input: { value: 150, from: 'cm', to: 'm' }, expected: 1.5, obtained: conv(150, 'cm', 'm'), compare: { kind: 'close' } }));
  it('U02 m² → ha', () => check({ id: 'U02', title: '10 000 m² en ha', input: { value: 10000, from: 'm2', to: 'ha' }, expected: 1, obtained: conv(10000, 'm2', 'ha'), compare: { kind: 'close' } }));
  it('U03 ha → m²', () => check({ id: 'U03', title: '0,05 ha en m²', input: { value: 0.05, from: 'ha', to: 'm2' }, expected: 500, obtained: conv(0.05, 'ha', 'm2'), compare: { kind: 'close' } }));
  it('U04 % → rapport', () => check({ id: 'U04', title: '25 % en rapport', input: { value: 25, from: 'pct', to: 'ratio' }, expected: 0.25, obtained: conv(25, 'pct', 'ratio'), compare: { kind: 'close' } }));
  it('U05 tiges/m² → tiges/ha', () => check({ id: 'U05', title: '0,02 tige/m² en tiges/ha', input: { value: 0.02, from: 'stems_m2', to: 'stems_ha' }, expected: 200, obtained: conv(0.02, 'stems_m2', 'stems_ha'), compare: { kind: 'close' } }));
  it('U06 rad → deg', () => check({ id: 'U06', title: 'π rad en degrés', input: { value: Math.PI, from: 'rad', to: 'deg' }, expected: 180, obtained: conv(Math.PI, 'rad', 'deg'), compare: { kind: 'close' } }));
  it('U07 aller-retour sur toutes les paires de même nature', () => {
    const values = [0.1, 7.5, 123.456, 1e6];
    let worst = 0;
    let pairs = 0;
    for (const a of UNITS) for (const b of unitsOfKind(a.kind)) for (const v of values) {
      const there = convertValue(v, a.code, b.code);
      if (!there.ok) throw new Error(there.message);
      const back = convertValue(there.value, b.code, a.code);
      if (!back.ok) throw new Error(back.message);
      worst = Math.max(worst, Math.abs(back.value - v) / v);
      pairs += 1;
    }
    check({ id: 'U07', title: 'Aller-retour : erreur relative maximale < 1e-12', input: { values, conversions: pairs }, expected: true, obtained: worst < 1e-12 });
  });
  it('U16 pente 100 % → π/4 rad', () => check({ id: 'U16', title: 'Pente 100 % en radians (atan)', input: { slopePct: 100 }, expected: Math.PI / 4, obtained: slopePercentToRadians(100), compare: { kind: 'close' } }));
});

describe('units — refus des dimensions incompatibles', () => {
  it('U08 cm → m²', () => check({ id: 'U08', title: 'Longueur vers surface refusée', input: { value: 1, from: 'cm', to: 'm2' }, expected: 'INCOMPATIBLE_DIMENSIONS', obtained: conv(1, 'cm', 'm2') }));
  it('U09 m²/ha → %', () => check({ id: 'U09', title: 'Surface terrière vers pourcentage refusée (sans dimension SI mais nature différente)', input: { value: 25, from: 'm2_ha', to: 'pct' }, expected: 'INCOMPATIBLE_DIMENSIONS', obtained: conv(25, 'm2_ha', 'pct') }));
  it('U10 tiges/ha → m²/ha', () => check({ id: 'U10', title: 'Densité vers surface terrière refusée', input: { value: 500, from: 'stems_ha', to: 'm2_ha' }, expected: 'INCOMPATIBLE_DIMENSIONS', obtained: conv(500, 'stems_ha', 'm2_ha') }));
  it('U10b pente % → degrés', () => check({ id: 'U10b', title: 'Pente vers angle refusée comme conversion d’unité', input: { value: 100, from: 'slope_pct', to: 'deg' }, expected: 'INCOMPATIBLE_DIMENSIONS', obtained: conv(100, 'slope_pct', 'deg') }));
  it('U11 unité inconnue', () => check({ id: 'U11', title: 'Unité inconnue', input: { value: 1, from: 'inch', to: 'cm' }, expected: 'UNKNOWN_UNIT', obtained: conv(1, 'inch', 'cm') }));
  it('U12 valeur non finie', () => check({ id: 'U12', title: 'NaN refusé', input: { value: 'NaN', from: 'cm', to: 'm' }, expected: 'NOT_A_FINITE_NUMBER', obtained: conv(Number.NaN, 'cm', 'm') }));
});

describe('units — mesures et catalogue', () => {
  it('U13 conversion d’une mesure', () => {
    const input = { value: 150, unit: 'cm', provenance: 'measured' as const, uncertainty: { kind: 'standard_error' as const, value: 2 } };
    const r = convertMeasure(input, 'm');
    check({
      id: 'U13',
      title: 'Provenance conservée, incertitude convertie',
      input,
      expected: { value: 1.5, unit: 'm', provenance: 'measured', uncertainty: 0.02 },
      obtained: r.ok ? { value: r.measure.value, unit: r.measure.unit, provenance: r.measure.provenance, uncertainty: r.measure.uncertainty?.value } : r.code,
      compare: { kind: 'close', relTol: 1e-12 },
    });
  });
  it('U14 une unité canonique par nature', () => {
    const counts = Object.fromEntries(QUANTITY_KINDS.map((k) => [k, UNITS.filter((u) => u.kind === k && u.canonical).length]));
    check({ id: 'U14', title: 'Exactement une unité canonique par nature', input: QUANTITY_KINDS, expected: Object.fromEntries(QUANTITY_KINDS.map((k) => [k, 1])), obtained: counts });
    canonicalUnit('length');
  });
  it('U15 métriques cohérentes avec le catalogue', () => {
    const bad = METRICS.filter((m) => getUnit(m.canonicalUnit)?.kind !== m.kind).map((m) => m.code);
    check({ id: 'U15', title: 'Unité canonique de chaque métrique existante et de même nature', input: METRICS.map((m) => m.code), expected: [], obtained: bad });
  });
});
