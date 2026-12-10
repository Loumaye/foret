#!/usr/bin/env python3
"""
Contrôles de bout en bout Combes (étape 4D) sur deux reconstructions complètes et indépendantes (A et B) :
non-régression contre la référence validée (tooling/e2e/combes-golden.json), déterminisme A = B,
invariance des données brutes, NOT_COMPUTABLE attendus, RLS / audit / immuabilité.
Lot 5D-C3c : décision DC3-01 (guide de stations des Combes) observée en fin de chaîne (out/dc301.json), contrôles
GS01 à GS06 hors référence dorée, et auto-contrôle par altérations GN01, GN02.
La référence ne contient que des agrégats (compteurs, empreintes, valeurs calculées) : aucune donnée brute,
aucune donnée personnelle.
Usage : check_e2e.py <travail A> <travail B> <rls-audit A.json> <sources> <référence.json> <sortie.jsonl> [--write-golden]
"""
import csv, hashlib, json, os, re, sys
from collections import Counter

A, Bw, RLS, SRC, GOLD, OUT = sys.argv[1:7]
WRITE = '--write-golden' in sys.argv
rd = lambda p: list(csv.DictReader(open(p, newline='')))
sha = lambda b: hashlib.sha256(b).hexdigest()
def digest_rows(rows, drop=()):
    lines = sorted(json.dumps({k: v for k, v in r.items() if k not in drop}, ensure_ascii=False, sort_keys=True) for r in rows)
    return sha('\n'.join(lines).encode('utf-8'))

def observe(W):
    B4, C4 = f'{W}/inventaire/out4b', f'{W}/inventaire/out4c'
    o = {}
    pages = sorted(os.listdir(f'{W}/pages'))
    o['pages'] = {'count': len(pages), 'sha256': sha(b''.join(open(f'{W}/pages/{p}', 'rb').read() for p in pages))}
    o['pages_regeneration'] = open(f'{W}/pages-regen.status').read().strip().split('\n')
    ex = json.load(open(f'{W}/out/export.json'))
    o['reconstruction'] = {
        'cadastral_parcels': len(ex['cadastral']), 'forest_parcels': len(ex['forest_parcels']), 'management_units': len(ex['units']),
        'owners': len(ex['owner'] or []), 'owner_private_rows': ex['owner_private_rows'],
        'geometry_statuses': ex['checks']['geometry_statuses'], 'entities_without_provenance': ex['checks']['entities_without_provenance'],
        'insee_filled': ex['checks']['insee_filled'], 'insee_filled_with_user_statement': ex['checks']['insee_filled_with_user_statement'], 'prefix_filled': ex['checks']['prefix_filled'],
        'findings_by_status': dict(sorted(Counter(f['status'] for f in ex['findings']).items())),
        'content_sha256': sha(json.dumps({**{k: ex[k] for k in ('cadastral', 'forest_parcels', 'units')}, 'declared_gap': {k: v for k, v in (ex['declared_gap'] or {}).items() if not k.endswith('_id')}},
                                         ensure_ascii=False, sort_keys=True).encode('utf-8')),
    }
    counts = rd(f'{B4}/db/db_counts.csv')[0]
    o['import_4b_counts'] = {k: counts[k] for k in ('campaigns', 'strata', 'plots', 'revisions', 'plot_columns', 'tallies', 'stems', 'tree_measurements', 'historical_values', 'findings',
                                                     'positioned_plots', 'confirmed_groups', 'confirmed_interpretations', 'plot_decisions', 'class_conventions', 'batch_status')}
    conc = [json.loads(l) for l in open(f'{B4}/concordance.jsonl')]
    o['concordance'] = f"{sum(c['verdict'] == 'PASS' for c in conc)}/{len(conc)}"
    plots, tallies = rd(f'{B4}/db/db_plots.csv'), rd(f'{B4}/db/db_tallies.csv')
    st = Counter(); sp = Counter(); pv = Counter(p['protocol_version'] for p in plots)
    for t in tallies: st[t['plot_locator'].split('!')[0]] += int(t['stem_count'])
    for p in plots: sp[p['stratum']] += 1
    o['strata'] = {s: {'plots': sp[s], 'stems': st[s]} for s in sorted(sp)}
    o['protocol_versions'] = dict(sorted(pv.items()))
    o['raw_digests'] = {
        'tallies': digest_rows(tallies), 'plots': digest_rows(plots, drop=('plot_id',)), 'columns': digest_rows(rd(f'{B4}/db/db_columns.csv')),
        'historical': digest_rows(rd(f'{B4}/db/db_historical.csv')), 'findings': digest_rows(rd(f'{B4}/db/db_findings.csv')),
        'groups': digest_rows(rd(f'{B4}/db/db_groups.csv'), drop=('decided_by',)), 'declared': digest_rows(rd(f'{B4}/db/db_declared.csv')),
        'interpretations': digest_rows(rd(f'{B4}/db/db_interpretations.csv')),
    }
    o['findings_by_code'] = dict(sorted(Counter(f"{f['code']}/{f['severity']}" for f in rd(f'{B4}/db/db_findings.csv')).items()))
    inf = json.load(open(f'{B4}/plot_total_inference.json'))
    o['plot_total_rule'] = {v: [x['inference']['basis'] if x['inference'] else None, x['matches'], x['mismatches'], x['totals_checked']] for v, x in sorted(inf['by_protocol_version'].items())}
    k4 = [json.loads(l) for l in open(f'{C4}/checks4c.jsonl')]
    o['checks_4c'] = f"{sum(c['verdict'] == 'PASS' for c in k4)}/{len(k4)}"
    runs = rd(f'{C4}/db/db4c_runs.csv')
    o['runs'] = {r['coverage_policy']: {'inputs_hash': r['inputs_hash'], 'engine': r['engine_version'], 'results': r['n_results']} for r in runs}
    o['dry_run_hash'] = json.load(open(f'{C4}/strict-rerun/dry-run.json'))['inputsHash']
    res = rd(f'{C4}/db/db4c_results.csv')
    o['results_digest'] = {pol: digest_rows([r for r in res if r['run_policy'] == pol], drop=('run_id',)) for pol in sorted({r['run_policy'] for r in res})}
    o['results_status'] = dict(sorted(Counter(f"{r['run_policy']}/{r['scope']}/{r['status']}" for r in res).items()))
    o['not_computable_reasons'] = dict(sorted(Counter(f"{r['run_policy']}/{r['scope']}/{r['metric_code']}/{r['reason_code']}" for r in res if r['status'] == 'NOT_COMPUTABLE').items()))
    def val(pol, stratum, label, est='RATIO_SUM_N_SUM_AREA', metric='n_ha'):
        x = [r for r in res if r['run_policy'] == pol and r['scope'] == 'stratum' and r['stratum'] == stratum and r['metric_code'] == metric and r['estimator'] == est and r['species_label'] == label and not r['class_label']]
        assert len(x) == 1, (pol, stratum, label)
        return [x[0]['status'], x[0]['value'] or x[0]['reason_code'], x[0]['standard_error'], f"{x[0]['plots_used']}/{x[0]['plots_expected']}"]
    o['selected_values'] = {
        'strict/Futaie douglas adulte/Doulgas/rapport': val('strict', 'Futaie douglas adulte', 'Doulgas'),
        'strict/Futaie douglas adulte/Doulgas/moyenne': val('strict', 'Futaie douglas adulte', 'Doulgas', 'MEAN_OF_PLOT_DENSITIES'),
        'strict/Jeune futaie de chêne chetif/Chêne/rapport': val('strict', 'Jeune futaie de chêne chetif', 'Chêne'),
        'strict/Jeune futaie douglas/Doulgas/rapport': val('strict', 'Jeune futaie douglas', 'Doulgas'),
        'strict/Futaie douglas adulte/total/rapport': val('strict', 'Futaie douglas adulte', ''),
        'usable_plots_only/Aulnaie/total/rapport': val('usable_plots_only', 'Aulnaie', ''),
        'usable_plots_only/Aulnaie/total/moyenne': val('usable_plots_only', 'Aulnaie', '', 'MEAN_OF_PLOT_DENSITIES'),
        'strict/Aulnaie/total/rapport': val('strict', 'Aulnaie', ''),
    }
    b, a_ = open(f'{C4}/checksum-4b-before.txt').read(), open(f'{C4}/checksum-4b-after.txt').read()
    o['raw_invariant_during_calculation'] = b == a_ and len(b.strip().split('\n')) == 20
    o['raw_row_counts_after_calculation'] = {l.split('|')[0]: int(l.split('|')[1]) for l in a_.strip().split('\n')}
    cmpr = [json.loads(l) for l in open(f'{C4}/comparison4c.jsonl')]
    o['comparison'] = dict(sorted(Counter(f"{c['source']}/{c['status']}/{c['reason']}" for c in cmpr).items()))
    return o

oa, ob = observe(A), observe(Bw)
rls = json.load(open(RLS))
oa['rls_audit'] = {
    'no_context_visible_rows': rls['no_context_visible_rows'], 'foreign_visible_total': sum(rls['foreign_visible'].values()), 'foreign_insert': rls['foreign_insert'],
    'own_visible': rls['own_visible'], 'own_visible_after_attempts': rls['own_visible_after_attempts'],
    'attempts': {k.replace('attempt: ', ''): v for k, v in sorted(rls.items()) if k.startswith('attempt: ')},
    'audit_inserts_equal_rows': {t: x['rows'] == x['insert_events'] for t, x in sorted(rls['audit_inserts'].items())},
    'audit_insert_actors': {t: x['actors'] for t, x in sorted(rls['audit_inserts'].items())},
    'audit_other_operations_on_inv': rls['audit_other_operations_on_inv'], 'audit_events_without_actor_on_inv': rls['audit_events_without_actor_on_inv'],
    'decision_authors': rls['decision_authors'],
}
src_ref = {l.split()[1]: l.split()[0] for l in open(os.path.join(os.path.dirname(GOLD), 'combes-sources.sha256')) if l.strip()}
oa['sources_sha256'] = {f: sha(open(os.path.join(SRC, f), 'rb').read()) for f in sorted(src_ref)}

if WRITE:
    json.dump({'_note': 'Référence de non-régression Combes : 4B et 4C validés (Docker 309/309, 2026-10-03) ; régénérée le 2026-12-10 après les décisions D3 (total des fiches v1), D4 (classes de diamètre), D5 (libellés d’essence) et D6 (pente : fiche de terrain, placette ovale) de l’utilisateur, moteur 4c.6. Agrégats seulement. Régénérer UNIQUEMENT après une modification voulue et validée.', **oa}, open(GOLD, 'w'), ensure_ascii=False, indent=1, sort_keys=True)
    print(f'Référence écrite : {GOLD}')
gold = json.load(open(GOLD))

TITLES = {
    'sources_sha256': 'Sources (PDF du PSG, classeur, décisions) identiques à celles de la référence',
    'pages': 'Pages texte du PSG régénérées (pdftotext) : nombre et empreinte',
    'reconstruction': 'Reconstruction foncière : compteurs, 0 donnée personnelle, provenance complète, géométries absentes, INSEE déclarés, constats, contenu',
    'import_4b_counts': 'Import 4B : 53 placettes, 456 colonnes, 753 comptages, 2 702 tiges, 1 989 valeurs historiques, 108 constats, rien de confirmé ni positionné',
    'concordance': 'Concordance classeur ↔ base (23 contrôles)',
    'strata': 'Placettes et tiges par strate',
    'protocol_versions': 'Placettes par version de protocole (42 v1, 11 v2)',
    'raw_digests': 'Empreintes du contenu brut importé (comptages, placettes, colonnes, historique, constats, rattachements, PSG déclaré, interprétations)',
    'findings_by_code': 'Constats d’import par code et gravité',
    'plot_total_rule': 'Règle de total de fiche inférée du classeur : v2 inferred_from_source (277/277), v1 non inférée (aucun total ; règle par décision humaine D3)',
    'checks_4c': 'Contrôles K du calcul 4C',
    'runs': 'Exécutions 4C : empreintes des entrées (strict, usable_plots_only), moteur, nombre de résultats',
    'dry_run_hash': 'Recalcul à blanc : même empreinte que l’exécution strict',
    'results_digest': 'Empreinte de l’ensemble des résultats (hors identifiants) par politique',
    'results_status': 'Résultats par politique, niveau et statut',
    'not_computable_reasons': 'NOT_COMPUTABLE par politique, niveau, métrique et motif',
    'selected_values': 'Valeurs de contrôle (statut, valeur ou motif, erreur-type, couverture)',
    'raw_invariant_during_calculation': 'Tables 4B identiques avant et après le calcul (20 tables, md5 du contenu)',
    'raw_row_counts_after_calculation': 'Nombre de lignes des tables 4B après calcul',
    'comparison': 'Comparaison Excel/PSG ↔ moteur : 1 comparée (sujet identique), 19 NOT_COMPARABLE',
    'rls_audit': 'RLS, audit, immuabilité sur la base réelle (organisation témoin, sans contexte, tentatives de modification, auteurs)',
}
checks = []
def chk(id, title, expected, obtained):
    checks.append({'id': id, 'title': title, 'expected': expected, 'obtained': obtained, 'verdict': 'PASS' if expected == obtained else 'FAIL'})
for i, k in enumerate(TITLES, 1):
    chk(f'CE{i:02d}', f'Non-régression — {TITLES[k]}', gold.get(k), oa.get(k))
same = [k for k in ob if k in oa and k not in ('rls_audit', 'sources_sha256', 'pages_regeneration')]
diff = [k for k in same if oa[k] != ob[k]]
chk('CE90', 'Déterminisme : deux reconstructions complètes indépendantes (nouvelles bases, nouveaux UUID, horodatages) donnent des observations identiques', [], diff)
chk('CE91', 'Empreinte des entrées identique entre A et B et égale à la référence (strict, usable_plots_only)',
    [gold['runs'][p]['inputs_hash'] for p in ('strict', 'usable_plots_only')] * 2,
    [oa['runs'][p]['inputs_hash'] for p in ('strict', 'usable_plots_only')] + [ob['runs'][p]['inputs_hash'] for p in ('strict', 'usable_plots_only')])
ra = oa['rls_audit']
chk('CE92', 'RLS : rien n’est visible sans contexte ni depuis une autre organisation ; écriture inter-organisation refusée', [0, 0, 'ERROR 42501'], [ra['no_context_visible_rows'], ra['foreign_visible_total'], ra['foreign_insert']])
chk('CE93', 'Immuabilité : toute modification ou suppression des données brutes, des résultats et de l’audit est refusée, données inchangées', [True, True],
    [all(v.startswith('ERROR') for v in ra['attempts'].values()), all(ra['own_visible'][k] == v for k, v in ra['own_visible_after_attempts'].items())])
chk('CE94', 'Audit : un événement INSERT par ligne pour chaque table d’inventaire, auteur toujours renseigné', [True, 0], [all(ra['audit_inserts_equal_rows'].values()), ra['audit_events_without_actor_on_inv']])

# Lot 5D-C3c : décision DC3-01 (guide de stations des Combes), enregistrée à l'étape 7 de la chaîne, après tous les
# exports et calculs ; contrôles hors référence dorée (celle-ci reste inchangée).
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DC_LOTS = ('fr-stations-morvan-2015', 'fr-stations-autunois-uchon')
DC_MENTION = 'hors aire de validité du guide (analogie, décision DC3-01 du 2026-12-10)'
def dc_load(W):
    try: return json.load(open(f'{W}/out/dc301.json', encoding='utf-8'))
    except (OSError, ValueError) as e: return {'_error': f'{type(e).__name__}: {e}'}
def dc_lot_types(code):
    try: return sorted({d.get('document_type') for d in json.load(open(f'{ROOT}/sources/corpus/lots/{code}.json', encoding='utf-8')).get('documents', [])})
    except (OSError, ValueError): return None
def dc_obtained(o):
    ds = [d for d in o.get('decisions', []) if d.get('rule_code') == 'COMBES_GUIDE_STATIONS' and not d.get('superseded')]
    d = ds[0] if len(ds) == 1 else {}
    st = d.get('statement') or ''
    return {
        'GS01': [len(ds), d.get('property'), d.get('rule_family'), d.get('normative_force'), d.get('version_status'), d.get('review_status')],
        'GS02': [all(c in st for c in DC_LOTS), DC_MENTION in st, bool((d.get('motive') or '').strip()), d.get('effective_from')],
        'GS03': [d.get('decided_by'), d.get('audit_insert_actors'), d.get('audit_insert_events')],
        'GS04': [dc_lot_types(c) if c in st else 'lot non cité' for c in DC_LOTS],
        'GS05': [o.get('station_terms'), o.get('rule_station_rows'), o.get('rules_outside_manager_family')],
    }
DC_EXPECTED = {
    'GS01': [1, 'Domaine des Combes', 'manager_decision', 'manager_choice', 'ACTIVE', 'decided'],
    'GS02': [True, True, True, '2026-12-10'],
    'GS03': ['local|pilot-manager', ['local|pilot-manager'], 1],
    'GS04': [['catalogue_stations'], ['catalogue_stations']],
    'GS05': [0, 0, 0],
}
DC_TITLES = {
    'GS01': 'une seule décision COMBES_GUIDE_STATIONS non remplacée, sur le Domaine des Combes ; famille manager_decision, force manager_choice, version ACTIVE « decided »',
    'GS02': 'énoncé citant les lots Morvan 2015 et Autunois – Pays d’Uchon et portant la mention « hors aire de validité » ; motif non vide ; date d’effet 2026-12-10',
    'GS03': 'signée par le gestionnaire pilote (jamais le compte technique d’import) ; un événement d’audit INSERT, même auteur',
    'GS04': 'lots cités présents dans le corpus du dépôt, de type catalogue_stations',
    'GS05': 'aucune unité de station (terme), aucune portée rule_station, aucune règle hors décision du gestionnaire',
}
dca, dcb = dc_load(A), dc_load(Bw)
dco = dc_obtained(dca)
for k in DC_EXPECTED:
    chk(k, f'DC3-01 — {DC_TITLES[k]}', DC_EXPECTED[k], dco[k])
chk('GS06', 'DC3-01 — observation identique entre les deux reconstructions A et B (sans identifiant ni horodatage)', [True, None], [dca == dcb, dca.get('_error')])
def dc_mutated(change):
    m = json.loads(json.dumps(dca))
    for d in m.get('decisions', []): change(d)
    return dc_obtained(m)
gn01 = dc_mutated(lambda d: d.update(statement=(d.get('statement') or '').replace(DC_MENTION, '')))
gn02 = dc_mutated(lambda d: d.update(decided_by='local|import', audit_insert_actors=['local|import']))
chk('GN01', 'DC3-01 — auto-contrôle : énoncé privé de la mention « hors aire de validité » → GS02 en échec', 'FAIL', 'PASS' if gn01['GS02'] == DC_EXPECTED['GS02'] else 'FAIL')
chk('GN02', 'DC3-01 — auto-contrôle : décision attribuée au compte technique d’import → GS03 en échec', 'FAIL', 'PASS' if gn02['GS03'] == DC_EXPECTED['GS03'] else 'FAIL')

checks.append({'id': 'CE95', 'title': 'Information — pages du PSG régénérées par le pdftotext de cet environnement comparées au texte de référence (la chaîne utilise la référence)',
               'expected': 'identical (si pdftotext 24.02)', 'obtained': oa['pages_regeneration'], 'verdict': 'INFO'})
with open(OUT, 'w') as f:
    for c in checks: f.write(json.dumps(c, ensure_ascii=False, default=str) + '\n')
for c in checks:
    print(c['id'], c['verdict'], c['title'], '— ' + ' / '.join(c['obtained']) if c['verdict'] == 'INFO' else '')
    if c['verdict'] == 'FAIL':
        print('   attendu :', json.dumps(c['expected'], ensure_ascii=False)[:600]); print('   obtenu  :', json.dumps(c['obtained'], ensure_ascii=False)[:600])
graded = [c for c in checks if c['verdict'] != 'INFO']
n = sum(c['verdict'] == 'PASS' for c in graded)
print(f'\nContrôles de bout en bout Combes : {n}/{len(graded)} PASS')
sys.exit(0 if n == len(graded) else 1)
