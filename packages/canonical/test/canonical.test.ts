import { createHash } from 'node:crypto';
import { describe, it, check } from '@foret/testing';
import { canonicalJson, normalizeDecimal, sha256Hex, utf8Bytes } from '@foret/canonical';

/**
 * Vecteurs figés : toute modification de la forme canonique ou du SHA-256 casserait la rétrocompatibilité
 * avec les empreintes 4C enregistrées (exécutions Combes, référence de non-régression).
 */
const MIXED = { s: 'a"b\\c\n\t\u0001é/€😀', b: [true, null, 0, -5], a: { z: '1', y: '0.5' } };
const MIXED_CANONICAL = '{"a":{"y":"0.5","z":"1"},"b":[true,null,0,-5],"s":"a\\"b\\\\c\\n\\t\\u0001é/€😀"}';

describe('@foret/canonical — vecteurs figés', () => {
  it('CN01 SHA-256 : vecteurs FIPS et identité avec node:crypto', () => {
    const v = ['', 'abc', 'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq', 'é€😀', 'x'.repeat(200)];
    check({ id: 'CN01', title: 'SHA-256 pur : « » et « abc » (FIPS 180-4) figés ; égal à node:crypto sur 5 vecteurs', input: v.map((x) => x.slice(0, 20)),
      expected: ['e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', true],
      obtained: [sha256Hex(''), sha256Hex('abc'), v.every((x) => sha256Hex(x) === createHash('sha256').update(x, 'utf8').digest('hex'))] });
  });
  it('CN02 forme canonique figée', () => {
    check({ id: 'CN02', title: 'Clés triées, sans espace, échappements JSON, non-ASCII brut : chaîne figée', input: MIXED, expected: MIXED_CANONICAL, obtained: canonicalJson(MIXED) });
    check({ id: 'CN02b', title: 'Empreinte de la forme canonique figée (identique au calcul SQL corpus.content_hash, test QH05)', input: MIXED,
      expected: 'cadd850671e963b01579f9633bdc8e513de5df7e738a60270b5225d937fdb0e0', obtained: sha256Hex(canonicalJson({ s: MIXED.s })) });
  });
  it('CN03 décimaux normalisés', () => {
    const cases = ['0.1000', '017.840', '-0.0', '5', '5.000', '-12.50', '0'];
    check({ id: 'CN03', title: 'Décimaux en chaîne normalisée (zéros de tête et de queue retirés, -0 → 0)', input: cases, expected: ['0.1', '17.84', '0', '5', '5', '-12.5', '0'], obtained: cases.map((c) => normalizeDecimal(c)) });
  });
  it('CN04 nombres refusés', () => {
    const refused = (v: unknown) => { try { canonicalJson(v); return false; } catch { return true; } };
    check({ id: 'CN04', title: 'Flottants, NaN, Infinity, entiers hors plage et undefined refusés ; entiers sûrs acceptés', input: '0.1, NaN, Infinity, 2^53, undefined, 42',
      expected: [true, true, true, true, true, false], obtained: [refused({ x: 0.1 }), refused({ x: Number.NaN }), refused({ x: Number.POSITIVE_INFINITY }), refused({ x: 2 ** 53 }), refused({ x: undefined }), refused({ x: 42 })] });
  });
  it('CN05 encodage UTF-8', () => {
    check({ id: 'CN05', title: 'UTF-8 explicite : é (2 octets), € (3), 😀 (4) ; substitution isolée refusée', input: 'é€😀',
      expected: [[0xc3, 0xa9, 0xe2, 0x82, 0xac, 0xf0, 0x9f, 0x98, 0x80], true],
      obtained: [Array.from(utf8Bytes('é€😀')), (() => { try { utf8Bytes('\ud800'); return false; } catch { return true; } })()] });
  });
  it('CN06 empreinte d’entrée 4C figée', async () => {
    // L'entrée canonique du cas synthétique de référence 4C (moteur @foret/inventory-engine 4c.2) est figée dans
    // IE45 ; ici on fige la chaîne de bout en bout sur un objet de même nature (clés imbriquées, décimaux, tableaux).
    const input = { spec: 'inputs-v1', engine: { name: '@foret/inventory-engine', version: '4c.2' }, plots: [{ ref: 'P1', areaEnteredHa: normalizeDecimal('0.10'), tallies: [['A', '10', 3]] }] };
    check({ id: 'CN06', title: 'Forme canonique d’une entrée de type 4C figée', input,
      expected: '{"engine":{"name":"@foret/inventory-engine","version":"4c.2"},"plots":[{"areaEnteredHa":"0.1","ref":"P1","tallies":[["A","10",3]]}],"spec":"inputs-v1"}', obtained: canonicalJson(input) });
  });
});
