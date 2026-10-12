import { describe, it, check } from '@foret/testing';
import { parseGeoJsonForImport, parseCrsMember, type ImportConfig } from '@foret/geo-import';

const UG: ImportConfig = { target: 'management_unit', mapping: { code: 'UG', forestParcelCode: 'PARC', declaredArea: { field: 'SURF', unit: 'ha' } } };
const square = (x0: number, y0: number, d: number) => [[[x0, y0], [x0 + d, y0], [x0 + d, y0 + d], [x0, y0 + d], [x0, y0]]];
const fc = (features: unknown[], crs?: string) => JSON.stringify({ type: 'FeatureCollection', ...(crs ? { crs: { type: 'name', properties: { name: crs } } } : {}), features });
const feat = (props: Record<string, unknown>, geometry: unknown) => ({ type: 'Feature', properties: props, geometry });
const blocking = (r: ReturnType<typeof parseGeoJsonForImport>) => r.issues.filter((i) => i.severity === 'blocking').map((i) => i.code);

describe('Import GeoJSON — fichiers valides', () => {
  it('GJ01 WGS 84 implicite', () => {
    const r = parseGeoJsonForImport(fc([feat({ UG: '1a', PARC: '1', SURF: 2.5 }, { type: 'Polygon', coordinates: square(4.5, 46.6, 0.01) })]), UG);
    check({ id: 'GJ01', title: 'Polygone WGS 84 sans « crs » : prêt, CRS = EPSG:4326 (RFC 7946)', input: 'FeatureCollection, 1 polygone, sans crs', expected: { status: 'ready', crs: 'EPSG:4326', origin: 'rfc7946_default', code: '1a', area: 2.5 }, obtained: { status: r.status, crs: r.declaredCrs?.code, origin: r.declaredCrs?.origin, code: r.features[0]?.code, area: r.features[0]?.declaredAreaHa } });
  });
  it('GJ02 Lambert-93 déclaré', () => {
    const r = parseGeoJsonForImport(fc([feat({ UG: '1a', PARC: '1' }, { type: 'MultiPolygon', coordinates: [square(800000, 6600000, 100)] })], 'urn:ogc:def:crs:EPSG::2154'), UG);
    check({ id: 'GJ02', title: 'Multipolygone avec crs EPSG::2154 : prêt, CRS conservé', input: 'crs urn:ogc:def:crs:EPSG::2154', expected: { status: 'ready', crs: 'EPSG:2154', type: 'MultiPolygon', rings: 1, vertices: 5 }, obtained: { status: r.status, crs: r.declaredCrs?.code, type: r.features[0]?.geometryType, rings: r.features[0]?.ringCount, vertices: r.features[0]?.vertexCount } });
  });
  it('GJ03 surface déclarée en m² convertie', () => {
    const r = parseGeoJsonForImport(fc([feat({ UG: '1a', PARC: '1', SURF: '25000' }, { type: 'Polygon', coordinates: square(4.5, 46.6, 0.01) })]), { ...UG, mapping: { ...UG.mapping, declaredArea: { field: 'SURF', unit: 'm2' } } });
    check({ id: 'GJ03', title: '25 000 m² (texte) → 2,5 ha', input: { SURF: '25000', unit: 'm2' }, expected: 2.5, obtained: r.features[0]?.declaredAreaHa, compare: { kind: 'close' } });
  });
  it('GJ04 formats de CRS reconnus', () =>
    check({ id: 'GJ04', title: 'Lecture du membre crs', input: ['EPSG:2154', 'urn:ogc:def:crs:EPSG::2154', 'urn:ogc:def:crs:OGC:1.3:CRS84'], expected: ['EPSG:2154', 'EPSG:2154', 'EPSG:4326'], obtained: ['EPSG:2154', 'urn:ogc:def:crs:EPSG::2154', 'urn:ogc:def:crs:OGC:1.3:CRS84'].map((n) => { const c = parseCrsMember({ type: 'name', properties: { name: n } }); return 'code' in c ? c.code : c.error; }) }));
  it('GJ05 polygone à trou accepté', () => {
    const outer = square(800000, 6600000, 100)[0];
    const hole = [[800040, 6600040], [800060, 6600040], [800060, 6600060], [800040, 6600060], [800040, 6600040]];
    const r = parseGeoJsonForImport(fc([feat({ UG: '1a', PARC: '1' }, { type: 'Polygon', coordinates: [outer, hole] })], 'EPSG:2154'), UG);
    check({ id: 'GJ05', title: 'Anneau intérieur accepté', input: '1 polygone avec 1 trou', expected: { status: 'ready', rings: 2 }, obtained: { status: r.status, rings: r.features[0]?.ringCount } });
  });
});

describe('Import GeoJSON — refus', () => {
  const cases: [string, string, string, ImportConfig, string][] = [
    ['GJ10', 'JSON illisible', '{"type":', UG, 'INVALID_JSON'],
    ['GJ11', 'Collection vide', fc([]), UG, 'EMPTY_COLLECTION'],
    ['GJ12', 'Anneau non fermé', fc([feat({ UG: '1', PARC: '1' }, { type: 'Polygon', coordinates: [[[4.5, 46.6], [4.51, 46.6], [4.51, 46.61], [4.5, 46.61]]] })]), UG, 'RING_NOT_CLOSED'],
    ['GJ13', 'Anneau de 3 positions', fc([feat({ UG: '1', PARC: '1' }, { type: 'Polygon', coordinates: [[[4.5, 46.6], [4.51, 46.6], [4.5, 46.6]]] })]), UG, 'RING_TOO_SHORT'],
    ['GJ14', 'Coordonnée non numérique', fc([feat({ UG: '1', PARC: '1' }, { type: 'Polygon', coordinates: [[[4.5, 'x'], [4.51, 46.6], [4.51, 46.61], [4.5, 46.6]]] })]), UG, 'POSITION_INVALID'],
    ['GJ15', 'Coordonnées projetées sans CRS déclaré', fc([feat({ UG: '1', PARC: '1' }, { type: 'Polygon', coordinates: square(800000, 6600000, 100) })]), UG, 'COORDINATES_OUT_OF_RANGE_FOR_CRS'],
    ['GJ16', 'Ligne au lieu d’une surface', fc([feat({ UG: '1', PARC: '1' }, { type: 'LineString', coordinates: [[4.5, 46.6], [4.6, 46.7]] })]), UG, 'GEOMETRY_TYPE_NOT_ALLOWED'],
    ['GJ17', 'Entité sans géométrie', fc([feat({ UG: '1', PARC: '1' }, null)]), UG, 'GEOMETRY_MISSING'],
    ['GJ18', 'Code d’UG absent', fc([feat({ PARC: '1' }, { type: 'Polygon', coordinates: square(4.5, 46.6, 0.01) })]), UG, 'ATTRIBUTE_MISSING'],
    ['GJ19', 'UG dupliquée dans le fichier', fc([feat({ UG: '1a', PARC: '1' }, { type: 'Polygon', coordinates: square(4.5, 46.6, 0.01) }), feat({ UG: '1a', PARC: '1' }, { type: 'Polygon', coordinates: square(4.6, 46.6, 0.01) })]), UG, 'DUPLICATE_KEY'],
    ['GJ20', 'Surface déclarée négative', fc([feat({ UG: '1a', PARC: '1', SURF: -2 }, { type: 'Polygon', coordinates: square(4.5, 46.6, 0.01) })]), UG, 'DECLARED_AREA_INVALID'],
    ['GJ21', 'Unité de surface invalide dans la correspondance', fc([feat({ UG: '1a', PARC: '1', SURF: 2 }, { type: 'Polygon', coordinates: square(4.5, 46.6, 0.01) })]), { ...UG, mapping: { ...UG.mapping, declaredArea: { field: 'SURF', unit: 'm' } } }, 'MAPPING_AREA_UNIT'],
    ['GJ22', 'CRS non reconnu', JSON.stringify({ type: 'FeatureCollection', crs: { type: 'name', properties: { name: 'Lambert93' } }, features: [] }), UG, 'CRS_UNRECOGNIZED'],
    ['GJ23', 'Référence cadastrale invalide', fc([feat({ INSEE: '71001', SEC: 'abc', NUM: '12' }, { type: 'Polygon', coordinates: square(4.5, 46.6, 0.01) })]), { target: 'cadastral_parcel', mapping: { cadastral: { insee: 'INSEE', section: 'SEC', number: 'NUM' } } }, 'CADASTRAL_REFERENCE_INVALID'],
    ['GJ24', 'GeometryCollection refusée', JSON.stringify({ type: 'GeometryCollection', geometries: [] }), UG, 'UNSUPPORTED_GEOJSON_TYPE'],
  ];
  for (const [id, title, text, cfg, code] of cases) {
    it(`${id} ${title}`, () => {
      const r = parseGeoJsonForImport(text, cfg);
      check({ id, title: `${title} : ${code}`, input: text.length > 200 ? `${text.slice(0, 200)}…` : text, expected: { status: 'invalid', contains: true }, obtained: { status: r.status, contains: blocking(r).includes(code) } });
    });
  }
  it('GJ25 Lambert-93 hors emprise : avertissement seulement', () => {
    const r = parseGeoJsonForImport(fc([feat({ UG: '1', PARC: '1' }, { type: 'Polygon', coordinates: square(10, 20, 100) })], 'EPSG:2154'), UG);
    check({ id: 'GJ25', title: 'Coordonnées hors emprise métropolitaine : avertissement, pas de refus', input: 'EPSG:2154, x=10, y=20', expected: { status: 'ready', warning: true }, obtained: { status: r.status, warning: r.issues.some((i) => i.code === 'LAMBERT93_EXTENT_SUSPICIOUS' && i.severity === 'warning') } });
  });
});
