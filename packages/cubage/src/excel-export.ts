/**
 * 5D-D2c lot G2 — fichiers de restitution pour Excel en français (décision de François du 2026-12-07 : fichiers CSV et texte,
 * ni écran ni API). Module PUR : il ne calcule rien, il met en forme les résultats déjà produits par les moteurs
 * (inventaire au compas, cubage, restitution G1, volumes par UG F2).
 *
 * Format retenu (Excel français) :
 * - UTF-8 avec marque d'ordre d'octets (BOM), sans laquelle Excel lit mal les accents ; fins de ligne CRLF ;
 * - séparateur « ; » et virgule décimale ; volumes à trois décimales exactement (D2C-D9), sans séparateur de milliers (une
 *   espace insécable empêcherait Excel de lire le nombre) ;
 * - une valeur non évaluable n'est JAMAIS écrite comme un nombre : cellule de valeur vide, statut « NON ÉVALUABLE » et motif
 *   dans les colonnes voisines (un volume inconnu n'est jamais 0) ;
 * - toute cellule de texte commençant par = + - @ est préfixée d'une apostrophe (Excel l'exécuterait comme une formule) ;
 * - chaque fichier rappelle la méthode, sa version, la définition exacte du volume, son statut et ses limites (fichier
 *   `lisez-moi.txt` et fichier `methodes.csv`).
 */
import type { CaliperResult, NormalizedTree } from '@foret/caliper-inventory';
import { formatVolumeNumber } from './display.ts';
import type { CubageResult } from './engine.ts';
import { convertToStacked, PARTIAL_LIMITS, type StackedConversionCoefficient, type VolumeSummary, type VolumeSummaryValue } from './restitution.ts';
import type { VolumeDefinition, VolumeMethodVersion } from './types.ts';
import type { UnitVolumes } from './units.ts';
import { SUGGESTION_VERDICT_LABEL, type UnitSuggestionReport } from './unit-suggestions.ts';

export const EXCEL_EXPORT_SPEC = 'cubage-excel-export/1';
const BOM = '﻿';
const EOL = '\r\n';

/** Cellule de texte : guillemets si nécessaire ; apostrophe devant un début de formule. */
export function csvText(s: string): string {
  const t = /^[=+\-@\t\r]/.test(s) ? `'${s}` : s;
  return /[;"\r\n]/.test(t) ? `"${t.replace(/"/g, '""')}"` : t;
}

/** Volume lisible par Excel en français : « 1254,320 » (trois décimales, virgule, sans séparateur de milliers). */
export function csvVolume(value: number): string {
  return formatVolumeNumber(value).replace(/[   ]/g, '');
}

/** Nombre mesuré restitué tel quel (aucun arrondi), virgule décimale. */
export function csvMeasure(value: number | null | undefined): string {
  return value === null || value === undefined || !Number.isFinite(value) ? '' : String(value).replace('.', ',');
}

export function csvFile(header: readonly string[], rows: readonly (readonly string[])[]): string {
  return BOM + [header.map(csvText).join(';'), ...rows.map((r) => r.join(';'))].join(EOL) + EOL;
}

/** Trois cellules : valeur ; statut ; motif. Jamais de nombre pour une valeur non évaluable. */
function valueCells(v: VolumeSummaryValue): string[] {
  return v.status === 'COMPUTED' ? [csvVolume(v.value), 'CALCULÉ', ''] : ['', 'NON ÉVALUABLE', csvText(v.reason)];
}

/** Lot G2b : trois cellules en stères (valeur ; statut ; motif) ; une conversion d'un total partiel est partielle. */
function stackedCells(v: VolumeSummaryValue, partial: boolean, c: StackedConversionCoefficient): string[] {
  const st = convertToStacked(v, partial, c);
  if (st.status !== 'CONVERTED') return ['', 'NON ÉVALUABLE', csvText([st.reason, ...st.missing].join(' : '))];
  return [csvVolume(st.value), st.partial ? 'PARTIEL' : 'CALCULÉ', ''];
}
const DIRECTION: Record<string, string> = { STERE_PER_M3: 'stères par m³ de bois plein', M3_PER_STERE: 'm³ de bois plein par stère' };

const BARK: Record<string, string> = { OVER_BARK: 'sur écorce', UNDER_BARK: 'sous écorce', UNSPECIFIED: 'écorce non précisée' };
export function definitionText(d: VolumeDefinition | null): string {
  if (d === null) return 'définition non disponible';
  const cut = d.topCut.kind === 'DIAMETER' ? `découpe ${String(d.topCut.valueCm).replace('.', ',')} cm` : d.topCut.kind === 'OTHER' ? `découpe : ${d.topCut.description}` : 'découpe non déclarée';
  return `${d.sourceLabel} (${d.kind}, ${BARK[d.bark] ?? d.bark}, ${cut}, unité ${d.unit})`;
}

const speciesText = (t: NormalizedTree | undefined): string => (t === undefined ? '' : t.species.kind === 'SPECIES' ? t.species.code : t.species.kind === 'SPECIES_MISSING' ? 'essence absente' : `essence inconnue : ${t.species.raw}`);
const groupText = (s: VolumeSummary): string => (s.group.kind === 'total' ? 'Total' : s.group.kind === 'species' ? `Essence ${s.group.key}` : s.group.kind === 'class' ? `Classe ${s.group.code}` : `Essence ${s.group.key}, classe ${s.group.code}`);

export interface ExcelExportInput {
  readonly campaign: string;
  readonly inventory: CaliperResult;
  readonly cubage: CubageResult;
  readonly summaries: readonly VolumeSummary[];
  readonly units: UnitVolumes;
  readonly methods: readonly VolumeMethodVersion[];
  /** Constats de correspondance base → moteurs (F2), restitués dans le lisez-moi. */
  readonly correspondenceIssues: readonly string[];
  /**
   * Lot G2b (D2C-D10, décision du 2026-12-08) : coefficient de conversion en stères CHOISI par le gestionnaire. Absent : aucune
   * colonne en stères (fichiers du lot G2 inchangés). Présent : colonnes en stères dans synthese.csv et ug.csv, coefficient
   * restitué en entier (lisez-moi, conversion-steres.csv). Jamais de coefficient par défaut.
   */
  readonly stackedCoefficient?: StackedConversionCoefficient;
  /**
   * Lot F3 (décision du 2026-12-08) : groupes 0011 confirmés présentés comme SUGGESTIONS, comparés au rattachement 0040 qui fait
   * référence. Aucune suggestion : fichiers inchangés. Sinon : fichier suggestions-ug.csv et rappel dans le lisez-moi.
   */
  readonly unitSuggestions?: UnitSuggestionReport;
}
export interface ExcelFile { readonly name: string; readonly content: string }

/** Fichiers produits, dans un ordre fixe : lisez-moi, synthèse, UG, arbres, méthodes. */
export function campaignExcelFiles(x: ExcelExportInput): ExcelFile[] {
  const files: ExcelFile[] = [];
  const cub = x.cubage.status === 'COMPUTED' ? x.cubage : null;
  const trees = new Map((x.inventory.status === 'COMPUTED' ? x.inventory.trees : []).map((t) => [t.id, t]));
  const methodById = new Map(x.methods.map((m) => [m.id, m]));

  const readme: string[] = [
    `Campagne ${x.campaign} — restitution des volumes (${EXCEL_EXPORT_SPEC})`, '',
    'Fichiers : synthese.csv (total, essences, classes), ug.csv (unités de gestion), arbres.csv (volume de chaque arbre),',
    'methodes.csv (méthodes de cubage utilisées : version, définition du volume, droits, statut).', '',
    `Lecture dans Excel : séparateur « ; », virgule décimale, volumes à trois décimales, en m³ de bois plein${x.stackedCoefficient === undefined ? ' (jamais en stères)' : ''}.`,
    ...(x.stackedCoefficient === undefined ? [] : [
      'Colonnes « (st) » : stères (volume apparent de bois empilé), calculés à partir des m³ avec le coefficient CHOISI par le',
      'gestionnaire, décrit ci-dessous et dans conversion-steres.csv. Le stère n’est pas un m³ : les deux ne s’additionnent pas.',
      `Coefficient : ${csvMeasure(x.stackedCoefficient.value)} ${DIRECTION[x.stackedCoefficient.direction] ?? x.stackedCoefficient.direction} ; source : ${x.stackedCoefficient.source} ;`,
      `contexte : ${x.stackedCoefficient.context} ; justification : ${x.stackedCoefficient.justification} ; choisi par ${x.stackedCoefficient.chosenBy} le ${x.stackedCoefficient.chosenAt}.`,
    ]),
    'Une cellule de valeur vide avec le statut « NON ÉVALUABLE » signifie que la valeur est inconnue, avec son motif : ce n’est',
    'jamais un zéro.', '',
    'Limites :',
    `- « ${'PARTIEL'} » : ${PARTIAL_LIMITS.PARTIAL_TOTAL_NOT_STAND_VOLUME}.`,
    `- ${PARTIAL_LIMITS.NO_PER_HA_WHEN_PARTIAL}.`,
    `- ${PARTIAL_LIMITS.UNKNOWN_IS_NOT_ZERO}.`,
    '- Le volume total d’une UG n’est calculé que sur une surface validée explicitement.',
    '- La nature du volume restitué (R-08) reste une question ouverte : lire la définition de chaque méthode.',
    '- Aucune valeur de barème n’est écrite dans ces fichiers : seulement les volumes calculés et la description des méthodes',
    '  (un barème tiré d’un ouvrage protégé reste à usage interne, Q-T6).', '',
  ];
  if (cub === null) readme.push(`Cubage : NON CALCULÉ (${x.cubage.issues.filter((i) => i.severity === 'blocking').map((i) => i.code).join(', ') || 'motif non précisé'}).`);
  else {
    readme.push(cub.referenceEligibility.eligible
      ? 'Statut : admissible comme volume de référence (toutes les conditions des lots C et F sont réunies).'
      : `Statut : SIMULATION, pas un volume de référence (${cub.referenceEligibility.reasons.join(', ')}).`);
    for (const i of cub.issues.filter((i) => i.severity !== 'info')) readme.push(`Avertissement : ${i.message} (${i.code}).`);
  }
  readme.push(`Correspondances base → moteurs non établies : ${x.correspondenceIssues.length === 0 ? 'aucune' : x.correspondenceIssues.join(', ')}.`);
  const sug = x.unitSuggestions !== undefined && x.unitSuggestions.rows.length > 0 ? x.unitSuggestions : null;
  if (sug !== null) {
    readme.push('', 'Suggestions d’UG (suggestions-ug.csv) : rattachements placette → UG confirmés autrefois (groupes d’affectation de la',
      'migration 0011), présentés à titre de SUGGESTION. Seul le rattachement 0040 décidé par placette sert aux volumes ; une',
      'divergence est signalée, jamais corrigée automatiquement.',
      `Constats : ${sug.counts.concordant} concordante(s), ${sug.counts.divergent} divergente(s), ${sug.counts.noLink} sans rattachement 0040.`);
  }
  files.push({ name: 'lisez-moi.txt', content: BOM + readme.join(EOL) + EOL });

  files.push({ name: 'synthese.csv', content: csvFile(
    ['Groupe', 'Restitution', 'Volume (m³)', 'Statut du volume', 'Motif', 'Volume à l’hectare (m³/ha)', 'Statut à l’hectare', 'Motif à l’hectare', 'Arbres inventoriés', 'Arbres cubés', 'Arbres non cubés', 'Limites',
      ...(x.stackedCoefficient === undefined ? [] : ['Volume empilé (st)', 'Statut en stères', 'Motif en stères'])],
    x.summaries.map((s) => [csvText(groupText(s)), csvText(s.label), ...valueCells(s.volume), ...valueCells(s.volumePerHa), String(s.inventoried), String(s.cubed), String(s.notCubed), csvText(s.limits.join(', ')),
      ...(x.stackedCoefficient === undefined ? [] : stackedCells(s.volume, s.status === 'PARTIAL', x.stackedCoefficient))]),
  ) });

  const stNe = (why: string): string[] => (x.stackedCoefficient === undefined ? [] : ['', 'NON ÉVALUABLE', csvText(why)]);
  files.push({ name: 'ug.csv', content: csvFile(
    ['UG', 'Restitution', 'Placettes', 'Volume à l’hectare (m³/ha)', 'Statut à l’hectare', 'Motif à l’hectare', 'Volume total (m³)', 'Statut du total', 'Motif du total', 'Arbres inventoriés', 'Arbres cubés', 'Remarques',
      ...(x.stackedCoefficient === undefined ? [] : ['Volume total empilé (st)', 'Statut en stères', 'Motif en stères'])],
    x.units.status === 'COMPUTED'
      ? [...x.units.units.map((u) => [csvText(u.unitRef), csvText(u.label), String(u.plots.length), ...valueCells(u.volumePerHa), ...valueCells(u.volumeTotal), String(u.inventoried), String(u.cubed), csvText(u.notes.join(', ')),
          ...(x.stackedCoefficient === undefined ? [] : stackedCells(u.volumeTotal, u.status === 'PARTIAL', x.stackedCoefficient))]),
        ...(x.units.unassignedPlots.length > 0 ? [[csvText('Placettes sans UG'), '', String(x.units.unassignedPlots.length), '', 'NON ÉVALUABLE', 'PLOT_WITHOUT_UNIT', '', 'NON ÉVALUABLE', 'PLOT_WITHOUT_UNIT', '', '', csvText(x.units.unassignedPlots.join(', ')), ...stNe('PLOT_WITHOUT_UNIT')]] : [])]
      : [[csvText('Toutes'), '', '', '', 'NON ÉVALUABLE', csvText(x.units.reasons.join(', ')), '', 'NON ÉVALUABLE', csvText(x.units.reasons.join(', ')), '', '', '', ...stNe(x.units.reasons.join(', '))]],
  ) });

  files.push({ name: 'arbres.csv', content: csvFile(
    ['Arbre', 'Placette', 'Essence', 'Diamètre (cm)', 'Hauteur totale (m)', 'Volume (m³)', 'Statut', 'Motif', 'Origine', 'Méthode', 'Définition du volume'],
    (cub?.trees ?? []).filter((v) => v.status !== 'OUT_OF_POPULATION').map((v) => {
      const t = trees.get(v.treeId);
      const head = [csvText(v.treeId), csvText(t?.plotId ?? ''), csvText(speciesText(t)), csvMeasure(t?.dbh.status === 'AVAILABLE' ? t.dbh.valueCm : null), csvMeasure(t?.totalHeightM)];
      if (v.status === 'COMPUTED') return [...head, csvVolume(v.volumeM3), 'CALCULÉ', '', v.origin === 'MANUAL' ? 'volume saisi' : 'méthode', csvText(v.methodRef ?? ''), csvText(definitionText(v.definition))];
      if (v.status === 'NON_EVALUABLE') return [...head, '', 'NON ÉVALUABLE', csvText(v.reason), '', csvText(v.methodRef ?? ''), ''];
      return head;
    }),
  ) });

  files.push({ name: 'methodes.csv', content: csvFile(
    ['Référence', 'Code', 'Version', 'Nom', 'Famille', 'Définition du volume', 'Cycle de vie', 'Niveau scientifique', 'Statut scientifique', 'Droits', 'Diffusion', 'Source', 'Empreinte du contenu'],
    (cub?.methodsUsed ?? []).map((u) => {
      const m = methodById.get(u.id);
      return [csvText(u.ref), csvText(m?.methodCode ?? ''), m === undefined ? '' : String(m.version), csvText(m?.name ?? ''), csvText(u.family), csvText(definitionText(u.definition)), csvText(u.lifecycle),
        csvText(u.scientificLevel), csvText(u.scientificStatus), csvText(u.rightsStatus), csvText(m?.rights.diffusion ?? ''), csvText(m?.sourceDocument ?? ''), u.contentHash];
    }),
  ) });
  if (x.stackedCoefficient !== undefined) {
    const c = x.stackedCoefficient;
    files.push({ name: 'conversion-steres.csv', content: csvFile(
      ['Coefficient', 'Sens', 'Source', 'Contexte', 'Justification', 'Choisi par', 'Choisi le'],
      [[csvMeasure(c.value), csvText(DIRECTION[c.direction] ?? c.direction), csvText(c.source), csvText(c.context), csvText(c.justification), csvText(c.chosenBy), csvText(c.chosenAt)]],
    ) });
  }
  if (sug !== null) {
    files.push({ name: 'suggestions-ug.csv', content: csvFile(
      ['Placette', 'Groupe 0011', 'Niveau', 'Objet', 'UG suggérée', 'Rattachement 0040 en vigueur', 'Constat', 'Détail', 'Décidé le', 'Note de décision'],
      sug.rows.map((r) => [csvText(r.plotId), csvText(r.groupId), r.level === 'management_unit' ? 'UG' : 'version d’UG', csvText(r.purpose), csvText(r.target), csvText(r.link ?? ''),
        SUGGESTION_VERDICT_LABEL[r.verdict], csvText(r.detail ?? ''), csvText(r.decidedAt ?? ''), csvText(r.decisionNote ?? '')]),
    ) });
  }
  return files;
}
