import { issue, hasBlocking, type Issue } from '@foret/core-types';
import { validateExpression } from '@foret/expression';
import { isUnitOfKind } from '@foret/units';
import type { DbhClassScheme, ExpansionFormulaId, InventoryProtocolVersion, SamplingMethod } from './types.ts';
import { validateEstimator } from './estimator.ts';

/** Formule attendue pour chaque méthode, et versions connues du moteur. */
export const FORMULA_FOR_METHOD: Readonly<Record<SamplingMethod, ExpansionFormulaId>> = {
  full_census: 'EF_FULL_CENSUS',
  fixed_area_plot: 'EF_FIXED_AREA',
  concentric_plot: 'EF_CONCENTRIC',
  relascope: 'EF_RELASCOPE',
  typological: 'EF_NONE_TYPOLOGICAL',
  custom: 'EF_EXPRESSION',
};

export const KNOWN_FORMULA_VERSIONS: Readonly<Record<ExpansionFormulaId, readonly number[]>> = {
  EF_FULL_CENSUS: [1],
  EF_FIXED_AREA: [1],
  EF_CONCENTRIC: [1],
  EF_RELASCOPE: [1],
  EF_EXPRESSION: [1],
  EF_NONE_TYPOLOGICAL: [1],
};

const PLOT_METHODS: readonly SamplingMethod[] = ['fixed_area_plot', 'concentric_plot', 'relascope', 'custom'];

const positive = (v: unknown): v is number => typeof v === 'number' && Number.isFinite(v) && v > 0;

export function validateDbhClassScheme(scheme: DbhClassScheme, path = 'dbhClasses'): Issue[] {
  const out: Issue[] = [];
  if (scheme.classes.length === 0) out.push(issue('DBH_CLASSES_EMPTY', 'blocking', 'Le schéma de classes de diamètre est vide', path));
  const codes = new Set<string>();
  scheme.classes.forEach((c, i) => {
    const p = `${path}.classes[${i}]`;
    if (codes.has(c.code)) out.push(issue('DBH_CLASS_DUPLICATE_CODE', 'blocking', `Code de classe dupliqué : ${c.code}`, p));
    codes.add(c.code);
    if (!(Number.isFinite(c.minCm) && c.minCm >= 0)) out.push(issue('DBH_CLASS_BAD_MIN', 'blocking', 'Borne inférieure invalide', p));
    if (c.maxCm !== null && !(Number.isFinite(c.maxCm) && c.maxCm > c.minCm)) out.push(issue('DBH_CLASS_BAD_MAX', 'blocking', 'Borne supérieure invalide', p));
    if (c.maxCm === null && i !== scheme.classes.length - 1) out.push(issue('DBH_CLASS_OPEN_NOT_LAST', 'blocking', 'Seule la dernière classe peut être ouverte', p));
    const prev = scheme.classes[i - 1];
    if (prev !== undefined) {
      if (prev.maxCm === null || c.minCm < prev.maxCm) out.push(issue('DBH_CLASS_OVERLAP', 'blocking', 'Classes non ordonnées ou chevauchantes', p));
      else if (c.minCm > prev.maxCm) out.push(issue('DBH_CLASS_GAP', 'warning', `Trou entre ${prev.maxCm} et ${c.minCm} cm`, p));
    }
  });
  return out;
}

/**
 * Validation structurelle d'une version de protocole. Ne juge aucune valeur
 * sylvicole : vérifie la cohérence interne (méthode, géométrie, formule,
 * définitions) et l'existence des paramètres exigés par la méthode.
 */
export function validateProtocolVersion(v: InventoryProtocolVersion): Issue[] {
  const out: Issue[] = [];
  const expected = FORMULA_FOR_METHOD[v.samplingMethod];
  if (v.plotDesign.kind !== v.samplingMethod) {
    out.push(issue('PLOT_DESIGN_METHOD_MISMATCH', 'blocking', `Géométrie ${v.plotDesign.kind} incompatible avec la méthode ${v.samplingMethod}`, 'plotDesign'));
  }
  if (v.expansionFormula.id !== expected) {
    out.push(issue('EXPANSION_FORMULA_MISMATCH', 'blocking', `La méthode ${v.samplingMethod} exige ${expected}, reçu ${v.expansionFormula.id}`, 'expansionFormula'));
  } else if (!KNOWN_FORMULA_VERSIONS[expected].includes(v.expansionFormula.version)) {
    out.push(issue('EXPANSION_FORMULA_UNKNOWN_VERSION', 'blocking', `Version de formule inconnue : ${expected}@${v.expansionFormula.version}`, 'expansionFormula'));
  }

  const d = v.plotDesign;
  switch (d.kind) {
    case 'fixed_area_plot': {
      const hasArea = d.areaM2 !== undefined;
      const hasRadius = d.radiusM !== undefined;
      if (!hasArea && !hasRadius) out.push(issue('PLOT_SIZE_MISSING', 'blocking', 'Surface ou rayon de placette requis', 'plotDesign'));
      if (hasArea && !positive(d.areaM2)) out.push(issue('PLOT_AREA_INVALID', 'blocking', 'Surface de placette invalide', 'plotDesign.areaM2'));
      if (hasRadius && !positive(d.radiusM)) out.push(issue('PLOT_RADIUS_INVALID', 'blocking', 'Rayon de placette invalide', 'plotDesign.radiusM'));
      if (positive(d.areaM2) && positive(d.radiusM)) {
        const fromRadius = Math.PI * d.radiusM * d.radiusM;
        if (Math.abs(fromRadius - d.areaM2) / d.areaM2 > 1e-6) {
          out.push(issue('PLOT_AREA_RADIUS_INCONSISTENT', 'blocking', `Surface ${d.areaM2} m² incohérente avec le rayon ${d.radiusM} m (π r² = ${fromRadius})`, 'plotDesign'));
        }
      }
      break;
    }
    case 'concentric_plot': {
      if (d.rings.length === 0) out.push(issue('RINGS_EMPTY', 'blocking', 'Aucun anneau défini', 'plotDesign.rings'));
      d.rings.forEach((r, i) => {
        const p = `plotDesign.rings[${i}]`;
        if (!positive(r.radiusM)) out.push(issue('RING_RADIUS_INVALID', 'blocking', 'Rayon d’anneau invalide', p));
        if (!(Number.isFinite(r.dbhMinCm) && r.dbhMinCm >= 0)) out.push(issue('RING_DBH_MIN_INVALID', 'blocking', 'Diamètre minimal invalide', p));
        if (r.dbhMaxCm !== null && !(Number.isFinite(r.dbhMaxCm) && r.dbhMaxCm > r.dbhMinCm)) out.push(issue('RING_DBH_MAX_INVALID', 'blocking', 'Diamètre maximal invalide', p));
        if (r.dbhMaxCm === null && i !== d.rings.length - 1) out.push(issue('RING_OPEN_NOT_LAST', 'blocking', 'Seul le dernier anneau peut avoir une classe ouverte', p));
        const prev = d.rings[i - 1];
        if (prev !== undefined) {
          if (prev.dbhMaxCm === null || r.dbhMinCm < prev.dbhMaxCm) out.push(issue('RING_CLASS_OVERLAP', 'blocking', 'Classes d’anneaux chevauchantes ou non ordonnées', p));
          else if (r.dbhMinCm > prev.dbhMaxCm) out.push(issue('RING_CLASS_GAP', 'blocking', `Trou de classes entre ${prev.dbhMaxCm} et ${r.dbhMinCm} cm : arbres non inventoriés`, p));
          if (positive(prev.radiusM) && positive(r.radiusM) && r.radiusM <= prev.radiusM) {
            out.push(issue('RING_RADIUS_NOT_INCREASING', 'blocking', 'Le rayon doit croître avec la classe de diamètre', p));
          }
        }
      });
      break;
    }
    case 'relascope':
      if (!positive(d.bafM2Ha)) out.push(issue('BAF_INVALID', 'blocking', 'Facteur relascopique (m²/ha) invalide', 'plotDesign.bafM2Ha'));
      break;
    case 'typological':
      if (d.typologyVersionId.length === 0) out.push(issue('TYPOLOGY_MISSING', 'blocking', 'Version de typologie requise', 'plotDesign.typologyVersionId'));
      break;
    case 'custom':
      if (v.customExpansion === undefined) {
        out.push(issue('CUSTOM_EXPANSION_MISSING', 'blocking', 'Protocole personnalisé sans formule de facteur d’expansion', 'customExpansion'));
      } else {
        const names = new Set<string>();
        v.customExpansion.variables.forEach((cv, i) => {
          if (names.has(cv.name)) out.push(issue('CUSTOM_VARIABLE_DUPLICATE', 'blocking', `Variable dupliquée : ${cv.name}`, `customExpansion.variables[${i}]`));
          names.add(cv.name);
          if (cv.source.scope === 'protocol_constant' && !Number.isFinite(cv.source.value)) {
            out.push(issue('CUSTOM_CONSTANT_INVALID', 'blocking', `Constante non finie : ${cv.name}`, `customExpansion.variables[${i}]`));
          }
        });
        for (const e of validateExpression(v.customExpansion.expression, names, 'customExpansion.expression')) {
          out.push(issue(`EXPR_${e.code}`, 'blocking', e.message, e.path));
        }
      }
      break;
    case 'full_census':
      break;
  }

  if (v.slopeCorrection === 'projected_area_cosine' && !PLOT_METHODS.includes(v.samplingMethod)) {
    out.push(issue('SLOPE_CORRECTION_NOT_APPLICABLE', 'blocking', 'Correction de pente réservée aux méthodes par placette', 'slopeCorrection'));
  }
  if (v.slopeCorrection === 'projected_area_cosine' && v.samplingMethod === 'relascope') {
    out.push(issue('SLOPE_CORRECTION_UNSUPPORTED_RELASCOPE', 'blocking', 'La correction de pente du relascope se fait à la visée, pas par la surface', 'slopeCorrection'));
  }

  const br = v.borderlineTreeRule.mode;
  if (v.samplingMethod === 'full_census' || v.samplingMethod === 'typological') {
    if (br !== 'not_applicable') out.push(issue('BORDERLINE_RULE_NOT_APPLICABLE', 'blocking', 'Pas d’arbre limite pour cette méthode', 'borderlineTreeRule'));
  } else if (br === 'not_applicable') {
    out.push(issue('BORDERLINE_RULE_MISSING', 'blocking', 'Règle des arbres limites requise pour une méthode par placette', 'borderlineTreeRule'));
  }

  if (v.minDbhCm !== null && !positive(v.minDbhCm)) out.push(issue('MIN_DBH_INVALID', 'blocking', 'Seuil de recensement invalide', 'minDbhCm'));
  if (v.dbhClasses !== null) out.push(...validateDbhClassScheme(v.dbhClasses));

  if (v.hdomDefinition !== null) {
    const h = v.hdomDefinition;
    if (h.sourceRef.ref.length === 0) out.push(issue('HDOM_SOURCE_MISSING', 'blocking', 'Définition de Hdom sans source', 'hdomDefinition.sourceRef'));
    if (h.rule.kind === 'largest_n_per_ha' && !positive(h.rule.nPerHa)) {
      out.push(issue('HDOM_N_INVALID', 'blocking', 'Nombre de tiges par hectare de la définition invalide', 'hdomDefinition.rule.nPerHa'));
    }
    if (v.heightMeasurement.mode === 'none') {
      out.push(issue('HDOM_WITHOUT_HEIGHTS', 'blocking', 'Définition de Hdom présente mais aucune mesure de hauteur prévue', 'heightMeasurement'));
    }
    if (h.rule.kind === 'designated_trees' && !['designated_trees', 'all_trees'].includes(v.heightMeasurement.mode)) {
      out.push(issue('HDOM_DESIGNATED_INCOMPATIBLE', 'blocking', 'Hdom par arbres désignés exige leur mesure de hauteur', 'heightMeasurement'));
    }
  }

  if (v.speciesRecorded.mode === 'list' && v.speciesRecorded.codes.length === 0) {
    out.push(issue('SPECIES_LIST_EMPTY', 'blocking', 'Liste d’essences relevées vide', 'speciesRecorded'));
  }
  if (v.customExpansion !== undefined && v.samplingMethod !== 'custom') {
    out.push(issue('CUSTOM_EXPANSION_UNEXPECTED', 'blocking', 'Formule personnalisée sur un protocole non personnalisé', 'customExpansion'));
  }
  if (v.customExpansion !== undefined) {
    v.customExpansion.variables.forEach((cv, i) => {
      if (cv.source.scope === 'tree' && cv.source.field === 'dbhCm' && !isUnitOfKind(cv.unit, 'length')) {
        out.push(issue('CUSTOM_VARIABLE_UNIT', 'blocking', `Unité incohérente pour ${cv.name}`, `customExpansion.variables[${i}]`));
      }
    });
  }
  out.push(...validateEstimator(v.estimator, v.samplingMethod));
  return out;
}

/** Une version n'est utilisable pour calculer que si elle est ACTIVE et sans erreur bloquante. */
export function protocolUsability(v: InventoryProtocolVersion): { usable: true } | { usable: false; issues: Issue[] } {
  const issues = validateProtocolVersion(v);
  if (v.status !== 'ACTIVE') {
    issues.unshift(issue('PROTOCOL_NOT_ACTIVE', 'blocking', `Version de protocole au statut ${v.status} : non utilisable pour un calcul`, 'status'));
  }
  return hasBlocking(issues) ? { usable: false, issues } : { usable: true };
}
