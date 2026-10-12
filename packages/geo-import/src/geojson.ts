import { hasBlocking, issue, isFiniteNumber, type Issue } from '@foret/core-types';
import { convertValue, isUnitOfKind } from '@foret/units';

/**
 * Lecture et contrôle d'un fichier GeoJSON avant import foncier.
 *
 * Ce module ne reprojette pas, ne répare pas et ne calcule aucune surface : ces opérations
 * appartiennent à PostGIS (core.import_geojson_polygon, 0006s) sur la géométrie normalisée.
 * Il vérifie la structure (RFC 7946), le système de coordonnées déclaré, la plausibilité
 * des coordonnées et la correspondance des attributs vers les champs du foncier.
 */

export type ImportTarget = 'management_unit' | 'forest_parcel' | 'cadastral_parcel';

export interface AttributeMapping {
  /** Code de l'entité (UG, parcelle forestière). Requis pour UG et parcelle forestière. */
  readonly code?: string;
  /** Code de la parcelle forestière de rattachement (UG uniquement). */
  readonly forestParcelCode?: string;
  /** Surface déclarée et son unité (doit être une unité de surface). */
  readonly declaredArea?: { readonly field: string; readonly unit: string };
  /** Référence cadastrale (parcelles cadastrales uniquement). */
  readonly cadastral?: { readonly insee: string; readonly prefix?: string; readonly section: string; readonly number: string };
}

export interface ImportConfig {
  readonly target: ImportTarget;
  readonly mapping: AttributeMapping;
}

export interface DeclaredCrs {
  readonly code: string;
  readonly origin: 'rfc7946_default' | 'crs_member';
}

export interface DraftFeature {
  readonly index: number;
  readonly ref: string;
  readonly geometryType: 'Polygon' | 'MultiPolygon';
  /** Géométrie GeoJSON sérialisée, transmise telle quelle à PostGIS. */
  readonly geometryJson: string;
  readonly ringCount: number;
  readonly vertexCount: number;
  readonly code: string | null;
  readonly forestParcelCode: string | null;
  readonly declaredAreaHa: number | null;
  readonly cadastral: { readonly insee: string; readonly prefix: string; readonly section: string; readonly number: string } | null;
}

export interface ImportParseResult {
  readonly status: 'ready' | 'invalid';
  readonly declaredCrs: DeclaredCrs | null;
  readonly features: readonly DraftFeature[];
  readonly issues: readonly Issue[];
}

/** Emprise approximative de Lambert-93 sur la France métropolitaine et la Corse (contrôle de plausibilité, avertissement seulement). */
export const LAMBERT93_PLAUSIBLE_EXTENT = { minX: 50000, maxX: 1300000, minY: 6000000, maxY: 7150000 } as const;

const INSEE = /^[0-9][0-9AB][0-9]{3}$/;
const PREFIX = /^[0-9]{3}$/;
const SECTION = /^[0-9A-Z]{1,2}$/;
const NUMBER = /^[0-9]{1,4}$/;

type Json = null | boolean | number | string | Json[] | { [k: string]: Json };
const isObj = (v: unknown): v is Record<string, Json> => typeof v === 'object' && v !== null && !Array.isArray(v);

export function parseCrsMember(crs: unknown): { code: string } | { error: string } {
  if (!isObj(crs) || crs['type'] !== 'name' || !isObj(crs['properties']) || typeof crs['properties']['name'] !== 'string') {
    return { error: 'Membre « crs » non reconnu (seul le type « name » est accepté)' };
  }
  const name = crs['properties']['name'];
  if (/^urn:ogc:def:crs:OGC:1\.3:CRS84$/i.test(name)) return { code: 'EPSG:4326' };
  const m = /^(?:urn:ogc:def:crs:EPSG:(?:[0-9.]*):|EPSG:)([0-9]+)$/i.exec(name);
  if (m?.[1] !== undefined) return { code: `EPSG:${m[1]}` };
  return { error: `Système de coordonnées non reconnu : ${name}` };
}

interface GeometryStats {
  rings: number;
  vertices: number;
  minX: number;
  maxX: number;
  minY: number;
  maxY: number;
}

function checkRing(ring: unknown, path: string, issues: Issue[], stats: GeometryStats): void {
  if (!Array.isArray(ring)) {
    issues.push(issue('RING_INVALID', 'blocking', 'Anneau attendu (tableau de positions)', path));
    return;
  }
  stats.rings += 1;
  if (ring.length < 4) issues.push(issue('RING_TOO_SHORT', 'blocking', `Anneau de ${ring.length} positions (4 au minimum)`, path));
  let valid = true;
  ring.forEach((pos, i) => {
    if (!Array.isArray(pos) || pos.length < 2 || pos.length > 3 || !pos.every(isFiniteNumber)) {
      issues.push(issue('POSITION_INVALID', 'blocking', 'Position invalide (2 ou 3 nombres finis attendus)', `${path}[${i}]`));
      valid = false;
      return;
    }
    const [x, y] = pos as number[];
    if (x === undefined || y === undefined) return;
    stats.vertices += 1;
    stats.minX = Math.min(stats.minX, x);
    stats.maxX = Math.max(stats.maxX, x);
    stats.minY = Math.min(stats.minY, y);
    stats.maxY = Math.max(stats.maxY, y);
  });
  if (valid && ring.length >= 2) {
    const first = ring[0] as number[];
    const last = ring[ring.length - 1] as number[];
    if (first[0] !== last[0] || first[1] !== last[1]) issues.push(issue('RING_NOT_CLOSED', 'blocking', 'Anneau non fermé (première et dernière positions différentes)', path));
  }
}

function checkGeometry(geom: unknown, path: string, issues: Issue[], stats: GeometryStats): 'Polygon' | 'MultiPolygon' | null {
  if (geom === null || geom === undefined) {
    issues.push(issue('GEOMETRY_MISSING', 'blocking', 'Entité sans géométrie', path));
    return null;
  }
  if (!isObj(geom)) {
    issues.push(issue('GEOMETRY_INVALID', 'blocking', 'Géométrie invalide', path));
    return null;
  }
  const type = geom['type'];
  const coords = geom['coordinates'];
  if (type === 'Polygon') {
    if (!Array.isArray(coords) || coords.length === 0) issues.push(issue('POLYGON_EMPTY', 'blocking', 'Polygone sans anneau', path));
    else coords.forEach((r, i) => checkRing(r, `${path}.coordinates[${i}]`, issues, stats));
    return 'Polygon';
  }
  if (type === 'MultiPolygon') {
    if (!Array.isArray(coords) || coords.length === 0) issues.push(issue('POLYGON_EMPTY', 'blocking', 'Multipolygone vide', path));
    else
      coords.forEach((poly, j) => {
        if (!Array.isArray(poly) || poly.length === 0) issues.push(issue('POLYGON_EMPTY', 'blocking', 'Polygone sans anneau', `${path}.coordinates[${j}]`));
        else poly.forEach((r, i) => checkRing(r, `${path}.coordinates[${j}][${i}]`, issues, stats));
      });
    return 'MultiPolygon';
  }
  issues.push(issue('GEOMETRY_TYPE_NOT_ALLOWED', 'blocking', `Type ${String(type)} non accepté pour une surface foncière (Polygon ou MultiPolygon)`, path));
  return null;
}

function readString(props: Record<string, Json>, field: string): string | null {
  const v = props[field];
  if (typeof v === 'string' && v.trim().length > 0) return v.trim();
  if (typeof v === 'number' && Number.isFinite(v)) return String(v);
  return null;
}

export function parseGeoJsonForImport(text: string, config: ImportConfig): ImportParseResult {
  const issues: Issue[] = [];
  let doc: unknown;
  try {
    doc = JSON.parse(text);
  } catch (e) {
    return { status: 'invalid', declaredCrs: null, features: [], issues: [issue('INVALID_JSON', 'blocking', `JSON illisible : ${String(e)}`)] };
  }
  if (!isObj(doc)) return { status: 'invalid', declaredCrs: null, features: [], issues: [issue('NOT_GEOJSON', 'blocking', 'Objet GeoJSON attendu')] };

  let declaredCrs: DeclaredCrs;
  if (doc['crs'] !== undefined) {
    const c = parseCrsMember(doc['crs']);
    if ('error' in c) return { status: 'invalid', declaredCrs: null, features: [], issues: [issue('CRS_UNRECOGNIZED', 'blocking', c.error, 'crs')] };
    declaredCrs = { code: c.code, origin: 'crs_member' };
  } else {
    declaredCrs = { code: 'EPSG:4326', origin: 'rfc7946_default' };
    issues.push(issue('CRS_DEFAULT_WGS84', 'info', 'Aucun membre « crs » : coordonnées interprétées en WGS 84 (EPSG:4326) conformément à la RFC 7946'));
  }

  let rawFeatures: unknown[];
  if (doc['type'] === 'FeatureCollection') {
    rawFeatures = Array.isArray(doc['features']) ? doc['features'] : [];
  } else if (doc['type'] === 'Feature') {
    rawFeatures = [doc];
  } else if (doc['type'] === 'Polygon' || doc['type'] === 'MultiPolygon') {
    rawFeatures = [{ type: 'Feature', geometry: doc, properties: {} }];
  } else {
    return { status: 'invalid', declaredCrs, features: [], issues: [...issues, issue('UNSUPPORTED_GEOJSON_TYPE', 'blocking', `Type GeoJSON non pris en charge : ${String(doc['type'])}`)] };
  }
  if (rawFeatures.length === 0) issues.push(issue('EMPTY_COLLECTION', 'blocking', 'Aucune entité dans le fichier', 'features'));

  const m = config.mapping;
  if ((config.target === 'management_unit' || config.target === 'forest_parcel') && m.code === undefined) {
    issues.push(issue('MAPPING_CODE_MISSING', 'blocking', 'Correspondance du champ « code » non définie', 'mapping.code'));
  }
  if (config.target === 'management_unit' && m.forestParcelCode === undefined) {
    issues.push(issue('MAPPING_FOREST_PARCEL_MISSING', 'blocking', 'Correspondance de la parcelle forestière de rattachement non définie', 'mapping.forestParcelCode'));
  }
  if (config.target === 'cadastral_parcel' && m.cadastral === undefined) {
    issues.push(issue('MAPPING_CADASTRAL_MISSING', 'blocking', 'Correspondance de la référence cadastrale non définie', 'mapping.cadastral'));
  }
  if (m.declaredArea !== undefined && !isUnitOfKind(m.declaredArea.unit, 'area')) {
    issues.push(issue('MAPPING_AREA_UNIT', 'blocking', `Unité de surface invalide : ${m.declaredArea.unit}`, 'mapping.declaredArea.unit'));
  }

  const features: DraftFeature[] = [];
  const seenKeys = new Map<string, number>();
  const stats: GeometryStats = { rings: 0, vertices: 0, minX: Infinity, maxX: -Infinity, minY: Infinity, maxY: -Infinity };
  rawFeatures.forEach((f, index) => {
    const path = `features[${index}]`;
    if (!isObj(f) || f['type'] !== 'Feature') {
      issues.push(issue('FEATURE_INVALID', 'blocking', 'Entité GeoJSON invalide', path));
      return;
    }
    const local: GeometryStats = { rings: 0, vertices: 0, minX: Infinity, maxX: -Infinity, minY: Infinity, maxY: -Infinity };
    const geometryType = checkGeometry(f['geometry'], `${path}.geometry`, issues, local);
    stats.rings += local.rings;
    stats.vertices += local.vertices;
    stats.minX = Math.min(stats.minX, local.minX);
    stats.maxX = Math.max(stats.maxX, local.maxX);
    stats.minY = Math.min(stats.minY, local.minY);
    stats.maxY = Math.max(stats.maxY, local.maxY);
    const props = isObj(f['properties']) ? f['properties'] : {};
    const ref = typeof f['id'] === 'string' || typeof f['id'] === 'number' ? String(f['id']) : `#${index}`;

    const code = m.code !== undefined ? readString(props, m.code) : null;
    if (m.code !== undefined && code === null) issues.push(issue('ATTRIBUTE_MISSING', 'blocking', `Champ « ${m.code} » absent ou vide`, `${path}.properties.${m.code}`));
    const fpCode = m.forestParcelCode !== undefined ? readString(props, m.forestParcelCode) : null;
    if (m.forestParcelCode !== undefined && fpCode === null) issues.push(issue('ATTRIBUTE_MISSING', 'blocking', `Champ « ${m.forestParcelCode} » absent ou vide`, `${path}.properties.${m.forestParcelCode}`));

    let declaredAreaHa: number | null = null;
    if (m.declaredArea !== undefined) {
      const raw = props[m.declaredArea.field];
      if (raw !== undefined && raw !== null) {
        const n = typeof raw === 'number' ? raw : typeof raw === 'string' && raw.trim().length > 0 ? Number(raw.replace(',', '.')) : Number.NaN;
        if (!Number.isFinite(n) || n < 0) {
          issues.push(issue('DECLARED_AREA_INVALID', 'blocking', `Surface déclarée invalide : ${JSON.stringify(raw)}`, `${path}.properties.${m.declaredArea.field}`));
        } else {
          const c = convertValue(n, m.declaredArea.unit, 'ha');
          if (c.ok) declaredAreaHa = c.value;
        }
      }
    }

    let cadastral: DraftFeature['cadastral'] = null;
    if (m.cadastral !== undefined) {
      const insee = readString(props, m.cadastral.insee);
      const prefix = m.cadastral.prefix !== undefined ? (readString(props, m.cadastral.prefix) ?? '000') : '000';
      const section = readString(props, m.cadastral.section);
      const number = readString(props, m.cadastral.number);
      const bad: string[] = [];
      if (insee === null || !INSEE.test(insee)) bad.push('code INSEE');
      if (!PREFIX.test(prefix)) bad.push('préfixe');
      if (section === null || !SECTION.test(section)) bad.push('section');
      if (number === null || !NUMBER.test(number)) bad.push('numéro');
      if (bad.length > 0) issues.push(issue('CADASTRAL_REFERENCE_INVALID', 'blocking', `Référence cadastrale invalide : ${bad.join(', ')}`, `${path}.properties`));
      else if (insee !== null && section !== null && number !== null) cadastral = { insee, prefix, section, number };
    }

    const key = config.target === 'cadastral_parcel' && cadastral !== null ? `${cadastral.insee}|${cadastral.prefix}|${cadastral.section}|${cadastral.number}` : code !== null ? `${fpCode ?? ''}|${code}` : null;
    if (key !== null) {
      const prev = seenKeys.get(key);
      if (prev !== undefined) issues.push(issue('DUPLICATE_KEY', 'blocking', `Entité dupliquée (déjà présente à l’index ${prev})`, path));
      else seenKeys.set(key, index);
    }

    if (geometryType !== null) {
      features.push({
        index,
        ref,
        geometryType,
        geometryJson: JSON.stringify(f['geometry']),
        ringCount: local.rings,
        vertexCount: local.vertices,
        code,
        forestParcelCode: fpCode,
        declaredAreaHa,
        cadastral,
      });
    }
  });

  if (stats.vertices > 0) {
    if (declaredCrs.code === 'EPSG:4326' && (stats.minX < -180 || stats.maxX > 180 || stats.minY < -90 || stats.maxY > 90)) {
      issues.push(issue('COORDINATES_OUT_OF_RANGE_FOR_CRS', 'blocking', 'Coordonnées hors des bornes de WGS 84 : fichier probablement projeté sans système déclaré', undefined, { extent: [stats.minX, stats.minY, stats.maxX, stats.maxY] }));
    }
    if (declaredCrs.code === 'EPSG:2154') {
      const e = LAMBERT93_PLAUSIBLE_EXTENT;
      if (stats.minX < e.minX || stats.maxX > e.maxX || stats.minY < e.minY || stats.maxY > e.maxY) {
        issues.push(issue('LAMBERT93_EXTENT_SUSPICIOUS', 'warning', 'Coordonnées hors de l’emprise attendue de Lambert-93 en métropole : à vérifier', undefined, { extent: [stats.minX, stats.minY, stats.maxX, stats.maxY] }));
      }
    }
  }
  return { status: hasBlocking(issues) ? 'invalid' : 'ready', declaredCrs, features, issues };
}
