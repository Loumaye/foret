#!/usr/bin/env python3
"""
Extraction du classeur d'inventaire du Domaine des Combes (« Fiche d'inventaire.xlsx ») pour l'import 4B.

Outil de développement (Python + openpyxl), hors pile cible : il lit formules ET valeurs en cache,
classe CHAQUE cellule non vide du classeur, et produit des CSV que charge
packages/db/scripts/load-inventory.sql. Rien n'est corrigé : les anomalies deviennent des constats.

Classement de chaque cellule non vide (manifest.csv) :
  tally          comptage saisi (placette × colonne × classe)          → inv.tally
  plot_column    en-tête de colonne d'essence d'une placette           → inv.plot_column
  plot_field     champ saisi de la fiche (date, n°, section, …)        → inv.plot_revision
  class_label    libellé de classe de diamètre                         → ref.dbh_class (schéma)
  historical     toute autre valeur (formule, valeur saisie, texte de récapitulatif) → inv.historical_value
  structural     libellé de mise en page (« Essences », « Date »…)     → non chargé (sans contenu)
  blank          cellule ne contenant que des espaces                  → non chargé

Usage : python3 extract_combes_inventory.py <xlsx> <pages_psg_dir> <out_dir>
"""
import csv, datetime, hashlib, json, os, re, sys
from collections import Counter, defaultdict

import openpyxl
from openpyxl.utils import column_index_from_string, get_column_letter

XLSX, PAGES, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUT, exist_ok=True)

wb = openpyxl.load_workbook(XLSX)
wbv = openpyxl.load_workbook(XLSX, data_only=True)
SHA = hashlib.sha256(open(XLSX, 'rb').read()).hexdigest()

STRUCTURAL_TEXT = {'Essences', 'Diamètres', 'Date', 'Résineux', 'Feuillus', 'Totale', 'total', 'Diamètres'}
STRUCTURAL_PREFIX = ('Commune', 'Section', 'Surface', 'Rayon Placette', 'Perte de surface', 'Total placette', 'Total placettes')


def isf(v):
    return isinstance(v, str) and v.startswith('=')


def is_blank(v):
    return v is None or (isinstance(v, str) and v.strip() == '')


def loc(ws, coord):
    return f"{ws.title}!{coord}"


def as_text(v):
    if isinstance(v, datetime.datetime):
        return v.date().isoformat()
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return str(v)


def num_text(v):
    """Représentation décimale exacte d'une valeur numérique Excel (sans notation scientifique)."""
    if isinstance(v, bool) or v is None:
        return None
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        r = repr(v)
        if 'e' in r or 'E' in r:
            r = format(v, '.17f').rstrip('0').rstrip('.')
        return r
    return None


manifest = {}   # (sheet, coord) -> dict


def mark(ws, coord, cls, target='', note=''):
    key = (ws.title, coord)
    if key in manifest:
        raise SystemExit(f"Cellule classée deux fois : {key} ({manifest[key]['class']} puis {cls})")
    raw = ws[coord].value
    cached = wbv[ws.title][coord].value
    manifest[key] = dict(sheet=ws.title, cell=coord, raw=as_text(raw) if raw is not None else '', cached=as_text(cached) if cached is not None else '',
                         is_formula=isf(raw), cls=cls, target=target, note=note)


plots, plot_columns, tallies, historical, strata, findings = [], [], [], [], [], []
class_grids = {}       # first label -> list of labels
plot_key_by_block = {}


def finding(code, severity, message, sheet=None, plot_key=None, evidence=None, locator=None):
    findings.append(dict(code=code, severity=severity, message=message, stratum=sheet or '', plot_key=plot_key or '',
                         evidence=json.dumps(evidence or {}, ensure_ascii=False), source_locator=locator or ''))


def add_hist(ws, coord, metric, plot_key='', stratum='', species='', dbh_label='', flags=()):
    raw = ws[coord].value
    cached = wbv[ws.title][coord].value
    value = num_text(cached) if not isinstance(cached, datetime.datetime) else None
    historical.append(dict(metric_code=metric, plot_key=plot_key, stratum=stratum if not plot_key else '',
                           species_label=species, dbh_class_label=dbh_label, value=value or '',
                           value_as_cached=as_text(cached) if cached is not None else '',
                           formula=raw if isf(raw) else '', flags='{' + ','.join(sorted(set(flags))) + '}',
                           source_locator=loc(ws, coord)))
    mark(ws, coord, 'historical', metric)


# --------------------------------------------------------------------------------------------
# 1. Blocs de gauche : fiches de placette (ou blocs d'extrapolation à formules)
# --------------------------------------------------------------------------------------------
for ws in wb.worksheets:
    wv = wbv[ws.title]
    strata.append(dict(label=ws.title, source_locator=f"{ws.title}!A1:{get_column_letter(ws.max_column)}{ws.max_row}"))
    heads = [c for row in ws.iter_rows(min_col=1, max_col=1) for c in row if c.value == 'Essences']
    for bi, h in enumerate(heads):
        e = h.row
        # Colonnes d'essence : en-têtes non vides de B à L, avant « Totale » (les colonnes vides sont ignorées)
        sp_cols, total_col = [], None
        for k in range(2, 13):
            v = ws.cell(e, k).value
            if v == 'Essences':
                break
            if v == 'Totale':
                total_col = k
                break
            if not is_blank(v):
                sp_cols.append((k, v))
        last_col = total_col or (sp_cols[-1][0] if sp_cols else 1)
        # Classes : lignes numériques saisies en colonne A
        cls_rows = []
        r = e + 2
        while r <= ws.max_row and isinstance(ws.cell(r, 1).value, (int, float)) and not isf(ws.cell(r, 1).value):
            cls_rows.append(r)
            r += 1
        labels = [as_text(ws.cell(x, 1).value) for x in cls_rows]
        total_row = r if any(isf(ws.cell(r, c).value) for c in range(2, last_col + 1)) else None
        # Haut du bloc : ligne « Date » en colonne A, au plus 12 lignes au-dessus
        top = next((y for y in range(e - 1, max(e - 13, 0), -1) if ws.cell(y, 1).value == 'Date'), None)
        if top is None:
            top = max(e - 9, 1)
        bottom = total_row or (cls_rows[-1] if cls_rows else e + 1)
        # Comptages saisis ou formules ?
        typed = [(x, c) for x in cls_rows for c, _ in sp_cols if isinstance(ws.cell(x, c).value, (int, float)) and not isf(ws.cell(x, c).value)]
        forms = [(x, c) for x in cls_rows for c, _ in sp_cols if isf(ws.cell(x, c).value)]
        block_range = f"{ws.title}!A{top}:{get_column_letter(max(last_col, 11))}{bottom}"

        if not typed and forms:
            # Bloc d'extrapolation à gauche (aucun comptage saisi) : tout est historique, portée strate.
            for y in range(top, bottom + 1):
                for c in range(1, max(last_col, 12) + 1):
                    co = f"{get_column_letter(c)}{y}"
                    v = ws[co].value
                    if is_blank(v):
                        if v is not None:
                            mark(ws, co, 'blank')
                        continue
                    if (ws.title, co) in manifest:
                        continue
                    if v in STRUCTURAL_TEXT:
                        mark(ws, co, 'structural')
                    elif c == 1 and y in cls_rows:
                        add_hist(ws, co, 'summary_class_label', stratum=ws.title)
                    else:
                        sp = dict(sp_cols).get(c, '')
                        lab = as_text(ws.cell(y, 1).value) if y in cls_rows else ''
                        fl = ['left_extrapolation_block'] + (['typed_value'] if not isf(v) else [])
                        add_hist(ws, co, 'extrapolated_stem_count' if (isf(v) and y in cls_rows and sp) else ('text' if isinstance(v, str) and not isf(v) else 'other_value'),
                                 stratum=ws.title, species=sp if y in cls_rows else '', dbh_label=lab if sp else '', flags=fl)
            finding('LEFT_EXTRAPOLATION_BLOCK', 'info', "Bloc de gauche sans comptage saisi, uniquement des formules (extrapolation) : chargé comme valeurs historiques, pas comme placette.",
                    sheet=ws.title, locator=block_range)
            continue

        pkey = f"{ws.title}#{bi + 1}"
        grid = class_grids.setdefault(labels[0], labels)
        if grid != labels:
            raise SystemExit(f"Grille de classes inattendue dans {block_range}")
        plot = dict(plot_key=pkey, stratum=ws.title, block_index=bi + 1, source_locator=block_range,
                    first_class_label=labels[0], first_class_cell=f"A{cls_rows[0]}",
                    field_sheet_number_as_written='', observed_on='', date_as_written='', commune_as_written='',
                    cadastral_ref_as_written='', remark_as_written='', area_entered_ha='', radius_m_entered='',
                    slope_pct_entered='', area_fraction_entered='', area_cell='', area_is_formula='false', area_formula='')
        # Surface de placette (A e-1) et paramètres de la formule
        acoord = f"A{e - 1}"
        av = ws[acoord].value
        plot['area_cell'] = acoord
        param_cells = {}
        if isf(av):
            plot['area_is_formula'] = 'true'
            plot['area_formula'] = av
            m = re.search(r'\(\(([A-Z]+\d+)\+\(\1\*\(([A-Z]+\d+)/100\)\)\)\^2\)\)\*([A-Z]+\d+)', av)
            if not m:
                raise SystemExit(f"Formule de surface inattendue : {loc(ws, acoord)} {av}")
            param_cells = {'radius_m_entered': m.group(1), 'slope_pct_entered': m.group(2), 'area_fraction_entered': m.group(3)}
            add_hist(ws, acoord, 'plot_area_ha', plot_key=pkey, flags=['excel_formula', 'slope_convention_unconfirmed'])
        elif isinstance(av, (int, float)):
            plot['area_entered_ha'] = num_text(av)
            mark(ws, acoord, 'plot_field', 'area_entered_ha')
        for field, co in param_cells.items():
            v = ws[co].value
            if isinstance(v, (int, float)) and not isf(v):
                plot[field] = num_text(v)
                mark(ws, co, 'plot_field', field)
            elif v is None:
                plot[field] = ''
            else:
                raise SystemExit(f"Paramètre de surface non saisi : {loc(ws, co)}")
        # Métadonnées (lignes top .. e-1, colonnes A..L)
        right = max(last_col, 11)
        for y in range(top, e):
            for c in range(1, right + 1):
                co = f"{get_column_letter(c)}{y}"
                if (ws.title, co) in manifest:
                    continue
                v = ws[co].value
                if is_blank(v):
                    if v is not None:
                        mark(ws, co, 'blank')
                    continue
                s = v if isinstance(v, str) else None
                left = ws.cell(y, c - 1).value if c > 1 else None
                if s == 'Date':
                    mark(ws, co, 'structural')
                elif left == 'Date' and c == 2:
                    if isinstance(v, datetime.datetime):
                        plot['observed_on'] = v.date().isoformat()
                    plot['date_as_written'] = as_text(v)
                    mark(ws, co, 'plot_field', 'observed_on')
                elif s and s.startswith("Feuilles d'inventaires"):
                    num = s[s.index('N°'):].strip() if 'N°' in s else ''
                    plot['field_sheet_number_as_written'] = num if num not in ('N°', '') else ''
                    mark(ws, co, 'plot_field', 'field_sheet_number_as_written')
                elif isinstance(left, str) and left.startswith('Commune'):
                    plot['commune_as_written'] = as_text(v)
                    mark(ws, co, 'plot_field', 'commune_as_written')
                elif isinstance(left, str) and left.startswith('Section'):
                    plot['cadastral_ref_as_written'] = as_text(v)
                    mark(ws, co, 'plot_field', 'cadastral_ref_as_written')
                elif isinstance(left, str) and left.startswith('Surface'):
                    add_hist(ws, co, 'surface_as_written', plot_key=pkey, flags=['typed_value'] + (['unit_m3_as_written'] if 'm3' in as_text(v) else []))
                elif s and any(s.startswith(p) for p in STRUCTURAL_PREFIX):
                    mark(ws, co, 'structural')
                elif c == 1 and s and not isf(v):
                    plot['remark_as_written'] = s
                    mark(ws, co, 'plot_field', 'remark_as_written')
                elif s and s.strip() in STRUCTURAL_TEXT:
                    mark(ws, co, 'structural')
                elif s and s.strip() == 'A changer':
                    add_hist(ws, co, 'text', plot_key=pkey, flags=['sheet_note'])
                else:
                    add_hist(ws, co, 'other_formula' if isf(v) else ('text' if s else 'other_value'), plot_key=pkey,
                             flags=['outside_plot_fields'] + ([] if isf(v) else ['typed_value']))
        # En-têtes
        mark(ws, f"A{e}", 'structural')
        if total_col:
            mark(ws, f"{get_column_letter(total_col)}{e}", 'structural')
        seen_labels = {}
        for c, name in sp_cols:
            co = f"{get_column_letter(c)}{e}"
            if name in seen_labels:
                # Colonne au libellé identique : aucune perte tant qu'elle est vide ; sinon import refusé.
                vals = [ws.cell(x, c).value for x in cls_rows if not is_blank(ws.cell(x, c).value)]
                if vals:
                    raise SystemExit(f"Deux colonnes « {name} » avec des valeurs dans {block_range} : import refusé")
                mark(ws, co, 'plot_column', 'duplicate_label_column', note=f"même libellé que {seen_labels[name]}")
                for pc in plot_columns:
                    if pc['plot_key'] == pkey and pc['species_label'] == name:
                        pc["source_locator"] += ";" + loc(ws, co)
                finding('DUPLICATE_SPECIES_COLUMN', 'info', f"Deux colonnes imprimées portent le libellé « {name} » ({seen_labels[name]} et {co}) ; la seconde est vide : une seule colonne enregistrée, les deux cellules en provenance.",
                        sheet=ws.title, plot_key=pkey, evidence={'cells': [seen_labels[name], co]}, locator=loc(ws, co))
                continue
            seen_labels[name] = co
            plot_columns.append(dict(plot_key=pkey, species_label=name, source_locator=loc(ws, co)))
            mark(ws, co, 'plot_column')
        if not is_blank(ws.cell(e + 1, 1).value):
            mark(ws, f"A{e + 1}", 'structural')
        for c in range(2, last_col + 1):
            v = ws.cell(e + 1, c).value
            if not is_blank(v):
                add_hist(ws, f"{get_column_letter(c)}{e + 1}", 'text', plot_key=pkey, flags=['outside_plot_fields'])
            elif v is not None:
                mark(ws, f"{get_column_letter(c)}{e + 1}", 'blank')
        # Classes, comptages, totaux
        for x, lab in zip(cls_rows, labels):
            mark(ws, f"A{x}", 'class_label', lab)
            for c, name in sp_cols:
                co = f"{get_column_letter(c)}{x}"
                v = ws[co].value
                if v is None:
                    continue
                if is_blank(v):
                    mark(ws, co, 'blank')
                elif isinstance(v, (int, float)) and not isf(v):
                    if v != int(v) or v < 0:
                        raise SystemExit(f"Comptage non entier ou négatif : {loc(ws, co)} = {v}")
                    if (ws.title, co) in manifest and manifest[(ws.title, co)]['cls'] == 'plot_column':
                        continue
                    tallies.append(dict(plot_key=pkey, species_label=name, dbh_class_label=lab, stem_count=int(v), source_locator=loc(ws, co)))
                    mark(ws, co, 'tally')
                else:
                    add_hist(ws, co, 'other_formula' if isf(v) else 'text', plot_key=pkey, flags=['inside_tally_grid'])
            if total_col:
                co = f"{get_column_letter(total_col)}{x}"
                if not is_blank(ws[co].value):
                    add_hist(ws, co, 'plot_row_total', plot_key=pkey, dbh_label=lab, flags=['excel_formula'] if isf(ws[co].value) else ['typed_value'])
        if total_row:
            for c in range(1, last_col + 1):
                co = f"{get_column_letter(c)}{total_row}"
                v = ws[co].value
                if is_blank(v):
                    if v is not None:
                        mark(ws, co, 'blank')
                    continue
                sp = dict(sp_cols).get(c, '')
                add_hist(ws, co, 'plot_column_total', plot_key=pkey, species=sp, flags=['excel_formula'] if isf(v) else ['typed_value'])
        # Cellules restantes du rectangle du bloc (lignes top..bottom, colonnes A..L)
        for y in range(top, bottom + 1):
            for c in range(1, right + 1):
                co = f"{get_column_letter(c)}{y}"
                v = ws[co].value
                if v is None or (ws.title, co) in manifest:
                    continue
                if is_blank(v):
                    mark(ws, co, 'blank')
                else:
                    add_hist(ws, co, 'other_formula' if isf(v) else ('text' if isinstance(v, str) else 'other_value'), plot_key=pkey,
                             flags=['outside_plot_fields'] + ([] if isf(v) else ['typed_value']))
        plots.append(plot)

# --------------------------------------------------------------------------------------------
# 2. Tout le reste (récapitulatifs, extrapolations de droite, cellules isolées) → historique, portée strate
# --------------------------------------------------------------------------------------------
REF = re.compile(r"\$?([A-Z]{1,3})\$?(\d+)")
for ws in wb.worksheets:
    wv = wbv[ws.title]
    # Grilles de récapitulatif : en-têtes « Essences » hors colonne A
    sum_grids = []
    for row in ws.iter_rows():
        for c in row:
            if c.value == 'Essences' and c.column > 1:
                sp, k = {}, c.column + 1
                while k <= ws.max_column and not is_blank(ws.cell(c.row, k).value) and ws.cell(c.row, k).value != 'Essences':
                    sp[k] = ws.cell(c.row, k).value
                    k += 1
                rows, r = {}, c.row + 2
                while isinstance(ws.cell(r, c.column).value, (int, float)):
                    rows[r] = as_text(ws.cell(r, c.column).value)
                    r += 1
                sum_grids.append(dict(col=c.column, sp=sp, rows=rows))
    for row in ws.iter_rows():
        for cell in row:
            co = cell.coordinate
            v = cell.value
            if v is None or (ws.title, co) in manifest:
                continue
            if is_blank(v):
                mark(ws, co, 'blank')
                continue
            g = next((g for g in sum_grids if cell.row in g['rows'] and cell.column in g['sp']), None)
            flags = []
            if g is not None:
                lab, spn = g['rows'][cell.row], g['sp'][cell.column]
                if isf(v):
                    metric = 'extrapolated_stem_count' if ('$' in v and '*' in v and '/' in v) else 'summary_stem_count'
                    flags.append('excel_formula')
                    if re.search(r'\)\s*[-+]\s*\d+\s*$', v):
                        flags.append('hardcoded_adjustment')
                    for L, n in set(REF.findall(v)):
                        cc, n = column_index_from_string(L), int(n)
                        if cc >= g['col']:
                            continue
                        y = n
                        while y > 0 and ws.cell(y, 1).value != 'Essences':
                            y -= 1
                        rsp = ws.cell(y, cc).value if y > 0 else None
                        rlab = as_text(ws.cell(n, 1).value) if ws.cell(n, 1).value is not None else None
                        if rlab != lab:
                            flags.append('reference_class_mismatch')
                        if rsp is not None and str(rsp).strip() != str(spn).strip():
                            flags.append('reference_species_mismatch')
                else:
                    metric = 'summary_stem_count'
                    flags += ['typed_value', 'manual_value_in_summary']
                add_hist(ws, co, metric, stratum=ws.title, species=str(spn), dbh_label=lab, flags=flags)
            elif any(cell.column == g['col'] and cell.row in g['rows'] for g in sum_grids):
                add_hist(ws, co, 'summary_class_label', stratum=ws.title)
            elif isf(v):
                add_hist(ws, co, 'other_formula', stratum=ws.title, flags=['excel_formula'])
            elif isinstance(v, str):
                add_hist(ws, co, 'text', stratum=ws.title)
            else:
                add_hist(ws, co, 'other_value', stratum=ws.title, flags=['typed_value'])

# Contrôle d'exhaustivité : chaque cellule non vide du classeur est classée exactement une fois.
for ws in wb.worksheets:
    for row in ws.iter_rows():
        for c in row:
            if c.value is not None and (ws.title, c.coordinate) not in manifest:
                raise SystemExit(f"Cellule non classée : {ws.title}!{c.coordinate}")

json.dump({'sha256': SHA, 'grids': class_grids}, open(os.path.join(OUT, 'workbook.json'), 'w'), ensure_ascii=False, indent=1)


def write(name, rows, cols):
    with open(os.path.join(OUT, name), 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        for r in rows:
            w.writerow({k: r.get(k, '') for k in cols})


write('plots.csv', plots, ['plot_key', 'stratum', 'block_index', 'source_locator', 'first_class_label', 'first_class_cell', 'field_sheet_number_as_written', 'observed_on', 'date_as_written',
                           'commune_as_written', 'cadastral_ref_as_written', 'remark_as_written', 'area_entered_ha', 'radius_m_entered', 'slope_pct_entered', 'area_fraction_entered',
                           'area_cell', 'area_is_formula', 'area_formula'])
write('plot_columns.csv', plot_columns, ['plot_key', 'species_label', 'source_locator'])
write('tallies.csv', tallies, ['plot_key', 'species_label', 'dbh_class_label', 'stem_count', 'source_locator'])
write('historical.csv', historical, ['metric_code', 'plot_key', 'stratum', 'species_label', 'dbh_class_label', 'value', 'value_as_cached', 'formula', 'flags', 'source_locator'])
write('strata.csv', strata, ['label', 'source_locator'])
write('manifest.csv', sorted(manifest.values(), key=lambda m: (m['sheet'], column_index_from_string(re.match(r'[A-Z]+', m['cell']).group()), int(re.search(r'\d+', m['cell']).group()))),
      ['sheet', 'cell', 'raw', 'cached', 'is_formula', 'cls', 'target', 'note'])
# Constats d'extraction (les constats métier sont ajoutés par build_import_plan.py)
write('findings_extract.csv', findings, ['code', 'severity', 'message', 'stratum', 'plot_key', 'evidence', 'source_locator'])

cnt = Counter(m['cls'] for m in manifest.values())
print(json.dumps({'sha256': SHA, 'cells_non_empty_or_space': len(manifest), 'by_class': cnt, 'plots': len(plots), 'plot_columns': len(plot_columns),
                  'tallies': len(tallies), 'stems': sum(t['stem_count'] for t in tallies), 'historical': len(historical), 'grids': {k: len(v) for k, v in class_grids.items()}},
                 ensure_ascii=False, default=dict))
