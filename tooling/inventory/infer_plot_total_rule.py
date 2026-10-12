#!/usr/bin/env python3
"""
Vérifie, à partir du classeur seul (sorties de l'extracteur 4B), la règle « total d'une placette = somme des
colonnes d'essence imprimées sur la fiche » : chaque total Excel de ligne (classe), de colonne (essence) et
total général d'une fiche est recalculé à partir des cellules de comptage brutes de la même fiche.
La règle n'est proposée (`inferred_from_source`) pour une version de protocole que si :
  - au moins une fiche de cette version porte des totaux,
  - tous les totaux concordent avec la somme des comptages,
  - chaque formule de total de ligne couvre toutes les colonnes imprimées de la fiche, les éventuelles colonnes
    supplémentaires de la plage n'ayant ni en-tête ni comptage.
Écrit aussi un fichier SQL (inséré par combes-referentials.sql avant activation des versions) qui enregistre la
règle `plot_total_semantics = sum_of_printed_columns` avec `basis = inferred_from_source` et la preuve résumée,
seulement pour les versions où la concordance est totale.
Usage : python3 infer_plot_total_rule.py <out4b> <sortie.json> <sortie.sql>
"""
import csv, json, re, sys
from collections import defaultdict

B, OUT, SQL = sys.argv[1], sys.argv[2], sys.argv[3]
rd = lambda n: list(csv.DictReader(open(f'{B}/{n}', newline='')))
plots, tallies, cols, hist = rd('plots.csv'), rd('tallies.csv'), rd('plot_columns.csv'), rd('historical.csv')
wb = json.load(open(f'{B}/workbook.json'))

def colnum(s):
    n = 0
    for ch in s: n = n * 26 + ord(ch) - 64
    return n
def cell(loc):
    sh, c = loc.split('!')
    m = re.fullmatch(r'([A-Z]+)(\d+)', c)
    return sh, colnum(m.group(1)), int(m.group(2))

version = {p['plot_key']: ('1' if p['first_class_label'] == '10' else '2' if p['first_class_label'] == '5' else '?') for p in plots}
T = defaultdict(list)   # plot_key -> [(col, row, n)]
for t in tallies:
    _, c, r = cell(t['source_locator']); T[t['plot_key']].append((c, r, int(t['stem_count'])))
P = defaultdict(set)    # plot_key -> colonnes imprimées
for c in cols:
    for loc in c['source_locator'].split(';'):   # libellé imprimé deux fois (seconde colonne vide, 4B) : les deux colonnes comptent
        P[c['plot_key']].add(cell(loc)[1])

CLASS_ROWS = {(r['sheet'], int(re.match(r'[A-Z]+(\d+)', r['cell']).group(1))) for r in csv.DictReader(open(f'{B}/manifest.csv', newline='')) if r['cls'] == 'class_label'}
rng = re.compile(r'^=SUM\(([A-Z]+)(\d+):([A-Z]+)(\d+)\)$')
checks, bad = [], []
for h in hist:
    if h['metric_code'] not in ('plot_row_total', 'plot_column_total'): continue
    k = h['plot_key']
    m = rng.match(h['formula'].replace(' ', ''))
    if m is None:
        bad.append({'cell': h['source_locator'], 'why': f"formule non reconnue {h['formula']}"}); continue
    c1, r1, c2, r2 = colnum(m.group(1)), int(m.group(2)), colnum(m.group(3)), int(m.group(4))
    excel = float(h['value_as_cached'] or 0)
    _, hc, hr = cell(h['source_locator'])
    if r1 == r2:   # somme horizontale : total de classe (ligne) ou total général (ligne des totaux)
        sheet = h['source_locator'].split('!')[0]
        grand = any(x['metric_code'] == 'plot_column_total' and cell(x['source_locator'])[2] == r1 and x is not h for x in hist if x['plot_key'] == k)
        if not grand and (sheet, r1) not in CLASS_ROWS:
            # Somme d'une ligne vide du gabarit (ni classe, ni totaux de colonne) : ne prouve rien, comptée à part.
            checks.append({'cell': h['source_locator'], 'plot': k, 'version': version[k], 'kind': 'empty_template_row', 'excel': float(h['value_as_cached'] or 0), 'raw_sum': None, 'match': None, 'range_covers_printed_columns': None, 'range_equals_printed_columns': None})
            continue
        kind = 'grand_total' if grand else 'row_total'
        raw = sum(n for (_, _, n) in T[k]) if grand else sum(n for (c, r, n) in T[k] if r == r1 and c1 <= c <= c2)
        covers = set(range(c1, c2 + 1)) >= P[k] and all(c in P[k] or not any(cc == c for (cc, _, _) in T[k]) for c in range(c1, c2 + 1))
        exact = set(range(c1, c2 + 1)) == P[k]
    else:          # somme verticale : total d'une colonne d'essence
        kind = 'column_total'
        raw = sum(n for (c, r, n) in T[k] if c == c1 and r1 <= r <= r2)
        covers = exact = c1 in P[k]
    ok = abs(raw - excel) < 1e-9
    checks.append({'cell': h['source_locator'], 'plot': k, 'version': version[k], 'kind': kind, 'excel': excel, 'raw_sum': raw, 'match': ok, 'range_covers_printed_columns': covers, 'range_equals_printed_columns': exact})

by_v = {}
for v in sorted({version[p['plot_key']] for p in plots}):
    empty_rows = [c for c in checks if c['version'] == v and c['kind'] == 'empty_template_row']
    cv = [c for c in checks if c['version'] == v and c['kind'] != 'empty_template_row']
    plots_v = [p['plot_key'] for p in plots if version[p['plot_key']] == v]
    with_ev = sorted({c['plot'] for c in cv})
    mismatches = [c for c in cv if not c['match']]
    not_covering = [c for c in cv if c['kind'] == 'row_total' and not c['range_covers_printed_columns']]
    wider = [c for c in cv if c['kind'] == 'row_total' and c['range_covers_printed_columns'] and not c['range_equals_printed_columns']]
    concordant = len(cv) > 0 and not mismatches and not not_covering and not bad
    by_v[v] = {
        'plots': len(plots_v), 'plots_with_excel_totals': len(with_ev), 'plots_without_excel_totals': len(plots_v) - len(with_ev),
        'totals_checked': len(cv), 'row_totals': sum(c['kind'] == 'row_total' for c in cv), 'column_totals': sum(c['kind'] == 'column_total' for c in cv),
        'grand_totals': sum(c['kind'] == 'grand_total' for c in cv), 'empty_template_row_sums_ignored': len(empty_rows), 'matches': sum(c['match'] for c in cv), 'mismatches': len(mismatches),
        'row_ranges_not_covering_printed_columns': len(not_covering),
        'row_ranges_wider_than_printed_columns_without_counts': len(wider),
        'inference': {'aspect': 'plot_total_semantics', 'value': 'sum_of_printed_columns', 'basis': 'inferred_from_source'} if concordant else None,
        'mismatch_cells': [c['cell'] for c in mismatches][:50],
    }
res = {'source_sha256': wb['sha256'], 'rule': 'Total de fiche = somme des comptages des colonnes d’essence imprimées (cellules vides = 0, décision D1)',
       'unparsed_formulas': bad, 'by_protocol_version': by_v, 'checks': checks}
json.dump(res, open(OUT, 'w'), ensure_ascii=False, indent=1)
for v, x in by_v.items():
    print(f"v{v}: {x['plots']} fiches, {x['plots_with_excel_totals']} avec totaux ; {x['totals_checked']} totaux (lignes {x['row_totals']}, colonnes {x['column_totals']}, généraux {x['grand_totals']} ; lignes vides du gabarit écartées {x['empty_template_row_sums_ignored']}) ; concordances {x['matches']}, écarts {x['mismatches']} ; plages ne couvrant pas les colonnes imprimées {x['row_ranges_not_covering_printed_columns']}, plages plus larges sans comptage {x['row_ranges_wider_than_printed_columns_without_counts']} → {'inferred_from_source' if x['inference'] else 'non inférée'}")

def q(t): return "'" + t.replace("'", "''") + "'"
lines = ['-- Généré par tooling/inventory/infer_plot_total_rule.py : règle de total inférée du classeur (aucune décision humaine).']
for v, x in by_v.items():
    if x['inference'] is None:
        lines.append(f"-- v{v} : règle non inférée ({x['plots_with_excel_totals']} fiche(s) avec totaux, {x['mismatches']} écart(s)).")
        continue
    ev = {k: x[k] for k in ('plots', 'plots_with_excel_totals', 'plots_without_excel_totals', 'totals_checked', 'row_totals', 'column_totals', 'grand_totals', 'empty_template_row_sums_ignored', 'matches', 'mismatches',
                            'row_ranges_not_covering_printed_columns', 'row_ranges_wider_than_printed_columns_without_counts')}
    ev.update({'source_sha256': res['source_sha256'], 'method': 'tooling/inventory/infer_plot_total_rule.py : chaque total Excel de fiche (ligne, colonne, général) recalculé depuis les cellules de comptage brutes'})
    note = (f"Inférée du classeur : {x['matches']}/{x['totals_checked']} totaux Excel de fiche concordent avec la somme des comptages bruts "
            f"({x['plots_with_excel_totals']} fiche(s) sur {x['plots']}) ; chaque total de ligne couvre toutes les colonnes imprimées.")
    lines.append(f"INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note, basis, evidence)\n"
                 f"SELECT v.id, 'plot_total_semantics', 'sum_of_printed_columns', {q(note)}, 'inferred_from_source', {q(json.dumps(ev, ensure_ascii=False))}::jsonb\n"
                 f"  FROM ref.inventory_protocol_version v WHERE v.code = 'COMBES_XLSX_INFERRED' AND v.version = {v} AND v.organization_id = app.current_org_id();")
open(SQL, 'w').write('\n'.join(lines) + '\n')
