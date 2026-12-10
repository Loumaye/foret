#!/usr/bin/env python3
"""
Rapport 4C (Markdown) généré depuis la base (exports db4c_*.csv lus par le chemin applicatif), les exports 4B
et les contrôles. Les valeurs Excel/PSG n'apparaissent qu'en section de comparaison, jamais comme entrée.
Usage : python3 report_4c.py <out4b> <out4c> <sortie.md>
"""
import csv, json, re, sys
from collections import Counter, defaultdict

B, O, MD = sys.argv[1], sys.argv[2], sys.argv[3]
rd = lambda p: list(csv.DictReader(open(p, newline='')))
plots, tallies, hist, groups, declared = rd(f'{B}/db/db_plots.csv'), rd(f'{B}/db/db_tallies.csv'), rd(f'{B}/db/db_historical.csv'), rd(f'{B}/db/db_groups.csv'), rd(f'{B}/db/db_declared.csv')
runs, res, hcmp = rd(f'{O}/db/db4c_runs.csv'), rd(f'{O}/db/db4c_results.csv'), rd(f'{O}/db/db4c_historical_comparison.csv')
checks = [json.loads(l) for l in open(f'{O}/checks4c.jsonl')]
hist_hash = [re.search(r'strict=([0-9a-f]{64})', l).group(1) for l in open(f'{O}/hash-history-4c.tsv') if 'strict=' in l]
H = {h['source_locator']: h for h in hist}

def fr(x, d=1):
    if x in (None, ''): return '—'
    return f"{float(x):,.{d}f}".replace(',', ' ').replace('.', ',')
esc = lambda s: str(s).replace('|', '\\|').replace('\n', ' ')
def table(head, rows):
    return '| ' + ' | '.join(head) + ' |\n| ' + ' | '.join('---' for _ in head) + ' |\n' + '\n'.join('| ' + ' | '.join(esc(c) for c in r) + ' |' for r in rows) + '\n'

EST = {'RATIO_SUM_N_SUM_AREA': 'rapport', 'MEAN_OF_PLOT_DENSITIES': 'moyenne'}
R = defaultdict(list)
for r in res: R[r['run_policy']].append(r)
def get(pol, **kw):
    x = [r for r in R[pol] if all(r[k] == v for k, v in kw.items())]
    return x[0] if len(x) == 1 else None
def val(r, d=1, se=True):
    if r is None: return '—'
    if r['status'] != 'COMPUTED': return f"NC `{r['reason_code']}`"
    s = fr(r['value'], d)
    if se and r['standard_error']: s += f" ± {fr(r['standard_error'], d)}"
    return s
def cov(r): return '—' if r is None else f"{r['plots_used']}/{r['plots_expected']} ({r['coverage_status']})"

stems = defaultdict(int)
for t in tallies: stems[t['plot_locator']] += int(t['stem_count'])
strata = sorted({p['stratum'] for p in plots})
by_stratum = defaultdict(list)
for p in plots: by_stratum[p['stratum']].append(p)
run = {r['coverage_policy']: r for r in runs}
ok = sum(c['verdict'] == 'PASS' for c in checks)
UJ = __import__('os').path.join(__import__('os').path.dirname(__file__), '..', '..', 'docs/phase-a/results/unit-checks.jsonl')
unit = [json.loads(l) for l in open(UJ)]
unit4c = [u for u in unit if re.match(r'IE\d', u['id'])]

md = [f"""# Calcul 4C — inventaire du Domaine des Combes

Rapport généré depuis la base (exports `db4c_*.csv`, chemin applicatif `foret_app`, RLS active), les exports 4B et les contrôles.
Entrées : uniquement les données terrain 4B (comptages, colonnes imprimées, surfaces/rayons/pentes/fractions saisis) et les décisions humaines D1 à D6.
**Aucune valeur Excel ou PSG n'est lue par le moteur** ; elles ne figurent qu'en section 9, pour comparaison, sans correction.

**Contrôles Combes : {ok}/{len(checks)} PASS.** Tests unitaires du moteur (cas synthétiques calculés à la main) : {sum(u['verdict'] == 'PASS' for u in unit4c)}/{len(unit4c)} PASS.

## 1. Exécutions enregistrées (append-only)

"""]
md.append(table(['Politique de couverture', 'Empreinte des entrées (SHA-256)', 'Moteur', 'Résultats', 'Demandée par'],
                [[f"`{p}`" + (' (défaut)' if p == 'strict' else ' (demande explicite)'), f"`{run[p]['inputs_hash']}`", run[p]['engine_version'], run[p]['n_results'], run[p]['created_by']] for p in ('strict', 'usable_plots_only')]))
md.append(f"""
- `inputs_canonical` : JSON canonique (clés triées, décimaux en chaînes normalisées, aucun UUID, auteur ni date) de {len(run['strict']['inputs_canonical'])} caractères ; `inputs_hash` = SHA-256 de sa forme UTF-8, recalculé et vérifié par la base (contrainte CHECK) et par Python (K02).
- `provenance_snapshot` : identifiants des révisions de placette, comptages, colonnes, protocoles, décisions (auteur, date, note), estimateurs — hors empreinte.
- Recalcul à blanc de la demande « strict » : même empreinte (K04). La base est reconstruite de zéro à chaque passage (UUID, auteurs, horodatages régénérés) ; historique des empreintes : {len(hist_hash)} passage(s), {len(set(hist_hash))} empreinte(s) « strict » distincte(s) (K08).
- Estimateurs (référentiels d'organisation ACTIVE, source Cochran 1977) : `RATIO_SUM_N_SUM_AREA` v1, de type **`area_weighted`** (moyenne des densités pondérée par la surface = Σn/Σs), même structure que l'estimateur historique inféré du classeur `COMBES_XLSX_RATIO` (porté par le protocole, corrigé lui aussi en `area_weighted`) — c'est l'estimateur de référence pour Combes ; `MEAN_OF_PLOT_DENSITIES` v1, de type `mean_per_plot`, publié comme alternative. Un `mean_per_plot` pondéré par la surface reste refusé (PE02, IE34).

## 2. Méthodes

- **Comptages agrégés = cohortes.** Chaque comptage (placette × libellé × classe → effectif) est une entrée unique ; jamais dépliée en arbres. Cellule imprimée vide = 0 uniquement sous la décision D1 et pour un libellé réellement imprimé sur la fiche ; aucune ligne « 0 » n'est créée. Un libellé non imprimé sur une fiche est **inconnu** pour cette placette (`COLUMN_NOT_PRINTED`), pas nul.
- **Surface de placette.** 1) surface saisie si elle existe (`area_entered`, 42 placettes) ; 2) sinon π × R² × fraction conservée (décision D2) si la pente est nulle (`area_circle_radius_fraction`, 3 placettes) ; 3) pente > 0 : placette ovale tendue selon la fiche de terrain de l'utilisateur, R en travers de la pente et L = R × (1 + pente) le long du sol dans le sens de la pente, surface à plat π × R × L × cos θ × fraction (décision D6 du 2026-12-10, qui remplace l'hypothèse D3 ; `area_oval_lengthened_along_slope_projected`, 8 placettes) ; toute autre convention de pente → `PLOT_AREA_UNDETERMINED`. Aucune surface Excel n'est reprise.
- **N/ha de placette** = Σ effectifs / surface ; par total, libellé tel qu'écrit, classe telle qu'imprimée, libellé × classe.
- **Strate, deux estimateurs séparés, validés par le même contrôle structurel que le reste du modèle (`validateEstimatorStructure`) :** `area_weighted` → rapport R = Σ y_i / Σ a_i, erreur-type √(Σ (y_i − R a_i)² / ((n−1) n ā²)) ; moyenne des densités d̄ = Σ (y_i/a_i) / n, erreur-type s/√n. Sans correction de population finie ; n < 2 → incertitude `not_computed`. Aucun intervalle de confiance (quantile de Student non implémenté).
- **Couverture** sur chaque résultat agrégé : placettes attendues, utilisées, inutilisables, exclues (décision humaine), motif par placette. Politique `strict` (défaut) : une seule placette inutilisable → `NOT_COMPUTABLE INSUFFICIENT_COVERAGE`. `usable_plots_only` : seulement sur demande explicite, statut `partial`, placettes écartées listées.
- **Part en effectif** d'un libellé = estimation(libellé) / estimation(total) sur le même jeu de placettes.
- **Total de fiche** (N/ha toutes colonnes, par classe, parts) : calculé seulement si la version de protocole porte la règle `plot_total_semantics = sum_of_printed_columns` ; sinon `PLOT_TOTAL_RULE_NOT_ESTABLISHED`. Les résultats par libellé n'en dépendent pas (§ 3 bis).

## 3. N/ha par strate (total, tous libellés)

""")
rows = []
for s in strata:
    g = lambda pol, e: get(pol, scope='stratum', stratum=s, metric_code='n_ha', estimator=e, species_label='', class_label='')
    rows.append([s, len(by_stratum[s]), val(g('strict', 'RATIO_SUM_N_SUM_AREA')), val(g('strict', 'MEAN_OF_PLOT_DENSITIES')), cov(g('strict', 'RATIO_SUM_N_SUM_AREA')),
                 val(g('usable_plots_only', 'RATIO_SUM_N_SUM_AREA')), val(g('usable_plots_only', 'MEAN_OF_PLOT_DENSITIES')), cov(g('usable_plots_only', 'RATIO_SUM_N_SUM_AREA'))])
md.append(table(['Strate (feuille)', 'Placettes', 'Strict — rapport (± e.-t.)', 'Strict — moyenne (± e.-t.)', 'Couverture strict', 'usable_plots_only — rapport', 'usable_plots_only — moyenne', 'Couverture'], rows))
md.append("\nUnités : tiges/ha. « ± » : erreur-type entre placettes. NC : non calculable (motif). Strates à une placette : pas d'erreur-type.\n")

dec = rd(f'{O}/db/db4c_protocol_decisions.csv')
inf = json.load(open(f'{O}/plot_total_inference.json'))
md.append("\n## 3 bis. Règle « total de fiche = Σ des colonnes imprimées » : vérification sur le classeur\n\nChaque total Excel porté par une fiche (total de ligne = classe, total de colonne = essence, total général) est recalculé à partir des cellules de comptage brutes de la même fiche (`infer_plot_total_rule.py` sur le classeur, puis recontrôle K42 depuis la base).\n\n")
rows = []
for v, x in sorted(inf['by_protocol_version'].items()):
    d = next((d for d in dec if d['version'] == v and d['aspect'] == 'plot_total_semantics'), None)
    rows.append([f"v{v}", x['plots'], x['plots_with_excel_totals'], f"{x['row_totals']} / {x['column_totals']} / {x['grand_totals']}", x['matches'], x['mismatches'],
                 x['row_ranges_not_covering_printed_columns'], f"`{d['value']}` [{d['basis']}]" if d else 'non établie'])
md.append(table(['Version', 'Fiches', 'Fiches avec totaux Excel', 'Totaux lignes / colonnes / généraux', 'Concordances', 'Écarts', 'Plages ne couvrant pas toutes les colonnes imprimées', 'Règle enregistrée'], rows))
md.append(f"""
- v2 (11 fiches de septembre) : concordance totale ; la règle est enregistrée avec `basis = inferred_from_source` et sa preuve (empreinte du classeur, compteurs) — ce n'est pas une décision humaine. {inf['by_protocol_version']['2']['row_ranges_wider_than_printed_columns_without_counts']} totaux de ligne couvrent des colonnes supplémentaires sans en-tête ni comptage (Aulnaie, robinier : B:J pour 7 colonnes imprimées) ; {inf['by_protocol_version']['2']['empty_template_row_sums_ignored']} sommes de lignes vides du gabarit sont écartées de la preuve.
- v1 (42 fiches de mars à août) : **le classeur ne porte aucun total de fiche**, donc aucune preuve ni inférence. La règle est une **décision humaine** (D3, 2026-12-10) : total de fiche = somme des colonnes d'essence imprimées, comme sur les fiches v2. Les tableaux de synthèse de strate existent sur les feuilles v1 mais ce ne sont pas des totaux de fiche (et certains additionnent une ligne décalée, ex. `Futaie douglas adulte!R12` → `E13`) : ils ne sont pas retenus comme preuve.
""")

md.append("\n## 4. Couverture : placettes non utilisées et motifs\n\n")
rows = []
for s in strata:
    r = get('strict', scope='stratum', stratum=s, metric_code='n_ha', estimator='RATIO_SUM_N_SUM_AREA', species_label='', class_label='')
    det = json.loads(r['coverage_details'])
    if det:
        for d in [d for d in det if d['reason'] == 'PLOT_AREA_UNDETERMINED']:
            p = next(x for x in plots if x['source_locator'] == d['plot'])
            rows.append([s, d['plot'], p['field_sheet_number_as_written'] or '—', f"R {fr(p['radius_m_entered'], 2)} m, pente {fr(p['slope_pct_entered'], 0)} %, fraction {fr(p['area_fraction_entered'], 2)}", d['reason']])
md.append(table(['Strate', 'Placette', 'Fiche', 'Paramètres saisis', 'Motif'], rows))
md.append("\nTotal toutes colonnes, politique strict (placettes à surface indéterminée seulement ; depuis la décision D3, aucune). Pour les résultats par libellé, seules les placettes à surface indéterminée et les colonnes non imprimées comptent. Aucune placette exclue par décision humaine.\n")

md.append("\n## 5. N/ha et part en effectif par libellé tel qu'écrit (politique strict)\n\n")
for s in strata:
    labs = sorted({r['species_label'] for r in R['strict'] if r['scope'] == 'stratum' and r['stratum'] == s and r['species_label']})
    rows = []
    for l in labs:
        g = lambda m, e: get('strict', scope='stratum', stratum=s, metric_code=m, estimator=e, species_label=l, class_label='')
        rr = g('n_ha', 'RATIO_SUM_N_SUM_AREA')
        rows.append([l, val(rr), val(g('n_ha', 'MEAN_OF_PLOT_DENSITIES')), val(g('share_n', 'RATIO_SUM_N_SUM_AREA'), 3, False), cov(rr)])
    md.append(f"**{s}**\n\n" + table(['Libellé', 'Rapport', 'Moyenne', 'Part N (rapport)', 'Couverture'], rows) + '\n')

md.append("\n## 6. Distribution par classe telle qu'imprimée (tous libellés, rapport, strict)\n\n")
for s in strata:
    rs = [r for r in R['strict'] if r['scope'] == 'stratum' and r['stratum'] == s and r['metric_code'] == 'n_ha' and r['estimator'] == 'RATIO_SUM_N_SUM_AREA' and r['class_label'] and not r['species_label']]
    if not rs: continue
    st = Counter(r['status'] for r in rs)
    comp = [r for r in rs if r['status'] == 'COMPUTED']
    if comp:
        md.append(f"**{s}** (grille `{comp[0]['class_scheme']}`) : " + ' ; '.join(f"{r['class_label']} → {fr(r['value'])}" for r in sorted(comp, key=lambda r: int(r['class_label'])) if float(r['value']) > 0) + ' (classes non citées : 0).\n\n')
    else:
        md.append(f"**{s}** : {len(rs)} classes NOT_COMPUTABLE ({', '.join(sorted({r['reason_code'] for r in rs}))}).\n\n")
md.append("Les libellés de classe sont ceux imprimés ; décision D4 de l'utilisateur (2026-12-10) : chaque classe va du libellé − 2,5 cm au libellé + 2,5 cm, diamètre représentatif = centre de classe (conventions `COMBES_CLASSES_10` et `COMBES_CLASSES_5`).\n")

md.append("\n## 5 bis. Composition par essence (décision D5, rapport, politique strict)\n\n")
SPN = {'alnus_glutinosa': 'Aulne glutineux', 'betula_pendula': 'Bouleau verruqueux', 'broadleaf_misc': 'Feuillus divers', 'carpinus_betulus': 'Charme', 'castanea_sativa': 'Châtaignier',
       'fagus_sylvatica': 'Hêtre', 'fraxinus_excelsior': 'Frêne commun', 'prunus_avium': 'Merisier', 'pseudotsuga_menziesii': 'Douglas', 'quercus_spp': 'Chêne (sans préciser)', 'robinia_pseudoacacia': 'Robinier'}
for s in strata:
    cr = sorted([r for r in R['strict'] if r['scope'] == 'stratum' and r['stratum'] == s and r['metric_code'] == 'share_n' and r['estimator'] == 'RATIO_SUM_N_SUM_AREA'
                 and r['method_code'] == 'share_by_confirmed_species_interpretation' and r['status'] == 'COMPUTED'], key=lambda r: -float(r['value']))
    dead = get('strict', scope='stratum', stratum=s, metric_code='share_n', estimator='RATIO_SUM_N_SUM_AREA', species_label='Douglas sec', class_label='')
    md.append(f"**{s}** : " + ' ; '.join(f"{SPN.get(r['species_code'], r['species_code'])} {fr(float(r['value']) * 100, 1)} %" for r in cr)
              + (f" ; Douglas sec (morts, à part) {fr(float(dead['value']) * 100, 1)} %" if dead and dead['status'] == 'COMPUTED' and float(dead['value']) > 0 else '') + '.\n\n')
md.append("Part en nombre de tiges, sur toutes les tiges de la strate. Regroupements de libellés décidés par l'utilisateur (D5) : Doulgas = Douglas, BOULOT = Bouleau, Meurisier et Merisier BE/BO = Merisier, Chataigner = Châtaignier.\n")

md.append("\n## 6 bis. Surface terrière et diamètres (décision D4, politique strict)\n\n")
rows = []
for s in strata:
    g = lambda m, e: get('strict', scope='stratum', stratum=s, metric_code=m, estimator=e, species_label='', class_label='')
    rows.append([s, val(g('g_ha', 'RATIO_SUM_N_SUM_AREA'), 2), val(g('g_ha', 'MEAN_OF_PLOT_DENSITIES'), 2), val(g('dg', 'RATIO_SUM_N_SUM_AREA'), 1, False), val(g('dm', 'RATIO_SUM_N_SUM_AREA'), 1, False), cov(g('g_ha', 'RATIO_SUM_N_SUM_AREA'))])
md.append(table(['Strate', 'G/ha m² (rapport ± e.-t.)', 'G/ha m² (moyenne ± e.-t.)', 'Dg cm (rapport)', 'Dm cm (rapport)', 'Couverture'], rows))
md.append("\nG = Σ effectif × π (d/200)² avec d = centre de classe ; Dg = diamètre quadratique moyen ; Dm = diamètre moyen. Chaque placette utilise la convention de SA grille (la Futaie adulte de chêne mêle les deux). Le centre de classe est une approximation déclarée (aucun diamètre mesuré arbre par arbre).\n")

md.append("\n## 7. Placettes\n\n")
rows = []
for p in sorted(plots, key=lambda p: (p['stratum'], int(re.search(r'A(\d+)', p['source_locator']).group(1)))):
    a = get('strict', scope='plot', plot_locator=p['source_locator'], metric_code='area')
    n = get('strict', scope='plot', plot_locator=p['source_locator'], metric_code='n_ha', species_label='', class_label='')
    rows.append([p['stratum'], p['source_locator'].split('!')[1], p['field_sheet_number_as_written'] or '—', f"v{p['protocol_version']}", a['method_code'], val(a, 6), stems[p['source_locator']], val(n)])
md.append(table(['Strate', 'Bloc', 'Fiche', 'Prot.', 'Méthode de surface', 'Surface (ha)', 'Tiges', 'N/ha'], rows))

md.append("\n## 8. Non calculables (par métrique et motif)\n\n")
cnt = Counter((r['run_policy'], r['scope'], r['metric_code'], r['reason_code']) for r in res if r['status'] == 'NOT_COMPUTABLE')
md.append(table(['Politique', 'Niveau', 'Métrique', 'Motif', 'Lignes'], [[a, b, c, f"`{d}`", n] for (a, b, c, d), n in sorted(cnt.items())]))
md.append("""
- G/ha, Dg, Dm, part en G : calculables depuis la décision D4 (conventions de classes ACTIVE, une par grille) ; plus aucun `DBH_CLASS_CONVENTION_NOT_VALIDATED`.
- `NO_HEIGHT_DATA` : Hdom — aucune hauteur mesurée. `NO_ACTIVE_TARIFF` : volume.
- Composition par essence : calculable depuis la décision D5 (libellés interprétés par l'utilisateur) ; « Douglas sec » (mort sur pied) laissé à part.
- `DBH_CLASS_SCHEME_DIFFERS` (détail) : la Futaie adulte de chêne mêle grilles 10→90 et 5→85 ; les classes ne sont jamais additionnées entre grilles.
""")

md.append("\n## 9. Écarts avec le classeur Excel et le PSG (comparaison seulement, aucune correction)\n\n### 9.1 Surfaces de placette calculées par Excel (11 placettes à rayon)\n\n")
rows = []
for h in [x for x in hcmp if x['coverage_policy'] == 'strict']:
    f = H[h['historical_locator']]['formula']
    rows.append([h['historical_locator'], fr(h['historical_value'], 6), f"`{f}`", val({'status': h['result_status'], 'value': h['result_value'], 'reason_code': h['reason_code'], 'standard_error': ''}, 6), fr(h['difference'], 12) if h['difference'] else '—'])
md.append(table(['Cellule', 'Excel (ha)', 'Formule Excel', 'Moteur', 'Écart'], rows))
md.append("\nSur les 3 placettes plates, le moteur retrouve la valeur Excel (écart ≤ 1e-17). Sur les 8 placettes en pente, Excel calcule π (R (1 + pente))² × fraction (cercle entier rallongé, sans projection) ; le moteur retient l'ovale tendu sur le terrain, π R × R (1 + pente) × cos θ × fraction (décision D6). Le classeur donne donc (1 + pente) × √(1 + pente²) fois la surface du moteur (+5,1 % à 5 % de pente, +22,4 % à 20 %).\n")

md.append("\n### 9.2 Surface échantillonnée et N/ha implicite d'Excel\n\nExcel extrapole chaque effectif par « effectif × surface de strate / surface échantillonnée » ; son N/ha implicite est donc Σ tiges / surface échantillonnée Excel (estimateur par le rapport).\n\n")
SAMPLED = {'Futaie douglas adulte': ('W6', 'W36'), 'Jeune futaie douglas': ('W6', 'W35'), 'Taillis feuillus': ('Y7', 'Y36'), 'Futaie adulte de chêne': ('W5', 'W35'),
           'Aulnaie': ('X5', 'X35'), 'Haut-perchis de robinier': ('X5', 'X36'), 'Jeune futaie de chêne chetif': ('W6', 'W38'), 'Jeune futaie de chêne': (None, 'J38'), 'Jeune futaie de frêne': ('A39', 'J36')}
rows = []
for s in strata:
    sa, ar = SAMPLED[s]
    n = sum(stems[p['source_locator']] for p in by_stratum[s])
    ex = H.get(f'{s}!{sa}') if sa else None
    exv = float(ex['value']) if ex and ex['value'] else (sum(float(p['area_entered_ha']) for p in by_stratum[s]) if sa is None else None)
    r = get('strict', scope='stratum', stratum=s, metric_code='n_ha', estimator='RATIO_SUM_N_SUM_AREA', species_label='', class_label='')
    u = get('usable_plots_only', scope='stratum', stratum=s, metric_code='n_ha', estimator='RATIO_SUM_N_SUM_AREA', species_label='', class_label='')
    sum_area = json.loads(r['input_provenance']).get('sumAreaHa') if r['status'] == 'COMPUTED' else None
    rows.append([s, n, f"{sa or 'A10 (surface saisie)'} = {fr(exv, 4)}", fr(sum_area, 4) if sum_area else 'indéterminée', fr(n / exv) if exv else '—', val(r, 1, False), val(u, 1, False), f"{ar} = {fr(H[f'{s}!{ar}']['value'], 4)}"])
md.append(table(['Strate', 'Tiges', 'Surface échantillonnée Excel (ha)', 'Σ surfaces moteur (ha)', 'N/ha implicite Excel', 'Moteur rapport (strict)', 'Moteur rapport (usable_plots_only)', 'Surface de strate Excel (non utilisée)'], rows))
md.append("""
- Sujet identique des deux côtés (toutes les colonnes de toutes les fiches) : comparaison possible seulement là où le moteur établit le total ; depuis la décision D3, il est établi pour les 9 strates.
- Les surfaces échantillonnées Excel de l'Aulnaie, du robinier et de la Futaie adulte de chêne incluent les surfaces des placettes en pente agrandies par la formule du classeur.
- Surfaces de strate : utilisées par Excel pour extrapoler des totaux, **non utilisées** par le moteur (aucun total de strate calculé en 4C). Incohérence relevée : « Jeune futaie douglas » extrapole avec W35 = 1,965 mais M4 divise par 2,281.
""")

cmpr = [json.loads(l) for l in open(f'{O}/comparison4c.jsonl')]
md.append("\n### 9.3 Cellules Excel par hectare ↔ moteur (sujet tracé depuis les formules)\n\nLe sujet de chaque cellule est reconstitué en suivant ses formules jusqu'aux cellules de comptage des fiches et à leurs colonnes imprimées. On compare seulement si ce sujet est exactement un ensemble publié par le moteur (un libellé tel qu'écrit) ; un groupe de libellés exigerait une interprétation confirmée.\n\n")
rows = []
for c in [c for c in cmpr if c['source'] == 'excel']:
    subj = '; '.join(f"{l} ({len(p)} fiche{'s' if len(p) > 1 else ''})" for l, p in c['subject']['plots_by_label'].items())
    eng_ = '; '.join(f"{l} : {val({'status': e['status'], 'value': e['value'], 'reason_code': e['reason'], 'standard_error': ''}, 1, False)}" for l, e in c['engine'].items())
    rows.append([c['ref'], fr(c['value'], 2), f"`{c['formula']}`", subj, eng_, f"{c['status']}" + (f" / `{c['reason']}`" if c['reason'] else ''), fr(c['difference'], 12) if 'difference' in c else '—'])
md.append(table(['Cellule', 'Excel', 'Formule', 'Sujet tracé (libellés écrits)', 'Moteur, rapport strict (par libellé)', 'Statut', 'Écart'], rows))
md.append("\nLa colonne de synthèse Excel « Chêne » de la Futaie adulte de chêne additionne aussi, pour les fiches N°10 et N°11 (grille 5), des cellules des colonnes « Charme » et « Feuillus divers » : son sujet n'est pas le seul libellé « Chêne ».\n")

md.append("\n### 9.4 Chiffres du PSG ↔ moteur : NOT_COMPARABLE / SUBJECT_UNCONFIRMED\n\nNi le sujet d'un chiffre du PSG (une essence, un groupe, toutes essences, un seuil de diamètre ?) ni le rattachement strate → type ne sont confirmés : **aucun écart ni verdict n'est calculé**. Les hypothèses de sujet sont tirées du texte du PSG (essences nommées dans la phrase, à défaut dans le nom du type) et des interprétations **candidates** des libellés ; les valeurs moteur correspondantes sont affichées libellé par libellé, pour information, sans addition.\n\n")
rows = []
for c in [c for c in cmpr if c['source'] == 'psg']:
    hyp = []
    for h in c['subject_hypotheses']:
        if h['kind'] == 'labels':
            inner = '; '.join(f"{l}{' [' + e['stemState'] + ' candidat]' if 'stemState' in e else ''} : {val({'status': e['status'], 'value': e['value'], 'reason_code': e['reason'], 'standard_error': ''}, 1, False)}" for l, e in h['engine'].items()) or 'aucun libellé candidat'
            hyp.append(f"H1 ({'phrase du PSG' if h['basis'] == 'species_named_in_psg_sentence' else 'nom du type'} : {', '.join(h['words'])}) → {inner}")
        else:
            e = h['engine']['(toutes colonnes)']
            hyp.append(f"H2 (toutes essences) → {val({'status': e['status'], 'value': e['value'], 'reason_code': e['reason'], 'standard_error': ''}, 1, False)}")
    rows.append([f"type {c['type']} — {c['type_label']}", c['value_as_written'], c['stratum'] or '—', c['stratum_mapping'], '<br>'.join(hyp) or '—', f"NOT_COMPARABLE / `{c['reason']}`"])
md.append(table(['Type PSG', 'Chiffre cité', 'Strate candidate', 'Rattachement', 'Hypothèses de sujet → valeurs moteur (rapport, strict)', 'Statut'], rows))
ext = defaultdict(float)
for h in hist:
    if h['metric_code'] == 'extrapolated_stem_count' and h['value']: ext[h['source_locator'].split('!')[0]] += float(h['value'])
md.append(f"""
Observations sur la source, sans verdict :
- Type 6 : le PSG précise « comptabilisés à partir de 20 centimètres de diamètre » ; un seuil de diamètre fait partie du sujet et n'est pas appliqué par le moteur.
- Type 12 « 444 tiges/ha » : la somme des cellules extrapolées de la feuille Aulnaie vaut {fr(ext['Aulnaie'], 2)} tiges (extrapolation à la surface de strate, × 1,5181 ha).
- Types 1 (« 120 tiges », « 159 tiges ») et 6 (« 244 tiges ») : effectifs sans unité de surface.
- Haut-perchis de robinier : deux types candidats (8 par le nom, 9 par la surface) ; types 4 et 5 : aucune strate candidate.
""")

md.append("\n## 10. Contrôles Combes\n\n")
md.append(table(['Id', 'Contrôle', 'Verdict'], [[c['id'], c['title'], c['verdict']] for c in checks]))
md.append("\n## 11. Tests unitaires du moteur (cas synthétiques)\n\n")
md.append(table(['Id', 'Contrôle', 'Verdict'], [[u['id'], u['title'], u['verdict']] for u in unit4c]))
md.append("""
## 12. État des décisions Combes

| Sujet | État |
| --- | --- |
| Correction de pente | décision D6 (2026-12-10, remplace l'hypothèse D3) : fiche de terrain de l'utilisateur, placette ovale R × R (1 + pente) dans le sens de la pente, surface à plat π R L cos θ × fraction ; 8 placettes calculées |
| Convention de classes | décision D4 (2026-12-10) : classe = libellé ± 2,5 cm, centre de classe ; une convention par grille (10→90 et 5→85) ; G/ha, Dg, Dm calculés |
| Interprétations d'essence | aucune nouvelle `confirmed` (décision utilisateur) |
| Estimateur de référence | rapport Σn/Σs (`area_weighted`), conforme à l'estimateur historique inféré `COMBES_XLSX_RATIO` ; moyenne des densités en alternative |
| Politique par défaut | `strict` ; `usable_plots_only` seulement sur demande explicite, résultats `partial` |
| Total de fiche = Σ colonnes imprimées | v2 : `inferred_from_source` (277/277) ; v1 : décision humaine D3 (2026-12-10), aucun total de fiche dans le classeur |

## 13. Reproduire

`bash tooling/inventory/run-combes-4c.sh` : reconstruit la base de développement (étapes 3, 4B, 0013, estimateurs), mesure les tables 4B, exécute « strict » puis « usable_plots_only », recalcule à blanc, remesure, exporte, contrôle et régénère ce rapport.
""")
open(MD, 'w').write(''.join(md))
print(f"Rapport écrit : {MD}")
