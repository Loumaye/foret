#!/usr/bin/env python3
"""Contrôles 5C sur une base chargée, pour UN lot (T1, T2a…) après 5B et les lots antérieurs : règles DRAFT / candidate, citations, paramètres,
variables, territoire, période, effets (M1), exceptions (M4), notes d'ambiguïté, empreintes SQL = TypeScript,
idempotence, données Combes et 5B inchangées, RLS, audit, immuabilité et circuit, absence d'objet réel ACTIVE,
cas sémantiques synthétiques, vocabulaire des effets identique en base et en TypeScript.

Lot T2c (« parameter_policy ») : C45–C52 — paramètres catégoriels cités seulement, effets décidés (avis / exclusion /
attention_conseil), attention_conseil réservé aux 7 déclencheurs de revue et seul porteur de la sémantique REVIEW_REQUIRED, R0121 / R0131 sans relation, aucune constante ni
is_true, aucune migration après 0019 touchant le périmètre figé 5C, R0101 à six citations d'énoncé.

Lot postérieur (--prior) : contrôles supplémentaires C39–C44 — empreintes T1 figées, SQL T1 régénéré identique, lignes T1
inchangées par le nouveau lot, objets T1 réutilisés (jamais réémis), aucun identifiant partagé, preuves visuelles intactes.

Chaque contrôle : PASS, FAIL, BLOCKED (jamais compté comme réussi) ou INFO.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corpus_lot as cl  # noqa: E402
import rules_5c  # noqa: E402

ISS, SUBJ = 'urn:foret:local-dev', 'local|pilot-manager'


def sql(db: str, query: str):
    r = subprocess.run(['psql', '-X', '-At', '-v', 'ON_ERROR_STOP=1', '-d', db, '-c', query], capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stderr.strip())
    out = r.stdout.strip()
    return None if out == '' else (json.loads(out) if out.startswith(('[', '{')) else out)


def sqlstate(db: str, org: str, stmt: str, ctx: bool = True) -> str:
    """Exécute stmt sous foret_app (contexte du compte pilote si ctx), dans une transaction annulée ; renvoie le SQLSTATE."""
    body = stmt.replace('$$', '$x$')
    script = ("BEGIN; SET LOCAL ROLE foret_app;\n"
              + (f"SELECT app.set_context_for_subject('{ISS}', '{SUBJ}', '{org}');\n" if ctx else '')
              + f"DO $$ BEGIN {body}; RAISE NOTICE 'RESULT NO_ERROR'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'RESULT %', SQLSTATE; END $$;\nROLLBACK;")
    r = subprocess.run(['psql', '-X', '-q', '-d', db], input=script, capture_output=True, text=True)
    m = re.findall(r'RESULT (\S+)', r.stderr)
    return m[-1] if m else 'NO_RESULT ' + r.stderr.strip()[:200]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--db', required=True)
    ap.add_argument('--build', required=True)
    ap.add_argument('--manifest', required=True)
    ap.add_argument('--org', required=True)
    ap.add_argument('--hash', required=True, help='sortie de tooling/corpus/ts/hash_5c.ts')
    ap.add_argument('--semantic', required=True, help='sortie de tooling/corpus/ts/semantic_5c.ts')
    ap.add_argument('--before', required=True)
    ap.add_argument('--after', required=True)
    ap.add_argument('--counts5b', required=True, help='comptages après le chargement 5B, avant T1')
    ap.add_argument('--counts1', required=True)
    ap.add_argument('--counts2', required=True)
    ap.add_argument('--combes', choices=['present', 'absent'], required=True)
    ap.add_argument('--out', required=True)
    ap.add_argument('--counts-before', help='comptages avant le chargement de CE lot (défaut : --counts5b)')
    ap.add_argument('--prior', action='append', default=[], help='manifeste d\'un lot antérieur (répétable)')
    ap.add_argument('--frozen', action='append', default=[], help='empreintes figées d\'un lot antérieur (<lot>.<lot>.hashes.json, répétable)')
    ap.add_argument('--snapshot-before', help='empreintes des lignes des lots antérieurs avant le chargement de ce lot')
    ap.add_argument('--snapshot-after', help='empreintes des lignes des lots antérieurs après le chargement de ce lot')
    a = ap.parse_args()
    man = json.loads(Path(a.manifest).read_text(encoding='utf-8'))
    B = man['batch']
    pfx = B.lower()
    res = json.loads((Path(a.build) / f'{pfx}-resolved.json').read_text(encoding='utf-8'))
    ext_cit_ids = {k: x['id'] for k, x in res.get('external', {}).get('citations', {}).items()}
    cit_ids = {**{k: x['id'] for k, x in res['citations'].items()}, **ext_cit_ids}
    lot = cl.load_lot(man['lot'], cl.LOTS_DIR)
    docs = {d['key']: d for d in lot['documents']}
    checks: list[dict] = []

    def check(cid, title, expected, obtained, verdict=None):
        checks.append({'id': cid, 'title': title, 'expected': expected, 'obtained': obtained,
                       'verdict': verdict or ('PASS' if expected == obtained else 'FAIL')})

    vids = {code: r['version_id'] for code, r in res['rules'].items()}
    arr = lambda xs: "ARRAY[" + ','.join(f"'{x}'" for x in xs) + "]::uuid[]"
    V = arr(vids.values())
    q_rules = """SELECT coalesce(json_agg(json_build_object('code', r.code, 'id', v.id, 'family', v.rule_family, 'rfamily', r.rule_family,
        'force', v.normative_force, 'kind', v.rule_kind, 'status', v.status, 'review', v.review_status, 'checked', v.checked_by, 'validated', v.validated_by,
        'tb', u.auth_subject, 'from', v.effective_from, 'to', v.effective_to, 'effect', v.breach_effect, 'note', v.interpretation_note, 'statement', v.statement_as_written,
        'numeric', jsonb_path_exists(v.condition, 'strict $.** ? (@.type() == "number")'), 'condition', v.condition,
        'species', v.species_scope_mode, 'stage', v.stage_scope_mode, 'station', v.station_scope_mode,
        'terr', (SELECT coalesce(json_agg(t.clause_no || '|' || x.kind || ':' || x.code ORDER BY t.clause_no), '[]') FROM corpus.rule_territory t JOIN ref.territory x ON x.id = t.territory_id WHERE t.rule_version_id = v.id),
        'params', (SELECT coalesce(json_agg(json_build_object('name', p.name, 'type', p.value_type, 'unit', p.unit, 'min', corpus.normalize_decimal(p.value_min), 'max', corpus.normalize_decimal(p.value_max),
                   'mini', p.min_inclusive, 'maxi', p.max_inclusive, 'cats', p.category_values, 'written', p.value_as_written, 'cit', p.citation_id) ORDER BY p.name), '[]') FROM corpus.rule_parameter p WHERE p.rule_version_id = v.id),
        'cits', (SELECT coalesce(json_agg(c.role || '|' || c.citation_id ORDER BY c.role, c.citation_id), '[]') FROM corpus.rule_citation c WHERE c.rule_version_id = v.id),
        'groups', (SELECT count(*) FROM corpus.rule_species_group g WHERE g.rule_version_id = v.id) + (SELECT count(*) FROM corpus.rule_species s WHERE s.rule_version_id = v.id)
                  + (SELECT count(*) FROM corpus.rule_stage s WHERE s.rule_version_id = v.id),
        'sqlhash', corpus.content_hash(corpus.content_rule_version(v.id)), 'spec', corpus.content_rule_version(v.id) ->> 'spec')), '[]')
        FROM corpus.rule_version v JOIN corpus.rule r ON r.id = v.rule_id LEFT JOIN core.app_user u ON u.id = v.transcribed_by WHERE v.id = ANY(__V__)"""
    db = {r['code']: r for r in (sql(a.db, q_rules.replace('__V__', V)) or [])}

    # C01 règles et circuit --------------------------------------------------------------------------------------
    check('C01', f"Règles {B} chargées : {len(res['rules'])} versions, codes = manifeste", sorted(res['rules']), sorted(db))
    bad = [c for c, r in db.items() if not (r['family'] == r['rfamily'] == 'regulatory' and r['status'] == 'DRAFT' and r['review'] == 'candidate'
                                             and r['checked'] is None and r['validated'] is None and r['tb'] == SUBJ)]
    check('C02', 'Toutes regulatory, DRAFT / candidate, transcrites par le seul compte pilote, ni vérifiées ni validées', [], bad)
    # Les décisions du gestionnaire (famille manager_decision, migration 0017) sont enregistrées ACTIVE par la chaîne Combes
    # (décision DC3-01 de l'utilisateur, lot 5D-C3c) : ce ne sont pas des règles transcrites ; exclues de C03 et listées en C03b
    # (même traitement que B17/B17b en 5B, lot PSG-G8e).
    n_active = sql(a.db, """SELECT (SELECT count(*) FROM corpus.rule_version WHERE status = 'ACTIVE' AND coalesce(is_synthetic, false) = false
                                         AND rule_family <> 'manager_decision')
        + (SELECT count(*) FROM corpus.variable WHERE status = 'ACTIVE') + (SELECT count(*) FROM corpus.citation c JOIN corpus.source_document d ON d.id = c.document_id WHERE c.status = 'ACTIVE' AND NOT d.is_synthetic)
        + (SELECT count(*) FROM corpus.source_document WHERE status = 'ACTIVE' AND NOT is_synthetic)""")
    check('C03', 'Aucun objet réel ACTIVE dans la base (règles, variables, citations, documents ; décisions du gestionnaire exclues, voir C03b)', '0', n_active)
    md = sql(a.db, """SELECT coalesce(string_agg(r.code || ' v' || v.version || ' ' || v.status, ', ' ORDER BY r.code), '') FROM corpus.manager_decision d
                      JOIN corpus.rule_version v ON v.id = d.rule_version_id JOIN corpus.rule r ON r.id = v.rule_id""")
    check('C03b', 'Décisions du gestionnaire présentes (enregistrées par la chaîne Combes, pas par le chargement 5C)', 'information', md or 'aucune', 'INFO')
    ev = sql(a.db, f"SELECT count(*) FROM corpus.review_event WHERE object_id = ANY({V}) OR object_id IN (SELECT id FROM corpus.variable WHERE code IN ({','.join(cl.q(c) for c in res['variables'])}))")
    check('C04', f'Aucun événement de relecture sur les objets {B} (aucune vérification ni validation simulée)', '0', ev)
    # C05 citations ----------------------------------------------------------------------------------------------
    cits = {c['key']: c for c in man['citations']}
    dbc = {r['id']: r for r in (sql(a.db, f"""SELECT coalesce(json_agg(json_build_object('id', id, 'doc', document_id, 'p', file_page_from, 'p2', file_page_to, 'pp', printed_page_from,
        'ex', excerpt, 'st', status)), '[]') FROM corpus.citation WHERE id = ANY({arr(x['id'] for x in res['citations'].values())})""") or [])}
    bad = []
    for k, x in res['citations'].items():
        r, c = dbc.get(x['id']), cits[k]
        if r is None or r['p'] != c['file_page'] or r['p2'] != c['file_page'] or r['pp'] != c.get('printed_page') or r['ex'] != c['expect_text'] \
                or r['doc'] != cl.did(man['lot'], 'document', c['document']) or r['st'] != 'DRAFT':
            bad.append(k)
    check('C05', f'{len(cits)} citations : page unique du fichier, page imprimée, extrait exact, document SRGS, DRAFT', [], bad)
    # C06 paramètres ---------------------------------------------------------------------------------------------
    bad = []
    nparam = 0
    for r in man['rules']:
        got = {p['name']: p for p in db.get(r['id'], {}).get('params', [])}
        for p in r['parameters']:
            nparam += 1
            g = got.get(p['name'])
            norm = lambda v: None if v is None else (str(int(v)) if float(v) == int(v) else str(v))
            if g is None or g['type'] != p['value_type'] or g['unit'] != p['unit'] or g['min'] != norm(p['min']) or g['max'] != norm(p['max']) \
                    or g['mini'] != p['min_inclusive'] or g['maxi'] != p['max_inclusive'] or (g['cats'] or None) != (p.get('category_values') or None) \
                    or g['written'] != p['value_as_written'] or g['cit'] != cit_ids.get(p['citation']):
                bad.append(f"{r['id']}:{p['name']}")
        if set(got) != {p['name'] for p in r['parameters']}:
            bad.append(f"{r['id']}: paramètres en trop ou manquants")
    check('C06', f'{nparam} paramètres : type, unité, bornes, inclusivité, catégories, valeur telle qu\'écrite, citation', [], bad)
    check('C07', 'Aucune valeur numérique dans les conditions (contrainte SQL et contrôle de la base)', [], [c for c, r in db.items() if r['numeric']])
    check('C08', 'Conditions en base = manifeste', [], [r['id'] for r in man['rules'] if db.get(r['id'], {}).get('condition') != r['condition']])
    # C09 variables ----------------------------------------------------------------------------------------------
    dbv = {r['code']: r for r in (sql(a.db, f"""SELECT coalesce(json_agg(json_build_object('code', code, 'origin', origin, 'status', status, 'type', value_type, 'unit', canonical_unit, 'metric', metric_code)), '[]')
        FROM corpus.variable WHERE code IN ({','.join(cl.q(c) for c in res['variables'])})""") or [])}
    bad = [v['code'] for v in man['variables'] if (g := dbv.get(v['code'])) is None or g['origin'] != v['origin'] or g['status'] != 'DRAFT'
           or g['type'] != v['value_type'] or g['unit'] != v['canonical_unit'] or g['metric'] is not None]
    check('C09', f"{len(man['variables'])} variables manuelles DRAFT (aucune valeur par défaut, aucune métrique) ", [], bad)
    bad = [r['id'] for r in man['rules'] if r['evaluation'] == 'auto' and any(dbv.get(v, {}).get('origin') == 'manual_input' for v in res['rules'][r['id']]['variables'])]
    check('C10', 'Aucune règle « auto » ne lit une variable manuelle', [], bad)
    # C11 territoire et période -----------------------------------------------------------------------------------
    check('C11', f"Territoire : une clause, {res['territory']} (territoire du document), pour chaque règle", [], [c for c, r in db.items() if r['terr'] != [f"1|{res['territory']}"]])
    bad = [c for c, r in db.items() if r['from'] != res['rules'][c]['effective_from'] or r['to'] is not None]
    check('C12', 'Période : effective_from = entrée en vigueur du document source, sans fin', [], bad)
    check('C13', 'Aucune essence, aucun groupe, aucun stade (groupes BLOCKED non utilisés)', [], [c for c, r in db.items() if r['groups'] or r['species'] != 'all' or r['stage'] != 'all' or r['station'] != 'not_restricted'])
    # C14 effets (M1) --------------------------------------------------------------------------------------------
    bad = []
    for r in man['rules']:
        g = db.get(r['id'], {})
        roles = {x.split('|')[0] for x in g.get('cits', [])}
        if g.get('effect') != r['breach_effect'] or (r['breach_effect'] is not None) != ('effect' in roles) or 'statement' not in roles:
            bad.append(r['id'])
    check('C14', 'Effet = manifeste ; effet renseigné ⇔ citation « effect » ; effet absent laissé NULL (jamais non_conformite par défaut)', [], bad)
    check('C15', 'Effets utilisés (vocabulaire contrôlé)', sorted({r['breach_effect'] for r in man['rules'] if r['breach_effect']}),
          sorted({r['effect'] for r in db.values() if r['effect']}))
    cons = sql(a.db, "SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conname = 'rule_version_breach_effect' AND conrelid = 'corpus.rule_version'::regclass")
    check('C16', 'Vocabulaire des effets identique en base (contrainte 0019) et en TypeScript (BREACH_EFFECTS)', sorted(rules_5c.breach_effects()),
          sorted(re.findall(r"'([a-z_]+)'::text", cons or '')))
    # C17 exceptions (M4) ----------------------------------------------------------------------------------------
    exc = [x for x in res['relations'] if x['kind'] == 'exception_of']
    docr = [x for x in res['relations'] if x['kind'] != 'exception_of']
    q_rel = """SELECT coalesce(json_agg(rf.code || '>' || rt.code || '|' || (coalesce(length(btrim(x.note)), 0) > 0) ORDER BY rf.code, rt.code), '[]')
        FROM corpus.rule_relation x JOIN corpus.rule_version f ON f.id = x.from_version_id JOIN corpus.rule rf ON rf.id = f.rule_id
        JOIN corpus.rule_version t ON t.id = x.to_version_id JOIN corpus.rule rt ON rt.id = t.rule_id WHERE x.relation = '__K__' AND x.from_version_id = ANY(__V__)""".replace('__V__', V)
    check('C17', f"Relations exception_of issues du lot {B} = manifeste ({len(exc)}" + (" : seule R0117 lève R0116" if B == 'T1' else '') + "), note présente",
          sorted(f"{x['from']}>{x['to']}|true" for x in exc), sql(a.db, q_rel.replace('__K__', 'exception_of')))
    # C37 relations documentaires (non exécutables) -----------------------------------------------------------------
    got = sql(a.db, q_rel.replace('__K__', 'refines').replace("(coalesce(length(btrim(x.note)), 0) > 0)", "(x.note LIKE '%ne neutralise pas automatiquement la limite%')"))
    check('C37', f"Relations documentaires refines issues du lot {B} = manifeste ({len(docr)}), note « ne neutralise pas automatiquement la limite »",
          sorted(f"{x['from']}>{x['to']}|true" for x in docr), got)
    # C38 divergences inventaire → transcription tracées ------------------------------------------------------------
    inv = {r['id']: r for r in json.loads((rules_5c.INV_DIR / man['inventory']).read_text(encoding='utf-8'))['rules']}
    untraced = []
    for r in man['rules']:
        ir, dec = inv[r['id']], {d['field'] for d in r.get('transcription_decisions', []) if str(d.get('justification', '')).strip()}
        for f in rules_5c.TRACKED:
            iv, mv = rules_5c.tracked_value(ir, f), rules_5c.tracked_value(r, f)
            if (set(iv) - set(mv) if f == 'ambiguity_refs' else iv != mv) and f not in dec:
                untraced.append(f"{r['id']}:{f}")
    check('C38', 'Divergences inventaire (candidat) → manifeste (transcription) : aucune sans décision justifiée', [], untraced)
    # C18 ambiguïtés ---------------------------------------------------------------------------------------------
    bad = []
    for r in man['rules']:
        note = db.get(r['id'], {}).get('note') or ''
        if f"Ambiguïtés ouvertes : {', '.join(r['ambiguity_refs']) or 'aucune'}." not in note or 'NON validée juridiquement' not in note or f"Évaluation : {r['evaluation']}." not in note:
            bad.append(r['id'])
    check('C18', 'Note d\'interprétation : ambiguïtés ouvertes, classe d\'évaluation et mention « NON validée juridiquement » conservées', [], bad)
    # C19 empreintes ----------------------------------------------------------------------------------------------
    ts = {x['code']: x for x in map(json.loads, Path(a.hash).read_text().splitlines())}
    bad = [c for c, r in db.items() if ts.get(c, {}).get('hash') != r['sqlhash'] or ts.get(c, {}).get('spec') != r['spec']]
    check('C19', 'Empreinte calculée par la base = empreinte TypeScript (@foret/rule-corpus) pour chaque version', [], bad)
    bad = [c for c, r in db.items() if r['spec'] != ('rule-content-v2' if r['effect'] else 'rule-content-v1')]
    check('C20', 'Spécification de contenu : v2 si et seulement si un effet est renseigné, v1 sinon', [], bad)
    # C21 idempotence, données existantes -------------------------------------------------------------------------
    c1, c2 = Path(a.counts1).read_text(), Path(a.counts2).read_text()
    check('C21', f'Idempotence : second chargement {B} sans aucune ligne ajoutée', c1, c2)
    b, af = Path(a.before).read_text(), Path(a.after).read_text()
    diff = sorted(set(b.splitlines()) ^ set(af.splitlines()))
    check('C22', 'Données core / inv / ref (Combes ' + a.combes + f', référentiels 5B) inchangées par {B} (empreintes avant / après)', [], diff)
    c5 = dict(l.split('=') for l in Path(a.counts5b).read_text().split() if '=' in l)
    cnt = dict(l.split('=') for l in c1.split() if '=' in l)
    keep = ['corpus.source_document', 'corpus.document_territory', 'corpus.document_link', 'ref.territory', 'ref.territory_relation', 'core.attachment']
    check('C23', f'Corpus 5B inchangé par {B} (documents, territoires, liens, pièces)', {k: c5.get(k) for k in keep}, {k: cnt.get(k) for k in keep})
    cb = dict(l.split('=') for l in Path(a.counts_before or a.counts5b).read_text().split() if '=' in l)
    exp_cit = int(cb['corpus.citation']) + len(cits)
    check('C24', f'Citations : celles d\'avant {B} (5B' + (' + lots antérieurs' if a.prior else '') + f') + {len(cits)} citations {B}, rien d\'autre', str(exp_cit), cnt.get('corpus.citation'))
    if a.combes == 'absent':
        check('C25', 'Données Combes présentes dans la base', 'présentes', 'absentes (sources Combes non fournies)', 'BLOCKED')
    else:
        n = sql(a.db, "SELECT count(*) FROM core.property")
        check('C25', 'Données Combes présentes dans la base', True, int(n or 0) > 0)
    # C26 RLS, audit, immuabilité, circuit -------------------------------------------------------------------------
    org = a.org
    order = [r['id'] for r in man['rules']]
    v0 = vids[order[0]]
    pa, pb = ('FR-BFC.SRGS.2023.R0154', 'FR-BFC.SRGS.2023.R0118') if B == 'T1' else (order[0], order[1])
    probe = sql(a.db, f"""BEGIN;
        INSERT INTO core.organization (id, name) VALUES ('5c5c5c5c-0000-4000-8000-000000000001', 'Sonde RLS 5C');
        INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject) VALUES ('5c5c5c5c-0000-4000-8000-000000000002', 'sonde@5c.invalid', 'Sonde', 'urn:foret:probe', 'probe|5c');
        INSERT INTO core.membership (organization_id, user_id, role) VALUES ('5c5c5c5c-0000-4000-8000-000000000001', '5c5c5c5c-0000-4000-8000-000000000002', 'manager');
        SET LOCAL ROLE foret_app;
        SELECT app.set_context_for_subject('urn:foret:probe', 'probe|5c', '5c5c5c5c-0000-4000-8000-000000000001');
        SELECT (SELECT count(*) FROM corpus.rule_version) + (SELECT count(*) FROM corpus.rule) + (SELECT count(*) FROM corpus.variable)
             + (SELECT count(*) FROM corpus.rule_relation) + (SELECT count(*) FROM corpus.rule_parameter);
        ROLLBACK;""")
    n = [x for x in str(probe).splitlines() if x.strip().isdigit()]
    check('C26', f'RLS : une autre organisation ne voit aucune règle, version, variable, relation ni paramètre {B}', '0', n[-1] if n else str(probe))
    check('C27', f'RLS : sans contexte, aucune règle {B} visible', 'NO_ERROR', sqlstate(a.db, org, f"IF (SELECT count(*) FROM corpus.rule_version WHERE id = '{v0}') <> 0 THEN RAISE EXCEPTION 'visible' USING ERRCODE = 'P0001'; END IF", ctx=False))
    check('C28', 'Circuit : passage direct en ACTIVE refusé (colonnes du circuit)', '42501', sqlstate(a.db, org, f"UPDATE corpus.rule_version SET status = 'ACTIVE' WHERE id = '{v0}'"))
    check('C29', 'Circuit : vérification par le transcripteur refusée (aucun faux second relecteur)', '42501',
          sqlstate(a.db, org, f"PERFORM corpus.review('rule_version', '{v0}', 'transcribe'); PERFORM corpus.review('rule_version', '{v0}', 'check')"))
    check('C30', 'Circuit : activation d\'une version candidate refusée', '23514', sqlstate(a.db, org, f"PERFORM corpus.review('rule_version', '{v0}', 'activate')"))
    check('C31', 'Effet inventé refusé par la base', '23514', sqlstate(a.db, org, f"UPDATE corpus.rule_version SET breach_effect = 'refus_definitif' WHERE id = '{v0}'"))
    check('C32', 'Exception sans portée territoriale (élargissement non exclu) refusée par la base', '23514',
          sqlstate(a.db, org, f"""DELETE FROM corpus.rule_territory WHERE rule_version_id = '{vids[pa]}';
              INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('{vids[pa]}', '{vids[pb]}', 'exception_of')"""))
    aud = sql(a.db, f"SELECT count(DISTINCT row_id) FROM audit.audit_event WHERE table_schema = 'corpus' AND table_name = 'rule_version' AND operation = 'INSERT' AND row_id::uuid = ANY({V})")
    check('C33', f'Audit : insertion journalisée pour chaque version {B}', str(len(vids)), aud)
    aud = sql(a.db, f"SELECT count(*) FROM audit.audit_event WHERE table_schema = 'corpus' AND table_name = 'rule_relation' AND operation = 'INSERT' AND new_row ->> 'relation' = 'exception_of' AND (new_row ->> 'from_version_id')::uuid = ANY({V})")
    check('C34', 'Audit : insertion journalisée pour chaque relation d\'exception', str(len(exc)), aud)
    # C35 sémantique synthétique ----------------------------------------------------------------------------------
    sem = [json.loads(l) for l in Path(a.semantic).read_text().splitlines() if l.strip()]
    summ = next((x['summary'] for x in sem if 'summary' in x), None)
    check('C35', 'Cas sémantiques synthétiques (noyau d\'interprétation) : tous PASS, aucun « non conforme »', {'PASS': len(sem) - 1, 'FAIL': 0}, summ)
    # C36 identifiants --------------------------------------------------------------------------------------------
    ids = json.loads((rules_5c.INV_DIR / f"{man['lot']}.ids.json").read_text(encoding='utf-8'))
    check('C36', f'Identifiants {B} et exclus présents dans le registre figé, aucun retiré', [],
          [x for x in list(db) + [e['id'] for e in man.get('excluded_candidates', [])] if x not in ids['assigned'] or x in ids.get('retired', {})])

    # C39–C44 lot postérieur : T1 figé, objets réutilisés --------------------------------------------------------------
    if a.prior:
        prior = [json.loads(Path(x).read_text(encoding='utf-8')) for x in a.prior]
        import hashlib
        frs = [json.loads(Path(f).read_text(encoding='utf-8')) for f in a.frozen]
        lots = ' + '.join(f['batch'] for f in frs)
        exp39, got39, exp40, regen = {}, {}, {}, {}
        for fr in frs:
            q_fr = q_rules.replace('__V__', arr(x['version_id'] for x in fr['versions'].values()))
            got = {r['code']: {'version_id': r['id'], 'spec': r['spec'], 'hash': r['sqlhash']} for r in (sql(a.db, q_fr) or [])}
            exp39.update({f"{fr['batch']}:{k}": v for k, v in fr['versions'].items()})
            got39.update({f"{fr['batch']}:{k}": v for k, v in got.items()})
            exp40.update({f"{fr['batch']}:{k}": v for k, v in fr['generated'].items()})
            regen.update({f"{fr['batch']}:{k}": hashlib.sha256((Path(a.build) / k).read_bytes()).hexdigest() for k in fr['generated']})
        n39 = ' + '.join(f"{len(f['versions'])} {f['batch']}" for f in frs)
        check('C39', f"Empreintes des versions antérieures en base (après {B}) = empreintes figées ({n39} ; identifiants, spécification, empreinte)", exp39, got39)
        check('C40', f"SQL et sorties des lots {lots} régénérés par l'outillage multi-lots = sorties figées (octet pour octet)", exp40, regen)
        sb, sa = Path(a.snapshot_before).read_text(), Path(a.snapshot_after).read_text()
        check('C41', f"Lignes des lots {lots} (règles, versions, paramètres, citations, variables, relations, territoires) inchangées par le chargement de {B}", sb, sa)
        ext = res.get('external', {})
        exp42 = {('variable:' + k): v['id'] for k, v in ext.get('variables', {}).items()}
        exp42.update({('citation:' + k): v['id'] for k, v in ext.get('citations', {}).items()})
        got42 = {}
        for k in ext.get('variables', {}):
            rows = sql(a.db, f"SELECT coalesce(json_agg(id), '[]') FROM corpus.variable WHERE code = {cl.q(k)}") or []
            got42['variable:' + k] = rows[0] if len(rows) == 1 else rows
        for k, v in ext.get('citations', {}).items():
            n_ = sql(a.db, f"SELECT count(*) FROM corpus.citation WHERE id = {cl.q(v['id'])}")
            got42['citation:' + k] = v['id'] if n_ == '1' else f'absente ({n_})'
        check("C42", f"Objets des lots antérieurs réutilisés par {B} : chaque variable existe en une seule ligne (UUID du lot d’origine), chaque citation référencée existe (jamais réémise)", exp42, got42)
        t1_ids = set()
        for pm in prior:
            pp = pm['batch'].lower()
            t1_ids |= {cl.did(man['lot'], f'{pp}-citation', c['key']) for c in pm['citations']}
            t1_ids |= {cl.did(man['lot'], f'{pp}-variable', v['code']) for v in pm['variables']}
            t1_ids |= {cl.did(man['lot'], f'{pp}-{k}', r['id'] + ('@1' if k == 'version' else '')) for r in pm['rules'] for k in ('rule', 'version')}
        own = {x['id'] for x in res['citations'].values()} | {x['id'] for x in res['variables'].values()} | {x['rule_id'] for x in res['rules'].values()} | set(vids.values())
        check('C43', f"Aucun identifiant {B} partagé avec un lot antérieur (espaces UUID distincts)", [], sorted(own & t1_ids))
        import hashlib as _h
        bad = [k for k, ev in man.get('block_evidence', {}).items()
               if not (cl.ROOT / ev['evidence']).is_file() or _h.sha256((cl.ROOT / ev['evidence']).read_bytes()).hexdigest() != ev['evidence_sha256']]
        check('C44', f"Preuves visuelles de bloc ({len(man.get('block_evidence', {}))}) présentes et intactes (SHA-256)", [], bad)

    # C45–C52 lot T2c : politique de paramètres, effets décidés, déclencheurs de revue, R0121 / R0131 sans relation -----
    if man.get('parameter_policy') == 'categorical_sourced_only':
        P_ = 'FR-BFC.SRGS.2023.'
        bad = [f"{c}:{p['name']}" for c, r in db.items() for p in r['params']
               if p['type'] != 'category' or p['unit'] is not None or p['min'] is not None or p['max'] is not None or not p['cats'] or p['cit'] is None]
        nparams = sum(len(r['params']) for r in db.values())
        check('C45', f"{nparams} paramètres {B} : tous catégoriels, sans borne ni unité, au moins une catégorie, chacun cité (aucun paramètre numérique)", [], bad)
        exp_eff = {**{P_ + x: 'avis_defavorable_instructeur' for x in ('R0101', 'R0105', 'R0112')},
                   **{P_ + x: 'exclusion_document_gestion' for x in ('R0103', 'R0104')},
                   **{P_ + x: 'attention_conseil' for x in ('R0111', 'R0113', 'R0114', 'R0121', 'R0122', 'R0131', 'R0142')}}
        check('C46', f"Effets {B} en base = décision (3 avis_defavorable_instructeur, 2 exclusion_document_gestion, 7 attention_conseil ; aucun non_conformite)",
              exp_eff, {c: r['effect'] for c, r in db.items()})
        att = sql(a.db, "SELECT coalesce(json_agg(r.code ORDER BY r.code), '[]') FROM corpus.rule_version v JOIN corpus.rule r ON r.id = v.rule_id WHERE v.breach_effect = 'attention_conseil'")
        check('C47', "attention_conseil utilisé en base uniquement par les 7 déclencheurs de revue T2c (aucune règle T1 / T2a / T2b)",
              sorted(c for c, e in exp_eff.items() if e == 'attention_conseil'), att or [])
        # La sémantique de revue découle de l'effet persisté attention_conseil (aucun drapeau hors base) : les règles qui
        # produisent REVIEW_REQUIRED dans les cas sémantiques sont exactement les règles attention_conseil en base, et
        # aucune règle attention_conseil ne produit SATISFIED / NOT_SATISFIED.
        st5 = {}
        for x in sem:
            for s_, c_ in re.findall(r'\{"status":"(\w+)","code":"([^"]+)"', x.get('detail', '')):
                st5.setdefault(c_, set()).add(s_)
        att_db = sorted(c for c, r in db.items() if r['effect'] == 'attention_conseil')
        flags = sorted(c for c, x in res['rules'].items() if 'review_trigger' in x) + sorted(r['id'] for r in man['rules'] if 'review_trigger' in r)
        check('C48', "Déclencheur de revue ⇔ effet persisté attention_conseil : REVIEW_REQUIRED (cas sémantiques) sur exactement ces règles, "
              "jamais SATISFIED / NOT_SATISFIED, aucun drapeau review_trigger",
              {'review': att_db, 'satisfied_or_not': [], 'flags': []},
              {'review': sorted(c for c, v in st5.items() if 'REVIEW_REQUIRED' in v and c in db),
               'satisfied_or_not': sorted(c for c in att_db if st5.get(c, set()) & {'SATISFIED', 'NOT_SATISFIED'}), 'flags': flags})
        rel = sql(a.db, f"""SELECT count(*) FROM corpus.rule_relation x JOIN corpus.rule_version f ON f.id = x.from_version_id JOIN corpus.rule_version t ON t.id = x.to_version_id
            WHERE (f.id = '{vids.get(P_ + 'R0121')}' AND t.id = '{vids.get(P_ + 'R0131')}') OR (f.id = '{vids.get(P_ + 'R0131')}' AND t.id = '{vids.get(P_ + 'R0121')}')
               OR f.id = ANY({V})""")
        both = sorted(x for x in (P_ + 'R0121', P_ + 'R0131') if x in db)
        check('C49', f"R0121 et R0131 : deux règles distinctes ; aucune relation (refines, exception_of…) issue du lot {B}", [[P_ + 'R0121', P_ + 'R0131'], '0'], [both, rel])
        bad = [c for c, r in db.items() if re.search(r'"(is_true|literal|const)"', json.dumps(r['condition'])) or re.search(r'(?<![a-z_"])(true|false|null)(?![a-z_"])', json.dumps(r['condition']))]
        check('C50', f"Conditions {B} en base : aucune constante (booléen, null, littéral) ni opérateur is_true", [], bad)
        # Baseline historique de 5C : migrations jusqu'à 0019 (dernière appliquée et dernier fichier de la baseline).
        # Les migrations ultérieures sont autorisées si elles ne touchent pas le périmètre figé de 5C
        # (rules_5c.perimeter_violations, dérivé de la baseline ; aucun nom de migration ultérieure connu ici).
        mig = sql(a.db, f"SELECT max(version) FROM meta.schema_migration WHERE substring(version FROM 1 FOR 4)::int <= {rules_5c.BASELINE_5C_LAST}")
        files = sorted(f.name[:4] for f in (cl.ROOT / 'packages/db/migrations').glob('*.sql') if f.name[:4].isdigit() and int(f.name[:4]) <= rules_5c.BASELINE_5C_LAST)
        check('C51', 'Aucune migration ajoutée par T2c : baseline 5C appliquée et en fichiers jusqu\'à 0019 ; aucune migration ultérieure ne touche le périmètre figé 5C',
              ['0019', '0019', []], [str(mig)[:4], files[-1] if files else None, rules_5c.perimeter_violations()])
        stm = sorted(x.split('|')[1] for x in db.get(P_ + 'R0101', {}).get('cits', []) if x.startswith('statement|'))
        check('C52', "R0101 : UNE règle, six citations d'énoncé (§ 2.4, 3.3, 4.3, 5.3, 6.3, 7.3)",
              sorted(cit_ids[k] for k in [man_r['statement_citation'] for man_r in man['rules'] if man_r['id'] == P_ + 'R0101']
                     + next(man_r for man_r in man['rules'] if man_r['id'] == P_ + 'R0101').get('additional_statement_citations', [])), stm)

    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    with open(a.out, 'w', encoding='utf-8') as fh:
        for c in checks:
            fh.write(json.dumps(c, ensure_ascii=False, default=str) + '\n')
    counted = [c for c in checks if c['verdict'] in ('PASS', 'FAIL')]
    fails = [c for c in checks if c['verdict'] == 'FAIL']
    for c in checks:
        print(f"{c['id']} {c['verdict']} {c['title']}" + ('' if c['verdict'] != 'FAIL' else f" — attendu {c['expected']!r}, obtenu {c['obtained']!r}"))
    print(f"\nContrôles 5C : {len(counted) - len(fails)}/{len(counted)} PASS ; BLOCKED {sum(c['verdict'] == 'BLOCKED' for c in checks)} ; INFO {sum(c['verdict'] == 'INFO' for c in checks)}")
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
