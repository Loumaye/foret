#!/usr/bin/env python3
"""Étape 5D-A1 : contrôles du chargement documentaire des lots CNPF (Douglas, chênes blancs) dans une base 5C.

Contrôles (A01–A12) : documents techniques chargés tels que déclarés (famille, statuts, provenance — copies fournies par
l'utilisateur : sans URL ni date de récupération ; copies de la base IGN (fr-ign-stations-*) : URL du manifeste, date de la
dernière observation du verrou, vérification « official_copy » — empreinte), citations de métadonnées sur leur page déclarée, aucune règle ni territoire, chargement
idempotent, aucune ligne Combes ni référentiel modifié, lignes T1–T2c inchangées, empreintes figées intactes.
Usage : check_5da.py --db <base> --resolved <build-5da>/resolved.json --counts-before … --counts-after1 … --counts-after2 …
        --checksum-before … --checksum-after … --snapshot-before … --snapshot-after … --frozen <frozen-5c.txt> --inventory <check.jsonl>
Code de sortie : 0 si tout est PASS, 1 sinon.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corpus_lot as cl  # noqa: E402


def sql(db: str, query: str):
    r = subprocess.run(['psql', '-X', '-At', '-v', 'ON_ERROR_STOP=1', '-d', db, '-c', query], capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stderr.strip())
    out = r.stdout.strip()
    return json.loads(out) if out else None


def lines(p: str) -> list[str]:
    return [x for x in Path(p).read_text(encoding='utf-8').splitlines() if x.strip()]


def counts(p: str) -> dict:
    return dict(x.split('=', 1) for x in lines(p))


def main() -> int:
    ap = argparse.ArgumentParser()
    for k in ('db', 'resolved', 'counts_before', 'counts_after1', 'counts_after2', 'checksum_before', 'checksum_after',
              'snapshot_before', 'snapshot_after', 'frozen', 'inventory', 'out'):
        ap.add_argument('--' + k.replace('_', '-'), required=True)
    a = ap.parse_args()
    rows = []

    def check(cid: str, title: str, expected, obtained, verdict=None):
        rows.append({'id': cid, 'title': title, 'expected': expected, 'obtained': obtained, 'verdict': verdict or ('PASS' if expected == obtained else 'FAIL')})

    res = json.loads(Path(a.resolved).read_text(encoding='utf-8'))
    lock = cl.read_lock(cl.LOCK)['files']
    docs = [d for l_ in res['lots'] for d in l_['documents']]
    cits = [c for l_ in res['lots'] for c in l_['citations']]
    ids = "ARRAY[" + ','.join(f"'{d['id']}'" for d in docs) + "]::uuid[]"
    cids = "ARRAY[" + ','.join(f"'{c['id']}'" for c in cits) + "]::uuid[]"

    got = sql(a.db, f"""SELECT coalesce(json_agg(json_build_object('code', d.document_code, 'family', d.rule_family, 'type', d.document_type,
        'legal', d.legal_status, 'verif', d.source_verification, 'url', d.url, 'retrieved', d.retrieved_at, 'sha', d.attachment_sha256,
        'note', d.source_verification_note IS NOT NULL, 'synthetic', d.is_synthetic, 'page', d.requires_file_page,
        'status', d.status, 'review', d.review_status) ORDER BY d.document_code), '[]')
        FROM corpus.source_document d WHERE d.id = ANY({ids})""")
    # Ordre comparé en Python : l'ORDER BY de la base suit sa collation (« CHENE-ROUGE » / « CHENES-BLANCS »), pas sorted().
    got = sorted(got or [], key=lambda x: x['code'])
    # Famille et type attendus fixés par le préfixe du lot, jamais lus dans le manifeste : fr-cnpf-* = guides CNPF (5D-A),
    # fr-stations-* = guides de stations et de choix des essences (5D-C3a). Tout autre lot est refusé.
    # fr-ign-stations-* = mêmes guides, copies téléchargées depuis la base IGN (5D-C3a, lot IGN).
    # 5D-N1 (2026-12-11) : fr-cnpf-pub-* = publications CNPF fournies qui ne sont pas des guides sylvicoles (type publication) ;
    # fr-web-* = documents téléchargés par l'assistant (URL du manifeste, date du verrou) : sur le site de leur émetteur,
    # vérification « verified_official_source » (fr-web-cnpf-* guides CNPF, fr-web-cnpf-pub-* publications CNPF,
    # fr-web-cnpf-essences-* fiches essences CNPF, fr-web-other-* publications d'autres émetteurs) ; sur le site d'un
    # organisme public qui n'est pas l'émetteur, ou dont l'émetteur exact n'est pas établi, « official_copy »
    # (fr-web-cnpf-copy-*, fr-web-other-copy-*). Le plus long préfixe l'emporte.
    KIND = {'fr-cnpf-': ('cnpf_technical', 'guide_sylvicole'), 'fr-stations-': ('other_technical', 'catalogue_stations'),
            'fr-ign-stations-': ('other_technical', 'catalogue_stations'), 'fr-cnpf-pub-': ('cnpf_technical', 'publication'),
            'fr-web-cnpf-': ('cnpf_technical', 'guide_sylvicole'), 'fr-web-cnpf-pub-': ('cnpf_technical', 'publication'),
            'fr-web-other-': ('other_technical', 'publication'), 'fr-web-cnpf-essences-': ('cnpf_technical', 'fiche_essence'),
            'fr-web-cnpf-copy-': ('cnpf_technical', 'publication'), 'fr-web-other-copy-': ('other_technical', 'publication')}
    def kind(lot: str) -> tuple:
        best = max((k for k in KIND if lot.startswith(k)), key=len, default=None)
        return KIND[best] if best else ('?', '?')
    def provenance(lot: str, file_key: str) -> tuple:
        # Copies fournies : ni URL, ni date, vérification « unknown ». Copies IGN : URL lue dans le manifeste du lot (jamais dans
        # resolved.json), date = dernière observation datée du verrou, vérification « official_copy » (copie diffusée par un
        # organisme public qui n'est pas l'émetteur). Téléchargements fr-web-* : même URL et même date ; « official_copy » pour
        # fr-web-*-copy-*, « verified_official_source » sinon (site de l'émetteur).
        if not lot.startswith(('fr-ign-stations-', 'fr-web-')):
            return 'unknown', None, None
        f = next(x for x in cl.load_lot(lot, cl.LOTS_DIR)['files'] if x['key'] == file_key)
        at = max((o['at'] for o in lock[file_key].get('observations', []) if o.get('at')), default=None)
        copy = lot.startswith(('fr-ign-stations-', 'fr-web-cnpf-copy-', 'fr-web-other-copy-'))
        return ('official_copy' if copy else 'verified_official_source'), f.get('url'), at
    exp = sorted(({'code': d['code'], 'family': kind(l_['lot'])[0], 'type': kind(l_['lot'])[1], 'legal': 'unknown',
                   'verif': provenance(l_['lot'], d['file'])[0], 'url': provenance(l_['lot'], d['file'])[1],
                   'retrieved': provenance(l_['lot'], d['file'])[2], 'sha': lock[d['file']]['sha256'], 'note': True, 'synthetic': False, 'page': True,
                   'status': 'DRAFT', 'review': 'candidate'} for l_ in res['lots'] for d in l_['documents']), key=lambda x: x['code'])
    check('A01', f'{len(docs)} documents techniques chargés : cnpf_technical / guide_sylvicole (fr-cnpf-*, fr-web-cnpf-*), cnpf_technical / '
                 'publication (fr-cnpf-pub-*, fr-web-cnpf-pub-*, fr-web-cnpf-copy-*), cnpf_technical / fiche_essence (fr-web-cnpf-essences-*), '
                 'other_technical / catalogue_stations (fr-stations-*, fr-ign-stations-*) ou other_technical / publication (fr-web-other-*), statut juridique « unknown », note de vérification obligatoire ; copies fournies : '
                 'vérification « unknown », aucune URL ni date de récupération ; copies IGN : « official_copy », URL du manifeste, date du verrou ; '
                 'téléchargements (fr-web-*) : « verified_official_source » chez l\'émetteur, « official_copy » pour fr-web-*-copy-*, '
                 'URL du manifeste, date du verrou ; '
                 'empreinte = verrou, DRAFT / candidate', exp, got)
    got = sql(a.db, f"""SELECT coalesce(json_agg(json_build_object('id', c.id, 'page', c.file_page_from, 'excerpt', c.excerpt, 'method', c.extraction_method)
        ORDER BY c.id), '[]') FROM corpus.citation c WHERE c.id = ANY({cids})""")
    exp = sorted(({'id': c['id'], 'page': c['file_page'], 'excerpt': next(x['expect_text'] for l_ in res['lots'] for x in
                   cl.load_lot(l_['lot'], cl.LOTS_DIR)['citations'] if x['key'] == c['key']), 'method': 'pdf_text'} for c in cits), key=lambda x: x['id'])
    check('A02', f'{len(cits)} citations de métadonnées sur leur page déclarée (en-têtes et pieds de page répétés), extrait exact', exp, got)
    got = sql(a.db, f"""SELECT json_build_object(
        'rule_citation', (SELECT count(*) FROM corpus.rule_citation rc JOIN corpus.citation c ON c.id = rc.citation_id WHERE c.document_id = ANY({ids})),
        'document_territory', (SELECT count(*) FROM corpus.document_territory WHERE document_id = ANY({ids})),
        'document_link', (SELECT count(*) FROM corpus.document_link WHERE from_document_id = ANY({ids}) OR to_document_id = ANY({ids})),
        'regulatory_with_user_file', (SELECT count(*) FROM corpus.source_document WHERE id = ANY({ids}) AND rule_family = 'regulatory'))""")
    check('A03', 'Aucune règle, aucun territoire, aucun lien documentaire, jamais réglementaire',
          {'rule_citation': 0, 'document_territory': 0, 'document_link': 0, 'regulatory_with_user_file': 0}, got)
    cb, c1, c2 = counts(a.counts_before), counts(a.counts_after1), counts(a.counts_after2)
    delta = {k: int(c1[k]) - int(cb[k]) for k in cb if int(c1[k]) != int(cb[k])}
    check('A04', 'Premier chargement : seuls documents, pièces jointes et citations ajoutés',
          {'core.attachment': len(docs), 'corpus.source_document': len(docs), 'corpus.citation': len(cits)}, delta)
    check('A05', 'Second chargement idempotent (comptages identiques)', c1, c2)
    check('A06', 'Aucune donnée Combes ni référentiel modifié (core, inv, ref hors pièces du corpus)', lines(a.checksum_before), lines(a.checksum_after))
    check('A07', 'Lignes T1, T2a, T2b, T2c inchangées (empreinte de toutes les colonnes)', lines(a.snapshot_before), lines(a.snapshot_after))
    fz = lines(a.frozen)
    check('A08', 'Empreintes figées T1, T2a, T2b, T2c intactes après le chargement 5D-A', 'Empreintes figées : 12/12 PASS', fz[-1] if fz else None)
    inv = [json.loads(x) for x in lines(a.inventory)]
    check('A09', 'Inventaires 5D-A2 et des guides CNPF (5D-A2 bis et suivants) : tous les contrôles PASS', True, bool(inv) and all(r.get('verdict') == 'PASS' for r in inv if 'verdict' in r))
    # Les décisions du gestionnaire (famille manager_decision, migration 0017) sont enregistrées ACTIVE par la chaîne Combes
    # (décision DC3-01 de l'utilisateur, lot 5D-C3c) : ce ne sont pas des règles transcrites ; exclues de A10, listées en A10b
    # (même traitement que B17/B17b en 5B et C03/C03b en 5C).
    got = sql(a.db, """SELECT count(*) FROM corpus.rule_version v JOIN corpus.rule r ON r.id = v.rule_id
                       WHERE r.rule_family <> 'manager_decision' AND (r.rule_family <> 'regulatory' OR v.status <> 'DRAFT')""")
    check('A10', 'Aucune règle technique créée ; aucune règle hors DRAFT (décisions du gestionnaire exclues, voir A10b)', 0, got)
    md = sql(a.db, """SELECT coalesce(json_agg(r.code || ' v' || v.version || ' ' || v.status ORDER BY r.code), '[]') FROM corpus.manager_decision d
                      JOIN corpus.rule_version v ON v.id = d.rule_version_id JOIN corpus.rule r ON r.id = v.rule_id""")
    check('A10b', 'Décisions du gestionnaire présentes (enregistrées par la chaîne Combes, pas par le chargement 5D-A)', 'information', ', '.join(md or []) or 'aucune', 'INFO')
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    with open(a.out, 'w', encoding='utf-8') as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False, default=str) + '\n')
    for r in rows:
        print(f"{r['id']} {r['verdict']} {r['title']}")
    gated = [r for r in rows if r['verdict'] != 'INFO']
    n = sum(r['verdict'] == 'PASS' for r in gated)
    info = len(rows) - len(gated)
    print(f'Contrôles 5D-A1 : {n}/{len(gated)} PASS' + (f' ; INFO {info}' if info else ''))
    return 0 if n == len(gated) else 1


if __name__ == '__main__':
    sys.exit(main())
