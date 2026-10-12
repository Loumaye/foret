/**
 * 5D-C2d — rendu texte (français) de la restitution, pour une lecture par un gestionnaire forestier.
 * Pur : n'ajoute aucune donnée ; chaque ligne provient de la vue construite par buildRestitution.
 */
import type { PedoRestitution, Provenance, ResultView, TopographyPointView } from './types.ts';

function provenanceLine(p: Provenance): string {
  const parts: string[] = [`source : ${p.sourceKind.label}`];
  if (p.sourceLocator !== null) parts.push(`référence : ${p.sourceLocator}`);
  if (p.hasSourceAttachment) parts.push('pièce jointe liée');
  if (p.observedOn !== null) parts.push(`observé le ${p.observedOn}`);
  if (p.dateAsWritten !== null) parts.push(`date telle qu'écrite : « ${p.dateAsWritten} »`);
  if (p.visit !== null) {
    parts.push(`visite ${p.visit.id}${p.visit.revisionNo === null ? '' : `, révision ${p.visit.revisionNo}`}`
      + `${p.visit.observedOn === null ? '' : ` du ${p.visit.observedOn}`}${p.visit.observerAsWritten === null ? '' : ` (observateur : ${p.visit.observerAsWritten})`}`);
  }
  if (p.authorAsWritten !== null) parts.push(`auteur tel qu'écrit : ${p.authorAsWritten}`);
  if (p.managementUnit !== null) parts.push(`unité de gestion ${p.managementUnit}`);
  parts.push(`saisi le ${p.recordedAt}${p.recordedByName === null ? '' : ` par ${p.recordedByName}`}`);
  parts.push(`confiance ${p.confidence.label}`);
  return parts.join(' ; ');
}

function resultLines(r: ResultView): string[] {
  const head = `    - ${r.quantity.label} : ${r.display} [statut ${r.status.code}${r.reason === null ? '' : ` ; motif ${r.reason.code}`}]`;
  const lines = [head];
  if (r.precision !== null) lines.push(`      précision : ${r.precision}`);
  if (r.missingCriteria.length > 0) lines.push(`      critère(s) manquant(s) : ${r.missingCriteria.join(', ')}`);
  lines.push(`      méthode : ${r.method.label} ; moteur ${r.engine.name} ${r.engine.version}`);
  lines.push(`      exécution ${r.run.id} du ${r.run.runAt} ; paramètres explicites : ${JSON.stringify(r.run.parameters)}`);
  lines.push(`      donnée source : relevé ${r.source.recordId}${r.source.versionNo === null ? '' : ` (version ${r.source.versionNo})`}`
    + ` — valeur enregistrée ${r.source.valueAsRecorded ?? 'absente'} ${r.source.unitAsRecorded ?? ''}`.trimEnd()
    + `${r.source.measurementMethod === null ? '' : ` (${r.source.measurementMethod})`}${r.conversion === null ? '' : ` ; conversion ${r.conversion}`}`);
  lines.push(`      empreintes : entrées ${r.inputsHash ?? '—'} ; calcul ${r.calculationFingerprint ?? '—'}`);
  if (r.state === 'HISTORICAL') lines.push(`      clos le ${r.supersededAt ?? '?'}`);
  if (r.correctionReason !== null) lines.push(`      remplace le résultat ${r.supersedesId ?? '?'} : ${r.correctionReason}`);
  return lines;
}

function pointLines(p: TopographyPointView, n: number): string[] {
  const out = [`Point de relevé topographique n° ${n} (lignée ${p.lineageId})`];
  for (const v of p.versions) {
    out.push(`  Version ${v.versionNo} — ${v.state === 'ACTIVE' ? 'EN VIGUEUR' : `HISTORIQUE (close le ${v.supersededAt ?? '?'})`} — relevé ${v.id}`);
    if (v.correctionReason !== null) out.push(`    correction de ${v.supersedesId ?? '?'} : ${v.correctionReason}`);
    out.push(`    Pente relevée : ${v.slope.display}${v.slope.valueAsRecorded === null ? '' : ` — unité d'origine : ${v.slope.unit.label} ; mesure : ${v.slope.measurementMethod.label}`}`);
    out.push(`    ${provenanceLine(v.provenance)}`);
    if (v.recordNumberAsWritten !== null) out.push(`    numéro de relevé tel qu'écrit : ${v.recordNumberAsWritten}`);
    if (v.locationAsWritten !== null) out.push(`    lieu tel qu'écrit : ${v.locationAsWritten}`);
    for (const r of v.otherRaw) out.push(`    ${r.label} : ${r.value}`);
    if (v.soilObservationId !== null) out.push(`    observation de sol liée : ${v.soilObservationId}`);
  }
  out.push(`  État du calcul : ${p.calculationState.label} [${p.calculationState.code}]`);
  out.push(`  Résultats actifs (${p.activeResults.length}) :`);
  for (const r of p.activeResults) out.push(...resultLines(r));
  if (p.activeResults.length === 0) out.push('    aucun');
  out.push(`  Résultats historiques clos (${p.historicalResults.length}) :`);
  for (const r of p.historicalResults) out.push(...resultLines(r));
  if (p.historicalResults.length === 0) out.push('    aucun');
  return out;
}

export function renderRestitutionText(r: PedoRestitution): string {
  const out: string[] = [
    'RESTITUTION PÉDOLOGIQUE — LECTURE SEULE',
    `Propriété : ${r.property.name} (${r.property.id})`,
    '',
    ...r.notices.map((n) => `! ${n}`),
    '',
    `Points de relevé topographique : ${r.counts.topographyPoints} (${r.counts.topographyVersions} versions) ; résultats actifs : ${r.counts.activeResults}`
      + ` (dont ${r.counts.nonEvaluableActive} NON_EVALUABLE) ; résultats historiques : ${r.counts.historicalResults} ; observations de sol : ${r.counts.soilObservationPoints}`,
    '',
  ];
  r.topographyPoints.forEach((p, i) => out.push(...pointLines(p, i + 1), ''));
  r.soilObservationPoints.forEach((s, i) => {
    out.push(`Observation de sol n° ${i + 1} (lignée ${s.lineageId})`);
    for (const v of s.versions) {
      out.push(`  Version ${v.versionNo} — ${v.state === 'ACTIVE' ? 'EN VIGUEUR' : `HISTORIQUE (close le ${v.supersededAt ?? '?'})`} — observation ${v.id}`);
      if (v.correctionReason !== null) out.push(`    correction : ${v.correctionReason}`);
      out.push(`    Type : ${v.observationType.label}${v.labelAsWritten === null ? '' : ` ; repère tel qu'écrit : ${v.labelAsWritten}`}`);
      out.push(`    ${provenanceLine(v.provenance)}`);
      for (const x of v.raw) out.push(`    ${x.label} : ${x.value}`);
      for (const h of v.horizons) {
        out.push(`    Horizon ${h.order} (${h.state === 'ACTIVE' ? 'en vigueur' : 'historique'}) : ${h.depth}`);
        for (const x of h.raw) out.push(`      ${x.label} : ${x.value}`);
        if (h.correctionReason !== null) out.push(`      correction : ${h.correctionReason}`);
      }
    }
    out.push('');
  });
  return out.join('\n');
}
