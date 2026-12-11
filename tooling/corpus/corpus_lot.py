#!/usr/bin/env python3
"""Outillage générique des lots documentaires du corpus (étape 5B).

Un lot = un manifeste JSON (sources/corpus/lots/<lot>.json) : fichiers officiels (URL, éditeur), documents
(métadonnées telles qu'écrites, liens), citations (texte attendu, vérifié dans le fichier), référentiels
(COG INSEE, SER IGN). Aucune région, aucun code, aucune date n'est codé ici : tout vient des manifestes et des
fichiers. Les empreintes attendues sont dans sources/corpus/sources.lock.json.

Fichiers fournis par l'utilisateur (origin = "user_supplied", étape 5D-A) : aucune URL, aucune date de téléchargement ;
ils ne sont jamais téléchargés (fetch les signale seulement), leur empreinte est inscrite à la main au verrou (statut
observed) et la base ne reçoit ni URL ni date de récupération pour eux. Une citation peut porter "file_page" : le texte
doit alors figurer sur cette page (en-têtes et pieds de page répétés) ; les autres pages où il figure sont relevées.

Sous-commandes
  fetch    télécharge les fichiers manquants dans <data>/<lot>/ et les vérifie contre le verrou ;
           --pin-missing ajoute au verrou les fichiers sans empreinte (pinned_by = first_fetch, signalé).
  lint     sans réseau ni fichier : cohérence des manifestes et du verrou (références, champs, statuts).
  prepare  sans réseau : vérifie chaque fichier (présence, taille, SHA-256), extrait le texte des PDF page à page
           (pdftotext), résout chaque citation sur UNE page exactement, lit le COG, vérifie les SER, et écrit
           <out>/resolved.json et <out>/load.sql (chargement : référentiels par le propriétaire, corpus par le
           compte humain pilote, statut DRAFT / candidate, jamais au-delà).
Codes de sortie : 0 OK ; 1 échec de vérification ; 3 fichier absent ou réseau indisponible (BLOCKED_BY_ENVIRONMENT).
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import os
import re
import subprocess
import sys
import unicodedata
import urllib.request
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOTS_DIR = ROOT / 'sources/corpus/lots'
LOCK = ROOT / 'sources/corpus/sources.lock.json'
NS = uuid.UUID('6f0c5b1e-5b00-4b5b-9c0a-5b5b5b5b5b00')  # espace de noms des identifiants déterministes du corpus
UA = 'Mozilla/5.0 (compatible; foret-corpus-fetch/1; verification SHA-256)'


class Blocked(Exception):
    pass


def load_lot(name: str, lots_dir: Path) -> dict:
    p = lots_dir / f'{name}.json'
    lot = json.loads(p.read_text(encoding='utf-8'))
    if lot.get('schema') != 'corpus-lot-v1' or lot.get('lot') != name:
        raise SystemExit(f'Manifeste invalide : {p}')
    return lot


def order_lots(names: list[str], lots_dir: Path) -> list[dict]:
    lots, seen, out = {n: load_lot(n, lots_dir) for n in names}, set(), []

    def visit(n: str, stack: tuple = ()):
        if n in seen:
            return
        if n in stack:
            raise SystemExit(f'Dépendance circulaire entre lots : {stack + (n,)}')
        if n not in lots:
            raise SystemExit(f'Lot {stack[-1]} dépend de {n}, absent de la liste')
        for d in lots[n].get('depends_on', []):
            visit(d, stack + (n,))
        seen.add(n)
        out.append(lots[n])
    for n in names:
        visit(n)
    return out


def sha256_file(p: Path) -> str:
    h = hashlib.sha256()
    with p.open('rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()


def read_lock(path: Path) -> dict:
    return json.loads(path.read_text(encoding='utf-8')) if path.exists() else {'schema': 'corpus-sources-lock-v1', 'files': {}}


def file_path(data: Path, lot: dict, f: dict) -> Path:
    return data / lot['lot'] / f['file_name']


def check_file(p: Path, pin: dict | None) -> str:
    if not p.exists():
        return 'MISSING'
    if pin is None:
        return 'NOT_PINNED'
    if p.stat().st_size != pin['bytes'] or sha256_file(p) != pin['sha256']:
        return 'MISMATCH'
    return 'VERIFIED'


def cmd_fetch(a) -> int:
    lock = read_lock(Path(a.lock))
    report, rc = [], 0
    for lot in order_lots(a.lots, Path(a.lots_dir)):
        for f in lot.get('files', []):
            p = file_path(Path(a.data), lot, f)
            pin = lock['files'].get(f['key'])
            st = check_file(p, pin)
            downloaded = False
            if f.get('origin') == 'user_supplied':
                # Jamais téléchargé : fichier remis par l'utilisateur, sans URL d'origine connue.
                if st != 'VERIFIED':
                    rc = max(rc, 1 if st == 'MISMATCH' else 3)
                report.append({'key': f['key'], 'lot': lot['lot'], 'status': st, 'reference': pin and pin.get('status'), 'downloaded': False,
                               'origin': 'user_supplied', 'path': str(p)})
                continue
            if st in ('MISSING', 'MISMATCH'):
                p.parent.mkdir(parents=True, exist_ok=True)
                tmp = p.with_suffix(p.suffix + '.part')
                try:
                    req = urllib.request.Request(f['url'], headers={'User-Agent': UA})
                    with urllib.request.urlopen(req, timeout=120) as r, tmp.open('wb') as out:
                        while chunk := r.read(1 << 20):
                            out.write(chunk)
                    os.replace(tmp, p)
                    downloaded = True
                except Exception as e:  # réseau absent, refus, 404…
                    tmp.unlink(missing_ok=True)
                    report.append({'key': f['key'], 'status': 'DOWNLOAD_FAILED', 'error': str(e)[:200]})
                    rc = max(rc, 3)
                    continue
                st = check_file(p, pin)
            if st == 'NOT_PINNED' and a.pin_missing:
                # Première observation : jamais « validated » (seul un humain valide, à la main, dans le verrou).
                lock['files'][f['key']] = {'sha256': sha256_file(p), 'bytes': p.stat().st_size, 'status': 'observed',
                                           'observations': [{'by': 'first_fetch', 'at': a.date, 'url': f['url']}],
                                           'validated_by': None, 'validated_at': None}
                st = 'PINNED_FIRST_FETCH'
            elif st == 'VERIFIED' and downloaded and a.record_observation:
                # Nouvelle observation indépendante, concordante : ajoutée, le statut ne change pas.
                lock['files'][f['key']].setdefault('observations', []).append({'by': a.record_observation, 'at': a.date, 'url': f['url']})
            if st == 'MISMATCH':
                rc = max(rc, 1)
            if st == 'NOT_PINNED':
                rc = max(rc, 3)
            ref = lock['files'].get(f['key'], {}).get('status')
            report.append({'key': f['key'], 'lot': lot['lot'], 'status': st, 'reference': ref, 'downloaded': downloaded, 'path': str(p)})
    if a.pin_missing or a.record_observation:
        Path(a.lock).write_text(json.dumps(lock, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    for r in report:
        print(json.dumps(r, ensure_ascii=False))
    return rc


# ---------------------------------------------------------------------------------------------------------------
def norm(s: str) -> str:
    """Comparaison de texte : NFC, apostrophes et espaces insécables unifiés, tous les blancs retirés."""
    s = unicodedata.normalize('NFC', s).replace('’', "'").replace('ʼ', "'").replace(' ', ' ').replace(' ', ' ')
    s = s.replace('ﬁ', 'fi').replace('ﬂ', 'fl')
    return re.sub(r'\s+', '', s)


def pdf_pages(p: Path) -> list[str]:
    info = subprocess.run(['pdfinfo', str(p)], capture_output=True, text=True, check=True).stdout
    n = int(re.search(r'^Pages:\s+(\d+)', info, re.M).group(1))
    out = []
    for i in range(1, n + 1):
        out.append(subprocess.run(['pdftotext', '-enc', 'UTF-8', '-f', str(i), '-l', str(i), str(p), '-'],
                                  capture_output=True, text=True, check=True).stdout)
    return out


def find_pages(pages: list[str], text: str) -> list[int]:
    t = norm(text)
    return [i + 1 for i, pg in enumerate(pages) if t in norm(pg)]


def did(lot: str, kind: str, key: str) -> str:
    return str(uuid.uuid5(NS, f'corpus:{lot}:{kind}:{key}'))


def q(v) -> str:
    if v is None:
        return 'NULL'
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, int):
        return str(v)
    return "'" + str(v).replace("'", "''") + "'"


def qj(v) -> str:
    return q(json.dumps(v, ensure_ascii=False, sort_keys=True)) + '::jsonb'


def read_csv(p: Path, needed: list[str]) -> list[dict]:
    raw = p.read_bytes()
    try:
        text = raw.decode('utf-8-sig')
    except UnicodeDecodeError as e:
        raise SystemExit(f'{p.name} : encodage non UTF-8 ({e}) — à déclarer dans le manifeste')
    dialect = csv.Sniffer().sniff(text.splitlines()[0], delimiters=',;\t')
    rows = list(csv.DictReader(io.StringIO(text), dialect=dialect))
    missing = [c for c in needed if c not in (rows[0].keys() if rows else [])]
    if missing:
        raise SystemExit(f'{p.name} : colonnes absentes {missing} ; en-tête lu : {list(rows[0].keys()) if rows else []}')
    return rows


def cmd_prepare(a) -> int:
    data, out = Path(a.data), Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    lock = read_lock(Path(a.lock))
    lots = order_lots(a.lots, Path(a.lots_dir))
    resolved: dict = {'lots': [], 'files': {}, 'checks': []}
    problems: list[str] = []
    blocked: list[str] = []
    texts: dict[str, list[str]] = {}
    for lot in lots:
        for f in lot.get('files', []):
            p = file_path(data, lot, f)
            pin = lock['files'].get(f['key'])
            st = check_file(p, pin)
            resolved['files'][f['key']] = {'lot': lot['lot'], 'status': st, 'sha256': pin and pin['sha256'], 'bytes': pin and pin['bytes'],
                                           'reference_status': pin and pin.get('status', 'observed'), 'observations': pin and pin.get('observations', []),
                                           'validated_by': pin and pin.get('validated_by'),
                                           'retrieved_at': pin and max([o['at'] for o in pin.get('observations', []) if o.get('at')] or [None], key=lambda x: x or ''),
                                           'url': f.get('url'), 'file_name': f['file_name'], 'media_type': f['media_type'], 'publisher': f.get('publisher')}
            if f.get('origin') == 'user_supplied':
                # Aucune récupération web : pas de date de récupération ; la date de réception reste au verrou et ici.
                resolved['files'][f['key']].update({'retrieved_at': None, 'origin': 'user_supplied', 'received': f.get('received')})
            if st == 'MISSING' or st == 'NOT_PINNED':
                blocked.append(f"{f['key']} : {st}")
            elif st == 'MISMATCH':
                problems.append(f"{f['key']} : empreinte ou taille différente du verrou")
            elif f['media_type'] == 'application/pdf':
                texts[f['key']] = pdf_pages(p)
    if blocked:
        print('\n'.join('BLOCKED ' + b for b in blocked), file=sys.stderr)
        (out / 'prepare-status.json').write_text(json.dumps({'status': 'BLOCKED_BY_ENVIRONMENT', 'blocked': blocked, 'problems': problems}, ensure_ascii=False, indent=2))
        return 3
    if problems:
        print('\n'.join('FAIL ' + b for b in problems), file=sys.stderr)
        (out / 'prepare-status.json').write_text(json.dumps({'status': 'FAIL', 'problems': problems}, ensure_ascii=False, indent=2))
        return 1

    owner_sql: list[str] = []
    app_sql: list[str] = []
    cog_index: dict[str, dict] = {}   # lot COG → {'region': {code: name}, ...}
    for lot in lots:
        L = lot['lot']
        rl = {'lot': L, 'documents': [], 'citations': [], 'territories': {}}
        # ---- COG -----------------------------------------------------------------------------------------------
        if 'cog' in lot:
            c = lot['cog']
            vfrom = c['validity_from']
            files = {f['key']: f for f in lot['files']}
            def src(fkey: str) -> dict:
                r = resolved['files'][fkey]
                return {'kind': 'insee_cog', 'ref': f"{r['file_name']} (COG au {c['millesime']})", 'url': r['url'], 'sha256': r['sha256'], 'lot': L}
            reg_rows = read_csv(file_path(data, lot, files[c['region']['file']]), list(c['region']['columns'].values()))
            dep_rows = read_csv(file_path(data, lot, files[c['department']['file']]), list(c['department']['columns'].values()))
            cc = c['commune']['columns']
            com_rows = [r for r in read_csv(file_path(data, lot, files[c['commune']['file']]), list(cc.values()))
                        if r[cc['type']] in c['commune']['keep_types']]
            rc_, dc_ = c['region']['columns'], c['department']['columns']
            regions = {r[rc_['code']]: r[rc_['name']] for r in reg_rows}
            deps = {r[dc_['code']]: (r[dc_['name']], r[dc_['parent_region']]) for r in dep_rows}
            coms = {r[cc['code']]: (r[cc['name']], r[cc['parent_department']]) for r in com_rows}
            if len(regions) != len(reg_rows) or len(deps) != len(dep_rows) or len(coms) != len(com_rows):
                problems.append(f'{L} : codes en double dans le COG')
            for code, (_, reg) in deps.items():
                if reg not in regions:
                    problems.append(f'{L} : département {code} → région {reg} absente')
            for code, (_, dep) in coms.items():
                if dep not in deps:
                    problems.append(f'{L} : commune {code} → département {dep} absent')
            cog_index[L] = {'region': regions, 'department': {k: v[0] for k, v in deps.items()}, 'commune': {k: v[0] for k, v in coms.items()},
                            'validity_from': vfrom, 'commune_department': {k: v[1] for k, v in coms.items()}}
            rl['territories'] = {'region': len(regions), 'department': len(deps), 'commune': len(coms)}
            label = f"INSEE — Code officiel géographique au {c['millesime']}"
            for kind, items, fkey in (('region', regions, c['region']['file']), ('department', {k: v[0] for k, v in deps.items()}, c['department']['file']),
                                      ('commune', {k: v[0] for k, v in coms.items()}, c['commune']['file'])):
                vals = list(items.items())
                for i in range(0, len(vals), 2000):
                    chunk = ',\n  '.join(f'({q(k)}, {q(v)})' for k, v in vals[i:i + 2000])
                    owner_sql.append(
                        f"INSERT INTO ref.territory (kind, code, name, validity, source_label, source_ref)\n"
                        f"SELECT {q(kind)}, v.code, v.name, daterange({q(vfrom)}, NULL), {q(label)}, {qj(src(fkey))}\n"
                        f"  FROM (VALUES\n  {chunk}) v(code, name)\n"
                        f" WHERE NOT EXISTS (SELECT 1 FROM ref.territory t WHERE t.kind = {q(kind)} AND t.code = v.code AND t.validity && daterange({q(vfrom)}, NULL));")
            for child_kind, parent_kind, pairs, fkey in (('department', 'region', [(k, v[1]) for k, v in deps.items()], c['department']['file']),
                                                         ('commune', 'department', [(k, v[1]) for k, v in coms.items()], c['commune']['file'])):
                for i in range(0, len(pairs), 2000):
                    chunk = ',\n  '.join(f'({q(s)}, {q(o)})' for s, o in pairs[i:i + 2000])
                    owner_sql.append(
                        f"INSERT INTO ref.territory_relation (subject_id, object_id, relation, validity, source_label, source_ref)\n"
                        f"SELECT s.id, o.id, 'within', daterange({q(vfrom)}, NULL), {q(label)}, {qj(src(fkey))}\n"
                        f"  FROM (VALUES\n  {chunk}) v(s, o)\n"
                        f"  JOIN ref.territory s ON s.kind = {q(child_kind)} AND s.code = v.s AND s.validity @> {q(vfrom)}::date\n"
                        f"  JOIN ref.territory o ON o.kind = {q(parent_kind)} AND o.code = v.o AND o.validity @> {q(vfrom)}::date\n"
                        f" WHERE NOT EXISTS (SELECT 1 FROM ref.territory_relation r WHERE r.subject_id = s.id AND r.object_id = o.id AND r.relation = 'within'"
                        f" AND r.validity && daterange({q(vfrom)}, NULL));")
        # ---- SER -----------------------------------------------------------------------------------------------
        for s in lot.get('ser', []):
            pages = texts[s['file']]
            hits = [i + 1 for i, pg in enumerate(pages) if all(norm(t) in norm(pg) for t in s['expect_text'])]
            if not hits:
                problems.append(f"{L} : SER {s['code']} — textes {s['expect_text']} absents d'une même page de {s['file']}")
                continue
            r = resolved['files'][s['file']]
            ref = {'kind': 'ign_publication', 'ref': f"{r['file_name']}, p. {hits[0]}", 'url': r['url'], 'sha256': r['sha256'], 'lot': L,
                   'verified_text': s['expect_text'], 'pages': hits}
            owner_sql.append(
                f"INSERT INTO ref.territory (kind, code, name, source_label, source_ref)\n"
                f"SELECT 'sylvoecoregion', {q(s['code'])}, {q(s['name'])}, {q('IGN — Inventaire forestier, ' + r['file_name'])}, {qj(ref)}\n"
                f" WHERE NOT EXISTS (SELECT 1 FROM ref.territory WHERE kind = 'sylvoecoregion' AND code = {q(s['code'])});")
            rl['territories'].setdefault('sylvoecoregion', 0)
            rl['territories']['sylvoecoregion'] += 1
            resolved['checks'].append({'id': f"SER:{s['code']}", 'pages': hits})
        # ---- Documents ------------------------------------------------------------------------------------------
        docs = {d['key']: d for d in lot.get('documents', [])}
        if docs:
            org = ':\'org\''
            app_sql.append(f"-- Lot {L}")
            # Territoires par défaut : résolus dans le COG par le nom tel qu'écrit, jamais par un code mémorisé.
            def resolve_territory(t: dict) -> tuple[str, str, str]:
                idx = cog_index.get(t['cog_lot'])
                if idx is None:
                    raise SystemExit(f"{L} : lot COG {t['cog_lot']} absent")
                m = [code for code, name in idx[t['kind']].items() if name == t['match']['name']]
                if len(m) != 1:
                    raise SystemExit(f"{L} : {t['kind']} « {t['match']['name']} » trouvé {len(m)} fois dans {t['cog_lot']}")
                return t['kind'], m[0], idx['validity_from']
            default_t = [resolve_territory(t) for t in lot.get('default_territories', [])]
            rl['default_territories'] = [{'kind': k, 'code': c_, 'validity_from': v} for k, c_, v in default_t]
            for key in topo_docs(docs):
                d = docs[key]
                fid = d.get('file')
                fr = resolved['files'].get(fid) if fid else None
                att = did(L, 'attachment', fid) if fid else None
                if fid:
                    app_sql.append(
                        f"INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity, caption, created_by)\n"
                        f"SELECT {q(att)}, :'org', 'document', {q('corpus/' + L + '/' + fr['file_name'])}, {q(fr['sha256'])}, {q(fr['media_type'])}, {fr['bytes']}, 'public',\n"
                        f"       {q(caption(fr))}, app.current_user_id()\n"
                        f" WHERE NOT EXISTS (SELECT 1 FROM core.attachment WHERE id = {q(att)});")
                parent = did(L, 'document', d['parent']) if d.get('parent') else None
                doc_id = did(L, 'document', key)
                app_sql.append(
                    "INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, publication_date,\n"
                    "       approval_act_ref, approval_date, in_force_from, in_force_to, legal_status, parent_document_id, attachment_id, url, retrieved_at,\n"
                    "       is_synthetic, requires_file_page, source_verification, source_verification_note, scope, organization_id)\n"
                    f"SELECT {q(doc_id)}, {q(d['rule_family'])}, {q(d['issuer'])}, {q(d['document_code'])}, {q(d['edition_as_written'])}, {q(d['document_type'])}, {q(d['title'])},\n"
                    f"       {q(d.get('publication_date'))}, {q(d.get('approval_act_ref'))}, {q(d.get('approval_date'))}, {q(d.get('in_force_from'))}, {q(d.get('in_force_to'))},\n"
                    f"       {q(d['legal_status'])}, {q(parent)}, {q(att)}, {q(fr['url'] if fr else d.get('notice_url'))}, {q(fr['retrieved_at'] if fr else None)},\n"
                    f"       {q(bool(lot.get('is_synthetic')))}, {q(bool(lot.get('requires_file_page')) and fid is not None)},\n"
                    f"       {q(d.get('source_verification', 'unknown'))}, {q(d.get('source_verification_note'))}, 'organization', :'org'\n"
                    f" WHERE NOT EXISTS (SELECT 1 FROM corpus.source_document WHERE id = {q(doc_id)});")
                terr = default_t if 'territories' not in d else [resolve_territory(t) for t in d['territories']]
                for kind, code, vfrom in terr:
                    app_sql.append(
                        f"INSERT INTO corpus.document_territory (document_id, territory_id)\n"
                        f"SELECT {q(doc_id)}, t.id FROM ref.territory t WHERE t.kind = {q(kind)} AND t.code = {q(code)} AND t.validity @> {q(vfrom)}::date\n"
                        f"   AND NOT EXISTS (SELECT 1 FROM corpus.document_territory x WHERE x.document_id = {q(doc_id)} AND x.territory_id = t.id);")
                rl['documents'].append({'key': key, 'id': doc_id, 'code': d['document_code'], 'file': fid, 'territories': [f'{k}:{c_}' for k, c_, _ in terr],
                                        'parent': d.get('parent'), 'links': d.get('links', [])})
            for key, d in docs.items():
                for ln in d.get('links', []):
                    if ln['to'] not in docs:
                        raise SystemExit(f"{L} : lien {key} → {ln['to']} vers un document absent du lot")
                    app_sql.append(
                        f"INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind, note)\n"
                        f"SELECT {q(did(L, 'document', key))}, {q(did(L, 'document', ln['to']))}, {q(ln['kind'])}, {q(ln.get('note'))}\n"
                        f" WHERE NOT EXISTS (SELECT 1 FROM corpus.document_link WHERE from_document_id = {q(did(L, 'document', key))}"
                        f" AND to_document_id = {q(did(L, 'document', ln['to']))} AND link_kind = {q(ln['kind'])});")
        # ---- Citations : une page exactement ----------------------------------------------------------------------
        for c_ in lot.get('citations', []):
            d = docs[c_['document']]
            pages = texts.get(d.get('file') or '', [])
            hits = find_pages(pages, c_['expect_text'])
            also = None
            if c_.get('file_page') is not None:
                # Texte répété (en-tête, pied de page) : la page est déclarée, le texte doit y figurer ; les autres pages sont relevées.
                if c_['file_page'] not in hits:
                    problems.append(f"{L} : citation {c_['key']} — texte absent de la page déclarée {c_['file_page']} de {d.get('file')} (trouvé : {hits})")
                    continue
                also = [h for h in hits if h != c_['file_page']]
                hits = [c_['file_page']]
            if len(hits) != 1:
                problems.append(f"{L} : citation {c_['key']} — texte trouvé sur {len(hits)} page(s) {hits} de {d.get('file')} (une seule attendue)")
                continue
            if d.get('citable_file_pages') is not None and hits[0] not in d['citable_file_pages']:
                problems.append(f"{L} : citation {c_['key']} — page {hits[0]} hors des pages citables de {c_['document']} {d['citable_file_pages']}")
                continue
            cid = did(L, 'citation', c_['key'])
            limit_ok = d['rule_family'] == 'regulatory' or len(c_['expect_text']) <= 300
            if not limit_ok:
                problems.append(f"{L} : citation {c_['key']} — extrait > 300 caractères hors réglementaire")
            app_sql.append(
                "INSERT INTO corpus.citation (id, document_id, file_page_from, file_page_to, printed_page_from, printed_page_to, article, section, locator, excerpt,\n"
                "       extraction_method, scope, organization_id)\n"
                f"SELECT {q(cid)}, {q(did(L, 'document', c_['document']))}, {hits[0]}, {hits[0]}, {q(c_.get('printed_page'))}, {q(c_.get('printed_page'))},\n"
                f"       {q(c_.get('article'))}, {q(c_.get('section'))}, {q(c_.get('locator'))},\n"
                f"       {q(c_['expect_text'])}, 'pdf_text', 'organization', :'org'\n"
                f" WHERE NOT EXISTS (SELECT 1 FROM corpus.citation WHERE id = {q(cid)});")
            if c_.get('printed_page') and norm(str(c_['printed_page'])) not in norm(pages[hits[0] - 1]):
                problems.append(f"{L} : citation {c_['key']} — page imprimée « {c_['printed_page']} » absente du texte de la page {hits[0]}")
            rl['citations'].append({'key': c_['key'], 'id': cid, 'document': c_['document'], 'file_page': hits[0], 'printed_page': c_.get('printed_page'),
                                    'purpose': c_.get('purpose')})
            if also is not None:
                rl['citations'][-1]['declared_page'] = True
                rl['citations'][-1]['also_on_pages'] = also
        # ---- Citations de notices officielles sans fichier : localisateur seulement, aucun extrait, aucune page ------
        rl['notice_citations'] = []
        for c_ in lot.get('notice_citations', []):
            d = docs[c_['document']]
            if d.get('file') or d.get('source_verification') != 'official_notice':
                problems.append(f"{L} : citation de notice {c_['key']} sur un document qui n'est pas une notice sans fichier")
                continue
            cid = did(L, 'citation', c_['key'])
            app_sql.append(
                "INSERT INTO corpus.citation (id, document_id, article, section, locator, excerpt, extraction_method, scope, organization_id)\n"
                f"SELECT {q(cid)}, {q(did(L, 'document', c_['document']))}, {q(c_.get('article'))}, {q(c_.get('section'))}, {q(c_['locator'])}, NULL,\n"
                f"       'manual_transcription', 'organization', :'org'\n"
                f" WHERE NOT EXISTS (SELECT 1 FROM corpus.citation WHERE id = {q(cid)});")
            rl['notice_citations'].append({'key': c_['key'], 'id': cid, 'document': c_['document'], 'locator': c_['locator'], 'purpose': c_.get('purpose')})
        resolved['lots'].append(rl)

    if problems:
        print('\n'.join('FAIL ' + b for b in problems), file=sys.stderr)
        (out / 'prepare-status.json').write_text(json.dumps({'status': 'FAIL', 'problems': problems}, ensure_ascii=False, indent=2))
        return 1
    sql = ["-- Généré par tooling/corpus/corpus_lot.py prepare — ne pas modifier à la main.",
           "-- Variables psql : issuer, subject (compte humain transcripteur), org.",
           "\\set ON_ERROR_STOP 1", "BEGIN;", "SET LOCAL ROLE foret_owner;", *owner_sql, "RESET ROLE;",
           "SET LOCAL ROLE foret_app;",
           "SELECT app.set_context_for_subject(:'issuer', :'subject', :'org') \\g /dev/null",
           "-- Habilitation de transcription seulement : ni vérification ni validation (un seul humain réel).",
           "INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability)",
           "SELECT :'org', app.current_user_id(), 'transcriber' WHERE NOT EXISTS (SELECT 1 FROM corpus.reviewer_grant",
           "  WHERE organization_id = :'org' AND user_id = app.current_user_id() AND capability = 'transcriber' AND revoked_at IS NULL);",
           *app_sql, "COMMIT;"]
    (out / 'load.sql').write_text('\n'.join(sql) + '\n', encoding='utf-8')
    resolved['load_sql_sha256'] = hashlib.sha256((out / 'load.sql').read_bytes()).hexdigest()
    (out / 'resolved.json').write_text(json.dumps(resolved, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    (out / 'prepare-status.json').write_text(json.dumps({'status': 'PASS'}, indent=2))
    print(f"prepare : {sum(len(l['documents']) for l in resolved['lots'])} documents, {sum(len(l['citations']) for l in resolved['lots'])} citations, "
          f"territoires {[l['territories'] for l in resolved['lots'] if l['territories']]}")
    return 0


def caption(fr: dict) -> str:
    if fr.get('origin') == 'user_supplied':
        return "Copie fournie par l'utilisateur (provenance web non vérifiée) : " + fr['file_name']
    return 'Source officielle : ' + fr['url']


VERIF = {'verified_official_source', 'official_copy', 'official_notice', 'secondary_official_mention', 'metadata_only', 'unknown'}
REQUIRED_DOC = ('key', 'rule_family', 'issuer', 'document_code', 'document_type', 'title', 'edition_as_written', 'legal_status')


def cmd_lint(a) -> int:
    """Contrôle hors réseau et sans fichier de la cohérence des manifestes (références internes, champs requis, verrou)."""
    lock = read_lock(Path(a.lock))
    errs: list[str] = []
    for lot in order_lots(a.lots, Path(a.lots_dir)):
        L = lot['lot']
        files = {f['key'] for f in lot.get('files', [])}
        docs = {d['key']: d for d in lot.get('documents', [])}
        user_files = {f['key'] for f in lot.get('files', []) if f.get('origin') == 'user_supplied'}
        for f in lot.get('files', []):
            if f.get('origin') not in (None, 'user_supplied'):
                errs.append(f"{L} : fichier {f.get('key')} : origine {f.get('origin')!r} inconnue")
            for k in ('key', 'file_name', 'media_type') + (() if f.get('origin') == 'user_supplied' else ('url',)):
                if not f.get(k):
                    errs.append(f'{L} : fichier sans {k}')
            if f.get('origin') == 'user_supplied':
                rcv = f.get('received') or {}
                if not (rcv.get('at') and rcv.get('by') and f.get('note')):
                    errs.append(f"{L} : fichier fourni {f.get('key')} sans réception (received.at, received.by) ou sans note")
                if f.get('url') or f.get('landing_page'):
                    errs.append(f"{L} : fichier fourni {f.get('key')} : aucune URL ne doit être déclarée (provenance web inconnue)")
            pin = lock['files'].get(f['key'])
            if pin and pin.get('status') not in ('observed', 'validated'):
                errs.append(f"{L} : verrou {f['key']} : statut {pin.get('status')!r} (observed ou validated attendu)")
            if pin and pin.get('status') == 'validated' and not (pin.get('validated_by') and pin.get('validated_at')):
                errs.append(f"{L} : verrou {f['key']} validé sans validated_by / validated_at")
        for k, d in docs.items():
            for r in REQUIRED_DOC:
                if not d.get(r):
                    errs.append(f'{L} : document {k} sans {r}')
            # même motif que la contrainte de corpus.source_document (migration 0015) : refusé ici plutôt qu'au chargement
            if d.get('document_code') and not re.fullmatch(r'[A-Za-z0-9_.-]+', d['document_code']):
                errs.append(f"{L} : document {k} : document_code {d['document_code']!r} hors du motif [A-Za-z0-9_.-]+ (contrainte 0015)")
            if d.get('file') and d['file'] not in files:
                errs.append(f"{L} : document {k} → fichier {d['file']} absent")
            if d.get('parent') and d['parent'] not in docs:
                errs.append(f"{L} : document {k} → parent {d['parent']} absent")
            for ln in d.get('links', []):
                if ln['to'] not in docs:
                    errs.append(f"{L} : document {k} → lien vers {ln['to']} absent")
                elif ln['kind'] == 'approved_by' and docs[ln['to']]['document_type'] != 'approval_act':
                    errs.append(f"{L} : document {k} approved_by {ln['to']} qui n'est pas un acte d'approbation")
                elif ln['kind'] == 'copy_of' and docs[ln['to']]['document_type'] != d['document_type']:
                    errs.append(f"{L} : document {k} copy_of {ln['to']} de type différent")
            if d.get('legal_status') == 'draft_text' and any(ln['kind'] == 'approved_by' for ln in d.get('links', [])):
                errs.append(f'{L} : document {k} en projet (draft_text) relié à un acte d\'approbation')
            v = d.get('source_verification', 'unknown')
            if v not in VERIF:
                errs.append(f'{L} : document {k} : source_verification {v!r} inconnu')
            if not lot.get('is_synthetic') and v == 'unknown' and not (d.get('file') in user_files and d.get('source_verification_note')):
                errs.append(f'{L} : document réel {k} sans statut de vérification')
            if d.get('file') in user_files and (v != 'unknown' or d.get('rule_family') == 'regulatory'):
                errs.append(f'{L} : document {k} sur fichier fourni : vérification « unknown » seule admise, jamais réglementaire')
            if v in ('metadata_only', 'secondary_official_mention', 'official_notice') and d.get('file'):
                errs.append(f'{L} : document {k} « {v} » avec un fichier')
            if v == 'official_notice' and not d.get('notice_url'):
                errs.append(f'{L} : document {k} « official_notice » sans notice_url')
            if d.get('notice_url') and d.get('file'):
                errs.append(f'{L} : document {k} : notice_url réservé aux documents sans fichier')
            if v != 'unknown' and not d.get('source_verification_note'):
                errs.append(f'{L} : document {k} : statut de vérification sans justification')
        for k, d in docs.items():
            cp = d.get('citable_file_pages')
            if cp is not None and (not d.get('file') or not all(isinstance(x, int) and x >= 1 for x in cp)):
                errs.append(f'{L} : document {k} : citable_file_pages exige un fichier et des pages entières ≥ 1')
        for c in lot.get('notice_citations', []):
            dd = docs.get(c['document'])
            if dd is None:
                errs.append(f"{L} : citation de notice {c['key']} → document {c['document']} absent")
            elif dd.get('file') or dd.get('source_verification') != 'official_notice':
                errs.append(f"{L} : citation de notice {c['key']} sur un document qui n'est pas une notice sans fichier")
            if not c.get('locator'):
                errs.append(f"{L} : citation de notice {c['key']} sans localisateur")
            if c.get('expect_text') or c.get('excerpt') or c.get('printed_page') or c.get('file_page'):
                errs.append(f"{L} : citation de notice {c['key']} : ni extrait, ni page (aucun fichier)")
        for c in lot.get('citations', []):
            if c['document'] not in docs:
                errs.append(f"{L} : citation {c['key']} → document {c['document']} absent")
            elif not docs[c['document']].get('file'):
                errs.append(f"{L} : citation {c['key']} sur un document sans fichier")
            elif docs[c['document']]['rule_family'] != 'regulatory' and len(c['expect_text']) > 300:
                errs.append(f"{L} : citation {c['key']} > 300 caractères hors réglementaire")
            if 'file_page' in c and not (isinstance(c['file_page'], int) and c['file_page'] >= 1):
                errs.append(f"{L} : citation {c['key']} : file_page entier ≥ 1 attendu")
    for e in errs:
        print('FAIL ' + e)
    print(f"lint : {len(errs)} erreur(s) sur {len(a.lots)} lot(s)")
    return 1 if errs else 0


def topo_docs(docs: dict) -> list[str]:
    out, seen = [], set()

    def visit(k: str):
        if k in seen:
            return
        p = docs[k].get('parent')
        if p:
            if p not in docs:
                raise SystemExit(f'Document {k} : parent {p} absent du lot')
            visit(p)
        seen.add(k)
        out.append(k)
    for k in docs:
        visit(k)
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    for name in ('fetch', 'prepare', 'lint'):
        s = sub.add_parser(name)
        s.add_argument('lots', nargs='+')
        s.add_argument('--data', default=str(ROOT / 'data/corpus'))
        s.add_argument('--lock', default=str(LOCK))
        s.add_argument('--lots-dir', default=str(LOTS_DIR))
        if name == 'fetch':
            s.add_argument('--pin-missing', action='store_true')
            s.add_argument('--date', default=None, help='date de récupération (AAAA-MM-JJ) inscrite au verrou')
            s.add_argument('--record-observation', default=None, metavar='OBSERVATEUR',
                           help='ajoute au verrou une observation concordante pour chaque fichier téléchargé et vérifié (statut inchangé)')
        elif name == 'prepare':
            s.add_argument('--out', required=True)
    a = ap.parse_args()
    if a.cmd == 'fetch':
        if (a.pin_missing or a.record_observation) and not a.date:
            ap.error('--pin-missing et --record-observation exigent --date')
        return cmd_fetch(a)
    if a.cmd == 'lint':
        return cmd_lint(a)
    return cmd_prepare(a)


if __name__ == '__main__':
    sys.exit(main())
