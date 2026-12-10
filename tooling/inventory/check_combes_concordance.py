#!/usr/bin/env python3
"""
Contrôle de concordance 4B : le classeur source contre la base (exports lus par le chemin applicatif).

Code indépendant de l'extracteur pour les contrôles de valeurs : relit le classeur cellule par cellule.
Chaque contrôle produit une ligne (id, intitulé, attendu, obtenu, verdict). Code de sortie 0 seulement si tout est PASS.

Usage : python3 check_combes_concordance.py <xlsx> <dossier exports db_*.csv> <manifest.csv> <sortie.jsonl>
"""
import csv, datetime, json, re, sys
from collections import Counter, defaultdict
from decimal import Decimal

import openpyxl
from openpyxl.utils import column_index_from_string, get_column_letter

XLSX, DBDIR, MANIFEST, OUTF = sys.argv[1:5]
wb = openpyxl.load_workbook(XLSX)
wbv = openpyxl.load_workbook(XLSX, data_only=True)
rd = lambda n: list(csv.DictReader(open(f"{DBDIR}/{n}", newline='')))
db_t, db_c, db_h, db_p, db_g, db_f, db_counts = rd('db_tallies.csv'), rd('db_columns.csv'), rd('db_historical.csv'), rd('db_plots.csv'), rd('db_groups.csv'), rd('db_findings.csv'), rd('db_counts.csv')[0]
manifest = list(csv.DictReader(open(MANIFEST, newline='')))
checks = []


def check(cid, title, expected, obtained):
    checks.append(dict(id=cid, title=title, expected=str(expected), obtained=str(obtained), verdict='PASS' if str(expected) == str(obtained) else 'FAIL'))


def cell(locator):
    s, c = locator.rsplit('!', 1)
    return wb[s][c].value, wbv[s][c].value


def as_text(v):
    if isinstance(v, datetime.datetime):
        return v.date().isoformat()
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return '' if v is None else str(v)


# 1. Exhaustivité : toutes les cellules non vides du classeur sont classées, chacune une fois
all_cells = {(ws.title, c.coordinate) for ws in wb.worksheets for row in ws.iter_rows() for c in row if c.value is not None}
man_cells = [(m['sheet'], m['cell']) for m in manifest]
check('CC01', 'Cellules non nulles du classeur = cellules du manifeste (aucune omise)', len(all_cells), len(set(man_cells) & all_cells))
check('CC02', 'Aucune cellule classée deux fois ni inventée', len(man_cells), len(set(man_cells)))
by_cls = Counter(m['cls'] for m in manifest)

# 2. Comptages : chaque cellule « tally » du manifeste est en base, avec la même valeur, et rien d'autre
man_t = {f"{m['sheet']}!{m['cell']}" for m in manifest if m['cls'] == 'tally'}
db_t_loc = [t['tally_locator'] for t in db_t]
check('CC03', 'Comptages en base = cellules de comptage du classeur (ensembles identiques)', len(man_t), len(set(db_t_loc) & man_t) if set(db_t_loc) == man_t else f"écart {len(set(db_t_loc) ^ man_t)}")
check('CC04', 'Aucun comptage en double en base', len(db_t_loc), len(set(db_t_loc)))
bad_val = [t['tally_locator'] for t in db_t if not (isinstance(cell(t['tally_locator'])[0], (int, float)) and int(cell(t['tally_locator'])[0]) == int(t['stem_count']))]
check('CC05', 'Effectif en base = valeur saisie dans la cellule (753 cellules relues)', 0, len(bad_val))

# Libellé d'essence et de classe relus dans le classeur : en-tête « Essences » au-dessus, colonne A de la ligne
def header_for(locator):
    s, c = locator.rsplit('!', 1)
    ws = wb[s]
    col = column_index_from_string(re.match(r'[A-Z]+', c).group()); row = int(re.search(r'\d+', c).group())
    y = row
    while y > 0 and ws.cell(y, 1).value != 'Essences':
        y -= 1
    return ws.cell(y, col).value, as_text(ws.cell(row, 1).value)

rows = [(t['tally_locator'], t['species_label'], t['class_label'], t['stem_count']) for t in db_t]
bad_lab = [r[0] for r in rows if header_for(r[0]) != (r[1], r[2])]
check('CC06', 'Libellé d’essence et libellé de classe en base = en-tête et colonne « Diamètres » du classeur', 0, len(bad_lab))

# 3. Sommes indépendantes : toutes les valeurs numériques saisies sous un en-tête « Essences » de colonne A,
#    dans une colonne d'essence (hors « Totale ») et sur une ligne de classe numérique.
indep = defaultdict(int)
indep_cells = 0
for ws in wb.worksheets:
    heads = [c.row for row in ws.iter_rows(min_col=1, max_col=1) for c in row if c.value == 'Essences']
    for e in heads:
        cols = [k for k in range(2, 13) if ws.cell(e, k).value not in (None, 'Totale', 'Essences') and str(ws.cell(e, k).value).strip()]
        r = e + 2
        while isinstance(ws.cell(r, 1).value, (int, float)) and not str(ws.cell(r, 1).value).startswith('='):
            for k in cols:
                v = ws.cell(r, k).value
                if isinstance(v, (int, float)) and not isinstance(v, bool):
                    indep[(ws.title, ws.cell(e, k).value, as_text(ws.cell(r, 1).value))] += int(v)
                    indep_cells += 1
            r += 1
db_sum = defaultdict(int)
for r in rows:
    db_sum[(r[0].rsplit('!', 1)[0], r[1], r[2])] += int(r[3])
check('CC07', 'Somme totale des tiges : relecture indépendante du classeur = base', sum(indep.values()), sum(db_sum.values()))
check('CC08', 'Nombre de cellules de comptage : relecture indépendante = base', indep_cells, len(rows))
diff = {k for k in set(indep) | set(db_sum) if indep.get(k, 0) != db_sum.get(k, 0)}
check('CC09', 'Sommes par feuille × essence × classe identiques (relecture indépendante)', 0, len(diff))
by_sheet_x, by_sheet_d = defaultdict(int), defaultdict(int)
for (s, _, _), v in indep.items():
    by_sheet_x[s] += v
for (s, _, _), v in db_sum.items():
    by_sheet_d[s] += v
check('CC10', 'Sommes par feuille (strate) identiques', json.dumps(dict(sorted(by_sheet_x.items())), ensure_ascii=False), json.dumps(dict(sorted(by_sheet_d.items())), ensure_ascii=False))

# 4. Colonnes imprimées
man_pc = {f"{m['sheet']}!{m['cell']}" for m in manifest if m['cls'] == 'plot_column'}
db_pc = set()
for r in db_c:
    db_pc |= set(r['column_locator'].split(';'))
check('CC11', 'Colonnes imprimées : cellules d’en-tête du classeur = provenance en base (doublons de libellé compris)', len(man_pc), len(db_pc & man_pc) if db_pc == man_pc else f"écart {len(db_pc ^ man_pc)}")

# 5. Valeurs historiques : toutes en base, valeur en cache et formule identiques
man_h = {f"{m['sheet']}!{m['cell']}" for m in manifest if m['cls'] == 'historical'}
db_h_loc = {h['source_locator'] for h in db_h}
check('CC12', 'Valeurs historiques : toutes les cellules classées « historique » sont en base', len(man_h), len(db_h_loc & man_h) if db_h_loc == man_h else f"écart {len(db_h_loc ^ man_h)}")
bad_h = []
for h in db_h:
    raw, cached = cell(h['source_locator'])
    f_ok = (h['formula'] or '') == (raw if isinstance(raw, str) and raw.startswith('=') else '')
    c_ok = (h['value_as_cached'] or '') == as_text(cached)
    if not (f_ok and c_ok):
        bad_h.append(h['source_locator'])
check('CC13', 'Valeur en cache et formule en base = classeur (1 989 cellules relues)', 0, len(bad_h))

# 6. Champs de placette relus dans le classeur
plot_by_range = {}
for p in db_p:
    s, rng = p['source_locator'].rsplit('!', 1)
    a, b = rng.split(':')
    plot_by_range[p['source_locator']] = (s, int(re.search(r'\d+', a).group()), int(re.search(r'\d+', b).group()), p)
field_map = {'observed_on': 'observed_on', 'field_sheet_number_as_written': 'field_sheet_number_as_written', 'commune_as_written': 'commune_as_written',
             'cadastral_ref_as_written': 'cadastral_ref_as_written', 'remark_as_written': 'remark_as_written', 'area_entered_ha': 'area_entered_ha',
             'radius_m_entered': 'radius_m_entered', 'slope_pct_entered': 'slope_pct_entered', 'area_fraction_entered': 'area_fraction_entered'}
bad_f, n_f = [], 0
for m in manifest:
    if m['cls'] != 'plot_field':
        continue
    n_f += 1
    row = int(re.search(r'\d+', m['cell']).group())
    p = next(v[3] for v in plot_by_range.values() if v[0] == m['sheet'] and v[1] <= row <= v[2])
    raw = wb[m['sheet']][m['cell']].value
    dbv = p[field_map[m['target']]]
    if m['target'] == 'field_sheet_number_as_written':
        exp = raw[raw.index('N°'):].strip() if 'N°' in raw else ''
        exp = '' if exp == 'N°' else exp
    elif m['target'] == 'observed_on':
        exp = raw.date().isoformat() if isinstance(raw, datetime.datetime) else ''
    elif m['target'] in ('area_entered_ha', 'radius_m_entered', 'slope_pct_entered', 'area_fraction_entered'):
        exp = Decimal(str(raw)).normalize()
        dbv = Decimal(dbv).normalize() if dbv else None
    else:
        exp = as_text(raw)
    if exp != dbv:
        bad_f.append((m['sheet'], m['cell'], m['target'], str(exp)[:40], str(dbv)[:40]))
check('CC14', f'Champs de fiche en base = cellules du classeur ({n_f} cellules relues)', 0, len(bad_f))

# 7. Comptes et principes
check('CC15', 'Placettes / révisions / strates', '53/53/9', f"{db_counts['plots']}/{db_counts['revisions']}/{db_counts['strata']}")
check('CC16', 'Aucune révision remplacée (révision 1 active partout)', 0, sum(int(p['superseded']) for p in db_p))
check('CC17', 'Protocoles : v1 (grille 10) et v2 (grille 5)', '{"1": 42, "2": 11}', json.dumps(dict(sorted(Counter(p['protocol_version'] for p in db_p).items()))))
check('CC18', 'Aucun rattachement confirmé, aucune décision humaine à l’import', '0/0', f"{db_counts['confirmed_groups']}/{sum(1 for g in db_g if g['decided_by'])}")
check('CC19', 'Aucune position ni géométrie de placette', 0, db_counts['positioned_plots'])
check('CC20', 'Aucun calcul, aucune mesure arbre ; conventions de classes : les 2 de la décision D4 de l’utilisateur (une par grille)', '0/0/2', f"{db_counts['computation_runs']}/{db_counts['tree_measurements']}/{db_counts['class_conventions']}")
check('CC21', 'Aucune interprétation d’essence confirmée ; aucune exclusion de placette', '0/0', f"{db_counts['confirmed_interpretations']}/{db_counts['plot_decisions']}")
dm = {r['species_label'] for r in db_t} | {r['species_label'] for r in db_c}
check('CC22', 'Libellés conservés tels qu’écrits (Doulgas, Douglas sec, BOULOT, Merisier BE/BO, Meurisier…)', 'True',
      str({'Doulgas', 'Douglas sec', 'BOULOT', 'Merisier BE', 'Merisier BO', 'Meurisier', 'Feuillus divers'} <= dm))
flag = lambda code: [f for f in db_f if f['code'] == code]
check('CC23', 'Placettes douteuses conservées avec avertissement (2 Taillis sans date ni n°, n°65)', '2/1', f"{len(flag('PLOT_SUSPECT_TEMPLATE'))}/{len(flag('PLOT_RESULTS_TO_DEDUCT'))}")

json.dump({'by_class': by_cls}, open(OUTF.replace('.jsonl', '.classes.json'), 'w'), ensure_ascii=False)
with open(OUTF, 'w') as f:
    for c in checks:
        f.write(json.dumps(c, ensure_ascii=False) + '\n')
fails = [c for c in checks if c['verdict'] != 'PASS']
for c in checks:
    print(f"{c['id']} {c['verdict']:4} {c['title']} — attendu {c['expected'][:80]} ; obtenu {c['obtained'][:80]}")
if bad_f:
    print('Champs divergents :', bad_f[:10])
print(f"\nConcordance : {len(checks) - len(fails)}/{len(checks)} PASS")
sys.exit(1 if fails else 0)
