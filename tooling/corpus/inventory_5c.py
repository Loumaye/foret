#!/usr/bin/env python3
"""Étape 5C, première passe : inventaire normatif et registre des règles CANDIDATES (aucune transcription en base).

Source de vérité unique : sources/corpus/inventory/<lot>.5c.json. Ce fichier est DOCUMENTAIRE : il ne contient ni
condition exécutable, ni statut au-delà de « candidate ». Les documents Markdown de 5C (inventaire, registre,
ambiguïtés) sont GÉNÉRÉS à partir de lui (sous-commande render) ; check vérifie qu'ils n'ont pas dérivé.

Sous-commandes
  check   sans réseau ; lit les fichiers officiels de data/corpus/ (SHA-256 vérifié contre le verrou avant lecture) :
            - chaque extrait est retrouvé sur la page déclarée (même normalisation que corpus_lot.py, aucune tolérance
              supplémentaire) ; la page imprimée déclarée figure sur la page ;
            - un extrait présent sur d'autres pages est signalé (INFO) : la future citation devra être désambiguïsée ;
            - cohérence : identifiants uniques et bien formés, références (passages, paramètres, groupes, ambiguïtés),
              famille regulatory seulement, statut candidate seulement, unités connues de @foret/units, aucune règle
              tirée d'un document non approuvé ni d'un passage exclu ;
            - les Markdown générés sont à jour.
          Fichier absent du disque -> BLOCKED (jamais PASS). Code de sortie : 0 si aucun FAIL.
  render  réécrit les Markdown générés.
  selftest  altère une copie en mémoire de l'inventaire (extrait, page, valeur littérale, famille, statut, annexe non
          approuvée, liste ouverte, unité, valeur, ambiguïté « résolue », exception, passage exclu) : chaque cas doit FAIL.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corpus_lot as cl  # noqa: E402  (mêmes fonctions de lecture et de normalisation que la chaîne 5B)

ROOT = cl.ROOT
INV_DIR = ROOT / 'sources/corpus/inventory'
UNITS_TS = ROOT / 'packages/units/src/catalog.ts'
DOCS = ROOT / 'docs/step-5'

NATURES = {'obligation', 'interdiction', 'condition', 'exception', 'permission', 'procedure', 'definition',
           'seuil', 'duree_delai', 'surface', 'essence_groupe', 'territoriale', 'type_stade',
           'contexte_non_normatif', 'recommandation_technique', 'ambigu'}
NON_RULE_NATURES = {'contexte_non_normatif', 'recommandation_technique'}
AMBIGUITY = {'none', 'low', 'medium', 'high', 'blocked'}
EVALUATION = {'auto', 'partial', 'human', 'not_evaluable', 'excluded'}
FORCES = {'obligation', 'prohibition', 'conformity_condition'}          # famille regulatory (contrainte 5A)
KINDS = {'threshold', 'range', 'eligibility', 'itinerary_step', 'rotation', 'documentation_requirement', 'other'}
EFFECTS = {'avis_defavorable_instructeur', 'refus_agrement_possible', 'attention_conseil', 'argumentaire_requis',
           'avis_externe_requis', 'autorisation_requise', 'non_conformite', 'renvoi', None}   # None = effet non établi (décision 117)
RULE_STATUS = {'candidate'}
GROUP_STATUS = {'candidate', 'BLOCKED'}
RULE_ID = re.compile(r'^FR-BFC\.SRGS\.2023(\.A0[3-7])?\.R\d{4}$')
# Renvois à un identifiant (annexe 1, type 2 à 4, fiche 7.0, SNAP 2030) : ce ne sont pas des valeurs.
REF = re.compile(r'\b(annexe|annexes|type|types|fiche|fiches|SNAP)\s+\d+(\.\d+)*(\s+(à|et)\s+\d+(\.\d+)*)?', re.I)
PASSAGE_ID = re.compile(r'^P-(SRGS|A0[1-9]|A1[0-2]|RAA)-\d{3}$')

results: list[dict] = []


def rec(cid: str, status: str, detail: str) -> None:
    results.append({'check': cid, 'status': status, 'detail': detail})


def unit_codes() -> set[str]:
    return set(re.findall(r"\{ code: '([a-z0-9_]+)', kind:", UNITS_TS.read_text(encoding='utf-8')))


def load(lot: str) -> tuple[dict, dict]:
    inv = json.loads((INV_DIR / f'{lot}.5c.json').read_text(encoding='utf-8'))
    manifest = cl.load_lot(lot, cl.LOTS_DIR)
    return inv, manifest


# ---------------------------------------------------------------------------------------------------------------
def check(lot: str, data: Path, inv: dict | None = None, quiet: bool = False, docs: bool = True) -> int:
    results.clear()
    loaded, man = load(lot)
    inv = loaded if inv is None else inv
    docs = {d['key']: d for d in man['documents']}
    files = {f['key']: f for f in man['files']}
    lock = cl.read_lock(cl.LOCK)['files']
    units = unit_codes()

    passages = {p['id']: p for p in inv['passages']}
    rules = {r['id']: r for r in inv['rules']}
    params = {p['name']: p for p in inv['parameters']}
    groups = {g['code']: g for g in inv['species_groups']}
    ambs = {a['id']: a for a in inv['ambiguities']}

    for kind, items, key in (('passages', inv['passages'], 'id'), ('rules', inv['rules'], 'id'),
                             ('parameters', inv['parameters'], 'name'), ('species_groups', inv['species_groups'], 'code'),
                             ('ambiguities', inv['ambiguities'], 'id')):
        ids = [i[key] for i in items]
        dup = sorted({i for i in ids if ids.count(i) > 1})
        rec(f'I00-{kind}', 'FAIL' if dup else 'PASS', f'{len(ids)} entrées' + (f' ; doublons {dup}' if dup else ''))

    # --- Passages : forme, document, extrait sur la page déclarée --------------------------------------------
    pages_cache: dict[str, list[str]] = {}
    for p in inv['passages']:
        pid = p['id']
        errs = []
        if not PASSAGE_ID.match(pid):
            errs.append('identifiant mal formé')
        d = docs.get(p['document'])
        if d is None:
            errs.append(f"document {p['document']} absent du manifeste")
        bad = set(p['nature']) - NATURES
        if bad or not p['nature']:
            errs.append(f'nature inconnue {sorted(bad)}')
        if p['ambiguity'] not in AMBIGUITY:
            errs.append('niveau d\'ambiguïté inconnu')
        if p['evaluation'] not in EVALUATION:
            errs.append('classe d\'évaluation inconnue')
        for a in p.get('ambiguity_refs', []):
            if a not in ambs:
                errs.append(f'ambiguïté {a} inconnue')
        if p['ambiguity'] in ('medium', 'high', 'blocked') and not p.get('ambiguity_refs'):
            errs.append('ambiguïté moyenne ou forte sans fiche AMB')
        if set(p['nature']) <= NON_RULE_NATURES and p.get('rules'):
            errs.append('passage non normatif relié à une règle')
        if p['evaluation'] == 'excluded' and p.get('rules'):
            errs.append('passage exclu relié à une règle')
        for r in p.get('rules', []):
            if r not in rules:
                errs.append(f'règle {r} inconnue')
            elif pid not in rules[r]['passages']:
                errs.append(f'règle {r} ne renvoie pas au passage')
        if d is not None and d.get('legal_status') == 'draft_text' and p.get('rules'):
            errs.append('règle tirée d\'un document non approuvé')
        rec(f'I10:{pid}', 'FAIL' if errs else 'PASS', '; '.join(errs) or 'forme et références')
        if d is None or not d.get('file'):
            rec(f'I11:{pid}', 'FAIL', 'passage sans fichier : un inventaire de prescriptions exige le fichier')
            continue
        fkey = d['file']
        fpath = cl.file_path(data, man, files[fkey])
        if fkey not in pages_cache:
            if not fpath.exists():
                pages_cache[fkey] = []
            else:
                st = cl.check_file(fpath, lock.get(fkey))
                if st != 'VERIFIED':
                    rec(f'I11:{fkey}', 'FAIL', f'fichier {fpath.name} : {st}')
                    pages_cache[fkey] = []
                else:
                    pages_cache[fkey] = cl.pdf_pages(fpath)
        pages = pages_cache[fkey]
        if not pages:
            rec(f'I11:{pid}', 'BLOCKED', f'fichier {files[fkey]["file_name"]} absent ou non vérifié : extrait non contrôlé')
            continue
        pf, pt = p['file_page'], p.get('file_page_to', p['file_page'])
        if not (1 <= pf <= pt <= len(pages)):
            rec(f'I11:{pid}', 'FAIL', f'page {pf}-{pt} hors du fichier ({len(pages)} p.)')
            continue
        span = ''.join(pages[pf - 1:pt])
        found = cl.norm(p['excerpt']) in cl.norm(span)
        pp = p.get('printed_page')
        printed_ok = pp is None or any(re.search(rf'(?<!\d){re.escape(x)}(?!\d)', pages[i - 1])
                                       for i in range(pf, pt + 1) for x in [pp.split('-')[0]])
        msg = []
        if not found:
            msg.append('extrait introuvable sur la page déclarée')
        missing = [v for v in p.get('values', []) if cl.norm(v) not in cl.norm(span)]
        if missing:
            msg.append(f'valeurs telles qu\'écrites introuvables sur la page : {missing}')
        if not printed_ok:
            msg.append(f'page imprimée {pp} absente de la page')
        rec(f'I11:{pid}', 'FAIL' if msg else 'PASS', '; '.join(msg) or f'p. {pf}' + (f'-{pt}' if pt != pf else '') + ' ; extrait retrouvé')
        if found and pt == pf:
            others = [i for i in cl.find_pages(pages, p['excerpt']) if i != pf]
            if others:
                rec(f'I12:{pid}', 'INFO', f'extrait aussi présent p. {others} : citation à désambiguïser à la transcription')

    # --- Règles candidates ---------------------------------------------------------------------------------
    for r in inv['rules']:
        errs = []
        if not RULE_ID.match(r['id']):
            errs.append('identifiant mal formé')
        if r['family'] != 'regulatory':
            errs.append('famille autre que regulatory interdite en 5C')
        if r['normative_force'] not in FORCES:
            errs.append('force normative hors famille regulatory')
        if r['rule_kind'] not in KINDS:
            errs.append('rule_kind inconnu')
        if r['breach_effect'] not in EFFECTS:
            errs.append('effet en cas de dépassement inconnu')
        if r['status'] not in RULE_STATUS:
            errs.append('statut autre que candidate')
        if r['evaluation'] not in EVALUATION - {'excluded'}:
            errs.append('classe d\'évaluation invalide')
        if not r['passages']:
            errs.append('aucun passage source')
        for x in r['passages']:
            if x not in passages:
                errs.append(f'passage {x} inconnu')
            elif r['id'] not in passages[x].get('rules', []):
                errs.append(f'passage {x} ne renvoie pas à la règle')
        for x in r.get('parameters', []):
            if x not in params:
                errs.append(f'paramètre {x} inconnu')
            elif r['id'] not in params[x]['rules']:
                errs.append(f'paramètre {x} ne liste pas la règle')
        for x in r.get('species_groups', []):
            if x not in groups:
                errs.append(f'groupe {x} inconnu')
        for x in r.get('exception_of', []):
            if x not in rules:
                errs.append(f'exception de {x} : règle inconnue')
        for x in r.get('ambiguity_refs', []):
            if x not in ambs:
                errs.append(f'ambiguïté {x} inconnue')
        txt = r['if'] + ' ' + r['then'] + ' ' + r.get('unless', '')
        for name in sorted(params, key=len, reverse=True):
            txt = re.sub(rf'\b{re.escape(name)}\b', '', txt)
        if re.search(r'\d', REF.sub('', txt)):
            errs.append('valeur chiffrée littérale dans SI / ALORS / SAUF : passer par un paramètre')
        rec(f'I20:{r["id"]}', 'FAIL' if errs else 'PASS', '; '.join(errs) or 'règle candidate cohérente')

    # --- Paramètres -----------------------------------------------------------------------------------------
    for p in inv['parameters']:
        errs = []
        if not re.match(r'^[a-z][a-z0-9_]*$', p['name']):
            errs.append('nom mal formé')
        if p['value_type'] == 'quantity':
            if p.get('unit') not in units:
                errs.append(f"unité {p.get('unit')} inconnue de @foret/units")
            if p.get('min') is None and p.get('max') is None:
                errs.append('quantité sans borne')
        elif p['value_type'] == 'category':
            if not p.get('category_values'):
                errs.append('catégorie sans valeurs')
        else:
            errs.append('value_type inconnu')
        if p['passage'] not in passages:
            errs.append('passage source inconnu')
        elif not re.sub(r'\s', '', p['value_as_written']) or cl.norm(p['value_as_written']) not in cl.norm(passages[p['passage']]['excerpt'] + ' ' + ' '.join(passages[p['passage']].get('values', []))):
            errs.append('valeur telle qu\'écrite absente de l\'extrait ou des valeurs du passage')
        for r in p['rules']:
            if r not in rules:
                errs.append(f'règle {r} inconnue')
        rec(f'I30:{p["name"]}', 'FAIL' if errs else 'PASS', '; '.join(errs) or 'paramètre cohérent')

    for g in inv['species_groups']:
        errs = []
        if g['status'] not in GROUP_STATUS:
            errs.append('statut inconnu')
        if g['passage'] not in passages:
            errs.append('passage source inconnu')
        if g['status'] == 'candidate' and g.get('open_list'):
            errs.append('liste ouverte (« … ») : doit rester BLOCKED')
        rec(f'I40:{g["code"]}', 'FAIL' if errs else 'PASS', '; '.join(errs) or f"groupe {g['status']}")

    for a in inv['ambiguities']:
        errs = [f'passage {x} inconnu' for x in a['passages'] if x not in passages]
        if a.get('status') not in ('open',):
            errs.append('une ambiguïté juridique ne se « résout » pas en 5C : statut open seulement')
        rec(f'I50:{a["id"]}', 'FAIL' if errs else 'PASS', '; '.join(errs) or 'ambiguïté documentée, ouverte')

    # --- Identifiants métier figés (fr-bfc-srgs-2023.ids.json) ------------------------------------------------
    ids_path = INV_DIR / f'{lot}.ids.json'
    if not ids_path.exists():
        rec('I70', 'FAIL', 'registre des identifiants absent')
    else:
        idl = json.loads(ids_path.read_text(encoding='utf-8'))
        assigned, retired = idl['assigned'], idl.get('retired', {})
        errs = []
        for r in inv['rules']:
            a = assigned.get(r['id'])
            if a is None:
                errs.append(f"{r['id']} non enregistré (attribuer un identifiant libre explicitement)")
            elif a['first_passage'] != r['passages'][0]:
                errs.append(f"{r['id']} : passage d'ancrage changé ({a['first_passage']} → {r['passages'][0]}) : identité métier modifiée")
            if r['id'] in retired:
                errs.append(f"{r['id']} retiré puis réutilisé")
        live = {r['id'] for r in inv['rules']}
        for i in assigned:
            if i not in live and i not in retired:
                errs.append(f'{i} disparu sans être retiré')
        for i in retired:
            if i in assigned and i in live:
                errs.append(f'{i} à la fois actif et retiré')
        never = idl.get('never_assigned', {})
        for i in never:
            if i in assigned or i in live or i in retired:
                errs.append(f'{i} déclaré jamais attribué puis utilisé (backfill interdit)')
        nf = idl.get('next_free_min')
        if nf:
            num = lambda x: int(x.rsplit('R', 1)[1])
            base = [x for x in assigned if '.A0' not in x]
            late = [x for x in base if num(x) >= num(nf)]
            if any(x not in live for x in late):
                errs.append('identifiant ≥ next_free_min sans règle')
        rec('I70', 'FAIL' if errs else 'PASS', '; '.join(errs[:10]) or f'{len(assigned)} identifiants figés, {len(retired)} retirés, aucun renumérotage')

    # --- Markdown générés à jour -----------------------------------------------------------------------------
    if docs:
        for name, text in render_all(inv, man).items():
            cur = (DOCS / name).read_text(encoding='utf-8') if (DOCS / name).exists() else None
            rec(f'I60:{name}', 'PASS' if cur == text else 'FAIL', 'à jour' if cur == text else 'absent ou dérivé : relancer render')

    n = {s: sum(1 for r in results if r['status'] == s) for s in ('PASS', 'FAIL', 'BLOCKED', 'INFO')}
    if not quiet:
        for r in results:
            print(json.dumps(r, ensure_ascii=False))
        print(json.dumps({'summary': n}, ensure_ascii=False))
    return 1 if n['FAIL'] else 0


# ---------------------------------------------------------------------------------------------------------------
def selftest(lot: str, data: Path) -> int:
    """Chaque altération doit produire un FAIL sur le contrôle attendu (jamais un PASS silencieux)."""
    import copy
    base, _ = load(lot)

    def first(kind, pred):
        return next(x for x in base[kind] if pred(x))

    cases = []

    def case(cid, expect, mutate):
        cases.append((cid, expect, mutate))

    r0 = first('rules', lambda r: r.get('parameters'))
    p0 = first('passages', lambda p: p['document'] == 'srgs-2023' and p['evaluation'] != 'excluded' and p.get('rules'))
    case('ST01 extrait altéré', 'I11:' + p0['id'], lambda i: next(p for p in i['passages'] if p['id'] == p0['id']).update(excerpt=p0['excerpt'] + ' TEXTE INVENTÉ'))
    case('ST02 mauvaise page', 'I11:' + p0['id'], lambda i: next(p for p in i['passages'] if p['id'] == p0['id']).update(file_page=p0['file_page'] + 1))
    case('ST03 valeur littérale dans une condition', 'I20:' + r0['id'], lambda i: next(r for r in i['rules'] if r['id'] == r0['id']).update({'if': r0['if'] + ' et pente > 30'}))
    case('ST04 famille cnpf_technical', 'I20:' + r0['id'], lambda i: next(r for r in i['rules'] if r['id'] == r0['id']).update(family='cnpf_technical'))
    case('ST05 statut ACTIVE', 'I20:' + r0['id'], lambda i: next(r for r in i['rules'] if r['id'] == r0['id']).update(status='ACTIVE'))
    pa2 = first('passages', lambda p: p['document'] == 'annexe-02')
    def m6(i):
        p = next(x for x in i['passages'] if x['id'] == pa2['id'])
        p['rules'] = [r0['id']]
        p['evaluation'] = 'partial'
        p['nature'] = ['obligation']
        next(r for r in i['rules'] if r['id'] == r0['id'])['passages'].append(pa2['id'])
    case('ST06 règle tirée de l\'annexe 2 non approuvée', 'I10:' + pa2['id'], m6)
    g0 = first('species_groups', lambda g: g.get('open_list'))
    case('ST07 liste ouverte passée candidate', 'I40:' + g0['code'], lambda i: next(g for g in i['species_groups'] if g['code'] == g0['code']).update(status='candidate'))
    q0 = first('parameters', lambda q: q['value_type'] == 'quantity')
    case('ST08 unité inconnue', 'I30:' + q0['name'], lambda i: next(q for q in i['parameters'] if q['name'] == q0['name']).update(unit='pieds'))
    case('ST09 valeur de paramètre absente de la source', 'I30:' + q0['name'], lambda i: next(q for q in i['parameters'] if q['name'] == q0['name']).update(value_as_written='999 unités'))
    a0 = base['ambiguities'][0]
    case('ST10 ambiguïté « résolue »', 'I50:' + a0['id'], lambda i: next(a for a in i['ambiguities'] if a['id'] == a0['id']).update(status='resolved'))
    rx = first('rules', lambda r: r.get('exception_of'))
    case('ST11 exception vers une règle inconnue', 'I20:' + rx['id'], lambda i: next(r for r in i['rules'] if r['id'] == rx['id']).update(exception_of=['FR-BFC.SRGS.2023.R9999']))
    pe = first('passages', lambda p: p['evaluation'] == 'excluded')
    def m12(i):
        next(x for x in i['passages'] if x['id'] == pe['id'])['rules'] = [r0['id']]
        next(r for r in i['rules'] if r['id'] == r0['id'])['passages'].append(pe['id'])
    case('ST12 passage exclu relié à une règle', 'I10:' + pe['id'], m12)

    r1 = base['rules'][1]
    case('ST13 renumérotage d\'un identifiant', 'I70', lambda i: next(r for r in i['rules'] if r['id'] == r1['id']).update(id='FR-BFC.SRGS.2023.R9998'))
    case('ST14 identité métier déplacée (autre passage d\'ancrage)', 'I70', lambda i: next(r for r in i['rules'] if r['id'] == r1['id']).update(passages=['P-SRGS-001']))

    out, rc = [], 0
    for cid, expect, mutate in cases:
        inv = copy.deepcopy(base)
        mutate(inv)
        check(lot, data, inv=inv, quiet=True, docs=False)
        hit = [r for r in results if r['check'] == expect and r['status'] == 'FAIL']
        ok = bool(hit)
        rc |= 0 if ok else 1
        out.append({'check': cid, 'status': 'PASS' if ok else 'FAIL', 'detail': (hit[0]['detail'] if hit else f'aucun FAIL sur {expect}')})
    for o in out:
        print(json.dumps(o, ensure_ascii=False))
    print(json.dumps({'summary': {'PASS': sum(o['status'] == 'PASS' for o in out), 'FAIL': sum(o['status'] == 'FAIL' for o in out)}}, ensure_ascii=False))
    return rc


# ---------------------------------------------------------------------------------------------------------------
LABEL_EVAL = {'auto': 'automatique', 'partial': 'partielle', 'human': 'contrôle humain', 'not_evaluable': 'non évaluable',
              'excluded': 'exclu'}


def esc(s: str | None) -> str:
    return (s or '').replace('|', '\\|').replace('\n', ' ')


def doc_label(man: dict, key: str) -> str:
    d = {x['key']: x for x in man['documents']}[key]
    return d['document_code']


def transcriptions(lot: str) -> dict[str, tuple[str, dict]]:
    """Règles transcrites par les manifestes de lot (sources/corpus/rules/<lot>.*.json, hors cas) : id → (lot, règle).
    Lecture seule : l'inventaire validé n'est jamais modifié pour refléter une transcription."""
    out: dict[str, tuple[str, dict]] = {}
    for f in sorted((ROOT / 'sources/corpus/rules').glob(f'{lot}.*.json')):
        m = json.loads(f.read_text(encoding='utf-8'))
        if m.get('schema') != 'corpus-rules-v1':
            continue
        for r in m['rules']:
            out[r['id']] = (m['batch'], r)
    return out


def render_all(inv: dict, man: dict) -> dict[str, str]:
    meta = inv['meta']
    TR = transcriptions(meta['lot'])
    hdr = (f"<!-- Fichier GÉNÉRÉ par tooling/corpus/inventory_5c.py render à partir de "
           f"sources/corpus/inventory/{meta['lot']}.5c.json. Ne pas modifier à la main. -->\n\n")
    P = inv['passages']
    R = inv['rules']

    # Inventaire
    out = [hdr, '# Étape 5C — Inventaire normatif (première passe, SRGS Bourgogne-Franche-Comté)\n\n', meta['inventory_intro'], '\n\n']
    by_nat: dict[str, int] = {}
    for p in P:
        for n in p['nature']:
            by_nat[n] = by_nat.get(n, 0) + 1
    out.append('## Décompte\n\n| | Nombre |\n| --- | --- |\n')
    out.append(f'| Passages inventoriés | {len(P)} |\n')
    out.append(f"| dont reliés à au moins une règle candidate | {sum(1 for p in P if p.get('rules'))} |\n")
    out.append(f"| dont exclus (non normatifs, recommandations, hors périmètre) | {sum(1 for p in P if p['evaluation'] == 'excluded')} |\n")
    for n in sorted(by_nat):
        out.append(f'| nature « {n} » (un passage peut en avoir plusieurs) | {by_nat[n]} |\n')
    out.append('\n## Passages\n\nColonnes : identifiant ; document ; page du fichier / page imprimée ; localisation ; extrait minimal ; '
               'nature ; territoire ; période ; peuplements / essences ; valeurs telles qu\'écrites ; exception ; ambiguïté ; '
               'évaluation ; règles candidates.\n\n')
    out.append('| ID | Document | P. fichier / imprimée | Localisation | Extrait minimal | Nature | Territoire | Période | Peupl. / essences | Valeurs | Exception | Ambiguïté | Évaluation | Règles |\n')
    out.append('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |\n')
    for p in P:
        pg = f"{p['file_page']}" + (f"-{p['file_page_to']}" if p.get('file_page_to') else '') + f" / {p.get('printed_page') or '—'}"
        amb = p['ambiguity'] + (' (' + ', '.join(p.get('ambiguity_refs', [])) + ')' if p.get('ambiguity_refs') else '')
        out.append('| ' + ' | '.join(esc(x) for x in [
            p['id'], doc_label(man, p['document']), pg, p['locator'], '« ' + p['excerpt'] + ' »', ', '.join(p['nature']),
            p.get('territory', ''), p.get('period', ''), p.get('stands_species', ''), '; '.join(p.get('values', [])),
            p.get('exception', ''), amb, LABEL_EVAL[p['evaluation']], ', '.join(x.split('.')[-2] + '.' + x.split('.')[-1] if '.A0' in x else x.split('.')[-1] for x in p.get('rules', []))]) + ' |\n')
    out.append('\n## Éléments exclus et motifs\n\n')
    for e in inv['exclusions']:
        out.append(f"- **{e['what']}** : {e['why']}\n")
    if meta.get('revisions'):
        out.append('\n## Révisions explicites de l\'inventaire validé\n\nChaque révision est une décision humaine tracée ; aucun identifiant existant n\'est modifié.\n\n'
                   '| Date | Décision | Changement |\n| --- | --- | --- |\n')
        for x in meta['revisions']:
            out.append(f"| {x['date']} | {esc(x['decision'])} | {esc(x['change'])} |\n")
    files = {'5C_INVENTAIRE_NORMATIF.md': ''.join(out)}

    # Registre
    out = [hdr, '# Étape 5C — Registre des règles (candidats de l\'inventaire ; transcription par lot)\n\n', meta['registry_intro'], '\n\n']
    out.append('> **Deux niveaux.** L\'inventaire (`sources/corpus/inventory/`) porte l\'analyse et les règles **candidates** ; il '
               'n\'est pas modifié après validation. Les manifestes de lot (`sources/corpus/rules/`) portent la **transcription '
               'machine retenue**. Toute divergence entre les deux sur l\'effet, la force, le type, la classe d\'évaluation, '
               'les exceptions ou les ambiguïtés est refusée par `rules_5c.py prepare`, sauf décision de transcription '
               'justifiée (`transcription_decisions`), reprise ci-dessous. Colonne « Statut » : **candidat** (inventaire seul) '
               f'ou **transcrit Tn** (manifeste, DRAFT / candidate en base, jamais ACTIVE). Règles transcrites : {len(TR)}.\n\n')
    cnt = lambda k, v: sum(1 for r in R if r[k] == v)
    out.append('## Décompte\n\n| | Nombre |\n| --- | --- |\n')
    out.append(f'| Règles candidates | {len(R)} |\n')
    for k, vals in (('normative_force', sorted(FORCES)), ('evaluation', ['auto', 'partial', 'human', 'not_evaluable']),
                    ('breach_effect', sorted(e for e in EFFECTS if e) + [None])):
        for v in vals:
            c = cnt(k, v)
            if c:
                out.append(f'| {k} = {v if v is not None else "NULL (effet non établi)"} | {c} |\n')
    src = {}
    for r in R:
        s = 'SRGS (corps)' if '.A0' not in r['id'] else 'Annexe ' + r['id'].split('.')[3][1:]
        src[s] = src.get(s, 0) + 1
    for s in sorted(src):
        out.append(f'| source : {s} | {src[s]} |\n')
    out.append(f"| paramètres numériques ou catégoriels | {len(inv['parameters'])} |\n")
    out.append(f"| groupes d'essences nécessaires | {len(inv['species_groups'])} (BLOCKED : {sum(1 for g in inv['species_groups'] if g['status'] == 'BLOCKED')}) |\n")
    out.append('\n## Règles\n\nForme : SI … ALORS … SAUF … telle qu\'analysée dans l\'inventaire (valeurs candidates). Aucune règle n\'est ACTIVE. '
               'Pour une règle transcrite, la transcription retenue et ses divergences justifiées figurent dans la section suivante.\n\n')
    out.append('| ID | Titre | Document | Page | Force | Type | Effet si dépassement | SI | ALORS | SAUF | Paramètres | Évaluation | Ambiguïtés | Statut |\n')
    out.append('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |\n')
    pmap = {p['id']: p for p in P}
    for r in R:
        p0 = pmap[r['passages'][0]]
        pages = sorted({str(pmap[x]['file_page']) for x in r['passages']}, key=int)
        unless = r.get('unless', '')
        if r.get('exception_of'):
            unless = (unless + ' ' if unless else '') + '[exception de ' + ', '.join(x.split('.')[-1] for x in r['exception_of']) + ']'
        out.append('| ' + ' | '.join(esc(x) for x in [
            r['id'], r['title'], doc_label(man, p0['document']), ', '.join(pages), r['normative_force'], r['rule_kind'], r['breach_effect'] or 'NULL (non établi)',
            r['if'], r['then'], unless, ', '.join(r.get('parameters', [])), LABEL_EVAL[r['evaluation']],
            ', '.join(r.get('ambiguity_refs', [])),
            ('**transcrit ' + TR[r['id']][0] + '**' + (' — divergences tracées : ' + ', '.join(d['field'] for d in TR[r['id']][1].get('transcription_decisions', []))
                                                     if TR[r['id']][1].get('transcription_decisions') else '') if r['id'] in TR else 'candidat')
            + (' — BLOCKED (' + r['transcription_blocked'].split(' :')[0] + ')' if r.get('transcription_blocked') else '')]) + ' |\n')
    out.append('\n## Transcriptions retenues et divergences justifiées\n\n')
    if not TR:
        out.append('Aucune règle transcrite.\n')
    else:
        out.append('| ID | Lot | Effet transcrit | Évaluation transcrite | Champ divergent | Inventaire (candidat) | Transcription | Justification |\n'
                   '| --- | --- | --- | --- | --- | --- | --- | --- |\n')
        for rid in sorted(TR):
            b, t = TR[rid]
            ds = t.get('transcription_decisions') or [{'field': '—', 'inventory': '', 'transcribed': '', 'justification': 'aucune divergence'}]
            for d in ds:
                out.append('| ' + ' | '.join(esc(str(x)) for x in [rid, b, t.get('breach_effect') or 'NULL (effet non établi)', LABEL_EVAL[t['evaluation']],
                    d['field'], d.get('inventory') if d.get('inventory') is not None else 'NULL', d.get('transcribed') if d.get('transcribed') is not None else 'NULL',
                    d['justification']]) + ' |\n')
    out.append('\n## Paramètres\n\n| Nom | Valeur telle qu\'écrite | Type | Unité | Min | Max | Passage source | Règles |\n| --- | --- | --- | --- | --- | --- | --- | --- |\n')
    for p in inv['parameters']:
        mn = '' if p.get('min') is None else ('[' if p.get('min_inclusive') else ']') + str(p['min'])
        mx = '' if p.get('max') is None else str(p['max']) + (']' if p.get('max_inclusive') else '[')
        out.append('| ' + ' | '.join(esc(x) for x in [p['name'], p['value_as_written'], p['value_type'], p.get('unit') or ', '.join(p.get('category_values', [])),
                                                       mn, mx, p['passage'], ', '.join(x.split('.')[-1] for x in p['rules'])]) + ' |\n')
    out.append('\n## Groupes d\'essences nécessaires\n\n| Code proposé | Libellé tel qu\'écrit | Passage | Membres tels qu\'écrits | Liste ouverte | Statut | Motif |\n| --- | --- | --- | --- | --- | --- | --- |\n')
    for g in inv['species_groups']:
        out.append('| ' + ' | '.join(esc(x) for x in [g['code'], g['label_as_written'], g['passage'], '; '.join(g['members_as_written']),
                                                       'oui' if g.get('open_list') else 'non', g['status'], g['reason']]) + ' |\n')
    files['5C_REGISTRE_REGLES.md'] = ''.join(out)

    # Ambiguïtés
    out = [hdr, '# Étape 5C — Ambiguïtés, contradictions et points BLOCKED\n\n', meta['ambiguity_intro'], '\n\n']
    out.append(f"{len(inv['ambiguities'])} fiches, toutes **ouvertes** : aucune n'est tranchée par l'outil ni par l'IA.\n\n")
    for a in inv['ambiguities']:
        out.append(f"## {a['id']} — {a['title']}\n\n")
        out.append(f"- **Nature** : {a['kind']}\n- **Passages** : {', '.join(a['passages'])}\n- **Constat** : {a['description']}\n")
        out.append('- **Lectures possibles** :\n' + ''.join(f'  - {o}\n' for o in a['options']))
        out.append(f"- **Effet sur la transcription** : {a['impact']}\n")
        if a.get('pilot_handling'):
            out.append(f"- **Traitement dans le lot pilote T1 (sans trancher)** : {a['pilot_handling']}\n")
        out.append(f"- **Qui tranche** : {a['decision_by']}\n- **Statut** : {a['status']}\n\n")
    files['5C_AMBIGUITES.md'] = ''.join(out)
    return files


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd', choices=['check', 'render', 'selftest'])
    ap.add_argument('--lot', default='fr-bfc-srgs-2023')
    ap.add_argument('--data', default=str(ROOT / 'data/corpus'))
    a = ap.parse_args()
    if a.cmd == 'render':
        inv, man = load(a.lot)
        for name, text in render_all(inv, man).items():
            (DOCS / name).write_text(text, encoding='utf-8')
            print(f'écrit docs/step-5/{name}')
        return 0
    if a.cmd == 'selftest':
        return selftest(a.lot, Path(a.data))
    return check(a.lot, Path(a.data))


if __name__ == '__main__':
    sys.exit(main())
