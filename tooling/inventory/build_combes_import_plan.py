#!/usr/bin/env python3
"""
Plan d'import 4B du Domaine des Combes, à partir de l'extraction (extract_combes_inventory.py), de la
reconstruction foncière (étape 3, data/combes/out) et des pages du PSG (descriptions déclarées).

Produit, sans rien décider à la place de l'utilisateur :
  * les rattachements (cadastre, parcelle forestière, UG, type déclaré) en candidate / ambiguous / unknown ;
  * les interprétations candidates des libellés d'essence (jamais confirmées) ;
  * les 13 descriptions déclarées du PSG et les chiffres qu'elles citent ;
  * les constats d'import (anomalies signalées, rien corrigé).

Usage : python3 build_combes_import_plan.py <out4b> <reconstruction_out> <pages_dir>
"""
import csv, json, os, re, sys
from collections import defaultdict

OUT, REC, PAGES = sys.argv[1], sys.argv[2], sys.argv[3]
rd = lambda p: list(csv.DictReader(open(p, newline='')))
plots = rd(os.path.join(OUT, 'plots.csv'))
columns = rd(os.path.join(OUT, 'plot_columns.csv'))
tallies = rd(os.path.join(OUT, 'tallies.csv'))
hist = rd(os.path.join(OUT, 'historical.csv'))
findings = rd(os.path.join(OUT, 'findings_extract.csv'))
cad = rd(os.path.join(REC, 'cadastral_parcels.csv'))
fp_links = rd(os.path.join(REC, 'forest_parcel_cadastral_links.csv'))
mus = rd(os.path.join(REC, 'management_units.csv'))


def finding(code, severity, message, stratum='', plot_key='', evidence=None, locator=''):
    findings.append(dict(code=code, severity=severity, message=message, stratum=stratum, plot_key=plot_key,
                         evidence=json.dumps(evidence or {}, ensure_ascii=False), source_locator=locator))


# ---------------------------------------------------------------- Descriptions déclarées (PSG p.8–9)
declared, declared_values = [], []
for page in (8, 9):
    text = '\n' + open(os.path.join(PAGES, f'p{page:02d}.txt')).read()
    parts = re.split(r'\n\s*(Type\s+\d+\s*:[^\n]*)\n', text)
    for i in range(1, len(parts), 2):
        head = parts[i].strip()
        body_lines = [l.strip() for l in parts[i + 1].split('\n')]
        body = []
        for l in body_lines:
            if re.match(r'^\d+\|Page$', l) or l == '':
                if body and l == '':
                    continue
                continue
            body.append(l)
        m = re.match(r'Type\s+(\d+)\s*:\s*(.+?)\s*\((\d+),(\d+) ha\)$', head)
        code, label, area = m.group(1), m.group(2), f"{m.group(3)}.{m.group(4)}"
        desc = ' '.join(body).strip()
        declared.append(dict(type_code=code, label=label, area=area, description=desc, page=page, locator=f"PSG p.{page}, « {head} »"))
        for vm in re.finditer(r'(≈\s*)?(\d[\d ]*)\s*tiges(\s*par\s*hectares?|\s*/ha)?', desc):
            value = vm.group(2).replace(' ', '')
            unit = 'tiges/ha' if vm.group(3) else 'tiges'
            start = max(0, vm.start() - 70)
            declared_values.append(dict(type_code=code, quantity=vm.group(0).strip(), value=value, unit=unit,
                                        qualifier='approx' if vm.group(1) else 'exact', subject=desc[start:vm.start()].strip()[-70:],
                                        page=page, locator=f"PSG p.{page}, type {code}", excerpt=desc[max(0, vm.start() - 40):vm.end() + 10].strip()))
assert len(declared) == 13, len(declared)

# ---------------------------------------------------------------- Strates → types déclarés (candidats)
area_cells = {h['stratum']: (h['value'], h['source_locator']) for h in hist if h['metric_code'] == 'other_value' and h['stratum'] and re.match(r'^\d+\.\d{3,4}$', h['value_as_cached'] or '')}
STRATUM_TYPES = {
    'Futaie douglas adulte': [('7', 'NAME_MATCH', 'nom de feuille ≈ « Futaie adulte de Douglas »')],
    'Jeune futaie douglas': [('6', 'NAME_MATCH', 'nom de feuille ≈ « Jeune futaie de Douglas »')],
    'Taillis feuillus': [('11', 'NAME_MATCH', 'nom de feuille ≈ « Taillis »')],
    'Futaie adulte de chêne': [('3', 'NAME_MATCH', 'nom de feuille ≈ « Futaie adulte de Chêne »')],
    'Aulnaie': [('12', 'NAME_AND_AREA', 'nom différent (« Aulnaie » / « Taillis d’Aulne ») ; surface d’extrapolation 1,5181 ha ≈ 1,51 ha')],
    'Haut-perchis de robinier': [('8', 'NAME_MATCH', 'nom de feuille ≈ « Haut perchis de Robinier » (1,26 ha)'),
                                 ('9', 'AREA_MATCH', 'surface d’extrapolation 1,3453 ha ≈ type 9 « Jeune futaie de Robinier » (1,34 ha)')],
    'Jeune futaie de chêne': [('1', 'NAME_MATCH', 'nom de feuille ≈ « Jeune futaie de Chêne »')],
    'Jeune futaie de chêne chetif': [('2', 'NAME_MATCH', 'nom de feuille ≈ « Jeune futaie de Chêne chétif »')],
    'Jeune futaie de frêne': [('10', 'NAME_MATCH', 'nom de feuille ≈ « Jeune futaie de Frêne »')],
}
stratum_groups = []
for s, cands in STRATUM_TYPES.items():
    for code, rule, why in cands:
        stratum_groups.append(dict(stratum=s, level='declared_stand', status='candidate', basis='deduced', rule_code=rule,
                                   evidence=json.dumps({'raison': why}, ensure_ascii=False), targets=code))
finding('STRATUM_TYPE_CONTRADICTORY', 'warning', "Feuille « Haut-perchis de robinier » : le nom désigne le type 8 (1,26 ha) mais la surface utilisée pour extrapoler (1,3453 ha) correspond au type 9 (1,34 ha). Deux hypothèses candidates conservées.",
        stratum='Haut-perchis de robinier', evidence={'cells': ['Haut-perchis de robinier!X36']}, locator='Haut-perchis de robinier!X36')
finding('STRATUM_TYPE_NAME_DIFFERS', 'info', "Feuille « Aulnaie » rapprochée du type 12 « Taillis d’Aulne » (nom différent ; surface concordante).", stratum='Aulnaie')

# Surfaces de strate du classeur vs PSG
psg_area = {d['type_code']: d['area'] for d in declared}
for s, typed_cells in (('Futaie douglas adulte', ['W36']), ('Jeune futaie douglas', ['W35']), ('Taillis feuillus', ['Y36']), ('Futaie adulte de chêne', ['W35']), ('Aulnaie', ['X35']),
                       ('Haut-perchis de robinier', ['X36']), ('Jeune futaie de chêne chetif', ['W38']), ('Jeune futaie de chêne', ['J38']), ('Jeune futaie de frêne', ['J36'])):
    vals = [h for h in hist if h['source_locator'] == f"{s}!{typed_cells[0]}"]
    if not vals:
        continue
    v = vals[0]['value']
    t = STRATUM_TYPES[s][0][0]
    if abs(float(v) - float(psg_area[t])) > 0.005:
        finding('STRATUM_AREA_DIFFERS_FROM_PSG', 'warning', f"Surface de strate saisie dans le classeur ({v} ha) ≠ surface du type {t} dans le PSG ({psg_area[t]} ha).",
                stratum=s, evidence={'cell': vals[0]['source_locator'], 'classeur': v, 'psg': psg_area[t], 'type': t}, locator=vals[0]['source_locator'])
finding('SAMPLING_RATE_AREA_DIFFERS', 'warning', "Jeune futaie douglas : le taux d’échantillonnage divise par 2,281 ha (M) alors que l’extrapolation utilise 1,965 ha (W35).",
        stratum='Jeune futaie douglas', evidence={'cells': ['Jeune futaie douglas!M6', 'Jeune futaie douglas!W35']})

# ---------------------------------------------------------------- Rattachements de placettes
parcels = {(c['commune_name'], c['section'], c['number']) for c in cad}
by_number = defaultdict(list)
for c in cad:
    by_number[c['number']].append((c['commune_name'], c['section'], c['number']))
fps_of_parcel = defaultdict(set)
for l in fp_links:
    com, sec, num = l['cad_key'].split(':', 1)[1].split('|')
    fps_of_parcel[(com, sec, num)].add(l['fp_key'][3:])
mu_by_type = defaultdict(list)
for m in mus:
    mu_by_type[m['stand_type_code'][1:]].append((m['fp_key'][3:], m['code']))

plot_groups = []
for p in plots:
    k, s, ref = p['plot_key'], p['stratum'], p['cadastral_ref_as_written']
    # Niveau cadastre
    m = re.fullmatch(r'0?([A-Z])\s*(\d+)', ref.strip())
    if m:
        cands = [x for x in parcels if x[1] == m.group(1) and x[2] == m.group(2)]
        status, basis, rule = ('candidate' if len(cands) == 1 else 'unknown'), 'written_on_sheet', 'SECTION_AND_NUMBER_WRITTEN'
    elif re.fullmatch(r'\d+', ref.strip()):
        cands = by_number[ref.strip()]
        status, basis, rule = ('candidate' if len(cands) == 1 else ('ambiguous' if cands else 'unknown')), 'deduced', 'NUMBER_ONLY_UNIQUE_IN_PROPERTY'
        finding('CADASTRAL_SECTION_MISSING', 'info', f"Section absente (« {ref} ») : seule(s) parcelle(s) de ce numéro dans la propriété : {', '.join(c[1] + ' ' + c[2] for c in cands)}.", stratum=s, plot_key=k)
    elif ref.strip():
        nums = re.findall(r'\d+', ref)
        cands = [x for n in nums for x in by_number[n]]
        status, basis, rule = ('ambiguous' if len(cands) >= 2 else 'unknown'), 'deduced', 'SEVERAL_NUMBERS_WRITTEN'
        finding('CADASTRAL_SEVERAL_PARCELS', 'warning', f"Plusieurs parcelles écrites sans section (« {ref} ») : la placette est sur l’une d’elles ou à cheval ; hypothèse ambiguë conservée.", stratum=s, plot_key=k)
    else:
        cands, status, basis, rule = [], 'unknown', 'written_on_sheet', 'NO_CADASTRAL_REF_WRITTEN'
        finding('PLOT_NO_CADASTRAL_REF', 'warning', 'Aucune parcelle cadastrale écrite sur la fiche.', stratum=s, plot_key=k)
    plot_groups.append(dict(plot_key=k, level='cadastral_parcel', status=status, basis=basis, rule_code=rule,
                            evidence=json.dumps({'as_written': ref}, ensure_ascii=False), targets=';'.join(f"{c[0]}|{c[1]}|{c[2]}" for c in cands) if status != 'unknown' else ''))
    # Niveau parcelle forestière : parcelles forestières des parcelles candidates ∩ parcelles où un type candidat existe
    types = [t for t, _, _ in STRATUM_TYPES[s]]
    fps_types = {fp for t in types for fp, _ in mu_by_type[t]}
    fps_cad = set().union(*[fps_of_parcel[c] for c in cands]) if cands else None
    fp_c = sorted(fps_types & fps_cad) if fps_cad is not None else sorted(fps_types)
    fstatus = 'candidate' if len(fp_c) == 1 else ('ambiguous' if len(fp_c) >= 2 else 'unknown')
    plot_groups.append(dict(plot_key=k, level='forest_parcel', status=fstatus, basis='deduced',
                            rule_code='CADASTRE_X_STAND_TYPE' if fps_cad is not None else 'STAND_TYPE_ONLY',
                            evidence=json.dumps({'cadastral_candidates': [f"{c[1]} {c[2]}" for c in cands], 'stand_types': types,
                                                 'fp_of_cadastre': sorted(fps_cad) if fps_cad is not None else None, 'fp_of_types': sorted(fps_types)}, ensure_ascii=False),
                            targets=';'.join(fp_c) if fstatus != 'unknown' else ''))
    # Niveau UG : UG d'un type candidat dans une parcelle forestière candidate
    mu_c = sorted({code for t in types for fp, code in mu_by_type[t] if fp in fp_c})
    mstatus = 'candidate' if len(mu_c) == 1 else ('ambiguous' if len(mu_c) >= 2 else 'unknown')
    plot_groups.append(dict(plot_key=k, level='management_unit', status=mstatus, basis='deduced', rule_code='FOREST_PARCEL_X_STAND_TYPE',
                            evidence=json.dumps({'forest_parcel_candidates': fp_c, 'stand_types': types}, ensure_ascii=False),
                            targets=';'.join(mu_c) if mstatus != 'unknown' else ''))
    if fstatus == 'unknown':
        finding('ASSIGNMENT_CONTRADICTION', 'warning', 'Aucune parcelle forestière ne contient à la fois la parcelle cadastrale écrite et le type de la feuille.', stratum=s, plot_key=k,
                evidence={'cadastral': [f"{c[1]} {c[2]}" for c in cands], 'types': types})
    if 'H|40' in ';'.join(f"{c[1]}|{c[2]}" for c in cands):
        finding('PLOT_TOUCHES_UNASSIGNED_PARCEL', 'info', 'La fiche cite H 40, parcelle cadastrale que le PSG ne rattache à aucune parcelle forestière (indice, pas une preuve).', stratum=s, plot_key=k)

# ---------------------------------------------------------------- Constats de placette
for p in plots:
    k, s, rem = p['plot_key'], p['stratum'], p['remark_as_written']
    if not p['observed_on']:
        finding('PLOT_NO_DATE', 'warning', 'Fiche sans date.', s, k)
    if not p['field_sheet_number_as_written']:
        finding('PLOT_NO_SHEET_NUMBER', 'warning', 'Fiche sans numéro.', s, k)
    if s == 'Taillis feuillus' and not p['field_sheet_number_as_written']:
        finding('PLOT_SUSPECT_TEMPLATE', 'warning', 'Bloc sans date, numéro ni parcelle, sur une feuille marquée « A changer » ; compté dans la surface du récapitulatif du classeur. Importé tel quel ; exclusion seulement sur décision humaine.', s, k,
                evidence={'note_cell': 'Taillis feuillus!D1'})
    if 'déduire' in rem:
        finding('PLOT_RESULTS_TO_DEDUCT', 'warning', f"Remarque « {rem.splitlines()[0]} » ; comptages importés tels quels ; exclusion seulement sur décision humaine.", s, k)
    if p['area_is_formula'] == 'true':
        if p['slope_pct_entered'] not in ('', '0'):
            finding('PLOT_SLOPE_CONVENTION_UNKNOWN', 'warning', f"Surface calculée par Excel avec une pente de {p['slope_pct_entered']} % (rayon augmenté du pourcentage) ; convention non confirmée : surface effective indéterminée.", s, k)
        if p['area_fraction_entered'] not in ('', '1'):
            finding('PLOT_PARTIAL', 'info', f"Placette partielle : fraction saisie {p['area_fraction_entered']} (libellé « Perte de surface »).", s, k)
    else:
        if p['area_entered_ha'] not in ('0.1',):
            sev = 'info' if re.search(r'moiti|1/4|50 ?%', rem, re.I) else 'warning'
            finding('PLOT_AREA_NOT_STANDARD', sev, f"Surface saisie {p['area_entered_ha']} ha (≠ 0,1) ; aucun rayon, pente ni fraction saisis." + (' Remarque : ' + rem.splitlines()[0] if rem else ''), s, k)
    if re.search(r'\bg ?ch[eê]ne|g charme|gchene', rem, re.I):
        finding('REMARK_CONTAINS_MEASUREMENT', 'info', f"Mesures notées dans la remarque, non structurées : « {rem.splitlines()[0]} ».", s, k)
    if re.search(r'2 ?sec', rem):
        n_sec = sum(int(t['stem_count']) for t in tallies if t['plot_key'] == k and t['species_label'] == 'Douglas sec')
        finding('DEAD_STEMS_IN_REMARK', 'warning', f"Remarque « 2 sec de 40 et 45 » ; colonne « Douglas sec » de la fiche : {n_sec} tige(s). Rien n’est déplacé.", s, k)
    if re.search(r'\d+ ?% ?de pente|pente ?: ?\d+ ?%|pente de \d+ ?%|PENTE \d+', rem, re.I) and p['area_is_formula'] != 'true':
        finding('SLOPE_IN_REMARK_ONLY', 'info', f"Pente mentionnée dans la remarque, sans paramètre de surface : « {rem.splitlines()[0][:80]} ».", s, k)

# Grille de classes : changement de seuil
g = defaultdict(set)
for p in plots:
    g[p['stratum']].add(p['first_class_label'])
for s, labs in g.items():
    if len(labs) > 1:
        finding('STRATUM_MIXED_CLASS_GRIDS', 'warning', f"La feuille mélange deux grilles de classes ({', '.join(sorted(labs, key=int))}) : protocoles v1 et v2 dans la même strate.", stratum=s)

# Valeurs historiques signalées
for flag, code, msg in (('hardcoded_adjustment', 'HISTORICAL_HARDCODED_ADJUSTMENT', 'Formule d’extrapolation avec une soustraction codée en dur'),
                        ('reference_class_mismatch', 'HISTORICAL_CLASS_MISMATCH', 'Formule de récapitulatif lisant une autre classe de diamètre que sa ligne'),
                        ('reference_species_mismatch', 'HISTORICAL_SPECIES_MISMATCH', 'Formule de récapitulatif lisant une colonne d’un autre libellé d’essence'),
                        ('manual_value_in_summary', 'HISTORICAL_MANUAL_VALUE', 'Valeur saisie à la main dans un récapitulatif')):
    rows = [h for h in hist if flag in h['flags']]
    by_s = defaultdict(list)
    for h in rows:
        by_s[h['source_locator'].split('!')[0]].append(h['source_locator'].split('!')[1])
    for s, cells in by_s.items():
        finding(code, 'warning', f"{msg} : {len(cells)} cellule(s).", stratum=s, evidence={'cells': cells}, locator=f"{s}!{cells[0]}")
m3 = [h for h in hist if 'unit_m3_as_written' in h['flags']]
finding('SURFACE_UNIT_AS_WRITTEN_M3', 'info', f"« Surface (respectivement) » écrite en « m3 » sur {len(m3)} fiches ; il s’agit de la surface cadastrale en m² ; conservée telle quelle en valeur historique.", evidence={'count': len(m3)})
nums = sorted({int(re.search(r'\d+', p['field_sheet_number_as_written']).group()) for p in plots if p['field_sheet_number_as_written']})
missing = [i for i in range(1, max(nums) + 1) if i not in nums]
finding('SHEET_NUMBERS_MISSING', 'info', f"Numéros de fiche absents entre 1 et {max(nums)} : {len(missing)} ({', '.join(map(str, missing))}). Aucune fiche n’est inventée.", evidence={'missing': missing})
finding('DECLARED_DENSITY_UNIT_DOUBTFUL', 'warning', "PSG, type 12 : « 444 tiges/ha » = total extrapolé du classeur (Aulnaie!P58 et voisines, 444,04 tiges sur 1,5181 ha), pas une densité.", evidence={'type': '12'})
finding('DECLARED_VALUE_NOT_PER_HA', 'info', "PSG, type 1 : « (120 tiges) » = total extrapolé sur la strate (22 tiges × 0,5467 / 0,1), pas une densité.", evidence={'type': '1'})

# ---------------------------------------------------------------- Libellés d'essence et interprétations candidates
LABEL_CANDIDATES = {
    'Doulgas': [('species', 'pseudotsuga_menziesii', 'faute de frappe probable de « Douglas »')],
    'Douglas': [('species', 'pseudotsuga_menziesii', 'nom courant')],
    'Douglas sec': [('species', 'pseudotsuga_menziesii', 'libellé « Douglas »'), ('stem_state', 'dead_standing', 'qualificatif « sec »')],
    'Chêne': [('species', 'quercus_petraea', 'chêne non précisé'), ('species', 'quercus_robur', 'chêne non précisé')],
    'Chataigner': [('species', 'castanea_sativa', 'nom courant')],
    'Chataîgner': [('species', 'castanea_sativa', 'nom courant')],
    'Meurisier': [('species', 'prunus_avium', 'faute de frappe probable de « Merisier »')],
    'Merisier': [('species', 'prunus_avium', 'nom courant')],
    'Merisier BE': [('species', 'prunus_avium', 'suffixe « BE » de sens inconnu')],
    'Merisier BO': [('species', 'prunus_avium', 'suffixe « BO » de sens inconnu')],
    'Hêtre': [('species', 'fagus_sylvatica', 'nom courant')],
    'Charme': [('species', 'carpinus_betulus', 'nom courant')],
    'Frêne': [('species', 'fraxinus_excelsior', 'frêne non précisé')],
    'Bouleau': [('species', 'betula_pendula', 'bouleau non précisé ; seul bouleau du référentiel provisoire')],
    'Robinier': [('species', 'robinia_pseudoacacia', 'nom courant')],
}
labels = sorted({c['species_label'] for c in columns} | {h['species_label'] for h in hist if h['species_label'] and h['species_label'] != 'Totale'})
interp = []
for l in labels:
    for aspect, val, why in LABEL_CANDIDATES.get(l, []):
        interp.append(dict(label=l, aspect=aspect, value=val, evidence=json.dumps({'raison': why}, ensure_ascii=False)))
for l, msg in (('Aulne', 'aucune essence « aulne » dans le référentiel provisoire : aucune interprétation possible'),
               ('BOULOT', 'libellé inconnu (bouleau ?) sur la fiche n°12 ; additionné à « Feuillus divers » dans le récapitulatif du classeur'),
               ('Feuillus divers', 'groupe d’essences, pas une essence'),
               ('Merisier BE', 'suffixe BE de sens inconnu'), ('Merisier BO', 'suffixe BO de sens inconnu')):
    if l in labels:
        finding('SPECIES_LABEL_UNRESOLVED', 'info' if l != 'BOULOT' else 'warning', f"Libellé « {l} » : {msg}.", evidence={'label': l})


def write(name, rows, cols):
    with open(os.path.join(OUT, name), 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        for r in rows:
            w.writerow({k: r.get(k, '') for k in cols})


write('declared.csv', declared, ['type_code', 'label', 'area', 'description', 'page', 'locator'])
write('declared_values.csv', declared_values, ['type_code', 'quantity', 'value', 'unit', 'qualifier', 'subject', 'page', 'locator', 'excerpt'])
write('stratum_groups.csv', stratum_groups, ['stratum', 'level', 'status', 'basis', 'rule_code', 'evidence', 'targets'])
write('plot_groups.csv', plot_groups, ['plot_key', 'level', 'status', 'basis', 'rule_code', 'evidence', 'targets'])
write('species_labels.csv', [{'label': l} for l in labels], ['label'])
write('interpretations.csv', interp, ['label', 'aspect', 'value', 'evidence'])
write('findings.csv', findings, ['code', 'severity', 'message', 'stratum', 'plot_key', 'evidence', 'source_locator'])
from collections import Counter
print(json.dumps({'declared': len(declared), 'declared_values': len(declared_values), 'stratum_groups': len(stratum_groups),
                  'plot_groups': Counter((g['level'], g['status']) for g in plot_groups).most_common(), 'labels': len(labels), 'interpretations': len(interp),
                  'findings': Counter(f['code'] for f in findings).most_common()}, ensure_ascii=False, default=str))
