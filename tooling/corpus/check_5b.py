#!/usr/bin/env python3
"""Contrôles 5B sur une base chargée (lots documentaires réels) : fichiers, documents, territoires, liens, dates,
citations, provenance, statut de relecture, absence de règles et de données personnelles, non-modification des
données existantes (empreintes avant / après), cas pilote, RLS et audit.

Usage : check_5b.py --db BASE --build DOSSIER --lots L1 L2 ... --out FICHIER.jsonl
                    [--before F --after F] [--pilot tooling/corpus/pilot-combes.json] [--fetch-report F]
Chaque contrôle : PASS, FAIL, BLOCKED (impossible ici, jamais compté comme réussi) ou INFO.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).parent))
import corpus_lot  # noqa: E402

MONTHS = {m: i + 1 for i, m in enumerate(['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'])}


def sql(db: str, query: str):
    r = subprocess.run(['psql', '-X', '-At', '-v', 'ON_ERROR_STOP=1', '-d', db, '-c', query], capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stderr.strip())
    out = r.stdout.strip()
    if out == '':
        return None
    return json.loads(out) if out.startswith(('[', '{')) else out


def french_date_in(text: str) -> dt.date | None:
    m = re.search(r'du (\d{1,2})(?:er)? (' + '|'.join(MONTHS) + r') (\d{4})', text)
    return dt.date(int(m.group(3)), MONTHS[m.group(2)], int(m.group(1))) if m else None


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--db', required=True)
    ap.add_argument('--build', required=True)
    ap.add_argument('--lots', nargs='+', required=True)
    ap.add_argument('--out', required=True)
    ap.add_argument('--before')
    ap.add_argument('--after')
    ap.add_argument('--pilot')
    ap.add_argument('--fetch-report')
    ap.add_argument('--counts1', help='comptages après le premier chargement')
    ap.add_argument('--counts2', help='comptages après le second chargement (idempotence)')
    ap.add_argument('--lots-dir', default=str(corpus_lot.LOTS_DIR))
    a = ap.parse_args()
    res = json.loads((Path(a.build) / 'resolved.json').read_text(encoding='utf-8'))
    lots = corpus_lot.order_lots(a.lots, Path(a.lots_dir))
    checks: list[dict] = []

    def check(cid: str, title: str, expected, obtained, verdict: str | None = None):
        v = verdict or ('PASS' if expected == obtained else 'FAIL')
        checks.append({'id': cid, 'title': title, 'expected': expected, 'obtained': obtained, 'verdict': v})

    lot_by_name = {l['lot']: l for l in lots}
    docs_manifest = {(l['lot'], d['key']): d for l in lots for d in l.get('documents', [])}
    doc_ids = [d['id'] for l in res['lots'] for d in l['documents']]
    ids_sql = "ARRAY[" + ','.join(f"'{i}'" for i in doc_ids) + "]::uuid[]" if doc_ids else "ARRAY[]::uuid[]"
    db_docs = {r['id']: r for r in (sql(a.db, f"""SELECT coalesce(json_agg(json_build_object('id', d.id, 'code', d.document_code, 'type', d.document_type,
        'family', d.rule_family, 'status', d.status, 'review', d.review_status, 'sha', d.attachment_sha256, 'att_sha', at.sha256, 'att_bytes', at.size_bytes,
        'att_key', at.storage_key, 'att_sens', at.sensitivity, 'url', d.url, 'retrieved', d.retrieved_at, 'parent', d.parent_document_id,
        'pub', d.publication_date, 'appr', d.approval_date, 'from', d.in_force_from, 'to', d.in_force_to, 'legal', d.legal_status,
        'synthetic', d.is_synthetic, 'verif', d.source_verification, 'verif_note', d.source_verification_note, 'title', d.title, 'appr_ref', d.approval_act_ref, 'issuer', d.issuer, 'edition', d.edition_as_written,
        'terr', (SELECT coalesce(json_agg(t.kind || ':' || t.code ORDER BY t.kind, t.code), '[]') FROM corpus.document_territory x JOIN ref.territory t ON t.id = x.territory_id WHERE x.document_id = d.id),
        'links', (SELECT coalesce(json_agg(json_build_object('kind', l.link_kind, 'to', l.to_document_id) ORDER BY l.link_kind, l.to_document_id), '[]') FROM corpus.document_link l WHERE l.from_document_id = d.id)
      )), '[]') FROM corpus.source_document d LEFT JOIN core.attachment at ON at.id = d.attachment_id WHERE d.id = ANY({ids_sql})""") or [])}

    # B01 fichiers ----------------------------------------------------------------------------------------------
    for key, f in sorted(res['files'].items()):
        st = f['status']
        obs = f.get('observations') or []
        by = sorted({o.get('by') for o in obs})
        independent = [b for b in by if not str(b).endswith('first_fetch')]
        if not independent:
            check(f'B01:{key}', f"Fichier {f['file_name']} : empreinte fixée au premier téléchargement (aucune observation indépendante)", 'VERIFIED', st, 'INFO')
        else:
            check(f'B01:{key}', f"Fichier {f['file_name']} : taille et SHA-256 identiques à l'empreinte observée indépendamment ({', '.join(independent)})", 'VERIFIED', st)
        ref = f.get('reference_status')
        check(f'B01R:{key}', f"Empreinte de référence de {f['file_name']} : {'validée par ' + str(f.get('validated_by')) if ref == 'validated' else 'observée, NON validée humainement'}",
              'validated', ref, 'PASS' if ref == 'validated' and f.get('validated_by') else 'INFO')
    # B02–B06 documents --------------------------------------------------------------------------------------------
    for l in res['lots']:
        key_to_id = {d['key']: d['id'] for d in l['documents']}
        for d in l['documents']:
            m = docs_manifest[(l['lot'], d['key'])]
            r = db_docs.get(d['id'])
            check(f"B02:{d['code']}", f"Document {d['code']} chargé", True, r is not None)
            if r is None:
                continue
            if d['file']:
                fr = res['files'][d['file']]
                check(f"B03:{d['code']}", 'Pièce jointe : SHA-256 et taille = verrou ; empreinte recopiée sur le document ; clé de stockage du lot ; publique',
                      [fr['sha256'], fr['sha256'], fr['bytes'], f"corpus/{l['lot']}/{fr['file_name']}", 'public'],
                      [r['att_sha'], r['sha'], r['att_bytes'], r['att_key'], r['att_sens']])
            else:
                check(f"B03:{d['code']}", 'Document sans fichier : aucune pièce jointe, aucune empreinte, référence citée', [None, None, True],
                      [r['att_key'], r['sha'], bool(r['appr_ref'])])
                if m.get('source_verification') == 'official_notice':
                    check(f"B50:{d['code']}", 'Notice officielle sans fichier : URL de la notice = manifeste, aucun fichier ni SHA-256 inventé',
                          [m.get('notice_url'), None, None], [r['url'], r['att_key'], r['sha']])
            check(f"B04:{d['code']}", 'Territoires du document = manifeste (résolus dans le COG par le nom tel qu\'écrit)', sorted(d['territories']), r['terr'])
            exp_parent = key_to_id.get(m['parent']) if m.get('parent') else None
            check(f"B05:{d['code']}", 'Document principal (annexes)', exp_parent, r['parent'])
            exp_links = sorted([{'kind': x['kind'], 'to': key_to_id[x['to']]} for x in m.get('links', [])], key=lambda x: (x['kind'], x['to']))
            check(f"B06:{d['code']}", 'Liens (approbation, remplacement) = manifeste', exp_links, r['links'])
            syn = bool(lot_by_name[l['lot']].get('is_synthetic'))
            check(f"B07:{d['code']}", f"Statut : DRAFT / candidate (aucune relecture simulée) ; {'synthétique' if syn else 'réel'} comme déclaré par le lot", ['DRAFT', 'candidate', syn],
                  [r['status'], r['review'], r['synthetic']])
            notice = m.get('source_verification') == 'official_notice'
            prov = [bool(r['issuer']), bool(r['edition']), bool(r['url']) == bool(d['file'] or notice), bool(r['retrieved']) == bool(d['file'])]
            check(f"B08V:{d['code']}", 'Statut de vérification de la source = manifeste, qualifié et justifié (jamais « unknown » pour un document réel)',
                  [m.get('source_verification', 'unknown'), True], [r['verif'], bool(r['verif_note']) and (r['verif'] != 'unknown' or syn)])
            check(f"B08:{d['code']}", 'Provenance : émetteur, édition telle qu\'écrite, URL (fichier ou notice officielle), date de récupération pour tout fichier', [True] * 4, prov)
        # Cohérence des dates et de l'acte d'approbation (générique : lue dans les liens et le titre de l'acte).
        for d in l['documents']:
            r = db_docs.get(d['id'])
            if not r:
                continue
            for ln in r['links']:
                t = db_docs.get(ln['to'])
                if ln['kind'] == 'approved_by' and t:
                    title_date = french_date_in(t['title'])
                    act_date = t['appr'] or (title_date.isoformat() if title_date else None)
                    ok = [t['type'] == 'approval_act', act_date is not None and r['appr'] == act_date,
                          t['pub'] is None or r['appr'] is None or r['appr'] <= t['pub'],
                          t['pub'] is None or r['from'] is None or t['pub'] < r['from'],
                          r['from'] == t['from']]
                    check(f"B09:{r['code']}", f"Acte d'approbation {t['code']} : type approval_act ; date d'approbation = date de signature de l'acte (ou date de son titre) ; approbation ≤ publication < entrée en vigueur ; même entrée en vigueur",
                          [True] * 5, ok)
                if ln['kind'] == 'supersedes' and t:
                    ok = [t['legal'] in ('repealed', 'superseded'), t['to'] == r['from'], t['appr'] is None or r['appr'] is None or t['appr'] < r['appr']]
                    check(f"B10:{r['code']}>{t['code']}", 'Document remplacé : abrogé ou remplacé ; fin de vigueur = entrée en vigueur du remplaçant ; approbation antérieure',
                          [True] * 3, ok)
            ok = [r['to'] is None or r['from'] is None or r['from'] < r['to'], r['pub'] is None or r['appr'] is None or r['appr'] <= r['pub']]
            check(f"B11:{r['code']}", 'Dates internes cohérentes (début < fin ; approbation ≤ publication)', [True, True], ok)
        # Citations ----------------------------------------------------------------------------------------------
        for c in l['citations']:
            got = sql(a.db, f"""SELECT json_build_object('page', file_page_from, 'to', file_page_to, 'method', extraction_method, 'status', status, 'review', review_status,
                'doc', document_id, 'printed', printed_page_from, 'len', length(excerpt)) FROM corpus.citation WHERE id = '{c['id']}'""")
            check(f"B12:{c['key']}", f"Citation « {c['purpose']} » : page de fichier unique trouvée dans le fichier ({c['file_page']}), pdf_text, DRAFT / candidate",
                  {'page': c['file_page'], 'to': c['file_page'], 'method': 'pdf_text', 'status': 'DRAFT', 'review': 'candidate', 'doc': key_to_id[c['document']],
                   'printed': c.get('printed_page')},
                  {k: v for k, v in (got or {}).items() if k != 'len'})
    # Citations de notices officielles (sans fichier) --------------------------------------------------------------------
    for l in res['lots']:
        key_to_id = {d['key']: d['id'] for d in l['documents']}
        for c in l.get('notice_citations', []):
            got = sql(a.db, f"""SELECT json_build_object('page', c.file_page_from, 'printed', c.printed_page_from, 'excerpt', c.excerpt, 'locator', c.locator,
                'method', c.extraction_method, 'doc', c.document_id, 'doc_file', d.attachment_id, 'doc_sha', d.attachment_sha256, 'doc_verif', d.source_verification,
                'status', c.status, 'review', c.review_status)
                FROM corpus.citation c JOIN corpus.source_document d ON d.id = c.document_id WHERE c.id = '{c['id']}'""")
            check(f"B12N:{c['key']}", f"Citation de notice « {c['purpose']} » : localisateur seul sur la notice officielle, sans page, sans extrait, sans fichier ni empreinte",
                  {'page': None, 'printed': None, 'excerpt': None, 'locator': c['locator'], 'method': 'manual_transcription', 'doc': key_to_id[c['document']],
                   'doc_file': None, 'doc_sha': None, 'doc_verif': 'official_notice', 'status': 'DRAFT', 'review': 'candidate'}, got)
    # Toute citation sur fichier pointe vers une page citable de son document.
    bad_pages = []
    for l in res['lots']:
        for c in l['citations']:
            m = docs_manifest[(l['lot'], c['document'])]
            if m.get('citable_file_pages') is not None and c['file_page'] not in m['citable_file_pages']:
                bad_pages.append(c['key'])
    check('B12P', 'Citations sur fichier : uniquement sur les pages déclarées citables de leur document (ex. p. 1 seule de la copie CNPF)', [], bad_pages)
    # Documents en projet : jamais approuvés --------------------------------------------------------------------------
    drafts = sql(a.db, """SELECT coalesce(json_agg(document_code ORDER BY document_code), '[]') FROM corpus.source_document d WHERE d.legal_status = 'draft_text'
                           AND (d.approval_date IS NOT NULL OR EXISTS (SELECT 1 FROM corpus.document_link l WHERE l.from_document_id = d.id AND l.link_kind = 'approved_by'))""")
    check('B51', 'Documents en cours d\'approbation (draft_text) : aucune date d\'approbation, aucun lien approved_by', [], drafts)
    # Référentiels territoriaux ---------------------------------------------------------------------------------------
    for l in res['lots']:
        for kind, n in l.get('territories', {}).items():
            got = sql(a.db, f"SELECT count(*) FROM ref.territory WHERE kind = '{kind}' AND source_ref->>'lot' = '{l['lot']}'")
            check(f"B13:{l['lot']}:{kind}", f'Territoires {kind} chargés depuis le lot {l["lot"]} (avec URL et SHA-256 de la source)', str(n), got)
    bad_src = sql(a.db, "SELECT count(*) FROM ref.territory WHERE source_ref ? 'lot' AND NOT (source_ref ? 'sha256' AND source_ref ? 'url')")
    check('B14', 'Provenance des territoires réels : URL et SHA-256 du fichier source sur chaque ligne', '0', bad_src)
    orphan = sql(a.db, """SELECT count(*) FROM ref.territory t WHERE t.source_ref->>'kind' = 'insee_cog' AND t.kind IN ('department', 'commune')
                          AND NOT EXISTS (SELECT 1 FROM ref.territory_relation r WHERE r.subject_id = t.id AND r.relation = 'within')""")
    check('B15', 'COG : chaque département et chaque commune est inclus dans son parent (relation sourcée)', '0', orphan)
    ser_rel = sql(a.db, "SELECT count(*) FROM ref.territory_relation r JOIN ref.territory t ON t.id IN (r.subject_id, r.object_id) WHERE t.kind = 'sylvoecoregion'")
    check('B16', 'Relations SER ↔ communes : non établies (couche géographique officielle non obtenue) — BLOCKED', 'relations sourcées', f'{ser_rel} relation', 'BLOCKED')
    # Interdits ------------------------------------------------------------------------------------------------------
    # Les décisions du gestionnaire (famille manager_decision, migration 0017) sont enregistrées par la chaîne Combes avant
    # le chargement (décision DC3-01, lot 5D-C3c) : elles ne sont pas des transcriptions de règle et sont comptées à part (B17b).
    n_rules = sql(a.db, """SELECT (SELECT count(*) FROM corpus.rule WHERE rule_family <> 'manager_decision')
                                  + (SELECT count(*) FROM corpus.rule_version WHERE rule_family <> 'manager_decision')
                                  + (SELECT count(*) FROM corpus.rule_parameter) + (SELECT count(*) FROM corpus.variable)""")
    check('B17', 'Aucune règle, version, paramètre ni variable créés (pas de transcription de règle en 5B ; décisions du gestionnaire exclues, voir B17b)', '0', n_rules)
    md = sql(a.db, """SELECT coalesce(string_agg(r.code || ' v' || v.version || ' ' || v.status, ', ' ORDER BY r.code), '') FROM corpus.manager_decision d
                      JOIN corpus.rule_version v ON v.id = d.rule_version_id JOIN corpus.rule r ON r.id = v.rule_id""")
    check('B17b', 'Décisions du gestionnaire présentes (enregistrées par la chaîne Combes, pas par le chargement 5B)', 'information', md or 'aucune', 'INFO')
    real_active = sql(a.db, """SELECT (SELECT count(*) FROM corpus.source_document WHERE NOT is_synthetic AND (status <> 'DRAFT' OR review_status <> 'candidate'))
                               + (SELECT count(*) FROM corpus.citation c JOIN corpus.source_document d ON d.id = c.document_id WHERE NOT d.is_synthetic AND (c.status <> 'DRAFT' OR c.review_status <> 'candidate'))
                               + (SELECT count(*) FROM corpus.term)""")
    check('B18', 'Aucune donnée réelle au-delà de DRAFT / candidate ; aucun terme', '0', real_active)
    ev = sql(a.db, """SELECT count(*) FROM corpus.review_event e WHERE NOT (e.object_kind = 'rule_version' AND e.action = 'decide'
                      AND EXISTS (SELECT 1 FROM corpus.manager_decision d WHERE d.rule_version_id = e.object_id))""")
    check('B19', 'Aucun événement de relecture (aucune transcription, vérification ou validation déclarée par l\'outil ; décisions du gestionnaire exclues)', '0', ev)
    grants = sql(a.db, "SELECT coalesce(string_agg(DISTINCT capability, ',' ORDER BY capability), '') FROM corpus.reviewer_grant WHERE revoked_at IS NULL")
    check('B20', 'Habilitations : transcription seulement (aucun vérificateur ni validateur simulé)', 'transcriber', grants)
    pii = sql(a.db, r"""SELECT count(*) FROM (
        SELECT title || ' ' || issuer || ' ' || edition_as_written || ' ' || coalesce(approval_act_ref, '') || ' ' || coalesce(url, '') AS s FROM corpus.source_document
        UNION ALL SELECT coalesce(excerpt, '') FROM corpus.citation
        UNION ALL SELECT coalesce(caption, '') FROM core.attachment WHERE storage_key LIKE 'corpus/%') x
      WHERE s ~* '[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}' OR s ~ '(\+33|0)[1-9]([ .-]?[0-9]{2}){4}'""")
    check('B21', 'Aucune adresse électronique ni numéro de téléphone dans les métadonnées, extraits et légendes chargés', '0', pii)
    sens = sql(a.db, "SELECT count(*) FROM core.attachment WHERE storage_key LIKE 'corpus/%' AND sensitivity <> 'public'")
    check('B22', 'Pièces du corpus : documents officiels publics uniquement', '0', sens)
    # Non-modification ----------------------------------------------------------------------------------------------
    if a.before and a.after and Path(a.before).exists() and Path(a.after).exists():
        b, f = Path(a.before).read_text().splitlines(), Path(a.after).read_text().splitlines()
        check('B23', f'Données existantes inchangées (core, inv, ref hors territoires ; {len(b)} tables, empreintes avant / après)', b, f)
        combes = [x for x in b if x.startswith(('inv.', 'core.property', 'core.cadastral_parcel'))]
        present = any(x.split('|')[1] != '0' for x in combes)
        check('B24', 'Données Combes présentes (étapes 3, 4B, 4C) au moment du chargement : la non-modification porte sur elles', True, present, 'PASS' if present else 'BLOCKED')
    else:
        check('B23', 'Données existantes inchangées (empreintes avant / après)', 'empreintes', 'absentes', 'BLOCKED')
    if a.counts1 and a.counts2:
        check('B25', 'Idempotence : un second chargement du même lot ne crée aucune ligne', Path(a.counts1).read_text().split(), Path(a.counts2).read_text().split())
    if a.fetch_report and Path(a.fetch_report).exists():
        rep = [json.loads(x) for x in Path(a.fetch_report).read_text().splitlines() if x.strip()]
        for r in rep:
            v = {'VERIFIED': 'PASS', 'PINNED_FIRST_FETCH': 'INFO'}.get(r['status'], 'FAIL')
            check(f"B00:{r['key']}", f"Téléchargement depuis la source officielle ({r['status']})", 'VERIFIED', r['status'], v)
    # Cas pilote -----------------------------------------------------------------------------------------------------
    if a.pilot:
        p = json.loads(Path(a.pilot).read_text(encoding='utf-8'))
        communes = p.get('communes') or sql(a.db, f"""SELECT coalesce(json_agg(DISTINCT jsonb_build_object('insee', c.insee_code, 'declared', c.commune_name)), '[]')
                                 FROM core.cadastral_parcel c JOIN core.property pr ON pr.id = c.property_id WHERE pr.name = '{p['property_name']}' AND c.insee_code IS NOT NULL""")
        if not communes:
            check('B30', f"Cas pilote : communes de « {p['property_name']} » (données Combes absentes de cette base)", 'communes', 'aucune', 'BLOCKED')
        dates = (p.get('scenario') or {}).get('dates') or [p['check_date']]
        if p.get('historical_status'):
            h = p['historical_status']
            check('B35', f"Cas pilote : statut historique « {h['status']} » ; intention : {h.get('intention')} ; contrôles = scénario hypothétique « {(p.get('scenario') or {}).get('label')} », jamais un dépôt réel",
                  'scenario', 'scenario', 'INFO')
        for c in sorted(communes or [], key=lambda x: x['insee']):
            t = sql(a.db, f"""SELECT json_build_object('id', t.id, 'name', t.name) FROM ref.territory t WHERE t.kind = 'commune' AND t.code = '{c['insee']}'
                              AND t.validity @> '{dates[0]}'::date""")
            check(f"B30:{c['insee']}", f"Cas pilote : code INSEE {c['insee']} présent dans le COG ; libellé COG = libellé déclaré (« {c['declared']} »)",
                  [True, c['declared']], [t is not None, t and t['name']])
            if not t:
                continue
            for dte in dates:
                cand = sql(a.db, f"""SELECT coalesce(json_agg(document_code ORDER BY document_code), '[]') FROM corpus.candidate_documents('{t['id']}', '{dte}', 'regulatory', 'srgs')""")
                check(f"B31:{c['insee']}@{dte}", f"Cas pilote (scénario) : SRGS candidat au {dte} pour la commune {c['insee']} (document régional par inclusion commune → département → région)",
                      p['expected_srgs'], cand)
                comp = sql(a.db, f"""SELECT coalesce(json_object_agg(legal_status, n), '{{}}') FROM (SELECT legal_status, count(*) n FROM corpus.candidate_documents('{t['id']}', '{dte}', 'regulatory', NULL)
                                         WHERE document_type IN ('annex', 'glossary', 'approval_act') GROUP BY legal_status) x""")
                check(f"B32:{c['insee']}@{dte}", "Cas pilote (scénario) : annexes, glossaire et actes d'approbation candidats sur le même territoire, par statut juridique (annexe en cours d'approbation distinguée)",
                      p['expected_companions'], comp)
        ser = p.get('ser_claim')
        if ser:
            got = sql(a.db, f"SELECT count(*) FROM ref.territory WHERE kind = 'sylvoecoregion' AND code = '{ser['code']}'")
            check('B33', f"Cas pilote : SER {ser['code']} déclarée par le PSG ({ser['where']}) présente dans le référentiel IGN chargé", '1', got)
            check('B34', f"Cas pilote : appartenance des communes à la SER {ser['code']} — non vérifiable sans couche SER officielle", 'vérifiée', 'non vérifiée', 'BLOCKED')
    # RLS et audit ---------------------------------------------------------------------------------------------------
    rls = sql(a.db, """BEGIN;
        INSERT INTO core.organization (id, name) VALUES ('5b5b5b5b-0000-4000-8000-000000000001', 'Sonde RLS 5B');
        INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject) VALUES ('5b5b5b5b-0000-4000-8000-000000000002', 'sonde@5b.invalid', 'Sonde', 'urn:foret:probe', 'probe|5b');
        INSERT INTO core.membership (organization_id, user_id, role) VALUES ('5b5b5b5b-0000-4000-8000-000000000001', '5b5b5b5b-0000-4000-8000-000000000002', 'manager');
        SET LOCAL ROLE foret_app;
        SELECT app.set_context_for_subject('urn:foret:probe', 'probe|5b', '5b5b5b5b-0000-4000-8000-000000000001');
        SELECT (SELECT count(*) FROM corpus.source_document) + (SELECT count(*) FROM corpus.citation) + (SELECT count(*) FROM corpus.document_link)
               + (SELECT count(*) FROM core.attachment);
        ROLLBACK;""")
    rls_n = [x for x in str(rls).splitlines() if x.strip().isdigit()]
    check('B40', 'RLS : une autre organisation ne voit aucun document, citation, lien ni pièce du lot', '0', rls_n[-1] if rls_n else str(rls))
    aud = sql(a.db, """SELECT count(*) FROM corpus.source_document d WHERE NOT d.is_synthetic AND NOT EXISTS
                       (SELECT 1 FROM audit.audit_event e WHERE e.table_schema = 'corpus' AND e.table_name = 'source_document' AND e.operation = 'INSERT' AND e.row_id = d.id::text)""")
    check('B41', 'Audit : insertion journalisée pour chaque document réel', '0', aud)

    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    with open(a.out, 'w', encoding='utf-8') as fh:
        for c in checks:
            fh.write(json.dumps(c, ensure_ascii=False, default=str) + '\n')
    counted = [c for c in checks if c['verdict'] in ('PASS', 'FAIL')]
    fails = [c for c in checks if c['verdict'] == 'FAIL']
    blocked = [c for c in checks if c['verdict'] == 'BLOCKED']
    for c in checks:
        print(f"{c['id']} {c['verdict']} {c['title']}" + ('' if c['verdict'] != 'FAIL' else f" — attendu {c['expected']!r}, obtenu {c['obtained']!r}"))
    print(f"\nContrôles 5B : {len(counted) - len(fails)}/{len(counted)} PASS ; BLOCKED {len(blocked)} ; INFO {sum(c['verdict'] == 'INFO' for c in checks)}")
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
