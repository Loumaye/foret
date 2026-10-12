#!/usr/bin/env python3
"""
Couche de comparaison 4C (Excel / PSG ↔ moteur). Ne modifie aucun résultat : elle lit les résultats en base et
décide seulement si deux valeurs portent sur le même SUJET.

- Excel ↔ moteur : le sujet d'une cellule Excel est reconstitué depuis ses formules (traçage jusqu'aux cellules
  de comptage et à leurs colonnes imprimées). Comparaison faite seulement si ce sujet est exactement un ensemble
  que le moteur publie tel quel (un seul libellé tel qu'écrit, ou toutes les colonnes) ; un regroupement de
  libellés n'est pas publié par le moteur sans interprétation confirmée → NOT_COMPARABLE / SUBJECT_IS_LABEL_GROUP.
- PSG ↔ moteur : le sujet d'un chiffre du PSG (essence, groupe, total ?) et le rattachement strate → type ne sont
  pas confirmés → NOT_COMPARABLE / SUBJECT_UNCONFIRMED, toujours sans écart ni verdict. Les hypothèses de sujet
  (tirées du texte du PSG et des interprétations candidates) et les valeurs moteur correspondantes sont affichées
  pour information.
Usage : python3 comparison_4c.py <out4b> <out4c>
"""
import csv, json, re, sys, unicodedata
from collections import defaultdict

B, O = sys.argv[1], sys.argv[2]
rd = lambda p: list(csv.DictReader(open(p, newline='')))
manifest = {(r['sheet'], r['cell']): r for r in rd(f'{B}/manifest.csv')}
plots, pcols = rd(f'{B}/plots.csv'), rd(f'{B}/plot_columns.csv')
res = rd(f'{O}/db/db4c_results.csv')
declared = rd(f'{O}/db/db4c_declared_values.csv')
groups, interp = rd(f'{B}/db/db_groups.csv'), rd(f'{B}/db/db_interpretations.csv')

def colnum(s):
    n = 0
    for ch in s: n = n * 26 + ord(ch) - 64
    return n
def colname(n):
    s = ''
    while n: n, r = divmod(n - 1, 26); s = chr(65 + r) + s
    return s

# Blocs de fiche et colonnes imprimées (classeur)
blocks = []
for p in plots:
    sh, rng = p['source_locator'].split('!')
    m = re.fullmatch(r'([A-Z]+)(\d+):([A-Z]+)(\d+)', rng)
    blocks.append((sh, int(m.group(2)), int(m.group(4)), p['plot_key'], p['stratum']))
colabel = {}
for c in pcols:
    for loc in c['source_locator'].split(';'):
        sh, cell = loc.split('!')
        colabel[(c['plot_key'], re.match(r'[A-Z]+', cell).group(0))] = c['species_label']
def block_of(sh, row):
    for b in blocks:
        if b[0] == sh and b[1] <= row <= b[2]: return b
    return None

REF = re.compile(r"(?<![A-Z!])\$?([A-Z]{1,3})\$?(\d+)(?::\$?([A-Z]{1,3})\$?(\d+))?")
def trace(sh, cell, seen=None):
    """Libellés imprimés atteints par la formule d'une cellule : {libellé: nb de cellules feuilles}."""
    seen = set() if seen is None else seen
    out = defaultdict(int)
    if (sh, cell) in seen: return out
    seen.add((sh, cell))
    raw = manifest.get((sh, cell), {}).get('raw', '')
    if raw.startswith('='):
        if '!' in raw: out['__CROSS_SHEET__'] += 1
        for m in REF.finditer(raw.upper().replace('SUM(', '(')):
            c1, r1 = colnum(m.group(1)), int(m.group(2))
            c2, r2 = (colnum(m.group(3)), int(m.group(4))) if m.group(3) else (c1, r1)
            for c in range(min(c1, c2), max(c1, c2) + 1):
                for r in range(min(r1, r2), max(r1, r2) + 1):
                    for k, v in trace(sh, f'{colname(c)}{r}', seen).items(): out[k] += v
        return out
    b = block_of(sh, int(re.search(r'\d+', cell).group(0)))
    if b is not None:
        lab = colabel.get((b[3], re.match(r'[A-Z]+', cell).group(0)))
        if lab is not None: out[(lab, b[3])] += 1   # cellule de comptage (vide = 0, D1) d'une colonne imprimée
    return out

R = defaultdict(list)
for r in res:
    if r['scope'] == 'stratum' and r['metric_code'] == 'n_ha' and not r['class_label']: R[(r['run_policy'], r['stratum'], r['estimator'], r['species_label'])].append(r)
def eng(stratum, label='', policy='strict', est='RATIO_SUM_N_SUM_AREA'):
    x = R.get((policy, stratum, est, label), [])
    if not x: return {'status': 'ABSENT', 'value': None, 'reason': 'LABEL_NOT_IN_STRATUM'}
    r = x[0]
    return {'status': r['status'], 'value': float(r['value']) if r['value'] else None, 'reason': r['reason_code'] or None, 'coverage': f"{r['plots_used']}/{r['plots_expected']}"}

rows = []
# ------------------------------------------------ Excel ↔ moteur
EXCEL = ['Futaie adulte de chêne!AE54', 'Futaie adulte de chêne!AB49', 'Jeune futaie de chêne chetif!Z46', 'Jeune futaie de chêne chetif!T64']
for loc in EXCEL:
    sh, cell = loc.split('!')
    lab = trace(sh, cell)
    labels = sorted({k[0] for k in lab if isinstance(k, tuple)})
    by_label = {l: sorted({k[1] for k in lab if isinstance(k, tuple) and k[0] == l}, key=lambda x: int(x.split('#')[1])) for l in labels}
    val = float(manifest[(sh, cell)]['cached'])
    e = {l: eng(sh, l) for l in labels}
    row = {'source': 'excel', 'ref': loc, 'value': val, 'unit': 'tiges/ha', 'formula': manifest[(sh, cell)]['raw'], 'stratum': sh,
           'subject': {'kind': 'labels', 'labels': labels, 'plots_by_label': by_label, 'basis': 'traced_from_excel_formulas', 'status': 'from_source'}, 'engine': e}
    if '__CROSS_SHEET__' in lab:
        row.update(status='NOT_COMPARABLE', reason='CROSS_SHEET_REFERENCE')
    elif len(labels) != 1:
        row.update(status='NOT_COMPARABLE', reason='SUBJECT_IS_LABEL_GROUP')
    elif e[labels[0]]['status'] != 'COMPUTED':
        row.update(status='NOT_COMPARABLE', reason=f"ENGINE_{e[labels[0]]['reason']}")
    else:
        row.update(status='COMPARED', reason=None, difference=e[labels[0]]['value'] - val)
    rows.append(row)

# ------------------------------------------------ PSG ↔ moteur
def norm(s): return ''.join(c for c in unicodedata.normalize('NFD', s.lower()) if unicodedata.category(c) != 'Mn')
WORDS = {'chene': ['quercus_petraea', 'quercus_robur'], 'merisier': ['prunus_avium'], 'chataignier': ['castanea_sativa'], 'robinier': ['robinia_pseudoacacia'],
         'hetre': ['fagus_sylvatica'], 'frene': ['fraxinus_excelsior'], 'douglas': ['pseudotsuga_menziesii'], 'charme': ['carpinus_betulus'], 'bouleau': ['betula_pendula'], 'aulne': []}
cand_species = defaultdict(set); cand_state = {}
for i in interp:
    if i['aspect'] == 'species': cand_species[i['label_as_written']].add(i['value'])
    if i['aspect'] == 'stem_state': cand_state[i['label_as_written']] = i['value']
strata_labels = defaultdict(set)
for k in R: strata_labels[k[1]].add(k[3])
type_strata = defaultdict(list)
for g in groups:
    if g['level'] == 'declared_stand': type_strata[g['targets']].append((g['stratum'], g['status'], g['rule_code']))
def words(text): return [w for w in WORDS if w in norm(text or '')]
for d in declared:
    t = d['type_code_as_written']
    w = words(d['subject_as_written']); basis = 'species_named_in_psg_sentence'
    if not w: w, basis = words(d['type_label']), 'species_named_in_psg_type_label'
    codes = {c for x in w for c in WORDS[x]}
    for st, gst, rule in type_strata.get(t, []) or [(None, None, None)]:
        hyp = []
        if st is not None:
            labs = sorted(l for l in strata_labels[st] if l and (cand_species.get(l, set()) & codes or any(norm(l).startswith(x) for x in w)))
            hyp.append({'kind': 'labels', 'labels': labs, 'basis': basis, 'words': w,
                        'engine': {l: {**eng(st, l), **({'stemState': cand_state[l]} if l in cand_state else {})} for l in labs}})
            hyp.append({'kind': 'all_labels', 'basis': 'psg_value_may_be_all_species', 'engine': {'(toutes colonnes)': eng(st, '')}})
        rows.append({'source': 'psg', 'ref': f"type {t} — {d['locator']}", 'type': t, 'type_label': d['type_label'], 'value': float(d['value']), 'value_as_written': d['quantity_as_written'],
                     'unit': d['unit_as_written'], 'qualifier': d['qualifier'], 'subject_as_written': d['subject_as_written'], 'stratum': st, 'stratum_mapping': f'{gst} ({rule})' if gst else 'aucun',
                     'subject_hypotheses': hyp, 'status': 'NOT_COMPARABLE', 'reason': 'SUBJECT_UNCONFIRMED' if st else 'NO_STRATUM_CANDIDATE'})

with open(f'{O}/comparison4c.jsonl', 'w') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
print(f"Comparaisons : {len(rows)} ({sum(r['status'] == 'COMPARED' for r in rows)} comparées, {sum(r['status'] == 'NOT_COMPARABLE' for r in rows)} non comparables)")
