#!/usr/bin/env python3
"""
Contrôles 4C sur Combes, indépendants du moteur TypeScript : recalcul en Python, à partir des exports 4B
(comptages, colonnes imprimées, placettes) et des exports 4C de la base (lus par le chemin applicatif).
Usage : python3 check_combes_4c.py <out4b> <out4c> <export-calc-raw.sql>
Écrit <out4c>/checks4c.jsonl et sort en erreur si un contrôle échoue.
"""
import csv, hashlib, json, math, re, sys
from collections import defaultdict, Counter

B, O, RAWSQL = sys.argv[1], sys.argv[2], sys.argv[3]
rd = lambda p: list(csv.DictReader(open(p, newline='')))
plots, tallies, cols = rd(f'{B}/db/db_plots.csv'), rd(f'{B}/db/db_tallies.csv'), rd(f'{B}/db/db_columns.csv')
runs, res = rd(f'{O}/db/db4c_runs.csv'), rd(f'{O}/db/db4c_results.csv')
checks = []
def chk(id, title, expected, obtained, ok=None):
    ok = (expected == obtained) if ok is None else ok
    checks.append({'id': id, 'title': title, 'expected': expected, 'obtained': obtained, 'verdict': 'PASS' if ok else 'FAIL'})

# ------------------------------------------------ données de référence recalculées en Python
stems = defaultdict(int); stems_label = defaultdict(int)
for t in tallies:
    stems[t['plot_locator']] += int(t['stem_count']); stems_label[(t['plot_locator'], t['species_label'])] += int(t['stem_count'])
printed = defaultdict(set)
for c in cols: printed[c['plot_locator']].add(c['species_label'])
dec = rd(f'{O}/db/db4c_protocol_decisions.csv')
SLOPE = {d['version']: d['value'] for d in dec if d['aspect'] == 'slope_correction'}
LENGTHENED = 'along_ground_radius_lengthened_by_slope_pct'
OVAL = 'along_ground_radius_lengthened_by_slope_pct_along_slope_only'
CORRECTED = 'along_ground_radius_slope_corrected_equal_area'
def area(p):
    if p['area_entered_ha']: return float(p['area_entered_ha'])
    if not p['slope_pct_entered']: return None
    s, R, f = float(p['slope_pct_entered']) / 100, float(p['radius_m_entered']), float(p['area_fraction_entered'])  # D2 : fraction conservée
    if s == 0: return math.pi * R ** 2 * f / 10000
    if SLOPE.get(p['protocol_version']) == CORRECTED:    # D3 : rayon corrigé de la pente (formule de référence) → surface à plat visée
        return math.pi * R ** 2 * f / 10000
    if SLOPE.get(p['protocol_version']) == LENGTHENED:   # D3 : ruban L = R (1 + pente) le long du sol ; cos(atan s) = 1/√(1 + s²)
        return math.pi * (R * (1 + s)) ** 2 * f / math.sqrt(1 + s * s) / 10000
    if SLOPE.get(p['protocol_version']) == OVAL:         # D6 : ovale, R en travers, L = R (1 + pente) dans la pente, projeté à plat
        return math.pi * R * (R * (1 + s)) * f / math.sqrt(1 + s * s) / 10000
    return None
A = {p['source_locator']: area(p) for p in plots}
V = {p['source_locator']: p['protocol_version'] for p in plots}
RULE = {d['version'] for d in dec if d['aspect'] == 'plot_total_semantics' and d['value'] == 'sum_of_printed_columns'}
total_ok = lambda p: A[p] is not None and V[p] in RULE   # total de fiche utilisable : surface déterminée et règle établie
strata = defaultdict(list)
for p in plots: strata[p['stratum']].append(p['source_locator'])

by_policy = {r['coverage_policy']: r for r in runs}
R = defaultdict(list)
for r in res: R[r['run_policy']].append(r)
def rows(policy, **kw): return [r for r in R[policy] if all(r[k] == v for k, v in kw.items())]
def one(policy, **kw):
    x = rows(policy, **kw)
    assert len(x) == 1, (kw, len(x)); return x[0]

# ------------------------------------------------ exécutions et empreinte
chk('K01', 'Deux exécutions : « strict » (défaut) et « usable_plots_only » (demande explicite)', ['strict', 'usable_plots_only'], sorted(by_policy))
chk('K02', 'Empreinte = SHA-256 (Python hashlib) de inputs_canonical pour chaque exécution', True,
    all(hashlib.sha256(r['inputs_canonical'].encode('utf-8')).hexdigest() == r['inputs_hash'] for r in runs))
canon = json.loads(by_policy['strict']['inputs_canonical'])
chk('K03', 'Forme canonique : spec inputs-v1, aucun UUID, ni auteur, ni date', [True, False, False],
    ['inputs-v1' == canon['spec'], bool(re.search(r'[0-9a-f]{8}-[0-9a-f]{4}-', by_policy['strict']['inputs_canonical'])), bool(re.search(r'20\d\d-\d\d-\d\dT', by_policy['strict']['inputs_canonical']))])
dry = json.load(open(f'{O}/strict-rerun/dry-run.json'))
chk('K04', 'Recalcul à blanc de la même demande : même empreinte que l’exécution « strict » enregistrée', by_policy['strict']['inputs_hash'], dry['inputsHash'])
chk('K05', 'Les deux politiques ont des empreintes différentes (la politique fait partie de l’entrée)', True, by_policy['strict']['inputs_hash'] != by_policy['usable_plots_only']['inputs_hash'])
before, after = open(f'{O}/checksum-4b-before.txt').read(), open(f'{O}/checksum-4b-after.txt').read()
chk('K06', 'Tables 4B (terrain, référentiels, historique) identiques avant/après calcul (md5 du contenu, 20 tables)', True, before == after and len(before.strip().split('\n')) == 20)
hh = [l.strip().split('\t')[1] for l in open(f'{O}/hash-history-4c.tsv') if l.strip()]
hs = [re.search(r'strict=([0-9a-f]{64})', l).group(1) for l in hh]
chk('K08', 'Historique : chaque reconstruction complète de la base (nouveaux UUID, dates) redonne la même empreinte « strict »', [True, 1], [hs[-1] == by_policy['strict']['inputs_hash'], len(set(hs))])
chk('K07', 'Le moteur ne lit pas les valeurs Excel : l’export brut ne référence pas inv.historical_value', False, 'historical_value' in open(RAWSQL).read())

# ------------------------------------------------ placettes
pa = rows('strict', scope='plot', metric_code='area')
undet = sorted(r['plot_locator'] for r in pa if r['status'] == 'NOT_COMPUTABLE')
slope_pos = sorted(p['source_locator'] for p in plots if not p['area_entered_ha'] and p['slope_pct_entered'] and float(p['slope_pct_entered']) > 0)
sloped = sorted(r['plot_locator'] for r in pa if r['status'] == 'COMPUTED' and r['method_code'] == 'area_oval_lengthened_along_slope_projected' and r['plot_locator'] in slope_pos)
chk('K10', '53 surfaces déterminées, aucune PLOT_AREA_UNDETERMINED ; les 8 placettes à pente > 0 calculées en ovale tendu selon la fiche de terrain (décision D6)', [53, 0, slope_pos], [sum(r['status'] == 'COMPUTED' for r in pa), len(undet), sloped])
rad = [(r['plot_locator'], float(r['value']), A[r['plot_locator']]) for r in pa if r['method_code'] in ('area_circle_radius_fraction', 'area_oval_lengthened_along_slope_projected')]
chk('K11', 'Placettes à rayon recalculées en Python : π R² f (3 plates) et π R × R (1 + pente) × f / √(1 + pente²) (8 en pente, ovale D6), écart relatif < 1e-12', 11, len([1 for _, v, a in rad if a and abs(v - a) / a < 1e-12]))
chk('K12', 'Aucune surface tirée d’une valeur Excel : méthodes area_entered (42), area_circle_radius_fraction (3) et area_oval_lengthened_along_slope_projected (8)',
    {'area_entered': 42, 'area_circle_radius_fraction': 3, 'area_oval_lengthened_along_slope_projected': 8},
    dict(Counter(r['method_code'] for r in pa if r['status'] == 'COMPUTED')))
pt = [r for r in rows('strict', scope='plot', metric_code='n_ha') if r['species_label'] == '' and r['class_label'] == '']
err = max(abs(float(r['value']) - stems[r['plot_locator']] / A[r['plot_locator']]) / (stems[r['plot_locator']] / A[r['plot_locator']]) for r in pt if r['status'] == 'COMPUTED')
chk('K13', 'N/ha total de placette : surface et règle de total établies partout (v2 inférée du classeur, v1 décision D3) → 53 placettes calculées ; valeurs = Σ tiges / surface',
    {'COMPUTED': 53, 'exact': True},
    {**dict(Counter(r['reason_code'] or r['status'] for r in pt)), 'exact': err < 1e-12})
plab = [r for r in rows('strict', scope='plot', metric_code='n_ha') if r['species_label'] and not r['class_label'] and r['status'] == 'COMPUTED']
errl = max(abs(float(r['value']) - stems_label[(r['plot_locator'], r['species_label'])] / A[r['plot_locator']]) for r in plab)
chk('K13b', 'N/ha par libellé de placette = Σ tiges du libellé / surface, recalculé pour toutes les colonnes imprimées des 53 placettes', [len({r['plot_locator'] for r in plab}), True],
    [53, errl < 1e-9])
pl = rows('strict', scope='plot', metric_code='n_ha')
lab_rows = {(r['plot_locator'], r['species_label']) for r in pl if r['species_label']}
chk('K14', 'Résultats par libellé seulement pour les colonnes imprimées (aucun libellé inventé sur une fiche)', True, all(l in printed[p] for p, l in lab_rows) and len(lab_rows) == sum(len(v) for v in printed.values()))
lc = [r for r in pl if r['species_label'] and r['class_label'] and r['status'] == 'COMPUTED']
sum_lc = defaultdict(float)
for r in lc: sum_lc[r['plot_locator']] += float(r['value']) * A[r['plot_locator']]
chk('K15', 'Cohortes : Σ (N/ha libellé × classe × surface) = Σ tiges de la placette (pas de dépliage, pas de perte)', True, all(abs(sum_lc[p] - stems[p]) < 1e-6 for p in sum_lc) and len(sum_lc) == 53)
chk('K16', 'Aucune mesure arbre par arbre utilisée ou créée ; aucune ligne Hdom/volume calculée ; G, Dg, Dm, part G calculés seulement par le diamètre représentatif de classe', [0, 0],
    [sum(1 for r in res if r['metric_code'] in ('hdom', 'v_ha') and r['status'] == 'COMPUTED') + int(open(f'{B}/db/db_counts.csv').read().split('\n')[1].split(',')[7]),
     sum(1 for r in res if r['metric_code'] in ('g_ha', 'dg', 'dm', 'share_g') and r['status'] == 'COMPUTED' and r['method_code'].startswith('tree_'))])
reasons = Counter((r['metric_code'], r['reason_code']) for r in res if r['metric_code'] in ('hdom', 'v_ha'))
chk('K17', 'Hdom : NO_HEIGHT_DATA ; volume : NO_ACTIVE_TARIFF (seuls motifs) ; plus aucun motif DBH_CLASS_CONVENTION_NOT_VALIDATED ni CONVENTION_SCHEME_MISMATCH (décision D4)',
    ['NO_HEIGHT_DATA', 'NO_ACTIVE_TARIFF', 0],
    ['/'.join(sorted({r for (m, r) in reasons if m == x})) for x in ('hdom', 'v_ha')] + [sum(1 for r in res if r['reason_code'] in ('DBH_CLASS_CONVENTION_NOT_VALIDATED', 'CONVENTION_SCHEME_MISMATCH'))])
def conv_ok(c):
    return all(float(v['minCm']) == float(l) - 2.5 and float(v['maxCm']) == float(l) + 2.5 and float(v['representativeDbhCm']) == float(l) for l, v in c['classes'].items())
cv = canon.get('conventions', {})
chk('K17b', 'Entrée canonique : une convention par grille (D4 : classe = libellé ± 2,5 cm, centre de classe), 17 classes chacune, recontrôlées classe par classe',
    {'request': ['COMBES_CLASSES_10@1', 'COMBES_CLASSES_5@1'], 'COMBES_CLASSES_10@1': ['COMBES_GRID_10@1', 'class_midpoint', 17, True], 'COMBES_CLASSES_5@1': ['COMBES_GRID_5@1', 'class_midpoint', 17, True]},
    {'request': canon['request']['dbhClassConvention'], **{k: [c['scheme'], c['representativeRule'], len(c['classes']), conv_ok(c)] for k, c in cv.items()}})
# Diamètres recalculés en Python depuis les comptages 4B : diamètre représentatif = libellé de classe (D4)
gp, d2p, d1p, gpl = defaultdict(float), defaultdict(float), defaultdict(float), defaultdict(float)
for t in tallies:
    d, n, pl_ = float(t['class_label']), int(t['stem_count']), t['plot_locator']
    gp[pl_] += n * math.pi * (d / 200) ** 2; d2p[pl_] += n * d * d; d1p[pl_] += n * d; gpl[(pl_, t['species_label'])] += n * math.pi * (d / 200) ** 2
def rel(x, y): return abs(x - y) / abs(y) if y else abs(x)
pg = [r for r in rows('strict', scope='plot', metric_code='g_ha') if r['species_label'] == '']
pgl = [r for r in rows('strict', scope='plot', metric_code='g_ha') if r['species_label'] and r['status'] == 'COMPUTED']
pdg = {r['plot_locator']: r for r in rows('strict', scope='plot', metric_code='dg') if r['species_label'] == ''}
pdm = {r['plot_locator']: r for r in rows('strict', scope='plot', metric_code='dm') if r['species_label'] == ''}
okd = all((pdg[p]['status'] == 'COMPUTED' and rel(float(pdg[p]['value']), math.sqrt(d2p[p] / stems[p])) < 1e-12 and rel(float(pdm[p]['value']), d1p[p] / stems[p]) < 1e-12) if stems[p] > 0
          else (pdg[p]['reason_code'] == 'NO_STEMS' and pdm[p]['reason_code'] == 'NO_STEMS') for p in A)
chk('K18', 'Placettes : G/ha total (53) et par libellé = Σ n·π(d/200)² / surface ; Dg = √(Σ n·d² / Σ n) ; Dm = Σ n·d / Σ n (d = centre de classe), recalculés en Python',
    [53, True, len(pgl), True, True],
    [sum(r['status'] == 'COMPUTED' for r in pg), all(rel(float(r['value']), gp[r['plot_locator']] / A[r['plot_locator']]) < 1e-12 for r in pg if r['status'] == 'COMPUTED'),
     sum(len(printed[p]) for p in A), all(rel(float(r['value']), gpl[(r['plot_locator'], r['species_label'])] / A[r['plot_locator']]) < 1e-12 for r in pgl), okd])

# ------------------------------------------------ strates
def expect(stratum, est, policy, label=None):
    refs = strata[stratum]
    usable = [p for p in refs if (total_ok(p) if label is None else (A[p] is not None and label in printed[p]))]
    if policy == 'strict' and len(usable) < len(refs): return ('NOT_COMPUTABLE', None, None)
    if not usable: return ('NOT_COMPUTABLE', None, None)
    y = [stems[p] if label is None else stems_label[(p, label)] for p in usable]; a = [A[p] for p in usable]; n = len(y)
    if est == 'RATIO_SUM_N_SUM_AREA':
        v = sum(y) / sum(a)
        se = math.sqrt(sum((yi - v * ai) ** 2 for yi, ai in zip(y, a)) / ((n - 1) * n * (sum(a) / n) ** 2)) if n > 1 else None
    else:
        d = [yi / ai for yi, ai in zip(y, a)]; v = sum(d) / n
        se = math.sqrt(sum((x - v) ** 2 for x in d) / (n - 1) / n) if n > 1 else None
    return ('COMPUTED', v, se)
bad = []
for pol in ('strict', 'usable_plots_only'):
    for st in strata:
        for est in ('RATIO_SUM_N_SUM_AREA', 'MEAN_OF_PLOT_DENSITIES'):
            r = one(pol, scope='stratum', stratum=st, metric_code='n_ha', estimator=est, species_label='', class_label='')
            s, v, se = expect(st, est, pol)
            ok = r['status'] == s and (v is None or abs(float(r['value']) - v) / v < 1e-12) and (se is None or abs(float(r['standard_error']) - se) / se < 1e-9) and (se is not None or r['standard_error'] == '')
            if not ok: bad.append((pol, st, est, r['status'], r['value'], v))
nlab = 0
for pol in ('strict', 'usable_plots_only'):
    for st in strata:
        for lab in sorted({l for p in strata[st] for l in printed[p]}):
            for est in ('RATIO_SUM_N_SUM_AREA', 'MEAN_OF_PLOT_DENSITIES'):
                r = one(pol, scope='stratum', stratum=st, metric_code='n_ha', estimator=est, species_label=lab, class_label='')
                s_, v, se = expect(st, est, pol, lab); nlab += 1
                ok = r['status'] == s_ and (v is None or abs(float(r['value']) - v) <= 1e-12 * max(1, v)) and (se is None or abs(float(r['standard_error']) - se) <= 1e-9 * max(1, se))
                if not ok: bad.append((pol, st, lab, est, r['status'], r['value'], v))
chk('K20', f'N/ha de strate recalculé en Python (total et {nlab // 4} couples strate × libellé ; 2 estimateurs × 2 politiques ; valeur, statut, erreur-type)', [], bad)
st_strict = {st: one('strict', scope='stratum', stratum=st, metric_code='n_ha', estimator='RATIO_SUM_N_SUM_AREA', species_label='', class_label='') for st in strata}
chk('K21', 'Strict, total toutes colonnes : calculé pour les 9 strates, couverture complète (toutes les surfaces et règles de total établies)',
    sorted(strata), sorted(s for s, r in st_strict.items() if r['status'] == 'COMPUTED' and r['coverage_status'] == 'complete' and r['plots_used'] == r['plots_expected']))
def lab_val(st, lab, est='RATIO_SUM_N_SUM_AREA'):
    return float(one('strict', scope='stratum', stratum=st, metric_code='n_ha', estimator=est, species_label=lab, class_label='')['value'])
nd = sum(stems_label[(p, 'Doulgas')] for p in strata['Futaie douglas adulte'])
nc = sum(stems_label[(p, 'Chêne')] for p in strata['Jeune futaie de chêne chetif'])
chk('K22', f'Valeurs calculées à la main (rapport, libellés tels qu’écrits) : Doulgas, Futaie douglas adulte = {nd}/0,52 ; Chêne, Jeune futaie de chêne chétif = {nc}/0,45',
    [round(nd / 0.52, 3), round(nc / 0.45, 3)], [round(lab_val('Futaie douglas adulte', 'Doulgas'), 3), round(lab_val('Jeune futaie de chêne chetif', 'Chêne'), 3)])
dd = [stems_label[(p, 'Doulgas')] / A[p] for p in strata['Futaie douglas adulte']]
chk('K23', 'Doulgas, Futaie douglas adulte, moyenne des densités par placette (recalcul manuel des 5 densités)', round(sum(dd) / len(dd), 3), round(lab_val('Futaie douglas adulte', 'Doulgas', 'MEAN_OF_PLOT_DENSITIES'), 3))
cov = [(r['stratum'], r['plots_expected'], r['plots_used'], r['plots_unusable'], r['coverage_status'], r['reason_code']) for r in rows('usable_plots_only', scope='stratum', metric_code='n_ha', estimator='RATIO_SUM_N_SUM_AREA', species_label='', class_label='') if r['stratum'] in ('Aulnaie', 'Futaie adulte de chêne', 'Haut-perchis de robinier')]
chk('K24', 'usable_plots_only, total : Aulnaie 5/5, chêne adulte 23/23 et robinier 4/4, couverture complète', sorted([('Aulnaie', '5', '5', '0', 'complete', ''), ('Futaie adulte de chêne', '23', '23', '0', 'complete', ''), ('Haut-perchis de robinier', '4', '4', '0', 'complete', '')]), sorted(cov))
agg = [r for r in res if r['scope'] == 'stratum']
okc = all(r['coverage_status'] and int(r['plots_used']) + int(r['plots_unusable']) + int(r['plots_excluded']) == int(r['plots_expected']) and len(json.loads(r['coverage_details'])) == int(r['plots_unusable']) + int(r['plots_excluded']) for r in agg)
chk('K25', 'Chaque résultat agrégé porte sa couverture (attendues = utilisées + inutilisables + exclues ; un motif par placette non utilisée)', [True, len(agg)], [okc, len(agg)])
silent = [r for r in agg if r['coverage_policy'] == 'strict' and r['status'] == 'COMPUTED' and r['coverage_status'] != 'complete']
chk('K26', 'Strict : aucun résultat calculé en omettant une placette inutilisable', 0, len(silent))
undet_reason = {d['plot']: d['reason'] for r in agg if r['stratum'] == 'Aulnaie' and r['metric_code'] == 'n_ha' and r['estimator'] == 'RATIO_SUM_N_SUM_AREA' and r['species_label'] == '' and r['class_label'] == '' and r['run_policy'] == 'strict' for d in json.loads(r['coverage_details'])}
chk('K27', 'Aulnaie strict : aucune placette non utilisée (les 2 placettes en pente sont calculées en ovale, décision D6)', {}, undet_reason)
labels_rows = {(r['stratum'], r['species_label']) for r in agg if r['species_label']}
chk('K28', 'Libellés non fusionnés : Doulgas, Douglas, Douglas sec, Merisier BE/BO restent des résultats distincts', True,
    all(any(l == x for (_, l) in labels_rows) for x in ('Doulgas', 'Douglas', 'Douglas sec')) and any(re.match(r'Merisier', l) for (_, l) in labels_rows))
def est_y(stratum, est, policy, yf, label=None):
    refs = strata[stratum]
    usable = [p for p in refs if (total_ok(p) if label is None else (A[p] is not None and label in printed[p]))]
    if (policy == 'strict' and len(usable) < len(refs)) or not usable: return ('NOT_COMPUTABLE', None, None)
    y = [yf(p) for p in usable]; a = [A[p] for p in usable]; n = len(y)
    if est == 'RATIO_SUM_N_SUM_AREA':
        v = sum(y) / sum(a)
        se = math.sqrt(sum((yi - v * ai) ** 2 for yi, ai in zip(y, a)) / ((n - 1) * n * (sum(a) / n) ** 2)) if n > 1 else None
    else:
        d = [yi / ai for yi, ai in zip(y, a)]; v = sum(d) / n
        se = math.sqrt(sum((x - v) ** 2 for x in d) / (n - 1) / n) if n > 1 else None
    return ('COMPUTED', v, se)
# Composition par essence (décision D5, lot 4C-D6) : table de la décision, transcrite ici indépendamment du script SQL
D5 = {'Aulne': 'alnus_glutinosa', 'Bouleau': 'betula_pendula', 'BOULOT': 'betula_pendula', 'Charme': 'carpinus_betulus', 'Chataigner': 'castanea_sativa',
      'Chêne': 'quercus_spp', 'Douglas': 'pseudotsuga_menziesii', 'Doulgas': 'pseudotsuga_menziesii', 'Douglas sec': 'pseudotsuga_menziesii',
      'Feuillus divers': 'broadleaf_misc', 'Frêne': 'fraxinus_excelsior', 'Hêtre': 'fagus_sylvatica', 'Merisier': 'prunus_avium', 'Merisier BE': 'prunus_avium',
      'Merisier BO': 'prunus_avium', 'Meurisier': 'prunus_avium', 'Robinier': 'robinia_pseudoacacia'}
DEAD = {'Douglas sec'}
ci = canon.get('speciesInterpretations', [])
chk('K29', 'Entrée canonique : interprétations confirmées = décision D5 (17 libellés → essence ; « Douglas sec » mort sur pied) ; tous les libellés imprimés couverts',
    [sorted(D5.items()), sorted(DEAD), True],
    [sorted((l, v) for l, a, v in ci if a == 'species'), sorted(l for l, a, v in ci if a == 'stem_state' and v == 'dead_standing'), all(l in D5 for v in printed.values() for l in v)])
comp = [r for r in agg if r['metric_code'] == 'share_n' and r['method_code'] == 'share_by_confirmed_species_interpretation']
badc, ncomp = [], 0
for pol in ('strict', 'usable_plots_only'):
    for st in strata:
        for est in ('RATIO_SUM_N_SUM_AREA', 'MEAN_OF_PLOT_DENSITIES'):
            got = {r['species_code']: r for r in comp if r['run_policy'] == pol and r['stratum'] == st and r['estimator'] == est}
            labs = {l for p in strata[st] if total_ok(p) for l in printed[p] if stems_label[(p, l)] > 0 and l not in DEAD}
            codes = sorted({D5[l] for l in labs})
            den = est_y(st, est, pol, lambda p: stems[p])[1]
            exp = {c: est_y(st, est, pol, lambda p, c=c: sum(stems_label[(p, l)] for l in printed[p] if l not in DEAD and D5.get(l) == c))[1] / den for c in codes}
            ok = sorted(got) == codes and all(got[c]['status'] == 'COMPUTED' and rel(float(got[c]['value']), exp[c]) < 1e-12 for c in codes)
            ncomp += len(codes)
            if not ok: badc.append((pol, st, est, sorted(got), codes))
chk('K29b', f'Composition par essence recalculée en Python ({ncomp} parts : 9 strates × 2 estimateurs × 2 politiques), dénominateur = toutes les tiges ; « Douglas sec » jamais attribué', [], badc)
dead_share = sum(float(r['value']) for r in comp if r['run_policy'] == 'strict' and r['stratum'] == 'Futaie douglas adulte' and r['estimator'] == 'RATIO_SUM_N_SUM_AREA')
dsec = sum(stems_label[(p, 'Douglas sec')] for p in strata['Futaie douglas adulte']) / sum(stems[p] for p in strata['Futaie douglas adulte'])
chk('K29c', 'Futaie douglas adulte (rapport, strict) : Σ parts par essence + part du libellé « Douglas sec » = 1 (le mort sur pied est laissé à part, sans renormalisation)', True, abs(dead_share + dsec - 1) < 1e-12)
mixed = [r for r in rows('strict', scope='stratum', stratum='Futaie adulte de chêne', metric_code='n_ha', estimator='RATIO_SUM_N_SUM_AREA') if r['class_label'] and r['species_label'] == '']
chk('K30', 'Futaie adulte de chêne : deux grilles de classes (10→ et 5→) jamais mélangées : aucune classe calculée en strict', 0, sum(r['status'] == 'COMPUTED' for r in mixed))

badd, ng = [], 0
for pol in ('strict', 'usable_plots_only'):
    for st in strata:
        for est in ('RATIO_SUM_N_SUM_AREA', 'MEAN_OF_PLOT_DENSITIES'):
            s_, g, se = est_y(st, est, pol, lambda p: gp[p])
            r = one(pol, scope='stratum', stratum=st, metric_code='g_ha', estimator=est, species_label='', class_label='')
            ok = r['status'] == s_ and (g is None or rel(float(r['value']), g) < 1e-12) and (se is None or rel(float(r['standard_error']), se) < 1e-9) and (se is not None or r['standard_error'] == '')
            if s_ == 'COMPUTED':
                nn, d2, d1 = (est_y(st, est, pol, f)[1] for f in (lambda p: stems[p], lambda p: d2p[p], lambda p: d1p[p]))
                rdg = one(pol, scope='stratum', stratum=st, metric_code='dg', estimator=est, species_label='', class_label='')
                rdm = one(pol, scope='stratum', stratum=st, metric_code='dm', estimator=est, species_label='', class_label='')
                ok = ok and rel(float(rdg['value']), math.sqrt(d2 / nn)) < 1e-12 and rel(float(rdm['value']), d1 / nn) < 1e-12
            if not ok: badd.append((pol, st, est, r['status'], r['value'], g))
            for lab in sorted({l for p in strata[st] for l in printed[p]}):
                s_, g, se = est_y(st, est, pol, lambda p: gpl[(p, lab)], lab); ng += 1
                r = one(pol, scope='stratum', stratum=st, metric_code='g_ha', estimator=est, species_label=lab, class_label='')
                ok = r['status'] == s_ and (g is None or abs(float(r['value']) - g) <= 1e-12 * max(1, g)) and (se is None or abs(float(r['standard_error']) - se) <= 1e-9 * max(1, se))
                if not ok: badd.append((pol, st, lab, est, r['status'], r['value'], g))
chk('K19', f'G/ha de strate recalculé en Python (total, valeur et erreur-type ; Dg et Dm ; {ng // 4} couples strate × libellé) ; 2 estimateurs × 2 politiques', [], badd)
fac = one('strict', scope='stratum', stratum='Futaie adulte de chêne', metric_code='g_ha', estimator='RATIO_SUM_N_SUM_AREA', species_label='', class_label='')
chk('K31', 'Futaie adulte de chêne (fiches des deux grilles) : G/ha strict calculé sur ses 23 placettes, chacune avec la convention de sa grille',
    ['COMPUTED', '23', 'complete', ['1', '2']], [fac['status'], fac['plots_used'], fac['coverage_status'], sorted({V[p] for p in strata['Futaie adulte de chêne']})])

# ------------------------------------------------ estimateurs, règle de total, comparaison
ests = {e['code']: (json.loads(e['definition']), int(e['used_as_historical'])) for e in rd(f'{O}/db/db4c_estimators.csv')}
chk('K40', 'Estimateurs : rapport Σn/Σs typé area_weighted (RATIO_SUM_N_SUM_AREA et historique COMBES_XLSX_RATIO du protocole) ; moyenne typée mean_per_plot ; aucun mean_per_plot pondéré par la surface',
    {'RATIO_SUM_N_SUM_AREA': 'area_weighted/plot_area/ratio_estimator', 'COMBES_XLSX_RATIO': 'area_weighted/plot_area/ratio_estimator (historique de 2 versions)', 'MEAN_OF_PLOT_DENSITIES': 'mean_per_plot/equal_plots/mean_of_plot_values', 'mean_per_plot+plot_area': 0},
    {'RATIO_SUM_N_SUM_AREA': '/'.join(ests['RATIO_SUM_N_SUM_AREA'][0][k] for k in ('kind', 'weighting', 'nEstimator')),
     'COMBES_XLSX_RATIO': '/'.join(ests['COMBES_XLSX_RATIO'][0][k] for k in ('kind', 'weighting', 'nEstimator')) + f" (historique de {ests['COMBES_XLSX_RATIO'][1]} versions)",
     'MEAN_OF_PLOT_DENSITIES': '/'.join(ests['MEAN_OF_PLOT_DENSITIES'][0][k] for k in ('kind', 'weighting', 'nEstimator')),
     'mean_per_plot+plot_area': sum(1 for d, _ in ests.values() if d.get('kind') == 'mean_per_plot' and d.get('weighting') == 'plot_area')})
ev = {d['version']: json.loads(d['evidence']) for d in dec if d['aspect'] == 'plot_total_semantics' and d['evidence']}
v1t = [d for d in dec if d['version'] == '1' and d['aspect'] == 'plot_total_semantics']
chk('K41', 'Règle « total de fiche = Σ colonnes imprimées » : v2 inferred_from_source (277 totaux Excel concordants, 0 écart) ; v1 décision humaine D3 du 2026-12-10 (aucun total de fiche dans le classeur, donc aucune preuve ni inférence) ; D1/D2/D3 restent des décisions humaines',
    {'v2': ['inferred_from_source', 277, 0], 'v1': ['human_decision', 'sum_of_printed_columns', None, True], 'D1D2D3': ['human_decision']},
    {'v2': [next(d['basis'] for d in dec if d['version'] == '2' and d['aspect'] == 'plot_total_semantics'), ev['2']['matches'], ev['2']['mismatches']] if '2' in ev else None,
     'v1': [v1t[0]['basis'], v1t[0]['value'], ev.get('1'), 'D3' in v1t[0]['note']] if len(v1t) == 1 else [len(v1t)],
     'D1D2D3': sorted({d['basis'] for d in dec if d['aspect'] in ('empty_cell_semantics', 'area_fraction_semantics', 'slope_correction')})})
# Recontrôle indépendant depuis la base : chaque total Excel de fiche = Σ des comptages en base dans sa plage
def cn(x):
    n = 0
    for ch in x: n = n * 26 + ord(ch) - 64
    return n
tal_cells = defaultdict(int)
for t in tallies:
    sh, c = t['tally_locator'].split('!'); m = re.fullmatch(r'([A-Z]+)(\d+)', c); tal_cells[(sh, cn(m.group(1)), int(m.group(2)))] += int(t['stem_count'])
hist4b = rd(f'{B}/db/db_historical.csv')
tot = [h for h in hist4b if h['metric_code'] in ('plot_row_total', 'plot_column_total')]
okt = 0
for h in tot:
    sh = h['source_locator'].split('!')[0]
    m = re.fullmatch(r'=SUM\(([A-Z]+)(\d+):([A-Z]+)(\d+)\)', h['formula'].replace(' ', ''))
    c1, r1, c2, r2 = cn(m.group(1)), int(m.group(2)), cn(m.group(3)), int(m.group(4))
    if r1 == r2 and c1 != c2 and not any(k[0] == sh and k[2] == r1 for k in tal_cells):   # ligne des totaux de colonne : total général de la fiche
        rows_ = [x for x in tot if x['source_locator'].split('!')[0] == sh and re.search(r'(\d+)$', x['source_locator']).group(1) == str(r1) and x is not h]
        raw = sum(float(x['value'] or 0) for x in rows_)
    else:
        raw = sum(v for (s2, c, r), v in tal_cells.items() if s2 == sh and c1 <= c <= c2 and r1 <= r <= r2)
    okt += abs(raw - float(h['value'] or 0)) < 1e-9
chk('K42', 'Recontrôle depuis la base : chaque total Excel de fiche (lignes et colonnes) = somme des comptages en base dans sa plage', [len(tot), len(tot)], [len(tot), okt])
cmpr = [json.loads(l) for l in open(f'{O}/comparison4c.jsonl')]
psg = [c for c in cmpr if c['source'] == 'psg']
chk('K43', 'Comparaison PSG ↔ moteur : toujours NOT_COMPARABLE (sujet ou rattachement non confirmé), jamais d’écart ni de verdict', [len(psg), 0],
    [sum(c['status'] == 'NOT_COMPARABLE' and c['reason'] in ('SUBJECT_UNCONFIRMED', 'NO_STRATUM_CANDIDATE') for c in psg), sum('difference' in c for c in psg)])
xc = [c for c in cmpr if c['source'] == 'excel' and c['status'] == 'COMPARED']
chk('K44', 'Comparaison Excel ↔ moteur seulement à sujet identique (un seul libellé tracé depuis les formules) : Jeune futaie de chêne chétif!Z46 = Chêne 175,556, écart < 1e-9',
    [['Jeune futaie de chêne chetif!Z46'], True], [[c['ref'] for c in xc], all(len(c['subject']['labels']) == 1 and abs(c['difference']) < 1e-9 for c in xc)])

with open(f'{O}/checks4c.jsonl', 'w') as f:
    for c in checks: f.write(json.dumps(c, ensure_ascii=False, default=str) + '\n')
for c in checks: print(c['id'], c['verdict'], c['title'], '' if c['verdict'] == 'PASS' else f"— attendu {c['expected']} ; obtenu {c['obtained']}")
n = sum(c['verdict'] == 'PASS' for c in checks)
print(f'\nContrôles 4C : {n}/{len(checks)} PASS')
sys.exit(0 if n == len(checks) else 1)
