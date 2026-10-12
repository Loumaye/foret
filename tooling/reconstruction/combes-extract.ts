/**
 * Extraction des données foncières NON SPATIALES du PSG du Domaine des Combes.
 *
 * Entrée : data/combes/pages/pNN.txt (pdftotext -layout, une page par fichier) du PDF fourni.
 * Sorties (data/combes/out/) : CSV prêts au chargement, provenance champ par champ, constats,
 * contrôles de cohérence. Aucune donnée personnelle du propriétaire n'est extraite.
 *
 * Règles :
 *  - chaque valeur porte sa page, sa localisation et l'extrait exact du document ;
 *  - rien n'est inventé : INSEE et préfixe cadastral absents restent absents ;
 *  - les relations non écrites dans le PSG ne sont pas créées, même quand l'arithmétique les suggère
 *    (elles sont listées comme hypothèses refusées) ;
 *  - aucune géométrie : statut « absent » partout.
 */
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = process.argv[2] ?? join(import.meta.dirname, '../../data/combes');
const out = join(dir, 'out');
mkdirSync(out, { recursive: true });
const page = (n: number): string => readFileSync(join(dir, 'pages', `p${String(n).padStart(2, '0')}.txt`), 'utf8');
const norm = (s: string): string => s.replace(/\s+/g, ' ').trim();
const num = (s: string): number => Number(s.replace(',', '.'));
const r4 = (x: number): number => Math.round(x * 1e4) / 1e4;

interface Prov { entity: string; field: string; value: string; page: number; locator: string; excerpt: string; method: 'pdf_text_extraction' | 'visual_reading' | 'manual_transcription' | 'deduction' }
interface Finding { kind: string; code: string; message: string; details: Record<string, unknown>; pages: number[] }
const prov: Prov[] = [];
const findings: Finding[] = [];
const fail = (msg: string): never => {
  throw new Error(`Extraction interrompue : ${msg}`);
};
const find = (p: number, re: RegExp): { m: RegExpExecArray; line: string } => {
  for (const line of page(p).split('\n')) {
    const m = re.exec(line);
    if (m !== null) return { m, line: norm(line) };
  }
  return fail(`motif ${re} introuvable page ${p}`);
};

// ---------------------------------------------------------------------------
// Propriété (p.1, p.3, p.10)
// ---------------------------------------------------------------------------
const name = find(1, /^\s*(Domaine des Combes)\s*$/);
const dept = find(1, /Département\s*:\s*(.+?)\s*\((\d{2})\)/);
const total = find(1, /Surface totale\s*:\s*([\d,]+)\s*hectares/);
const wooded = find(3, /surface boisée de (\d+) ha (\d+) a (\d+) ca/);
const period = find(10, /1er janvier (\d{4}) au 31 décembre (\d{4})/);
const right = find(3, /appartient en (pleine propriété)/);
const fiscal = find(3, /(Il n’y a pas d’engagement fiscal en cours\.)/);
const owner = find(3, /Madame (ANONYMISE)/);
const woodedHa = num(wooded.m[1] ?? '') + num(wooded.m[2] ?? '') / 100 + num(wooded.m[3] ?? '') / 10000;
const property = {
  name: name.m[1] ?? fail('nom'),
  department_code: dept.m[2] ?? fail('département'),
  psg_start: `${period.m[1]}-01-01`,
  psg_end: `${period.m[2]}-12-31`,
  area_psg_declared_ha: num(total.m[1] ?? ''),
  area_wooded_declared_ha: r4(woodedHa),
  ownership_right: 'full',
};
prov.push(
  { entity: 'property', field: 'name', value: property.name, page: 1, locator: 'Page de garde, titre', excerpt: name.line, method: 'pdf_text_extraction' },
  { entity: 'property', field: 'department_code', value: property.department_code, page: 1, locator: 'Page de garde, « Département »', excerpt: dept.line, method: 'pdf_text_extraction' },
  { entity: 'property', field: 'area_psg_declared_ha', value: String(property.area_psg_declared_ha), page: 1, locator: 'Page de garde, « Surface totale »', excerpt: total.line, method: 'pdf_text_extraction' },
  { entity: 'property', field: 'area_wooded_declared_ha', value: String(property.area_wooded_declared_ha), page: 3, locator: '§ I.1.b Situation administrative et surface', excerpt: wooded.line, method: 'pdf_text_extraction' },
  { entity: 'property', field: 'psg_start', value: property.psg_start, page: 10, locator: '§ II.1 Durée d’application', excerpt: period.line, method: 'pdf_text_extraction' },
  { entity: 'property', field: 'psg_end', value: property.psg_end, page: 10, locator: '§ II.1 Durée d’application (31 décembre inclus)', excerpt: period.line, method: 'pdf_text_extraction' },
  { entity: 'property_owner', field: 'ownership_right', value: 'full', page: 3, locator: '§ I.1.a Propriétaire', excerpt: right.line.replace(/Madame \S+/, 'Madame [identité non reprise]'), method: 'pdf_text_extraction' },
);
findings.push(
  { kind: 'extracted', code: 'NO_FISCAL_COMMITMENT', message: 'Aucun engagement fiscal en cours (aucun enregistrement créé).', details: { excerpt: fiscal.line }, pages: [3] },
  { kind: 'missing', code: 'OWNER_IDENTITY_NOT_STORED', message: 'Identité du propriétaire anonymisée dans la source et non reprise (owner_private non chiffré) : seul un propriétaire « non identifié » en pleine propriété est créé.', details: { source_value: owner.m[1] }, pages: [1, 3] },
  { kind: 'missing', code: 'PROPERTY_CADASTRAL_TOTAL_NOT_STATED', message: 'La surface cadastrale totale de la propriété n’est pas indiquée ; seule la somme des surfaces du tableau peut être calculée (non enregistrée comme déclarée).', details: {}, pages: [3] },
);

// ---------------------------------------------------------------------------
// Parcelles cadastrales (p.3)
// ---------------------------------------------------------------------------
interface Cad { commune: string; lieu: string; section: string; number: string; cadHa: number; cadRaw: string; woodHa: number; woodRaw: string; nature: string; line: string }
const cadRe = /^\s*(Sainte-Hélène|Châtel-Moron)\s{2,}(.+?)\s{2,}([A-Z]{1,2})\s{2,}(\d{1,4})\s{2,}([\d,]+)\s{2,}([\d,]+)\s{2,}(.+?)\s*$/;
const cads: Cad[] = [];
for (const line of page(3).split('\n')) {
  const m = cadRe.exec(line);
  if (m === null) continue;
  cads.push({ commune: m[1] ?? '', lieu: m[2] ?? '', section: m[3] ?? '', number: m[4] ?? '', cadHa: num(m[5] ?? ''), cadRaw: m[5] ?? '', woodHa: num(m[6] ?? ''), woodRaw: m[6] ?? '', nature: m[7] ?? '', line: norm(line) });
}
const announced = find(3, /répartie en (\d+) parcelles cadastrales/);
if (cads.length !== Number(announced.m[1])) fail(`${cads.length} lignes lues, ${announced.m[1]} annoncées`);
const cadKey = (c: { commune: string; section: string; number: string }) => `cp:${c.commune}|${c.section}|${c.number}`;
const lowPrecision: string[] = [];
for (const c of cads) {
  const m2 = c.cadHa * 10000;
  if (Math.abs(m2 - Math.round(m2)) > 1e-6) fail(`surface non entière en m² : ${c.line}`);
  if ((c.cadRaw.split(',')[1] ?? '').length < 4) lowPrecision.push(`${c.section} ${c.number} (${c.cadRaw})`);
  const k = cadKey(c);
  const loc = `Tableau § I.1.b, ligne ${c.section} ${c.number}`;
  for (const [field, value] of [
    ['commune_name', c.commune], ['section', c.section], ['number', c.number], ['lieu_dit', c.lieu],
    ['area_cadastral_m2', String(Math.round(m2))], ['area_wooded_declared_ha', String(c.woodHa)], ['cadastral_nature', c.nature],
  ] as const) prov.push({ entity: k, field, value, page: 3, locator: loc, excerpt: c.line, method: 'pdf_text_extraction' });
}
findings.push(
  { kind: 'extracted', code: 'CADASTRAL_PARCELS', message: `${cads.length} parcelles cadastrales (2 communes), conformes au nombre annoncé.`, details: { count: cads.length }, pages: [3] },
  { kind: 'missing', code: 'INSEE_CODE_MISSING', message: 'Aucun code INSEE dans le PSG (communes nommées seulement) : non renseigné ; à compléter depuis le Code officiel géographique à la date du dossier.', details: { communes: [...new Set(cads.map((c) => c.commune))] }, pages: [1, 3, 5] },
  { kind: 'missing', code: 'CADASTRAL_PREFIX_MISSING', message: 'Préfixe cadastral non indiqué : laissé vide (aucun « 000 » par défaut).', details: {}, pages: [3] },
  { kind: 'ambiguity', code: 'CADASTRAL_AREA_PRECISION', message: `Surfaces cadastrales données avec moins de 4 décimales pour ${lowPrecision.length} parcelles : enregistrées telles quelles (précision ≥ 10 m²).`, details: { parcels: lowPrecision }, pages: [3] },
);
const partial = cads.filter((c) => c.woodHa < c.cadHa).map((c) => ({ ref: `${c.section} ${c.number}`, cadastral_ha: c.cadHa, wooded_ha: c.woodHa }));
findings.push({ kind: 'extracted', code: 'PARTIALLY_WOODED_CADASTRAL_PARCELS', message: `${partial.length} parcelles cadastrales ne sont que partiellement boisées (surface boisée < surface cadastrale).`, details: { parcels: partial }, pages: [3] });

// ---------------------------------------------------------------------------
// Parcelles forestières et liens cadastre (p.5)
// ---------------------------------------------------------------------------
interface Fp { code: string; refs: string; section: string; numbers: string[]; ha: number; raw: string; line: string }
const fpRe = /^\s*(\d{1,2}[A-C]?)\s{2,}(O([A-Z]))\s+([\d ,et]+?)\s{2,}([\d,]+)\s*$/;
const fps: Fp[] = [];
for (const line of page(5).split('\n')) {
  const m = fpRe.exec(line);
  if (m === null) continue;
  const numbers = (m[4] ?? '').split(/,|\bet\b/).map((s) => s.trim()).filter((s) => s.length > 0);
  fps.push({ code: m[1] ?? '', refs: `${m[2]} ${(m[4] ?? '').trim()}`, section: m[3] ?? '', numbers, ha: num(m[5] ?? ''), raw: m[5] ?? '', line: norm(line) });
}
const announcedFp = find(5, /Au total, (\d+) parcelles forestières/);
if (fps.length !== Number(announcedFp.m[1])) fail(`${fps.length} parcelles forestières lues, ${announcedFp.m[1]} annoncées`);
const fpTotal = find(5, /^\s*Total\s+([\d,]+)\s*$/);
const fpCommune = (code: string): string => (code === '10B' || code === '10C' ? 'Châtel-Moron' : 'Sainte-Hélène');
const communeSentence = find(5, /(à l'exception des parcelles 10B et 10C situées sur la commune de)/);
const fpLinks: { fp: string; cad: Cad }[] = [];
for (const f of fps) {
  prov.push(
    { entity: `fp:${f.code}`, field: 'code', value: f.code, page: 5, locator: `Tableau § I.3.c, ligne ${f.code}`, excerpt: f.line, method: 'pdf_text_extraction' },
    { entity: `fp:${f.code}`, field: 'area_declared_ha', value: String(f.ha), page: 5, locator: `Tableau § I.3.c, ligne ${f.code}`, excerpt: f.line, method: 'pdf_text_extraction' },
  );
  for (const n of f.numbers) {
    const cad = cads.find((c) => c.section === f.section && c.number === n && c.commune === fpCommune(f.code)) ?? fail(`référence ${f.refs} de la parcelle ${f.code} absente du tableau cadastral`);
    fpLinks.push({ fp: f.code, cad });
    prov.push({ entity: `fpcl:${f.code}|${cadKey(cad)}`, field: 'link', value: `${f.code} ↔ ${cad.section} ${cad.number}`, page: 5, locator: `Tableau § I.3.c, ligne ${f.code} (commune : ${communeSentence.line})`, excerpt: f.line, method: 'pdf_text_extraction' });
  }
}
findings.push(
  { kind: 'extracted', code: 'FOREST_PARCELS', message: `${fps.length} parcelles forestières et ${fpLinks.length} liens parcelle forestière ↔ parcelle cadastrale.`, details: { forest_parcels: fps.length, links: fpLinks.length }, pages: [5] },
  { kind: 'ambiguity', code: 'SECTION_NOTATION', message: 'Le tableau p.5 note les sections « OH », « OA », « OC » ; le tableau cadastral p.3 note « H », « A », « C ». Lu comme la même section (0 initial de cadrage) : toutes les références trouvent leur parcelle p.3. À confirmer sur la matrice cadastrale.', details: { examples: fps.slice(0, 3).map((f) => f.refs) }, pages: [3, 5] },
);

// ---------------------------------------------------------------------------
// Types de peuplements et matrice parcelles × types (p.8–9)
// Valeurs lues visuellement sur le tableau p.8, recoupées ci-dessous avec le texte extrait.
// ---------------------------------------------------------------------------
const MATRIX: Record<string, readonly (readonly [number, number])[]> = {
  '1': [[3, 2.02], [11, 1.15]],
  '2': [[3, 1.73], [7, 0.54], [12, 0.24]],
  '3': [[5, 0.95], [6, 2.27]],
  '4': [[4, 1.96]],
  '5': [[8, 0.34], [9, 1.34]],
  '6': [[8, 0.26], [10, 0.95], [13, 1.13]],
  '7': [[1, 0.57], [2, 1.23], [3, 2.48]],
  '8': [[7, 1.08], [8, 0.66], [11, 0.39], [12, 0.72]],
  '9': [[3, 0.1], [11, 0.94], [12, 0.55], [13, 0.9]],
  '10A': [[13, 0.1]],
  '10B': [[13, 0.66]],
  '10C': [[13, 0.55]],
};
const ROW_TOTALS: Record<string, number> = {};
const matrixRowRe = /^\s*[A-Za-z]?\s+(\d{1,2}[A-C]?)\s+((?:\d+,\d+\s*)+)$/;
for (const line of page(8).split('\n')) {
  const m = matrixRowRe.exec(line);
  if (m === null) continue;
  const values = (m[2] ?? '').trim().split(/\s+/).map(num);
  const code = m[1] ?? '';
  const typed = MATRIX[code];
  if (typed === undefined) continue;
  const expectValues = [...typed.map(([, v]) => v)];
  const rowTotal = values.at(-1);
  if (rowTotal === undefined || JSON.stringify(values.slice(0, -1)) !== JSON.stringify(expectValues)) {
    fail(`ligne ${code} de la matrice : lecture visuelle ${JSON.stringify(expectValues)} ≠ texte ${JSON.stringify(values)}`);
  }
  ROW_TOTALS[code] = rowTotal ?? fail('total de ligne');
}
if (Object.keys(ROW_TOTALS).length !== 12) fail(`matrice : ${Object.keys(ROW_TOTALS).length} lignes recoupées sur 12`);
const types = new Map<number, { label: string; ha: number; page: number; line: string }>();
for (const p of [8, 9]) {
  for (const line of page(p).split('\n')) {
    const m = /Type\s+(\d+)\s*:\s*(.+?)\s*\(([\d,]+) ha\)/.exec(line);
    if (m !== null && !types.has(Number(m[1]))) types.set(Number(m[1]), { label: (m[2] ?? '').trim(), ha: num(m[3] ?? ''), page: p, line: norm(line) });
  }
}
if (types.size !== 13) fail(`${types.size} types de peuplement lus sur 13`);
const typeTotalsLine = find(8, /^\s*Total\s+((?:\d+,\d+\s+)+\d+,\d+)\s*$/);
const typeTotals = (typeTotalsLine.m[1] ?? '').trim().split(/\s+/).map(num);

interface Mu { fp: string; code: string; type: number; label: string; ha: number }
const mus: Mu[] = [];
for (const [fp, cells] of Object.entries(MATRIX)) {
  for (const [t, ha] of cells) {
    const ty = types.get(t) ?? fail(`type ${t}`);
    const code = `${fp}-T${t}`;
    mus.push({ fp, code, type: t, label: ty.label, ha });
    const loc = `Tableau parcelles × types § I.4.b, ligne parcelle ${fp}, colonne type ${t}`;
    prov.push(
      { entity: `mu:${fp}/${code}`, field: 'area_declared_ha', value: String(ha), page: 8, locator: loc, excerpt: ha.toFixed(2).replace('.', ','), method: 'visual_reading' },
      { entity: `mu:${fp}/${code}`, field: 'stand_type_label', value: ty.label, page: ty.page, locator: `Description du type ${t}`, excerpt: ty.line, method: 'pdf_text_extraction' },
    );
  }
}
findings.push(
  { kind: 'extracted', code: 'STAND_UNITS', message: `${mus.length} unités de gestion créées, une par case non vide du tableau parcelles × types (13 types de peuplement).`, details: { units: mus.length, types: 13 }, pages: [8] },
  { kind: 'ambiguity', code: 'TYPE_5_AREA_MAP', message: 'Type 5 : 0,95 ha dans le tableau et les descriptions, 0,96 ha dans la légende de la carte annexe 1.', details: { table_ha: 0.95, map_legend_ha: 0.96 }, pages: [8, 20] },
  { kind: 'ambiguity', code: 'TYPE_9_TWO_ZONES', message: 'Type 9 (parcelle 5) décrit en deux zones (haut et bas de pente) aux potentiels différents, non distinguées par des surfaces : une seule UG créée.', details: { unit: '5-T9' }, pages: [9, 15] },
  { kind: 'ambiguity', code: 'TYPE_13_ENTITIES', message: 'Type 13 (friche) décrit comme « deux entités » (parcelle 9 production, parcelle 6 libre évolution) mais présent dans 5 parcelles (6, 9, 10A, 10B, 10C).', details: {}, pages: [9, 16] },
  { kind: 'ambiguity', code: 'TYPE_11_TREATMENT_SPLIT', message: 'Type 11 (taillis) : deux sylvicultures annoncées, seule la coupe rase en parcelle 9 est localisée.', details: {}, pages: [16] },
);

// ---------------------------------------------------------------------------
// Liens UG ↔ parcelles cadastrales : uniquement lorsqu'ils découlent sans hypothèse
// des relations écrites (parcelle forestière à une seule UG, ou à une seule parcelle cadastrale).
// ---------------------------------------------------------------------------
const muLinks: { mu: Mu; cad: Cad; reason: string }[] = [];
const notLinked: string[] = [];
for (const f of fps) {
  const unitsOf = mus.filter((m) => m.fp === f.code);
  const cadsOf = fpLinks.filter((l) => l.fp === f.code).map((l) => l.cad);
  if (unitsOf.length === 1 && unitsOf[0] !== undefined) {
    for (const c of cadsOf) muLinks.push({ mu: unitsOf[0], cad: c, reason: `UG unique de la parcelle forestière ${f.code} : ses parcelles cadastrales sont celles de la parcelle forestière` });
  } else if (cadsOf.length === 1 && cadsOf[0] !== undefined) {
    for (const u of unitsOf) muLinks.push({ mu: u, cad: cadsOf[0], reason: `Parcelle forestière ${f.code} sur une seule parcelle cadastrale : chaque UG y est incluse` });
  } else {
    notLinked.push(`${f.code} (${unitsOf.length} UG × ${cadsOf.length} parcelles cadastrales)`);
  }
}
for (const l of muLinks) {
  prov.push({ entity: `mucl:${l.mu.fp}/${l.mu.code}|${cadKey(l.cad)}`, field: 'link', value: `${l.mu.code} ↔ ${l.cad.section} ${l.cad.number}`, page: 5, locator: `Déduit des tableaux p.5 et p.8 : ${l.reason}`, excerpt: '', method: 'deduction' });
}
findings.push({ kind: 'requires_gis', code: 'MU_CADASTRAL_LINKS_UNDETERMINED', message: `Liens UG ↔ parcelles cadastrales non déterminables sans SIG pour les parcelles forestières : ${notLinked.join(', ')}.`, details: { forest_parcels: notLinked, deduced_links: muLinks.length }, pages: [5, 8] });

// ---------------------------------------------------------------------------
// Contrôles de surfaces
// ---------------------------------------------------------------------------
const sumWood = r4(cads.reduce((s, c) => s + c.woodHa, 0));
const sumCad = r4(cads.reduce((s, c) => s + c.cadHa, 0));
const sumFp = r4(fps.reduce((s, f) => s + f.ha, 0));
const fpTotalHa = num(fpTotal.m[1] ?? '');
findings.push(
  { kind: 'area_difference', code: 'SUM_WOODED_VS_TOTAL', message: `Somme des surfaces boisées du tableau cadastral : ${sumWood} ha ; surface totale déclarée : ${property.area_psg_declared_ha} ha ; écart ${r4(sumWood - property.area_psg_declared_ha)} ha.`, details: { sum_wooded_ha: sumWood, declared_ha: property.area_psg_declared_ha }, pages: [1, 3] },
  { kind: 'area_difference', code: 'SUM_CADASTRAL_INFO', message: `Somme des surfaces cadastrales (parcelles entières) : ${sumCad} ha, dont ${r4(sumCad - sumWood)} ha non boisés.`, details: { sum_cadastral_ha: sumCad }, pages: [3] },
  { kind: 'area_difference', code: 'SUM_FOREST_PARCELS_VS_TOTAL', message: `Somme des 12 parcelles forestières : ${sumFp} ha ; total imprimé : ${fpTotalHa} ha ; écart ${r4(sumFp - fpTotalHa)} ha.`, details: { sum_ha: sumFp, printed_total_ha: fpTotalHa }, pages: [5] },
);

// Composantes connexes parcelles forestières ↔ cadastrales : surfaces déclarées vs surfaces boisées.
const comps: { fps: string[]; cads: string[]; fpHa: number; woodHa: number }[] = [];
const seenFp = new Set<string>();
for (const f of fps) {
  if (seenFp.has(f.code)) continue;
  const compFp = new Set<string>([f.code]);
  const compCad = new Set<string>();
  let grew = true;
  while (grew) {
    grew = false;
    for (const l of fpLinks) {
      const ck = cadKey(l.cad);
      if (compFp.has(l.fp) && !compCad.has(ck)) { compCad.add(ck); grew = true; }
      if (compCad.has(ck) && !compFp.has(l.fp)) { compFp.add(l.fp); grew = true; }
    }
  }
  compFp.forEach((c) => seenFp.add(c));
  const fpHa = r4([...compFp].reduce((s, c) => s + (fps.find((x) => x.code === c)?.ha ?? 0), 0));
  const woodHa = r4([...compCad].reduce((s, k) => s + (cads.find((c) => cadKey(c) === k)?.woodHa ?? 0), 0));
  comps.push({ fps: [...compFp], cads: [...compCad].map((k) => k.split('|').slice(1).join(' ')), fpHa, woodHa });
}
for (const c of comps) {
  const diff = r4(c.fpHa - c.woodHa);
  findings.push({
    kind: 'area_difference',
    code: diff === 0 ? 'FP_CADASTRAL_AREAS_MATCH' : 'FP_CADASTRAL_AREAS_DIFFER',
    message: `Parcelle(s) forestière(s) ${c.fps.join(', ')} (${c.fpHa} ha) ↔ parcelles cadastrales ${c.cads.join(', ')} (boisé ${c.woodHa} ha) : écart ${diff} ha.`,
    details: { forest_parcels: c.fps, cadastral: c.cads, forest_ha: c.fpHa, wooded_ha: c.woodHa, diff_ha: diff },
    pages: [3, 5],
  });
}
const unassigned = cads.filter((c) => !fpLinks.some((l) => l.cad === c));
findings.push({ kind: 'missing', code: 'CADASTRAL_NOT_ASSIGNED', message: `${unassigned.length} parcelles cadastrales du tableau p.3 ne figurent dans aucune parcelle forestière du tableau p.5 : ${unassigned.map((c) => `${c.section} ${c.number} (boisé ${c.woodHa} ha)`).join(', ')}.`, details: { parcels: unassigned.map((c) => ({ ref: `${c.section} ${c.number}`, wooded_ha: c.woodHa })) }, pages: [3, 5] });

// Hypothèses que l'arithmétique suggère mais que le document n'écrit pas : refusées.
for (const c of comps) {
  const gap = r4(c.fpHa - c.woodHa);
  if (gap <= 0) continue;
  const match = unassigned.find((u) => Math.abs(u.woodHa - gap) <= 0.00015);
  if (match !== undefined) {
    findings.push({ kind: 'refused_hypothesis', code: 'UNASSIGNED_PARCEL_MATCHES_GAP', message: `La parcelle cadastrale ${match.section} ${match.number} (boisé ${match.woodHa} ha) comblerait l’écart de ${gap} ha de la parcelle forestière ${c.fps.join(', ')}. Lien NON créé : non écrit dans le PSG.`, details: { cadastral: `${match.section} ${match.number}`, forest_parcels: c.fps, gap_ha: gap }, pages: [3, 5] });
  }
  const excess = comps.find((o) => r4(o.woodHa - o.fpHa) > 0 && Math.abs(r4(o.woodHa - o.fpHa) - gap) <= 0.00015);
  if (excess !== undefined) {
    findings.push({ kind: 'refused_hypothesis', code: 'EXCESS_MATCHES_DEFICIT', message: `L’excédent de ${r4(excess.woodHa - excess.fpHa)} ha des parcelles cadastrales ${excess.cads.join(', ')} (parcelles forestières ${excess.fps.join(', ')}) égale le déficit de la parcelle forestière ${c.fps.join(', ')}. Rattachement NON créé : non écrit dans le PSG.`, details: { from: excess.cads, to: c.fps, ha: gap }, pages: [3, 5] });
  }
}
const shared = [...new Set(fpLinks.map((l) => cadKey(l.cad)))].filter((k) => fpLinks.filter((l) => cadKey(l.cad) === k).length > 1);
findings.push({ kind: 'refused_hypothesis', code: 'SHARED_PARCEL_SPLIT', message: `Parcelles cadastrales partagées entre plusieurs parcelles forestières (${shared.map((k) => k.split('|').slice(1).join(' ')).join(', ')}) : la répartition de surface peut parfois se calculer par différence, mais elle n’est pas déclarée ; aucune surface de lien n’est enregistrée.`, details: { parcels: shared }, pages: [5] });
findings.push(
  { kind: 'refused_hypothesis', code: 'NO_DEFAULT_PREFIX', message: 'Préfixe cadastral « 000 » par défaut refusé.', details: {}, pages: [3] },
  { kind: 'refused_hypothesis', code: 'NO_INSEE_FROM_NAME', message: 'Codes INSEE déduits des noms de communes refusés : à prendre dans le Code officiel géographique à la date du dossier.', details: {}, pages: [3] },
  { kind: 'refused_hypothesis', code: 'NO_GEOMETRY_FROM_MAP', message: 'Géométries tirées des cartes annexes refusées : cartes non géoréférencées (fond d’image, échelles 1:6 000 et 1:20 000).', details: {}, pages: [20, 21] },
  { kind: 'refused_hypothesis', code: 'NO_SPLIT_TYPE_9', message: 'Découpage du type 9 en deux UG (haut / bas de pente) refusé : aucune surface par zone.', details: {}, pages: [9] },
);

// Matrice : sommes par ligne et par colonne.
for (const f of fps) {
  const cells = MATRIX[f.code] ?? [];
  const rowSum = Math.round(cells.reduce((s, [, v]) => s + v, 0) * 100) / 100;
  const printed = ROW_TOTALS[f.code];
  const round2 = Math.round(f.ha * 100) / 100;
  if (Math.abs(rowSum - round2) > 0.001 || printed === undefined || Math.abs(printed - round2) > 0.001) {
    findings.push({ kind: 'area_difference', code: 'MATRIX_ROW_VS_FOREST_PARCEL', message: `Parcelle ${f.code} : somme des types ${rowSum} ha, total de ligne imprimé ${printed} ha, surface du tableau p.5 ${f.ha} ha.`, details: { forest_parcel: f.code, row_sum_ha: rowSum, row_total_printed_ha: printed, forest_parcel_ha: f.ha }, pages: [5, 8] });
  }
}
for (let t = 1; t <= 13; t++) {
  const colSum = Math.round(Object.values(MATRIX).flat().filter(([tt]) => tt === t).reduce((s, [, v]) => s + v, 0) * 100) / 100;
  const printed = typeTotals[t - 1];
  const described = types.get(t)?.ha;
  if (printed === undefined || Math.abs(colSum - printed) >= 0.005 || described !== printed) {
    findings.push({ kind: 'area_difference', code: 'MATRIX_COLUMN_VS_TYPE_TOTAL', message: `Type ${t} : somme des cases ${colSum} ha, total imprimé ${printed} ha, surface décrite ${described} ha.`, details: { type: t, column_sum_ha: colSum, printed_total_ha: printed, described_ha: described }, pages: [8] });
  }
}
const smallest = find(5, /(La parcelle 9 est la plus petite et la parcelle 7 la plus grande,)/);
findings.push(
  { kind: 'ambiguity', code: 'TEXT_SMALLEST_PARCEL', message: 'Le texte p.5 dit la parcelle 9 « la plus petite » avec un écart de 4,3212 ha avec la parcelle 7 ; le tableau donne 10A comme plus petite (0,095 ha) et un écart 7 − 9 de 1,7903 ha.', details: { excerpt: smallest.line }, pages: [5] },
  { kind: 'ambiguity', code: 'TEXT_MEAN_PARCEL', message: '« Moyenne des parcelles 2,7 ha » : vrai pour les 9 parcelles en gestion (≈ 2,72 ha), pas pour les 12 (≈ 2,15 ha).', details: {}, pages: [5] },
  { kind: 'requires_gis', code: 'ALL_GEOMETRIES_ABSENT', message: 'Aucune géométrie : 27 parcelles cadastrales, 12 parcelles forestières et toutes les UG sont marquées « absent ». Fichier SIG nécessaire (limites des parcelles forestières et des peuplements, avec système de coordonnées).', details: {}, pages: [20, 21] },
  { kind: 'requires_gis', code: 'GIS_NEEDED_FOR', message: 'Le SIG permettra : surfaces SIG et écarts déclaré/SIG ; répartition des parcelles H 4, H 50, H 51 entre parcelles forestières ; vérification du rattachement de H 12 et H 40 ; limites des UG dans les parcelles à plusieurs types ; contrôle des recouvrements et des trous.', details: {}, pages: [3, 5, 8] },
  { kind: 'out_of_scope', code: 'NOT_LOADED_STEP_3', message: 'Extrait mais non chargé (étapes ultérieures) : ZNIEFF de type I, absence de chasse, station et géologie, modes de traitement par type, règles de culture, diamètres d’exploitation, rotations, programmes de coupes et de travaux, densités.', details: {}, pages: [4, 6, 10, 11, 12, 17, 18, 19] },
  { kind: 'out_of_scope', code: 'TYPE_6_DENSITY_INCONSISTENT', message: 'Type 6 : densités incohérentes entre la description (113 + 244 + 666 tiges/ha) et la règle de culture (≈ 890 tiges/ha dont 230 Douglas). À traiter avec l’inventaire.', details: {}, pages: [9, 14] },
);

// ---------------------------------------------------------------------------
// Écriture des CSV
// ---------------------------------------------------------------------------
const csv = (rows: readonly (readonly (string | number | null)[])[]): string =>
  rows.map((r) => r.map((v) => (v === null ? '' : /[",\n]/.test(String(v)) ? `"${String(v).replace(/"/g, '""')}"` : String(v))).join(',')).join('\n') + '\n';
const GEO_NOTE = 'Aucune géométrie dans la source ; cartes annexes (p.20-21) non géoréférencées';
writeFileSync(join(out, 'property.csv'), csv([
  ['name', 'department_code', 'psg_start', 'psg_end', 'area_psg_declared_ha', 'area_wooded_declared_ha', 'ownership_right', 'declared_area_source'],
  [property.name, property.department_code, property.psg_start, property.psg_end, property.area_psg_declared_ha, property.area_wooded_declared_ha, property.ownership_right, 'PSG 2026-2045, p.1 et p.3'],
]));
writeFileSync(join(out, 'cadastral_parcels.csv'), csv([
  ['key', 'commune_name', 'section', 'number', 'lieu_dit', 'area_cadastral_m2', 'area_wooded_declared_ha', 'cadastral_nature', 'geometry_note'],
  ...cads.map((c) => [cadKey(c), c.commune, c.section, c.number, c.lieu, Math.round(c.cadHa * 10000), c.woodHa, c.nature, GEO_NOTE]),
]));
writeFileSync(join(out, 'forest_parcels.csv'), csv([['key', 'code', 'area_declared_ha', 'geometry_note'], ...fps.map((f) => [`fp:${f.code}`, f.code, f.ha, GEO_NOTE])]));
writeFileSync(join(out, 'forest_parcel_cadastral_links.csv'), csv([['fp_key', 'cad_key'], ...fpLinks.map((l) => [`fp:${l.fp}`, cadKey(l.cad)])]));
writeFileSync(join(out, 'management_units.csv'), csv([['key', 'fp_key', 'code', 'area_declared_ha', 'stand_type_code', 'stand_type_label', 'geometry_note'], ...mus.map((m) => [`mu:${m.fp}/${m.code}`, `fp:${m.fp}`, m.code, m.ha, `T${m.type}`, m.label, GEO_NOTE])]));
writeFileSync(join(out, 'mu_cadastral_links.csv'), csv([['mu_key', 'cad_key'], ...muLinks.map((l) => [`mu:${l.mu.fp}/${l.mu.code}`, cadKey(l.cad)])]));
writeFileSync(join(out, 'provenance.csv'), csv([['entity_key', 'field_name', 'value_text', 'page', 'locator', 'excerpt', 'method'], ...prov.map((p) => [p.entity, p.field, p.value, p.page, p.locator, p.excerpt, p.method])]));
writeFileSync(join(out, 'findings.csv'), csv([['kind', 'code', 'message', 'details', 'pages'], ...findings.map((f) => [f.kind, f.code, f.message.replace(/(\d)\.(\d)/g, '$1,$2'), JSON.stringify(f.details), `{${f.pages.join(',')}}`])]));
writeFileSync(join(out, 'summary.json'), JSON.stringify({ cadastral: cads.length, forest_parcels: fps.length, fp_links: fpLinks.length, management_units: mus.length, mu_links: muLinks.length, provenance: prov.length, findings: findings.length, sum_wooded_ha: sumWood, sum_cadastral_ha: sumCad, sum_forest_parcels_ha: sumFp }, null, 2));
console.log(readFileSync(join(out, 'summary.json'), 'utf8'));
