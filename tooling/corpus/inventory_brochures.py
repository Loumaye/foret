#!/usr/bin/env python3
"""Préparation 5D-D3 : inventaire des énoncés chiffrés écrits dans les brochures sylvicoles (un fichier par brochure).

Chaque inventaire (sources/corpus/inventory/fr-cnpf-brochure-<slug>.statements.json) relève, tels qu'imprimés et sans
rien transcrire en base : la page, l'extrait exact, les valeurs écrites (texte brut, nombre lu, unité), le thème et les
ambiguïtés. Il ne crée ni règle, ni seuil actif, ni recommandation : « activation » vaut toujours NONE et aucune valeur
n'est utilisée par un moteur tant qu'un humain habilité n'a pas décidé (5D-D3).

Sous-commandes
  check     vérifie un inventaire contre son fichier verrouillé (poppler : pdftotext, pdfinfo ; aucun réseau) ;
  selftest  altère l'inventaire de façon contrôlée et exige que chaque altération soit détectée.
Codes de sortie : 0 PASS ; 1 FAIL ; 3 BLOCKED_BY_ENVIRONMENT (fichier absent ou empreinte non conforme).

Contrôles B01–B07 : schéma et clés ; cohérence avec le manifeste ; statuts (UNREVIEWED, aucune validation humaine,
aucune activation) ; clés et pages ; extraits retrouvés sur leur page (comparaison sans blancs, disposition par défaut ou
ordre de flux ; une lecture visuelle de figure est déclarée « VISUAL » avec une note et n'est pas vérifiable par la
machine ; une brochure scannée, `text_layer: scan`, n'admet que des énoncés VISUAL, transcrits par l'assistant et non
vérifiables par la machine) ; valeurs présentes dans leur extrait ; ambiguïtés déclarées, citées et ouvertes.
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
SCHEMA = 'brochure-statements-inventory-v1'
TOP_KEYS = {'schema', 'lot', 'file', 'document', 'text_layer', 'review_status', 'human_validation', 'activation', 'scope_note',
            'entries', 'ambiguities'}
ENTRY_KEYS = {'key', 'file_page', 'topic', 'reading', 'excerpt', 'values', 'ambiguities', 'note'}
VALUE_KEYS = {'raw', 'number', 'unit'}
AMB_KEYS = {'title', 'description', 'status', 'entries'}
TOPICS = {'surface_terriere', 'densite', 'diametre', 'prelevement', 'rotation', 'couvert', 'structure', 'croissance', 'volume',
          'methode', 'station', 'climat'}
READINGS = {'MACHINE_TEXT_CHECKED', 'VISUAL'}
# Aucune clé ne peut porter une règle, une décision ou une activation : l'inventaire décrit le document, il ne décide rien.
FORBIDDEN_KEY = re.compile(r'(rule|regle|règle|threshold|seuil|score|eligib|decision|décision|active|combes)', re.I)


def walk_keys(o, path='$'):
    if isinstance(o, dict):
        for k, v in o.items():
            yield path, k
            yield from walk_keys(v, f'{path}.{k}')
    elif isinstance(o, list):
        for i, v in enumerate(o):
            yield from walk_keys(v, f'{path}[{i}]')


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
    return lot, (pages, raw), None


def number_of(raw: str):
    m = re.search(r'\d+(?:[,.]\d+)?', raw)
    return float(m.group(0).replace(',', '.')) if m else None


def run_checks(inv: dict, lot: dict, pages) -> list[dict]:
    rows = []

    def check(cid, title, problems, ne=None):
        v = 'NON_EVALUABLE' if ne else ('PASS' if not problems else 'FAIL')
        rows.append({'id': cid, 'title': title, 'verdict': v, 'problems': problems[:20], **({'reason': ne} if ne else {})})

    entries = inv.get('entries') or []
    p = []
    if inv.get('schema') != SCHEMA:
        p.append(f"schéma {inv.get('schema')!r} au lieu de {SCHEMA}")
    p += [f'clé inconnue {k}' for k in set(inv) - TOP_KEYS]
    for i, e in enumerate(entries):
        p += [f"{e.get('key', i)} : clé inconnue {k}" for k in set(e) - ENTRY_KEYS]
        for v in e.get('values', []):
            p += [f"{e.get('key', i)} : clé de valeur inconnue {k}" for k in set(v) - VALUE_KEYS]
    for c, a in (inv.get('ambiguities') or {}).items():
        p += [f'{c} : clé inconnue {k}' for k in set(a) - AMB_KEYS]
    p += [f'{path}.{k} : nom de clé interdit' for path, k in walk_keys(inv) if FORBIDDEN_KEY.search(k)]
    check('B01', 'Schéma et clés de l\'inventaire (aucune clé de règle, de seuil actif ou de décision)', p)

    p = []
    f = next((x for x in lot['files'] if x['key'] == inv.get('file')), None)
    d = next((x for x in lot['documents'] if x['key'] == inv.get('document')), None)
    if f is None:
        p.append('fichier absent du manifeste')
    if d is None or (d and d['file'] != inv.get('file')):
        p.append('document absent du manifeste ou rattaché à un autre fichier')
    if d and d.get('scope_as_written', {}).get('text_layer') != inv.get('text_layer'):
        p.append('couche texte différente de celle du manifeste')
    if inv.get('text_layer') not in ('text', 'scan'):
        p.append(f"couche texte {inv.get('text_layer')!r} inconnue")
    if inv.get('text_layer') == 'scan' and any(e.get('reading') != 'VISUAL' for e in entries):
        p.append('brochure scannée : tous les énoncés doivent être déclarés en lecture visuelle (VISUAL)')
    check('B02', 'Lot, fichier, document et couche texte conformes au manifeste verrouillé', p)

    p = []
    if inv.get('review_status') != 'UNREVIEWED':
        p.append(f"review_status {inv.get('review_status')!r}")
    if inv.get('human_validation') is not False:
        p.append('human_validation doit valoir false')
    if inv.get('activation') != 'NONE':
        p.append(f"activation {inv.get('activation')!r} : aucune valeur ne peut être activée par l'inventaire")
    check('B03', 'Statuts : UNREVIEWED, aucune validation humaine, aucune activation', p)

    p = []
    keys = [e.get('key') for e in entries]
    p += [f'clé en double {k}' for k in sorted({k for k in keys if keys.count(k) > 1})]
    if not entries:
        p.append('aucun énoncé')
    n = len(pages[0])
    for e in entries:
        if not isinstance(e.get('file_page'), int) or not 1 <= e['file_page'] <= n:
            p.append(f"{e.get('key')} : page {e.get('file_page')} hors du fichier ({n} pages)")
        if e.get('topic') not in TOPICS:
            p.append(f"{e.get('key')} : thème {e.get('topic')!r} inconnu")
        if e.get('reading') not in READINGS:
            p.append(f"{e.get('key')} : lecture {e.get('reading')!r} inconnue")
        if e.get('reading') == 'VISUAL' and not e.get('note'):
            p.append(f"{e.get('key')} : lecture visuelle sans note")
    check('B04', 'Clés uniques, pages dans le fichier, thème et mode de lecture déclarés', p)

    p, vis = [], 0
    for e in entries:
        if e.get('reading') == 'VISUAL':
            vis += 1
            continue
        pg = e.get('file_page')
        if not isinstance(pg, int) or not 1 <= pg <= n:
            continue
        t = cl.norm(e.get('excerpt', ''))
        if not t or (t not in cl.norm(pages[0][pg - 1]) and t not in cl.norm(pages[1][pg - 1])):
            p.append(f"{e.get('key')} : extrait absent de la page {pg}")
    check('B05', f'Extraits retrouvés sur leur page ({len(entries) - vis} vérifiés par la machine, {vis} lus visuellement et déclarés)', p)

    p = []
    for e in entries:
        if not e.get('values'):
            p.append(f"{e.get('key')} : aucune valeur relevée")
        for v in e.get('values', []):
            if cl.norm(v.get('raw', '')) not in cl.norm(e.get('excerpt', '')):
                p.append(f"{e.get('key')} : valeur {v.get('raw')!r} absente de l'extrait")
            if number_of(v.get('raw', '')) != v.get('number'):
                p.append(f"{e.get('key')} : nombre {v.get('number')!r} différent du texte {v.get('raw')!r}")
            if not v.get('unit'):
                p.append(f"{e.get('key')} : unité manquante pour {v.get('raw')!r}")
    check('B06', 'Valeurs écrites présentes dans leur extrait, nombre lu identique au texte, unité déclarée', p)

    p = []
    amb = inv.get('ambiguities') or {}
    cited = {}
    for e in entries:
        for c in e.get('ambiguities', []):
            cited.setdefault(c, []).append(e.get('key'))
            if c not in amb:
                p.append(f"{e.get('key')} : ambiguïté {c} non déclarée")
    for c, a in amb.items():
        if a.get('status') != 'OPEN':
            p.append(f"{c} : statut {a.get('status')!r} (seul un humain peut trancher)")
        if sorted(a.get('entries', [])) != sorted(cited.get(c, [])):
            p.append(f'{c} : énoncés déclarés {sorted(a.get("entries", []))} différents des énoncés qui la citent {sorted(cited.get(c, []))}')
        if not a.get('title') or not a.get('description'):
            p.append(f'{c} : intitulé ou description manquant')
    check('B07', 'Ambiguïtés déclarées, citées par leurs énoncés et ouvertes', p)
    return rows


def label_of(inv):
    return f"Inventaire brochure ({inv['lot'].removeprefix('fr-cnpf-brochure-')})"


def summarize(rows, label):
    n = sum(r['verdict'] == 'PASS' for r in rows)
    fail = sum(r['verdict'] == 'FAIL' for r in rows)
    return f'{label} : {n}/{len(rows)} PASS', fail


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
    print(json.dumps({'summary': s, 'entries': len(inv['entries']), 'ambiguities': len(inv.get('ambiguities') or {}), 'BLOCKED': 0},
                     ensure_ascii=False))
    return 1 if fail else 0


def mutations(inv):
    """(identifiant, contrôle attendu en FAIL, fonction d'altération)."""
    def first(i, reading='MACHINE_TEXT_CHECKED'):
        return next(e for e in i['entries'] if e['reading'] == reading)
    m = [
        ('M01', 'B01', lambda i: i.__setitem__('schema', 'brochure-statements-inventory-v0')),
        ('M02', 'B01', lambda i: i['entries'][0].__setitem__('seuil_actif', True)),
        ('M03', 'B02', lambda i: i.__setitem__('document', i['document'] + '-x')),
        ('M04', 'B02', lambda i: i.__setitem__('text_layer', 'text' if i['text_layer'] == 'scan' else 'scan')),
        ('M05', 'B03', lambda i: i.__setitem__('review_status', 'VALIDATED')),
        ('M06', 'B03', lambda i: i.__setitem__('human_validation', True)),
        ('M07', 'B03', lambda i: i.__setitem__('activation', 'DRAFT_RULE')),
        ('M08', 'B04', lambda i: i['entries'].append(dict(i['entries'][0]))),
        ('M09', 'B04', lambda i: i['entries'][0].__setitem__('file_page', 9999)),
        ('M10', 'B04', lambda i: i['entries'][0].__setitem__('topic', 'eligibilite')),
    ]
    r = 'VISUAL' if inv.get('text_layer') == 'scan' else 'MACHINE_TEXT_CHECKED'
    if r == 'MACHINE_TEXT_CHECKED':
        m += [
            ('M11', 'B05', lambda i: first(i).__setitem__('excerpt', first(i)['excerpt'] + ' au minimum')),
            ('M12', 'B05', lambda i: move_page(i)),
        ]
    else:
        m.append(('M20', 'B02', lambda i: first(i, 'VISUAL').__setitem__('reading', 'MACHINE_TEXT_CHECKED')))
    m += [
        ('M13', 'B06', lambda i: first(i, r)['values'][0].__setitem__('number', first(i, r)['values'][0]['number'] + 1)),
        ('M14', 'B06', lambda i: first(i, r)['values'].append({'raw': '999', 'number': 999.0, 'unit': 'm²/ha'})),
        ('M15', 'B06', lambda i: first(i, r)['values'][0].__setitem__('unit', '')),
    ]
    if any(e['reading'] == 'VISUAL' for e in inv['entries']):
        m.append(('M16', 'B04', lambda i: first(i, 'VISUAL').__setitem__('note', '')))
    if inv.get('ambiguities'):
        m += [
            ('M17', 'B07', lambda i: next(iter(i['ambiguities'].values())).__setitem__('status', 'RESOLVED')),
            ('M18', 'B07', lambda i: i['ambiguities'].pop(next(iter(i['ambiguities'])))),
            ('M19', 'B07', lambda i: next(iter(i['ambiguities'].values()))['entries'].append('inconnu')),
        ]
    return m


PAGES = ([], [])


def move_page(i):
    """Déplace le premier énoncé vérifiable vers une page où son extrait ne figure pas (un en-tête répété figure sur
    plusieurs pages : il est sauté)."""
    for e in i['entries']:
        if e['reading'] != 'MACHINE_TEXT_CHECKED':
            continue
        t = cl.norm(e['excerpt'])
        for pg in range(1, len(PAGES[0]) + 1):
            if t not in cl.norm(PAGES[0][pg - 1]) and t not in cl.norm(PAGES[1][pg - 1]):
                e['file_page'] = pg
                return
    raise ValueError('aucun énoncé déplaçable')


def cmd_selftest(a) -> int:
    global PAGES
    inv = json.loads(Path(a.inventory).read_text(encoding='utf-8'))
    lot, pages, blocked = load_pdf(inv, Path(a.data))
    if blocked:
        print(json.dumps({'summary': 'BLOCKED_BY_ENVIRONMENT', 'BLOCKED': 1}, ensure_ascii=False))
        return 3
    PAGES = pages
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
            got = sorted(r['id'] for r in run_checks(x, lot, pages) if r['verdict'] == 'FAIL')
        except Exception as ex:  # une altération qui casse la lecture compte comme non détectée
            got = [f'EXCEPTION {type(ex).__name__}']
        det = expect in got
        ok += det
        print(json.dumps({'id': mid, 'expected_fail': expect, 'failed': got, 'verdict': 'PASS' if det else 'FAIL'}, ensure_ascii=False))
    print(json.dumps({'summary': f'Auto-contrôle {label_of(inv).lower()} : {ok}/{len(ms)} altérations détectées'}, ensure_ascii=False))
    return 0 if ok == len(ms) else 1


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest='cmd', required=True)
    for c in ('check', 'selftest'):
        p = sp.add_parser(c)
        p.add_argument('--inventory', required=True)
        p.add_argument('--data', default=str(ROOT / 'data/corpus'))
    a = ap.parse_args()
    return {'check': cmd_check, 'selftest': cmd_selftest}[a.cmd](a)


if __name__ == '__main__':
    sys.exit(main())
