#!/usr/bin/env python3
"""Étape 5D-C3a, étape B : inventaire documentaire des guides de stations (un fichier par guide).

Chaque inventaire (sources/corpus/inventory/fr-stations-<guide>.inventory.json) relève, tels qu'imprimés et sans rien
transcrire en base : la clé de détermination (nœuds, critères, issues), les fiches d'unité (intitulé, codes du catalogue
d'origine, classe de fertilité ou de potentialité marquée, choix des essences par objectif et par colonne, renvois).
Il ne crée ni règle, ni recommandation, ni seuil, ni score ; aucune unité n'est rattachée aux Combes (question DC3-01).

Sous-commandes
  check     vérifie un inventaire contre son fichier verrouillé (poppler : pdftotext, pdfinfo ; aucun réseau) ;
  selftest  altère l'inventaire de façon contrôlée et exige que chaque altération soit détectée ;
  render    écrit le document de revue (docs/step-5/5D_C3A_INVENTAIRE_STATIONS_<GUIDE>.md).
Codes de sortie : 0 PASS ; 1 FAIL ; 3 BLOCKED_BY_ENVIRONMENT (fichier absent ou empreinte non conforme).

Guide à couche texte : chaque critère, intitulé, élément de choix et renvoi doit se retrouver sur sa page (comparaison
sans blancs). Guide scanné : aucune vérification par la machine n'est possible ; le contrôle S08 est NON_EVALUABLE avec
sa raison et l'inventaire doit déclarer la lecture visuelle (AI_VISUAL_READ). Ni l'un ni l'autre n'est une validation
humaine : review_status reste UNREVIEWED et human_validation false.
"""
from __future__ import annotations

import argparse
import copy
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corpus_lot as cl  # noqa: E402

ROOT = cl.ROOT
INV_DIR = ROOT / 'sources/corpus/inventory'
SCHEMA = 'stations-guide-inventory-v1'
TOP_KEYS = {'schema', 'lot', 'file', 'document', 'text_layer', 'reading_mode', 'passes', 'review_status', 'human_validation',
            'scope_note', 'source_notes', 'vocabulary', 'key', 'units', 'ambiguities', 'not_inventoried'}
UNIT_KEYS = {'unit', 'file_page', 'printed_page', 'title', 'catalogue_types_raw', 'habitat_codes_raw', 'assessment_marked',
             'assessment_read', 'species_choice', 'footnotes', 'notes'}
NODE_KEYS = {'node', 'file_page', 'criteria', 'note', 'note_file_page', 'branches'}
BRANCH_KEYS = {'criteria', 'note', 'branches', 'unit', 'goto', 'ambiguity', 'file_page'}
CELL_STATUS = {'READ', 'EMPTY_IN_SOURCE'}
# Aucune clé de l'inventaire ne peut porter une règle, un seuil, un score ou une décision (comparaison en minuscules,
# sans accents simples) : l'inventaire décrit le document, il ne décide rien.
FORBIDDEN_KEY = re.compile(r'(rule|regle|règle|seuil|threshold|score|eligib|decision|décision|recommand|diagnos|combes|taxref)', re.I)


def walk_keys(o, path='$'):
    if isinstance(o, dict):
        for k, v in o.items():
            yield path, k
            yield from walk_keys(v, f'{path}.{k}')
    elif isinstance(o, list):
        for i, v in enumerate(o):
            yield from walk_keys(v, f'{path}[{i}]')


def leaves(branches, path):
    for i, b in enumerate(branches):
        p = f'{path}.b{i + 1}'
        yield p, b
        if 'branches' in b:
            yield from leaves(b['branches'], p)


def paged(branches, path, page):
    """Branches avec leur page : celle de la branche si déclarée (clé sur deux pages), sinon celle du parent."""
    for i, b in enumerate(branches):
        p, pg = f'{path}.b{i + 1}', b.get('file_page', page)
        yield p, b, pg
        if 'branches' in b:
            yield from paged(b['branches'], p, pg)


def note_core(t: str) -> str:
    """Renvoi entre parenthèses en fin de note (numéros imprimés en pastilles, éclatés dans la couche texte) : seul le
    texte qui précède est comparé ; la parenthèse reste relevée telle que lue à l'écran."""
    return re.sub(r'\s*\([^()]*\)\s*\.?\s*$', '', t)


def load_pdf(inv: dict, data: Path):
    lock = cl.read_lock(cl.LOCK)['files']
    lot = cl.load_lot(inv['lot'], cl.LOTS_DIR)
    f = next((x for x in lot['files'] if x['key'] == inv['file']), None)
    if f is None:
        return lot, None, f"fichier {inv['file']} absent du manifeste {inv['lot']}"
    p = cl.file_path(data, lot, f)
    st = cl.check_file(p, lock.get(inv['file']))
    if st != 'VERIFIED':
        return lot, None, f"{inv['file']} : {st}"
    pages = cl.pdf_pages(p)
    raw = [subprocess.run(['pdftotext', '-raw', '-enc', 'UTF-8', '-f', str(i), '-l', str(i), str(p), '-'], capture_output=True,
                          text=True, encoding='utf-8', check=True).stdout for i in range(1, len(pages) + 1)]
    return lot, Pages(pages, raw), None


class Pages(list):
    """Texte des pages en disposition par défaut (la liste) et en ordre de flux (« raw ») : un tableau à colonnes peut couper
    un élément dans l'une des deux dispositions selon la version de poppler ; un extrait est retrouvé s'il figure, sans
    blancs, dans l'une ou l'autre. Aucune autre tolérance (pas de rapprochement approché)."""

    def __init__(self, pages, raw):
        super().__init__(pages)
        self.raw = raw


def run_checks(inv: dict, lot: dict, pages: list[str]) -> list[dict]:
    rows = []

    def add(cid, title, errs, verdict=None, reason=None):
        r = {'id': cid, 'title': title, 'verdict': verdict or ('PASS' if not errs else 'FAIL'), 'errors': errs[:20], 'n_errors': len(errs)}
        if reason:
            r['reason'] = reason
        rows.append(r)

    # S01 : forme générale
    e = []
    if inv.get('schema') != SCHEMA:
        e.append(f"schema {inv.get('schema')!r} au lieu de {SCHEMA}")
    e += [f'clé de premier niveau inconnue : {k}' for k in set(inv) - TOP_KEYS]
    e += [f'clé de premier niveau absente : {k}' for k in TOP_KEYS - set(inv) - {'not_inventoried'}]
    for u in inv.get('units', []):
        e += [f"unité {u.get('unit')} : clé inconnue {k}" for k in set(u) - UNIT_KEYS]
    for n in inv.get('key', []):
        e += [f"nœud {n.get('node')} : clé inconnue {k}" for k in set(n) - NODE_KEYS]
        for p, b in leaves(n.get('branches', []), f"n{n.get('node')}"):
            e += [f'{p} : clé inconnue {k}' for k in set(b) - BRANCH_KEYS]
    add('S01', 'Forme de l’inventaire (schéma, clés connues)', e)

    # S02 : rattachement au manifeste verrouillé
    e = []
    doc = next((d for d in lot.get('documents', []) if d['key'] == inv.get('document')), None)
    if doc is None:
        e.append(f"document {inv.get('document')} absent du lot {inv.get('lot')}")
    else:
        if doc.get('file') != inv.get('file'):
            e.append(f"document {doc['key']} relié au fichier {doc.get('file')}, pas {inv.get('file')}")
        if (doc.get('rule_family'), doc.get('document_type')) != ('other_technical', 'catalogue_stations'):
            e.append(f"famille / type {doc.get('rule_family')} / {doc.get('document_type')} au lieu de other_technical / catalogue_stations")
        if doc.get('scope_as_written', {}).get('text_layer') != inv.get('text_layer'):
            e.append(f"couche texte déclarée {inv.get('text_layer')!r}, manifeste {doc.get('scope_as_written', {}).get('text_layer')!r}")
    if not inv.get('lot', '').startswith('fr-stations-'):
        e.append('lot hors préfixe fr-stations-')
    add('S02', 'Inventaire rattaché à un document verrouillé de type catalogue_stations', e)

    # S03 : couche texte réelle conforme à la déclaration et au mode de lecture
    e = []
    with_text = sum(1 for pg in pages if len(cl.norm(pg)) > 40)
    if inv.get('text_layer') == 'text':
        if with_text == 0:
            e.append('couche texte déclarée mais aucune page n’a de texte')
        if inv.get('reading_mode') != 'MACHINE_TEXT_CHECKED':
            e.append(f"mode de lecture {inv.get('reading_mode')!r} au lieu de MACHINE_TEXT_CHECKED")
    elif inv.get('text_layer') == 'scan':
        if with_text:
            e.append(f'scan déclaré sans texte, mais {with_text} page(s) ont une couche texte')
        if inv.get('reading_mode') != 'AI_VISUAL_READ':
            e.append(f"mode de lecture {inv.get('reading_mode')!r} au lieu de AI_VISUAL_READ")
    else:
        e.append(f"text_layer {inv.get('text_layer')!r} inconnu")
    add('S03', 'Couche texte réelle conforme à la déclaration ; scan ⇒ lecture visuelle déclarée', e)

    # S04 : statut de revue (aucune validation simulée)
    e = []
    if inv.get('review_status') != 'UNREVIEWED':
        e.append(f"review_status {inv.get('review_status')!r} au lieu de UNREVIEWED")
    if inv.get('human_validation') is not False:
        e.append('human_validation doit être false')
    ps = inv.get('passes') or {}
    for part in ('key', 'units'):
        if not str(ps.get(part, '')).startswith('AI_FIRST_PASS') or 'AI_SECOND_PASS' not in str(ps.get(part, '')):
            e.append(f'passes.{part} doit décrire AI_FIRST_PASS puis AI_SECOND_PASS')
    add('S04', 'Deux lectures IA déclarées, UNREVIEWED, aucune validation humaine simulée', e)

    # S05 : aucune règle, aucun seuil, aucun rattachement
    e = [f'{p}.{k} : clé interdite' for p, k in walk_keys(inv) if FORBIDDEN_KEY.search(k)]
    add('S05', 'Aucune règle, seuil, score, recommandation, rattachement aux Combes ni à TAXREF', e)

    # S06 : pages existantes
    e = []
    n = len(pages)
    for x in inv.get('key', []) + inv.get('units', []):
        fp = x.get('file_page')
        if not isinstance(fp, int) or not 1 <= fp <= n:
            e.append(f"{x.get('node') or x.get('unit')} : page {fp!r} hors du fichier (1 à {n})")
    for nd in inv.get('key', []):
        for p, b in leaves(nd.get('branches', []), f"n{nd.get('node')}"):
            if 'file_page' in b and (not isinstance(b['file_page'], int) or not 1 <= b['file_page'] <= n):
                e.append(f"{p} : page {b['file_page']!r} hors du fichier (1 à {n})")
    add('S06', 'Pages déclarées présentes dans le fichier', e)

    # S07 : clé cohérente (issues, unités atteintes, renvois, ambiguïtés)
    e = []
    ids = [u.get('unit') for u in inv.get('units', [])]
    if len(ids) != len(set(map(str, ids))):
        e.append(f'unités en double : {ids}')
    nodes = [nd.get('node') for nd in inv.get('key', [])]
    if len(nodes) != len(set(nodes)):
        e.append(f'nœuds en double : {nodes}')
    reached, amb = set(), set(inv.get('ambiguities', {}))
    for nd in inv.get('key', []):
        if not nd.get('criteria'):
            e.append(f"nœud {nd.get('node')} sans critère")
        for p, b in leaves(nd.get('branches', []), f"n{nd.get('node')}"):
            outs = [k for k in ('unit', 'goto', 'branches') if k in b]
            if len(outs) != 1:
                e.append(f'{p} : exactement une issue attendue (unit, goto ou branches), lu {outs}')
            if not b.get('criteria'):
                e.append(f'{p} : branche sans critère')
            if 'unit' in b:
                if str(b['unit']) not in map(str, ids):
                    e.append(f"{p} : unité {b['unit']} absente des fiches")
                reached.add(str(b['unit']))
            for g in b.get('goto', []):
                if g not in nodes:
                    e.append(f'{p} : renvoi vers le nœud {g} absent')
            if 'ambiguity' in b and b['ambiguity'].split(' ')[0] not in amb:
                e.append(f"{p} : ambiguïté {b['ambiguity'].split(' ')[0]} non déclarée")
    e += [f'unité {u} jamais atteinte par la clé' for u in map(str, ids) if u not in reached]
    for code, a in inv.get('ambiguities', {}).items():
        if a.get('status') != 'OPEN' or not a.get('description'):
            e.append(f'ambiguïté {code} : statut OPEN et description exigés (aucune ambiguïté tranchée par l’inventaire)')
    add('S07', 'Clé cohérente : une issue par branche, toutes les unités atteintes, renvois et ambiguïtés déclarés', e)

    # S08 : vocabulaire fermé du guide
    e = []
    voc = inv.get('vocabulary', {})
    scale, objs, cols = voc.get('assessment_scale', []), voc.get('objectives', {}), voc.get('columns', {})
    if not scale or not objs or not cols:
        e.append('vocabulaire incomplet (assessment_scale, objectives, columns)')
    for u in inv.get('units', []):
        uid = u.get('unit')
        m = u.get('assessment_marked') or []
        if not m:
            e.append(f'unité {uid} : aucune classe marquée')
        e += [f'unité {uid} : classe {c!r} hors échelle' for c in m if c not in scale]
        if m != sorted(m, key=lambda c: scale.index(c) if c in scale else 99):
            e.append(f'unité {uid} : classes marquées hors de l’ordre de l’échelle')
        for o, cs in (u.get('species_choice') or {}).items():
            if o not in objs:
                e.append(f'unité {uid} : objectif {o!r} hors vocabulaire')
                continue
            for c, cell in cs.items():
                if c not in cols:
                    e.append(f'unité {uid} : colonne {c!r} hors vocabulaire')
                if cell.get('status') not in CELL_STATUS:
                    e.append(f"unité {uid} {o}/{c} : statut {cell.get('status')!r}")
                if cell.get('status') == 'READ' and not cell.get('raw'):
                    e.append(f'unité {uid} {o}/{c} : case lue sans texte')
                if cell.get('status') == 'EMPTY_IN_SOURCE' and (cell.get('raw') or cell.get('items')):
                    e.append(f'unité {uid} {o}/{c} : case vide avec du texte')
                for it in cell.get('items', []):
                    fn = it.get('footnote')
                    if fn is not None and fn not in (u.get('footnotes') or {}):
                        e.append(f'unité {uid} {o}/{c} : renvoi {fn} sans note')
    add('S08', 'Vocabulaire fermé du guide : classes, objectifs, colonnes, statuts de case, renvois', e)

    # S09 : extraits retrouvés sur leur page (couche texte) ; scan : non évaluable par la machine
    if inv.get('text_layer') != 'text':
        add('S09', 'Extraits retrouvés sur leur page déclarée', [], 'NON_EVALUABLE',
            'scan sans couche texte : aucune vérification par la machine possible (lecture visuelle AI_VISUAL_READ, deux lectures, UNREVIEWED)')
    else:
        e, k = [], 0

        def on(page, text, where):
            nonlocal k
            k += 1
            if not isinstance(page, int) or not 1 <= page <= len(pages):
                e.append(f'{where} : page {page!r} hors du fichier')
                return
            t = cl.norm(text)
            if t not in cl.norm(pages[page - 1]) and t not in cl.norm(getattr(pages, 'raw', pages)[page - 1]):
                e.append(f'{where} : « {text[:60]} » absent de la page {page}')
        for nd in inv.get('key', []):
            fp = nd['file_page']
            for c in nd.get('criteria', []):
                on(fp, c, f"nœud {nd['node']}")
            if nd.get('note'):
                on(nd.get('note_file_page', fp), note_core(nd['note']), f"nœud {nd['node']} (note)")
            for p, b, pg in paged(nd.get('branches', []), f"n{nd['node']}", fp):
                for c in b.get('criteria', []):
                    on(pg, c, p)
                if b.get('note'):
                    on(pg, note_core(b['note']), f'{p} (note)')
        for u in inv.get('units', []):
            fp = u['file_page']
            on(fp, u['title'], f"unité {u['unit']} (intitulé)")
            if u.get('catalogue_types_raw'):
                on(fp, u['catalogue_types_raw'], f"unité {u['unit']} (codes)")
            for o, cs in (u.get('species_choice') or {}).items():
                for c, cell in cs.items():
                    for it in cell.get('items', []):
                        on(fp, it['text'], f"unité {u['unit']} {o}/{c}")
            for fn, t in (u.get('footnotes') or {}).items():
                on(fp, t, f"unité {u['unit']} renvoi {fn}")
        r = {'id': 'S09', 'title': 'Extraits retrouvés sur leur page déclarée', 'verdict': 'PASS' if not e else 'FAIL',
             'errors': e[:20], 'n_errors': len(e), 'extracts': k}
        rows.append(r)
    return rows


def summarize(rows, label):
    n = sum(r['verdict'] == 'PASS' for r in rows)
    ne = sum(r['verdict'] == 'NON_EVALUABLE' for r in rows)
    fail = sum(r['verdict'] == 'FAIL' for r in rows)
    s = f'{label} : {n}/{len(rows)} PASS' + (f' ; {ne} NON_EVALUABLE' if ne else '')
    return s, fail


def label_of(inv):
    return f"Inventaire stations ({inv['lot'].removeprefix('fr-stations-')})"


def cmd_check(a) -> int:
    inv = json.loads(Path(a.inventory).read_text(encoding='utf-8'))
    lot, pages, blocked = load_pdf(inv, Path(a.data))
    if blocked:
        print(json.dumps({'status': 'BLOCKED', 'file': blocked}, ensure_ascii=False))
        print(json.dumps({'summary': 'BLOCKED_BY_ENVIRONMENT', 'BLOCKED': 1}, ensure_ascii=False))
        return 3
    rows = run_checks(inv, lot, pages)
    for r in rows:
        print(json.dumps(r, ensure_ascii=False))
    s, fail = summarize(rows, label_of(inv))
    print(json.dumps({'summary': s, 'units': len(inv['units']), 'key_nodes': len(inv['key']), 'BLOCKED': 0}, ensure_ascii=False))
    return 1 if fail else 0


def mutations(inv):
    """(identifiant, contrôle attendu en FAIL, fonction d'altération)."""
    def first_item(i):
        for u in i['units']:
            for cs in u['species_choice'].values():
                for cell in cs.values():
                    if cell.get('items'):
                        return cell['items'][0]
    def first_leaf(i):
        for nd in i['key']:
            for _, b in leaves(nd['branches'], ''):
                if 'unit' in b:
                    return b
    m = [
        ('M01', 'S01', lambda i: i.__setitem__('schema', 'stations-guide-inventory-v0')),
        ('M02', 'S01', lambda i: i['units'][0].__setitem__('station_combes', True)),
        ('M03', 'S02', lambda i: i.__setitem__('document', i['document'] + '-x')),
        ('M04', 'S03', lambda i: i.__setitem__('reading_mode', 'MACHINE_TEXT_CHECKED' if i['text_layer'] == 'scan' else 'AI_VISUAL_READ')),
        ('M18', 'S02', lambda i: i.__setitem__('text_layer', 'text' if i['text_layer'] == 'scan' else 'scan')),
        ('M05', 'S04', lambda i: i.__setitem__('human_validation', True)),
        ('M06', 'S04', lambda i: i.__setitem__('review_status', 'VALIDATED')),
        ('M07', 'S05', lambda i: i['units'][0].__setitem__('seuil', 50)),
        ('M08', 'S06', lambda i: i['units'][0].__setitem__('file_page', 9999)),
        ('M09', 'S07', lambda i: first_leaf(i).__setitem__('unit', 'XIV')),
        ('M10', 'S07', lambda i: i['units'].append(dict(i['units'][0]))),
        ('M11', 'S07', lambda i: i['key'][0]['branches'][0].__setitem__('goto', ['99'])),
        ('M12', 'S08', lambda i: i['units'][0].__setitem__('assessment_marked', ['Excellente'])),
        ('M13', 'S08', lambda i: next(iter(next(iter(i['units'][0]['species_choice'].values())).values())).__setitem__('status', 'GUESSED')),
    ]
    if inv['text_layer'] == 'text':
        m += [
            ('M14', 'S09', lambda i: first_item(i).__setitem__('text', first_item(i)['text'] + ' inventé')),
            ('M15', 'S09', lambda i: i['key'][0]['criteria'].__setitem__(0, i['key'][0]['criteria'][0] + ' (ajout)')),
            ('M16', 'S09', lambda i: i['units'][0].__setitem__('title', i['units'][0]['title'] + ' riche')),
        ]
    if inv.get('ambiguities'):
        m.append(('M17', 'S07', lambda i: next(iter(i['ambiguities'].values())).__setitem__('status', 'RESOLVED')))
    return m


def cmd_selftest(a) -> int:
    inv = json.loads(Path(a.inventory).read_text(encoding='utf-8'))
    lot, pages, blocked = load_pdf(inv, Path(a.data))
    if blocked:
        print(json.dumps({'summary': 'BLOCKED_BY_ENVIRONMENT', 'BLOCKED': 1}, ensure_ascii=False))
        return 3
    base = run_checks(inv, lot, pages)
    if any(r['verdict'] == 'FAIL' for r in base):
        print(json.dumps({'summary': 'inventaire de départ en FAIL : auto-contrôle impossible'}, ensure_ascii=False))
        return 1
    ok = 0
    ms = mutations(inv)
    for mid, expect, f in ms:
        x = copy.deepcopy(inv)
        try:
            f(x)
            rows = run_checks(x, lot, pages)
            got = sorted(r['id'] for r in rows if r['verdict'] == 'FAIL')
        except Exception as ex:  # une altération qui casse la lecture compte comme non détectée
            got = [f'EXCEPTION {type(ex).__name__}']
        det = expect in got
        ok += det
        print(json.dumps({'id': mid, 'expected_fail': expect, 'failed': got, 'verdict': 'PASS' if det else 'FAIL'}, ensure_ascii=False))
    print(json.dumps({'summary': f'Auto-contrôle {label_of(inv).lower()} : {ok}/{len(ms)} altérations détectées'}, ensure_ascii=False))
    return 0 if ok == len(ms) else 1


def cell_txt(cell):
    if cell.get('status') == 'EMPTY_IN_SOURCE':
        return '(vide dans la source)'
    if cell.get('items'):
        return ', '.join(('**%s**' % it['text'] if it.get('printed_bold') else it['text']) + (f" ⁽{it['footnote']}⁾" if it.get('footnote') else '')
                         for it in cell['items'])
    return cell.get('raw', '')


def cmd_render(a) -> int:
    inv = json.loads(Path(a.inventory).read_text(encoding='utf-8'))
    g = inv['lot'].removeprefix('fr-stations-')
    voc = inv['vocabulary']
    L = [f"# Étape 5D-C3a B — Inventaire du guide de stations « {g} » (document de revue, généré)", '',
         f"Inventaire : `sources/corpus/inventory/{inv['lot']}.inventory.json` (schéma {inv['schema']}). Document `{inv['document']}`, "
         f"couche texte : {inv['text_layer']}, mode de lecture : **{inv['reading_mode']}**.", '',
         f"**Statut : {inv['review_status']}, aucune validation humaine.** Deux lectures par l'IA : clé — {inv['passes']['key']} ; "
         f"fiches — {inv['passes']['units']}. Aucune règle, aucun seuil, aucune recommandation pour les Combes ; aucune unité "
         f"rattachée aux Combes (question DC3-01 ouverte). Ouvrage protégé : extraits courts, usage personnel, export bloqué.", '',
         f"Portée : {inv['scope_note']}", '', '## Notes de lecture', ''] + [f'- {s}' for s in inv['source_notes']]
    if inv.get('not_inventoried'):
        L += ['', '## Non inventorié à ce stade', ''] + [f'- {s}' for s in inv['not_inventoried']]
    if inv.get('ambiguities'):
        L += ['', '## Ambiguïtés ouvertes', '']
        L += [f"- **{c}** ({a_['status']}) — {a_['title']} : {a_['description']}" for c, a_ in inv['ambiguities'].items()]
    L += ['', '## Clé de détermination', '']

    def br(bs, depth):
        for b in bs:
            out = f" → **unité {b['unit']}**" if 'unit' in b else (f" → voir propositions {', '.join(b['goto'])}" if 'goto' in b else '')
            L.append('  ' * depth + '- ' + ' ; '.join(b['criteria']) + out + (f" *(note : {b['note']})*" if b.get('note') else '')
                     + (f" ⚠ {b['ambiguity'].split(' ')[0]}" if b.get('ambiguity') else ''))
            if 'branches' in b:
                br(b['branches'], depth + 1)
    for nd in inv['key']:
        L.append(f"- **Proposition {nd['node']}** (p. fichier {nd['file_page']}) : " + ' ; '.join(nd['criteria'])
                 + (f" *(note : {nd['note']})*" if nd.get('note') else ''))
        br(nd['branches'], 1)
    L += ['', f"## Fiches d'unité ({voc['assessment_label']} : échelle {' / '.join(voc['assessment_scale'])})", '']
    for u in inv['units']:
        L += [f"### Unité {u['unit']} — {u['title']}", '',
              f"Page fichier {u['file_page']} (imprimée {u.get('printed_page')}). Codes du catalogue : {u.get('catalogue_types_raw') or '—'}"
              + (f" ; habitats : {u['habitat_codes_raw']}" if u.get('habitat_codes_raw') else '')
              + f". {voc['assessment_label'].capitalize()} marquée : **{' + '.join(u['assessment_marked'])}** ({u.get('assessment_read', '')}).", '',
              '| Objectif | ' + ' | '.join(voc['columns'][c] for c in voc['columns']) + ' |', '| --- |' + ' --- |' * len(voc['columns'])]
        for o, cs in u['species_choice'].items():
            L.append(f"| {voc['objectives'][o]} | " + ' | '.join(cell_txt(cs[c]) if c in cs else '' for c in voc['columns']) + ' |')
        for fn, t in (u.get('footnotes') or {}).items():
            L.append(f'\n⁽{fn}⁾ {t}')
        for nt in u.get('notes', []):
            L.append(f'\nNote de lecture : {nt}')
        L.append('')
    out = ROOT / f"docs/step-5/5D_C3A_INVENTAIRE_STATIONS_{g.upper().replace('-', '_')}.md"
    out.write_text('\n'.join(L) + '\n', encoding='utf-8', newline='\n')
    print(out.relative_to(ROOT))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest='cmd', required=True)
    for c in ('check', 'selftest', 'render'):
        p = sp.add_parser(c)
        p.add_argument('--inventory', required=True)
        if c != 'render':
            p.add_argument('--data', default=str(ROOT / 'data/corpus'))
    a = ap.parse_args()
    return {'check': cmd_check, 'selftest': cmd_selftest, 'render': cmd_render}[a.cmd](a)


if __name__ == '__main__':
    sys.exit(main())
