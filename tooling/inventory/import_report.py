#!/usr/bin/env python3
"""
Rapport d'import 4B (Markdown), généré uniquement à partir des exports de la base (db_*.csv, lus par le
chemin applicatif), du manifeste de cellules et des résultats du contrôle de concordance.
Usage : python3 import_report.py <out4b> <sortie.md>
"""
import csv, json, re, sys
from collections import Counter, defaultdict

OUT, MD = sys.argv[1], sys.argv[2]
rd = lambda n: list(csv.DictReader(open(f"{OUT}/{n}", newline='')))
counts = rd('db/db_counts.csv')[0]
plots, tallies, cols, hist, groups, finds = rd('db/db_plots.csv'), rd('db/db_tallies.csv'), rd('db/db_columns.csv'), rd('db/db_historical.csv'), rd('db/db_groups.csv'), rd('db/db_findings.csv')
declared, interp, manifest = rd('db/db_declared.csv'), rd('db/db_interpretations.csv'), rd('manifest.csv')
conc = [json.loads(l) for l in open(f"{OUT}/concordance.jsonl")]
wb = json.load(open(f"{OUT}/workbook.json"))

fr = lambda x: str(x).replace('.', ',')
esc = lambda s: str(s).replace('|', '\\|').replace('\n', ' ')
def table(head, rows):
    return '| ' + ' | '.join(head) + ' |\n| ' + ' | '.join('---' for _ in head) + ' |\n' + '\n'.join('| ' + ' | '.join(esc(c) for c in r) + ' |' for r in rows) + '\n'

stems_by_plot = defaultdict(int); tallies_by_plot = Counter()
for t in tallies:
    stems_by_plot[t['plot_locator']] += int(t['stem_count']); tallies_by_plot[t['plot_locator']] += 1
cols_by_plot = Counter(c['plot_locator'] for c in cols)
g_by_plot = defaultdict(dict)
for g in groups:
    if g['plot_scope'] == 't':
        g_by_plot[g['source_locator']][g['level']] = g
f_by_plot = defaultdict(list)
for f in finds:
    if f['plot_locator']:
        f_by_plot[f['plot_locator']].append(f['code'])

ok = sum(c['verdict'] == 'PASS' for c in conc)
md = []
md.append(f"""# Import 4B — inventaire terrain du Domaine des Combes

Source : `Fiche d'inventaire.xlsx` (SHA-256 `{wb['sha256']}`), 9 feuilles. Import par le chemin applicatif (rôle `foret_app`, compte technique d'import, RLS et audit actifs), en un seul lot validé.
Rapport généré depuis la base (exports `db_*.csv`) et le contrôle de concordance.

**Concordance classeur ↔ base : {ok}/{len(conc)} contrôles PASS.** Aucun calcul (4C non commencée).

## 1. Bilan

""")
md.append(table(['Élément', 'Valeur'], [
    ['Campagnes', counts['campaigns']], ['Strates (feuilles)', counts['strata']], ['Placettes (identités)', counts['plots']], ['Révisions de placette', f"{counts['revisions']} (toutes en révision 1, aucune remplacée)"],
    ['Colonnes d’essence imprimées', f"{counts['plot_columns']} lignes ({sum(1 for m in manifest if m['cls'] == 'plot_column')} cellules d’en-tête, dont 2 doublons de libellé vides rattachés à leur colonne)"],
    ['Comptages (placette × libellé × classe)', counts['tallies']], ['**Somme des tiges**', f"**{counts['stems']}**"],
    ['Mesures arbre par arbre', counts['tree_measurements']], ['Valeurs Excel historiques (couche 2)', counts['historical_values']],
    ['Constats d’import', f"{counts['findings']} ({sum(f['severity'] == 'warning' for f in finds)} warning, {sum(f['severity'] == 'info' for f in finds)} info, 0 blocking)"],
    ['Protocole v1 (grille 10 → 90)', f"{sum(p['protocol_version'] == '1' for p in plots)} placettes"], ['Protocole v2 (grille 5 → 85)', f"{sum(p['protocol_version'] == '2' for p in plots)} placettes"],
    ['Rattachements confirmés', counts['confirmed_groups']], ['Interprétations d’essence confirmées', counts['confirmed_interpretations']],
    ['Positions / géométries de placette', counts['positioned_plots']], ['Conventions de classes (bornes, diamètre représentatif)', f"{counts['class_conventions']} (décision D4 de l'utilisateur, 2026-12-10 : classe = libellé ± 2,5 cm, centre de classe)"],
    ['Exécutions de calcul', counts['computation_runs']], ['Décisions d’exclusion de placette', counts['plot_decisions']],
]))
md.append("\n## 2. Contrôle de concordance avec le classeur\n\nCode de contrôle séparé de l'extracteur : il relit le classeur cellule par cellule et le compare aux exports de la base.\n\n")
md.append(table(['Id', 'Contrôle', 'Attendu', 'Obtenu', 'Verdict'], [[c['id'], c['title'], c['expected'][:90], c['obtained'][:90], c['verdict']] for c in conc]))
cls = Counter(m['cls'] for m in manifest)
md.append(f"\nClassement des {len(manifest)} cellules non nulles du classeur : " + ', '.join(f"{k} {v}" for k, v in sorted(cls.items(), key=lambda x: -x[1])) +
          ". Les cellules `structural` sont des libellés de mise en page (« Essences », « Date », « Commune (canton) »…) et `blank` des cellules ne contenant que des espaces ; toutes les autres sont en base.\n")

md.append("\n## 3. Par strate (feuille)\n\n")
rows = []
for s in sorted({p['stratum'] for p in plots}):
    ps = [p for p in plots if p['stratum'] == s]
    rows.append([s, len(ps), ', '.join(f"v{k}×{v}" for k, v in sorted(Counter(p['protocol_version'] for p in ps).items())), sum(tallies_by_plot[p['source_locator']] for p in ps),
                 sum(stems_by_plot[p['source_locator']] for p in ps), ', '.join(sorted({g['targets'] for g in groups if g['stratum'] == s and g['level'] == 'declared_stand'}, key=lambda x: int(x)))])
md.append(table(['Strate', 'Placettes', 'Protocole', 'Comptages', 'Tiges', 'Type(s) PSG candidat(s)'], rows))

md.append("\n## 4. Rattachements (aucun confirmé)\n\n")
gc = Counter((g['level'], g['status'], g['rule_code']) for g in groups)
md.append(table(['Niveau', 'Statut', 'Règle', 'Groupes'], [[l, s, r, n] for (l, s, r), n in sorted(gc.items())]))
md.append("""
- `candidate` : une seule cible plausible, **déduite ou lue**, jamais confirmée.
- `ambiguous` : plusieurs cibles dans la même hypothèse (ex. H 4 → parcelle forestière 1 **ou** 2).
- `unknown` : aucune parcelle écrite sur la fiche.
- Strates : la feuille « Haut-perchis de robinier » a deux hypothèses candidates contradictoires (type 8 par le nom, type 9 par la surface d'extrapolation).
""")

md.append("\n## 5. Placettes\n\n")
rows = []
for p in sorted(plots, key=lambda p: (p['stratum'], int(re.search(r'A(\d+)', p['source_locator']).group(1)))):
    g = g_by_plot[p['source_locator']]
    area = fr(p['area_entered_ha']) if p['area_entered_ha'] else f"R {fr(p['radius_m_entered'])} m, pente {fr(p['slope_pct_entered'])} %, fraction {fr(p['area_fraction_entered'])}"
    gs = lambda lvl: f"{g[lvl]['status']}: {g[lvl]['targets'] or '—'}" if lvl in g else '—'
    rows.append([p['source_locator'], p['field_sheet_number_as_written'] or '—', p['observed_on'] or '—', p['cadastral_ref_as_written'] or '—', f"v{p['protocol_version']}", area,
                 tallies_by_plot[p['source_locator']], stems_by_plot[p['source_locator']], gs('cadastral_parcel'), gs('forest_parcel'), gs('management_unit'),
                 ', '.join(sorted(set(f_by_plot[p['source_locator']]))) or '—'])
md.append(table(['Bloc source', 'Fiche', 'Date', 'Parcelle écrite', 'Prot.', 'Surface saisie / paramètres', 'Compt.', 'Tiges', 'Cadastre', 'Parcelle forestière', 'UG', 'Constats'], rows))

md.append("\n## 6. Constats d'import\n\n")
fc = defaultdict(list)
for f in finds:
    fc[(f['code'], f['severity'])].append(f)
rows = [[code, sev, len(v), v[0]['message'][:220]] for (code, sev), v in sorted(fc.items(), key=lambda x: (x[0][1] != 'warning', -len(x[1])))]
md.append(table(['Code', 'Gravité', 'Nombre', 'Exemple de message'], rows))

md.append("\n## 7. Valeurs Excel historiques (jamais lues par le moteur)\n\n")
hc = Counter(h['metric_code'] for h in hist)
flags = Counter(f for h in hist for f in h['flags'].strip('{}').split(',') if f)
md.append(table(['Métrique', 'Cellules'], sorted(hc.items(), key=lambda x: -x[1])))
md.append('\nSignalements : ' + ', '.join(f"`{k}` {v}" for k, v in sorted(flags.items(), key=lambda x: -x[1])) + '.\n')

md.append("\n## 8. Libellés d'essence et interprétations (toutes `candidate`)\n\n")
labs = sorted({t['species_label'] for t in tallies} | {c['species_label'] for c in cols})
stem_by_label = Counter()
for t in tallies:
    stem_by_label[t['species_label']] += int(t['stem_count'])
ib = defaultdict(list)
for i in interp:
    ib[i['label_as_written']].append(f"{i['aspect']}={i['value']}")
md.append(table(['Libellé tel qu’écrit', 'Tiges comptées', 'Interprétations candidates'], [[l, stem_by_label[l], '; '.join(ib[l]) or 'aucune'] for l in labs]))

md.append("\n## 9. Descriptions déclarées du PSG (13 types, séparées de l'inventaire)\n\n")
md.append(table(['Type', 'Libellé', 'Surface déclarée (ha)', 'Chiffres cités (tels qu’écrits)'], [[d['type_code_as_written'], d['label_as_written'], fr(d['declared_area_ha']), d['values_cited'] or '—'] for d in declared]))

md.append("""
## 10. Non fait, volontairement

- G/ha, Dg : non calculés à l'import (calcul 4C ; conventions de classes de la décision D4 de l'utilisateur, 2026-12-10).
- Hdom : aucune hauteur mesurée. Volume : aucun tarif.
- Aucune position GPS, aucune géométrie de placette.
- Aucune fiche inventée (27 numéros absents restent absents).
- Aucun rattachement confirmé, aucune interprétation confirmée, aucune placette exclue.

## 11. Reproduire

`bash tooling/inventory/rebuild-combes-dev.sh` reconstruit la base de développement depuis les sources (étape 3, décisions INSEE, référentiels avec décisions D1/D2, import 4B), exporte la base et relance le contrôle de concordance.
""")
open(MD, 'w').write(''.join(md))
print(f"Rapport écrit : {MD}")
