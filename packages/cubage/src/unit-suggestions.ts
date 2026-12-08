/**
 * 5D-D2c lot F3 — groupes d'affectation de la migration 0011 présentés comme SUGGESTIONS à côté du rattachement placette → UG
 * de la migration 0040 (décision de François du 2026-12-08, § 4 quinquies du registre) :
 *
 * - le rattachement 0040 (décision humaine par placette, version d'UG) fait RÉFÉRENCE pour les volumes ; il n'est jamais
 *   modifié ni complété par ce module ;
 * - seuls les groupes 0011 CONFIRMÉS (décision humaine) et EN VIGUEUR (non remplacés), portant sur une PLACETTE, au niveau UG
 *   (`management_unit`) ou version d'UG (`management_unit_version`), sont présentés ; les hypothèses candidates, ambiguës ou
 *   inconnues ne le sont jamais ;
 * - chaque suggestion est comparée au rattachement 0040 en vigueur de la même placette : CONCORDANTE, DIVERGENTE (avec le
 *   détail) ou SANS RATTACHEMENT 0040 ; une divergence est SIGNALÉE, jamais corrigée ; aucune affectation n'est créée ;
 * - placette rattachée sans suggestion : rien à signaler (aucune ligne).
 * Module pur : aucune base, aucun volume.
 */

export const UNIT_SUGGESTION_SPEC = 'cubage-unit-suggestions/1';

/** Une suggestion 0011 telle qu'exportée, avec le rattachement 0040 en vigueur de la même placette (ou `null`). */
export interface UnitSuggestionInput {
  readonly plotId: string;
  readonly groupId: string;
  readonly level: string;
  readonly status: string;
  readonly purpose: string;
  readonly targetUnitId: string | null;
  readonly targetUnitCode: string | null;
  readonly targetVersionId: string | null;
  readonly targetVersionLabel: string | null;
  readonly decidedAt: string | null;
  readonly decisionNote: string | null;
  readonly linkVersionId: string | null;
  readonly linkUnitId: string | null;
  readonly linkVersionLabel: string | null;
}

export type UnitSuggestionVerdict = 'CONCORDANT' | 'DIVERGENT' | 'NO_0040_LINK';

export interface UnitSuggestionRow {
  readonly plotId: string;
  readonly groupId: string;
  readonly level: 'management_unit' | 'management_unit_version';
  readonly purpose: string;
  readonly target: string;
  readonly link: string | null;
  readonly verdict: UnitSuggestionVerdict;
  /** Motif de la divergence (OTHER_UNIT, SAME_UNIT_OTHER_VERSION, OTHER_VERSION) ; `null` sinon. */
  readonly detail: string | null;
  readonly decidedAt: string | null;
  readonly decisionNote: string | null;
}

export interface UnitSuggestionReport {
  readonly spec: typeof UNIT_SUGGESTION_SPEC;
  readonly rows: readonly UnitSuggestionRow[];
  /** Lignes écartées (non confirmées, autre niveau, cible incohérente) avec leur motif : jamais présentées comme suggestions. */
  readonly ignored: readonly { readonly groupId: string; readonly reason: string }[];
  readonly counts: { readonly concordant: number; readonly divergent: number; readonly noLink: number };
}

const cmp = (a: string, b: string): number => (a < b ? -1 : a > b ? 1 : 0);

export function compareUnitSuggestions(inputs: readonly UnitSuggestionInput[]): UnitSuggestionReport {
  const rows: UnitSuggestionRow[] = [];
  const ignored: { groupId: string; reason: string }[] = [];
  for (const s of inputs) {
    if (s.status !== 'confirmed') { ignored.push({ groupId: s.groupId, reason: `NOT_CONFIRMED:${s.status}` }); continue; }
    if (s.level !== 'management_unit' && s.level !== 'management_unit_version') { ignored.push({ groupId: s.groupId, reason: `LEVEL_NOT_UNIT:${s.level}` }); continue; }
    const byVersion = s.level === 'management_unit_version';
    const targetId = byVersion ? s.targetVersionId : s.targetUnitId;
    if (targetId === null || (byVersion ? s.targetUnitId === null : s.targetVersionId !== null)) {
      ignored.push({ groupId: s.groupId, reason: 'TARGET_INCONSISTENT_WITH_LEVEL' });
      continue;
    }
    const target = (byVersion ? s.targetVersionLabel : s.targetUnitCode) ?? targetId;
    let verdict: UnitSuggestionVerdict;
    let detail: string | null = null;
    if (s.linkVersionId === null) verdict = 'NO_0040_LINK';
    else if (byVersion) {
      if (s.linkVersionId === s.targetVersionId) verdict = 'CONCORDANT';
      else { verdict = 'DIVERGENT'; detail = s.linkUnitId !== null && s.linkUnitId === s.targetUnitId ? 'SAME_UNIT_OTHER_VERSION' : 'OTHER_VERSION'; }
    } else if (s.linkUnitId !== null && s.linkUnitId === s.targetUnitId) verdict = 'CONCORDANT';
    else { verdict = 'DIVERGENT'; detail = 'OTHER_UNIT'; }
    rows.push({
      plotId: s.plotId, groupId: s.groupId, level: s.level, purpose: s.purpose, target,
      link: s.linkVersionId === null ? null : (s.linkVersionLabel ?? s.linkVersionId), verdict, detail, decidedAt: s.decidedAt, decisionNote: s.decisionNote,
    });
  }
  rows.sort((a, b) => cmp(a.plotId, b.plotId) || cmp(a.groupId, b.groupId));
  // Un groupe ambigu a plusieurs cibles : une seule ligne écartée par groupe et par motif.
  const seen = new Set<string>();
  const ignoredOnce = ignored.filter((x) => { const k = `${x.groupId}|${x.reason}`; if (seen.has(k)) return false; seen.add(k); return true; });
  ignoredOnce.sort((a, b) => cmp(a.groupId, b.groupId) || cmp(a.reason, b.reason));
  return {
    spec: UNIT_SUGGESTION_SPEC, rows, ignored: ignoredOnce,
    counts: {
      concordant: rows.filter((r) => r.verdict === 'CONCORDANT').length,
      divergent: rows.filter((r) => r.verdict === 'DIVERGENT').length,
      noLink: rows.filter((r) => r.verdict === 'NO_0040_LINK').length,
    },
  };
}

export const SUGGESTION_VERDICT_LABEL: Readonly<Record<UnitSuggestionVerdict, string>> = {
  CONCORDANT: 'CONCORDANTE',
  DIVERGENT: 'DIVERGENTE',
  NO_0040_LINK: 'SANS RATTACHEMENT 0040',
};
