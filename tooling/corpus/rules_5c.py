#!/usr/bin/env python3
"""Étape 5C : manifeste de règles d'un lot (T1, T2a…) → contrôles hors base → <lot>-load.sql déterministe.

Lots successifs : un manifeste déclare « depends_on » (manifestes antérieurs). Les objets d'un lot antérieur
(variables, citations, règles cibles de relations) sont RÉSOLUS par leur identifiant déterministe, jamais réémis ; les
espaces d'identifiants (UUIDv5 « <lot>-citation », « <lot>-variable », « <lot>-rule », « <lot>-version ») sont propres à
chaque lot, ceux de T1 (« t1-* ») sont figés. Un manifeste sans « depends_on » produit exactement la même sortie qu'avant
la généralisation (empreintes T1 figées : <lot>.t1.hashes.json).

Source : sources/corpus/rules/<lot>.<lot_pilote>.json (schéma corpus-rules-v1), adossé à l'inventaire 5C VALIDÉ
(sources/corpus/inventory/<lot>.5c.json), au registre des identifiants figés (<lot>.ids.json), au lot documentaire 5B
(sources/corpus/lots/<lot>.json) et aux fichiers officiels verrouillés (data/corpus, SHA-256 contre le verrou).

Sous-commandes
  prepare   sans réseau : vérifie le manifeste (voir REFUS ci-dessous), résout chaque citation sur UNE page exactement
            (même normalisation que 5B, aucune tolérance ajoutée), écrit <out>/<lot>-load.sql, <out>/<lot>-resolved.json
            et <out>/<lot>-hash-input.json (contenu des versions pour le calcul TypeScript de l'empreinte).
  selftest  altère une copie du manifeste ; chaque altération doit être REFUSÉE par prepare (code 1).
REFUS (code 1) : identifiant non figé ou retiré ; règle absente de l'inventaire ou marquée BLOCKED (AMB-11) ; famille
autre que regulatory ; statut autre que candidate ; énoncé hors encadré « Limites » ou bloc « Règles à respecter » ;
citation introuvable, sur plusieurs pages ou sans sa page imprimée ; valeur telle qu'écrite absente de la citation ;
paramètre-opérande à deux bornes ; valeur numérique dans une condition ; variable ou paramètre non déclaré ; grandeurs
incompatibles ; effet hors vocabulaire contrôlé (@foret/rule-corpus) ; effet sans citation « effect » ; ambiguïté de
l'inventaire supprimée ; évaluation plus automatique que l'inventaire sans justification ; « auto » avec une variable
manuelle ; groupe d'essences ; valeur par défaut d'une variable ; exception vers une règle hors lot ; territoire ou
période autres que ceux du document ; objet d'un lot antérieur réémis ; énoncé de tableau sans preuve visuelle
archivée de son appartenance au bloc « Règles à respecter » ; borne stricte / large contraire au texte tel qu'écrit ;
borne absente de la valeur telle qu'écrite.
Lot T2c (clés optionnelles, absentes des manifestes antérieurs, dont la sortie reste identique octet pour octet) :
« additional_statement_citations » (même énoncé répété dans plusieurs encadrés, rôle statement, chacune contrôlée comme
la citation d'énoncé) ; « parameter_policy » = « categorical_sourced_only » (aucun paramètre numérique, chaque catégorie
recopiée de sa citation, aucune relation documentaire, aucune constante ni opérateur hors grammaire 0016 dans les
conditions, aucune migration postérieure à 0019 ; effet attention_conseil ⇔ effet attention_conseil de l'inventaire,
aucune divergence vers ou depuis cet effet, même tracée).
La sémantique de déclencheur de revue (REVIEW_REQUIRED) découle UNIQUEMENT de l'effet persisté et hashé
attention_conseil : tout champ « review_trigger » (drapeau non persisté) est refusé.
Codes : 0 OK ; 1 refus ; 3 fichier absent (BLOCKED_BY_ENVIRONMENT, jamais PASS).
"""
from __future__ import annotations

import argparse
import copy
import hashlib
import json
import re
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corpus_lot as cl  # noqa: E402

ROOT = cl.ROOT
RULES_DIR = ROOT / 'sources/corpus/rules'
INV_DIR = ROOT / 'sources/corpus/inventory'
UNITS_TS = ROOT / 'packages/units/src/catalog.ts'
CONTENT_TS = ROOT / 'packages/rule-corpus/src/content.ts'
EVAL_RANK = {'auto': 0, 'partial': 1, 'human': 2, 'not_evaluable': 3}
STATEMENT_BLOCKS = ('Limites', 'Règles à respecter')
# Champs sémantiques suivis entre l'inventaire (candidat) et le manifeste (transcription retenue).
TRACKED = ('breach_effect', 'normative_force', 'rule_kind', 'evaluation', 'exception_of', 'ambiguity_refs')
DOC_RELATIONS = {'refines'}   # relations documentaires NON exécutables (aucune levée de règle)


def tracked_value(r: dict, f: str):
    v = r.get(f)
    if f in ('exception_of', 'ambiguity_refs'):
        return sorted(v or [])
    return v


def tracked_norm(v, f: str):
    return sorted(v or []) if f in ('exception_of', 'ambiguity_refs') else v


def prior_manifests(manifest: dict) -> list[tuple[str, dict]]:
    """Manifestes antérieurs déclarés par « depends_on » (ordre conservé), avec leur préfixe d'identifiants."""
    out = []
    for f in manifest.get('depends_on', []):
        m = json.loads((RULES_DIR / f).read_text(encoding='utf-8'))
        out.append((m['batch'].lower(), m))
    return out


def bound_errors(p: dict) -> list[str]:
    """Bornes d'un paramètre quantité contre sa valeur telle qu'écrite : la borne doit figurer dans le texte, et
    l'inclusivité doit suivre les marqueurs explicites du texte (aucun marqueur → aucune présomption contrôlée)."""
    if p['value_type'] != 'quantity':
        return []
    w = p['value_as_written'].replace('\u202f', ' ').replace('\xa0', ' ')
    nums = [float(x.replace(',', '.')) for x in re.findall(r'\d+(?:[.,]\d+)?', w)]
    errs = []
    for b in ('min', 'max'):
        if p[b] is not None and float(p[b]) not in nums:
            errs.append(f"borne {b} {p[b]} absente de « {p['value_as_written']} »")
    low = w.lower()
    rng = len(nums) >= 2 and re.search(r'\d\s*(à|et)\s*\d', low)
    excl_max = re.search(r'<(?!=)', w) or low.startswith('inférieure à') or 'moins de' in low
    incl_max = '≤' in w or "jusqu'" in low.replace('’', "'") or 'maximal' in low or 'excéder' in low or (rng and p['max'] is not None)
    excl_min = re.search(r'>(?!=)', w) or low.startswith('supérieure à')
    incl_min = '≥' in w or 'au moins' in low or 'à partir de' in low or (rng and p['min'] is not None)
    if p['max'] is not None:
        if excl_max and p['max_inclusive'] is not False:
            errs.append(f"borne stricte « {p['value_as_written']} » transcrite large (max_inclusive)")
        elif incl_max and not excl_max and p['max_inclusive'] is not True:
            errs.append(f"borne large « {p['value_as_written']} » transcrite stricte (max_inclusive)")
    if p['min'] is not None:
        if excl_min and p['min_inclusive'] is not False:
            errs.append(f"borne stricte « {p['value_as_written']} » transcrite large (min_inclusive)")
        elif incl_min and not excl_min and p['min_inclusive'] is not True:
            errs.append(f"borne large « {p['value_as_written']} » transcrite stricte (min_inclusive)")
    return errs


def unit_kinds() -> dict[str, str]:
    return dict(re.findall(r"\{ code: '([a-z0-9_]+)', kind: '([a-z_]+)'", UNITS_TS.read_text(encoding='utf-8')))


def breach_effects() -> list[str]:
    m = re.search(r'BREACH_EFFECTS = \[(.*?)\] as const', CONTENT_TS.read_text(encoding='utf-8'), re.S)
    return re.findall(r"'([a-z_]+)'", m.group(1))


def numeric_nodes(x, path='$') -> list[str]:
    if isinstance(x, bool) or x is None or isinstance(x, str):
        return []
    if isinstance(x, (int, float)):
        return [path]
    if isinstance(x, list):
        return [p for i, v in enumerate(x) for p in numeric_nodes(v, f'{path}[{i}]')]
    return [p for k, v in x.items() for p in numeric_nodes(v, f'{path}.{k}')]


class Refus(Exception):
    pass


def check_condition(c, rule: dict, variables: dict, kinds: dict, errs: list[str], path='$') -> tuple[str, str | None]:
    """Contrôle de grammaire et de types (sous-ensemble de corpus.check_condition). Renvoie (type, grandeur)."""
    params = {p['name']: p for p in rule['parameters']}

    def operand(o, p):
        if not isinstance(o, dict) or len(o) != 1:
            errs.append(f'{p} : opérande attendu')
            return ('?', None)
        k = next(iter(o))
        if k == 'var':
            v = variables.get(o['var'])
            if v is None:
                errs.append(f"{p} : variable non déclarée {o['var']}")
                return ('?', None)
            return (v['value_type'], kinds.get(v['canonical_unit']) if v['canonical_unit'] else None)
        if k == 'param':
            q = params.get(o['param'])
            if q is None:
                errs.append(f"{p} : paramètre non déclaré {o['param']}")
                return ('?', None)
            if q['value_type'] == 'quantity' and (q['min'] is None) == (q['max'] is None):
                errs.append(f"{p} : paramètre {o['param']} utilisé comme valeur avec zéro ou deux bornes")
            return (q['value_type'], kinds.get(q['unit']) if q['unit'] else None)
        errs.append(f'{p} : opérande non pris en charge ({k})')
        return ('?', None)

    if not isinstance(c, dict):
        errs.append(f'{path} : objet attendu')
        return ('?', None)
    keys = ','.join(sorted(c))
    if keys in ('and', 'or'):
        if not isinstance(c[keys], list) or len(c[keys]) < 2:
            errs.append(f'{path} : {keys} exige au moins deux conditions')
        for i, x in enumerate(c[keys] if isinstance(c[keys], list) else []):
            check_condition(x, rule, variables, kinds, errs, f'{path}.{keys}[{i}]')
    elif keys == 'not':
        check_condition(c['not'], rule, variables, kinds, errs, f'{path}.not')
    elif keys == 'cmp,left,right':
        l, r = operand(c['left'], path + '.left'), operand(c['right'], path + '.right')
        if c['cmp'] not in ('<', '<=', '=', '>=', '>', '<>'):
            errs.append(f'{path} : comparateur inconnu')
        if l[0] != r[0] or (l[0] == 'quantity' and (l[1] is None or l[1] != r[1])):
            errs.append(f'{path} : types ou grandeurs incompatibles {l} / {r}')
        if l[0] == 'category' and c['cmp'] not in ('=', '<>'):
            errs.append(f'{path} : ordre sur une catégorie')
    elif keys == 'between,high,low':
        x, lo, hi = operand(c['between'], path), operand(c['low'], path), operand(c['high'], path)
        if not (x[0] == lo[0] == hi[0] == 'quantity' and x[1] is not None and x[1] == lo[1] == hi[1]):
            errs.append(f'{path} : between sur des grandeurs incompatibles')
    elif keys == 'in,set':
        x, s = operand(c['in'], path + '.in'), operand(c['set'], path + '.set')
        if x[0] != 'category' or s[0] != 'category':
            errs.append(f'{path} : in exige une variable et un paramètre catégoriels')
    elif keys == 'is_known':
        operand(c['is_known'], path + '.is_known')
    else:
        errs.append(f'{path} : opérateur inconnu ({keys})')
    return ('boolean', None)


def vars_of(c) -> set[str]:
    if isinstance(c, dict):
        return ({c['var']} if set(c) == {'var'} else set()).union(*[vars_of(v) for v in c.values()]) if c else set()
    if isinstance(c, list):
        return set().union(*[vars_of(v) for v in c]) if c else set()
    return set()


def note_of(r: dict) -> str:
    return (f"[5C-{r.get('_batch', 'T1')}] Règle candidate, NON validée juridiquement. Évaluation : {r['evaluation']}. "
            f"Ambiguïtés ouvertes : {', '.join(r['ambiguity_refs']) or 'aucune'}. "
            f"SI {r['if']} ALORS {r['then']}" + (f" SAUF {r['unless']}" if r.get('unless') else '') + f". Lecture : {r['interpretation']}")


def prepare(manifest: dict, data: Path, out: Path | None, quiet: bool = False) -> int:
    L = manifest['lot']
    errs: list[str] = []
    inv = json.loads((INV_DIR / manifest['inventory']).read_text(encoding='utf-8'))
    ids = json.loads((INV_DIR / f'{L}.ids.json').read_text(encoding='utf-8'))
    lot = cl.load_lot(L, cl.LOTS_DIR)
    lock = cl.read_lock(cl.LOCK)['files']
    kinds = unit_kinds()
    effects = breach_effects()
    inv_rules = {r['id']: r for r in inv['rules']}
    inv_pass = {p['id']: p for p in inv['passages']}
    inv_amb = {a['id'] for a in inv['ambiguities']}
    docs = {d['key']: d for d in lot['documents']}
    files = {f['key']: f for f in lot['files']}
    pfx = manifest['batch'].lower()
    prior = prior_manifests(manifest)
    ext_cits = {c['key']: (bp, c) for bp, pm in prior for c in pm['citations']}
    ext_vars = {v['code']: (bp, v) for bp, pm in prior for v in pm['variables']}
    ext_rules = {r['id']: bp for bp, pm in prior for r in pm['rules']}
    if pfx in {bp for bp, _ in prior} or not re.match(r'^t\d+[a-z]?$', pfx):
        errs.append(f"lot {manifest['batch']} : préfixe d'identifiants « {pfx} » invalide ou déjà utilisé par un lot antérieur")
    for bp, pm in prior:
        if pm['lot'] != L:
            errs.append(f"dépendance {bp} : autre lot documentaire")

    if manifest.get('schema') != 'corpus-rules-v1':
        errs.append('schéma de manifeste inconnu')
    if manifest.get('territory') != 'document_default' or manifest.get('effective_from') != 'document_in_force_from':
        errs.append('territoire et période doivent être ceux du document source (aucune autre valeur en T1)')
    # Fichiers et texte -------------------------------------------------------------------------------------------
    pages: dict[str, list[str]] = {}
    for c in manifest['citations']:
        d = docs.get(c['document'])
        if d is None or not d.get('file'):
            errs.append(f"citation {c['key']} : document {c['document']} sans fichier dans le lot")
            continue
        fk = d['file']
        if fk not in pages:
            p = cl.file_path(data, lot, files[fk])
            st = cl.check_file(p, lock.get(fk))
            if st == 'MISSING':
                if not quiet:
                    print(f'BLOCKED fichier absent : {p}', file=sys.stderr)
                return 3
            if st != 'VERIFIED':
                errs.append(f'{fk} : {st}')
                pages[fk] = []
                continue
            if str(p) not in _PAGES:            # même fichier vérifié : extraction mise en cache (auto-contrôles)
                _PAGES[str(p)] = cl.pdf_pages(p)
            pages[fk] = _PAGES[str(p)]
    cits = {}
    for c in manifest['citations']:
        if c['key'] in cits:
            errs.append(f"citation {c['key']} en double")
        if c['key'] in ext_cits:
            errs.append(f"citation {c['key']} déjà définie par le lot {ext_cits[c['key']][0]} : la réutiliser, ne pas la réémettre")
        cits[c['key']] = c
        ip = inv_pass.get(c['passage'])
        if ip is None:
            errs.append(f"citation {c['key']} : passage {c['passage']} absent de l'inventaire")
            continue
        if ip['file_page'] != c['file_page'] or ip['document'] != c['document']:
            errs.append(f"citation {c['key']} : page ou document différent du passage {c['passage']}")
        pg = pages.get(docs[c['document']]['file'], [])
        hits = cl.find_pages(pg, c['expect_text']) if pg else []
        if hits != [c['file_page']]:
            errs.append(f"citation {c['key']} : texte trouvé sur {hits} (attendu : page {c['file_page']} seule)")
        elif c.get('printed_page') and not re.search(rf"(?<!\d){re.escape(c['printed_page'])}(?!\d)", pg[c['file_page'] - 1]):
            errs.append(f"citation {c['key']} : page imprimée {c['printed_page']} absente")
    own_cits = dict(cits)
    for k, (bp, c) in ext_cits.items():
        cits.setdefault(k, c)
    # Variables --------------------------------------------------------------------------------------------------
    variables = {code: v for code, (bp, v) in ext_vars.items()}
    for v in manifest['variables']:
        if v['code'] in ext_vars:
            errs.append(f"variable {v['code']} déjà définie par le lot {ext_vars[v['code']][0]} : la réutiliser, ne pas la réémettre")
        variables[v['code']] = v
        if 'default' in v or 'default_value' in v:
            errs.append(f"variable {v['code']} : valeur par défaut interdite (une donnée inconnue reste inconnue)")
        if v['value_type'] not in ('quantity', 'category'):
            errs.append(f"variable {v['code']} : type {v['value_type']} non comparable dans la grammaire 5A")
        if v['value_type'] == 'quantity' and v.get('canonical_unit') not in kinds:
            errs.append(f"variable {v['code']} : unité inconnue")
        if v['origin'] not in ('manual_input', 'inventory_metric', 'property_attribute', 'stand_attribute'):
            errs.append(f"variable {v['code']} : origine inconnue")
        if v.get('citation') and v['citation'] not in cits:
            errs.append(f"variable {v['code']} : citation inconnue")
        for a in v.get('ambiguity_refs', []):
            if a not in inv_amb:
                errs.append(f"variable {v['code']} : ambiguïté {a} inconnue")
    # Règles -----------------------------------------------------------------------------------------------------
    rules = {}
    for r in manifest['rules']:
        rid = r['id']
        rules[rid] = r
        ir = inv_rules.get(rid)
        if rid not in ids['assigned'] or rid in ids.get('retired', {}):
            errs.append(f'{rid} : identifiant non figé ou retiré')
        if rid in ext_rules:
            errs.append(f'{rid} : déjà transcrite par le lot {ext_rules[rid]}')
        if ir is None:
            errs.append(f"{rid} : absent de l'inventaire validé")
            continue
        if ir.get('transcription_blocked'):
            errs.append(f"{rid} : marqué BLOCKED dans l'inventaire ({ir['transcription_blocked'].split(' :')[0]})")
        if r.get('family', 'regulatory') != 'regulatory' or ir['family'] != 'regulatory':
            errs.append(f'{rid} : famille autre que regulatory')
        if r.get('status', 'candidate') != 'candidate':
            errs.append(f'{rid} : statut {r.get("status")} interdit (DRAFT / candidate seulement)')
        sc = cits.get(r['statement_citation'])
        if sc is None:
            errs.append(f'{rid} : citation d\'énoncé inconnue')
        else:
            if sc['passage'] not in ir['passages']:
                errs.append(f"{rid} : citation d'énoncé hors des passages de la règle")
            loc = inv_pass.get(sc['passage'], {}).get('locator', '')
            ev = manifest.get('block_evidence', {}).get(sc['passage'])
            ev_ok = False
            if ev is not None and not any(b in loc for b in STATEMENT_BLOCKS):
                f_ = ROOT / ev.get('evidence', '')
                ev_ok = (ev.get('block') in STATEMENT_BLOCKS and str(ev.get('note', '')).strip() != '' and f_.is_file()
                         and hashlib.sha256(f_.read_bytes()).hexdigest() == ev.get('evidence_sha256'))
                if not ev_ok:
                    errs.append(f"{rid} : preuve visuelle de bloc invalide pour {sc['passage']} (fichier, empreinte, bloc ou note)")
            if (not any(b in loc for b in STATEMENT_BLOCKS) and not ev_ok) or 'indispensables' in loc:
                errs.append(f"{rid} : énoncé hors encadré « Limites » / bloc « Règles à respecter » ({loc}) — AMB-01 / AMB-11")
        for k in r.get('additional_statement_citations', []):
            ac = cits.get(k)
            if ac is None:
                errs.append(f"{rid} : citation d'énoncé supplémentaire {k} inconnue")
                continue
            if ac['passage'] not in ir['passages']:
                errs.append(f"{rid} : citation d'énoncé supplémentaire {k} hors des passages de la règle")
            aloc = inv_pass.get(ac['passage'], {}).get('locator', '')
            if not any(b in aloc for b in STATEMENT_BLOCKS) or 'indispensables' in aloc:
                errs.append(f"{rid} : citation d'énoncé supplémentaire {k} hors encadré « Limites » / bloc « Règles à respecter » ({aloc}) — AMB-01 / AMB-11")
        if 'review_trigger' in r:
            errs.append(f"{rid} : champ review_trigger interdit (non persisté, hors empreinte) : la sémantique de revue découle de l'effet attention_conseil")
        eff = r.get('breach_effect')
        if eff is not None and eff not in effects:
            errs.append(f'{rid} : effet {eff} hors vocabulaire contrôlé')
        if eff is not None and not r.get('effect_citations'):
            errs.append(f'{rid} : effet {eff} sans citation de rôle « effect »')
        if eff is None and r.get('effect_citations'):
            errs.append(f'{rid} : citation « effect » sans effet')
        for k in r.get('effect_citations', []):
            if k not in cits:
                errs.append(f'{rid} : citation d\'effet {k} inconnue')
        if numeric_nodes(r['condition']):
            errs.append(f"{rid} : valeur numérique dans la condition {numeric_nodes(r['condition'])}")
        check_condition(r['condition'], r, variables, kinds, (ce := []))
        errs.extend(f'{rid} : {e}' for e in ce)
        used = {x['param'] for x in json_walk(r['condition']) if isinstance(x, dict) and set(x) == {'param'}}
        for p in r['parameters']:
            if p['name'] not in used:
                errs.append(f"{rid} : paramètre {p['name']} non utilisé par la condition")
            c = cits.get(p['citation'])
            if c is None:
                errs.append(f"{rid} : paramètre {p['name']} sans citation connue")
                continue
            if cl.norm(p['value_as_written']) not in cl.norm(c['expect_text']):
                errs.append(f"{rid} : paramètre {p['name']} — « {p['value_as_written']} » absent de la citation {c['key']}")
            for cv in p.get('category_values') or []:
                if cl.norm(cv) not in cl.norm(c['expect_text']):
                    errs.append(f"{rid} : catégorie « {cv} » absente de la citation {c['key']}")
            if p['value_type'] == 'quantity' and p['unit'] not in kinds:
                errs.append(f"{rid} : paramètre {p['name']} — unité inconnue")
            errs.extend(f"{rid} : paramètre {p['name']} — {e}" for e in bound_errors(p))
        # Divergences inventaire (candidat) → manifeste (transcription) : refusées sauf décision justifiée -----------
        decided = {d.get('field'): d for d in r.get('transcription_decisions', [])}
        for d in r.get('transcription_decisions', []):
            if d.get('field') not in TRACKED or not str(d.get('justification', '')).strip():
                errs.append(f"{rid} : décision de transcription invalide {d.get('field')} (champ suivi et justification requis)")
        diverged = set()
        for f in TRACKED:
            inv_v, man_v = tracked_value(ir, f), tracked_value(r, f)
            if f == 'ambiguity_refs':
                lost = sorted(set(inv_v) - set(man_v))
                if not lost:
                    continue
                inv_v, man_v = sorted(inv_v), sorted(man_v)
            if inv_v == man_v:
                continue
            diverged.add(f)
            d = decided.get(f)
            if d is None:
                errs.append(f"{rid} : divergence non justifiée sur {f} (inventaire {inv_v!r} → transcription {man_v!r})"
                            + (' — ambiguïtés de l\'inventaire supprimées' if f == 'ambiguity_refs' else ''))
            elif tracked_norm(d.get('inventory'), f) != inv_v or tracked_norm(d.get('transcribed'), f) != man_v:
                errs.append(f"{rid} : décision sur {f} ne correspond pas aux valeurs réelles (inventaire {inv_v!r}, transcription {man_v!r})")
        for f in set(decided) - diverged:
            errs.append(f"{rid} : décision de transcription sur {f} sans divergence (décision périmée)")
        for a in r['ambiguity_refs']:
            if a not in inv_amb:
                errs.append(f'{rid} : ambiguïté {a} inconnue')
        if r['evaluation'] not in EVAL_RANK:
            errs.append(f'{rid} : évaluation inconnue')
        for k in r.get('definition_citations', []) + r.get('scope_citations', []):
            if k not in cits:
                errs.append(f"{rid} : citation de définition ou de portée {k} inconnue")
        for dr in r.get('documentary_relations', []):
            if dr.get('kind') not in DOC_RELATIONS:
                errs.append(f"{rid} : relation documentaire {dr.get('kind')} interdite (seulement {sorted(DOC_RELATIONS)}, sans effet de levée)")
            if dr.get('to') not in [x['id'] for x in manifest['rules']] and dr.get('to') not in ext_rules:
                errs.append(f"{rid} : relation documentaire vers {dr.get('to')}, hors du lot et des lots antérieurs")
            if not str(dr.get('note', '')).strip():
                errs.append(f"{rid} : relation documentaire sans note")
        manual = [v for v in vars_of(r['condition']) if variables.get(v, {}).get('origin') == 'manual_input']
        if r['evaluation'] == 'auto' and manual:
            errs.append(f'{rid} : « auto » impossible avec des variables manuelles {sorted(manual)}')
        if r.get('species_groups') or r.get('species'):
            errs.append(f'{rid} : essences ou groupes interdits en T1 (groupes non résolus, M5)')
        for t in r.get('exception_of', []):
            if t not in [x['id'] for x in manifest['rules']] and t not in ext_rules:
                errs.append(f'{rid} : exception vers {t}, hors du lot et des lots antérieurs')
        # Garde de portée déclarée : l'exception doit contraindre elle-même les variables de la règle de base qu'elle ne
        # doit jamais lever au-delà de sa fenêtre (ex. R0357 : rotation_coupe_prevue, pour ne jamais lever la borne haute).
        g = r.get('exception_scope_guard')
        if g is not None:
            targets = [x for x in manifest['rules'] if x['id'] in r.get('exception_of', [])]
            targets += [x for _, pm in prior for x in pm['rules'] if x['id'] in r.get('exception_of', [])]
            for v in g.get('variables', []):
                if v not in vars_of(r['condition']):
                    errs.append(f"{rid} : garde de portée d'exception — {v} absente de la condition de l'exception")
                if not any(v in vars_of(x['condition']) for x in targets):
                    errs.append(f"{rid} : garde de portée d'exception — {v} n'est pas lue par la règle de base")
            if not str(g.get('note', '')).strip():
                errs.append(f"{rid} : garde de portée d'exception sans note")
    for x in manifest.get('excluded_candidates', []):
        if x['id'] not in ids['assigned']:
            errs.append(f"exclusion {x['id']} : identifiant non figé")
        if x['id'] in rules:
            errs.append(f"{x['id']} à la fois transcrite et exclue")
        # Une exclusion motivée par une ambiguïté doit citer une fiche existante, rattachée au candidat exclu.
        for a in sorted(set(re.findall(r'AMB-\d{2}', x.get('reason', '')))):
            if a not in inv_amb:
                errs.append(f"exclusion {x['id']} : ambiguïté {a} citée dans le motif mais inexistante dans l'inventaire")
            elif a not in inv_rules.get(x['id'], {}).get('ambiguity_refs', []):
                errs.append(f"exclusion {x['id']} : ambiguïté {a} citée dans le motif mais non rattachée au candidat dans l'inventaire")
    if manifest.get('parameter_policy') is not None:
        errs.extend(policy_errors(manifest, inv_rules))
    LAST_ERRS[:] = errs
    if errs:
        if not quiet:
            print('\n'.join('REFUS ' + e for e in errs), file=sys.stderr)
        return 1
    if out is None:
        return 0
    write_outputs(manifest, lot, out, prior)
    return 0


def policy_errors(manifest: dict, inv_rules: dict | None = None) -> list[str]:
    """Politique de paramètres d'un lot (T2c : « categorical_sourced_only »). Les catégories sont déjà contrôlées contre
    leur citation par prepare ; ici : aucun paramètre numérique, aucune borne, au moins une catégorie, aucune relation
    documentaire, aucune constante (nombre, booléen, null, clé hors grammaire) dans les conditions, aucune migration > 0019
    touchant le périmètre figé de 5C (perimeter_violations)."""
    errs = []
    if manifest.get('parameter_policy') != 'categorical_sourced_only':
        return [f"politique de paramètres inconnue : {manifest.get('parameter_policy')}"]
    keys_ok = {'and', 'or', 'not', 'in', 'set', 'var', 'param', 'is_known', 'cmp', 'left', 'right', 'between', 'low', 'high'}
    for r in manifest['rules']:
        rid = r['id']
        for p in r['parameters']:
            if p['value_type'] != 'category':
                errs.append(f"{rid} : paramètre {p['name']} non catégoriel (politique categorical_sourced_only : aucun paramètre numérique)")
            if any(p.get(k) is not None for k in ('min', 'max', 'min_inclusive', 'max_inclusive', 'unit')):
                errs.append(f"{rid} : paramètre {p['name']} porte une borne ou une unité (politique categorical_sourced_only)")
            if not p.get('category_values'):
                errs.append(f"{rid} : paramètre {p['name']} sans catégorie recopiée de la source")
            if not p.get('citation'):
                errs.append(f"{rid} : paramètre {p['name']} sans citation")
        if r.get('documentary_relations'):
            errs.append(f"{rid} : relation documentaire interdite dans ce lot (aucune n'est sourcée)")
        # attention_conseil porte la sémantique de déclencheur de revue : jamais obtenu ni retiré par une décision.
        inv_eff = (inv_rules or {}).get(rid, {}).get('breach_effect')
        if (r.get('breach_effect') == 'attention_conseil') != (inv_eff == 'attention_conseil'):
            errs.append(f"{rid} : effet {r.get('breach_effect')} ≠ classe de l'inventaire ({inv_eff}) : attention_conseil ⇔ déclencheur de revue, "
                        "aucune divergence vers ou depuis cet effet")
        for x in json_walk(r['condition']):
            if isinstance(x, bool) or x is None:
                errs.append(f"{rid} : constante {x!r} dans la condition (aucun booléen de règle)")
            elif isinstance(x, dict):
                bad = sorted(set(x) - keys_ok)
                if bad:
                    errs.append(f"{rid} : clé hors grammaire 0016 dans la condition {bad} (aucun is_true, aucune constante)")
    # Garde de dépôt : aucune migration postérieure à la baseline 5C ne touche le périmètre figé de 5C.
    for v in perimeter_violations():
        errs.append(f"migration postérieure à 0019 touchant le périmètre figé 5C : {v}")
    return errs


# Périmètre figé de 5C (garde de dépôt) ------------------------------------------------------------------------------
# Baseline historique : les migrations 0001 à 0019 (5C clos sur 0019). Les migrations de numéro > 0019 sont des
# évolutions ultérieures du projet : AUTORISÉES, sauf si elles touchent le périmètre figé de 5C, dérivé de la baseline
# (aucun nom de migration ultérieure n'est connu ici) :
#   P1 schéma corpus : toute occurrence du mot « corpus » hors commentaire (corpus.x, "corpus".x, SCHEMA corpus,
#      search_path contenant corpus, nom de schéma dans une chaîne dynamique) ;
#   P2 objets hors schéma corpus CRÉÉS par une migration de la baseline qui crée aussi des objets corpus
#      (ex. ref.species_group) : toute occurrence, qualifiée ou non ;
#   P3 dépendances externes de ces migrations (tables citées par REFERENCES, fonctions appelées, ex. core.organization,
#      ref.territory, app.current_org_id) : suppression, renommage, modification ou suppression de colonne ou de
#      contrainte, désactivation de RLS ou de trigger, suppression de politique, redéfinition de fonction, et
#      UPDATE / DELETE / TRUNCATE ; l'usage et l'ajout (ADD COLUMN, INSERT, REFERENCES vers elles) restent permis.
# Analyse textuelle volontairement simple (commentaires retirés, guillemets d'identifiant ignorés, insensible à la
# casse), pas un analyseur SQL : une évasion délibérée (nom construit par concaténation) relève des empreintes figées
# F1–F3 et des contrôles 5C en base, qui restent la seconde ligne de défense. Aucune dérogation n'est prévue :
# modifier le périmètre 5C exige un lot dédié qui révise explicitement ce garde-fou. Seule révision à ce jour : le lot
# de sécurité 5D-S1 (exception nominative épinglée PERIMETER_5C_EXCEPTIONS ci-dessous).
BASELINE_5C_LAST = 19
MIGRATIONS_DIR = ROOT / 'packages/db/migrations'

# Révision explicite du garde-fou par le lot de sécurité 5D-S1 (décision de l'utilisateur du 2026-10-09) : exception
# STRICTEMENT NOMINATIVE, épinglée par l'empreinte SHA-256 du fichier exact. Motif : 0030_corpus_access_scope.sql corrige
# une fuite de contenu inter-organisations (fonctions SECURITY DEFINER de lecture du corpus exécutables par l'application,
# réponses de corpus.review et des déclencheurs d'écriture) ; elle ne modifie ni données, ni règles, ni politiques RLS,
# ni empreintes figées (F1–F3 inchangées). Conditions : (1) le garde-fou reste actif pour toute autre migration ; (2) toute
# modification du contenu de 0030 invalide l'exception (refus « exception 5D-S1 invalidée ») ; (3) le même contenu sous un
# autre nom reste refusé ; (4) toute nouvelle migration touchant le corpus exige une nouvelle décision explicite.
# Documentation : docs/step-5/5D_S1_SECURITE_TRANSVERSALE.md. Auto-contrôles : TC14h, TC14i (refus), TC14j (acceptation).
# Deuxième exception nominative (décision N1-Q4 de l'utilisateur, 2026-12-11, 9 h 03 Paris : « vasy ») :
# 0045_species_combes_additions.sql (lot 4C-D6) n'insère que dans ref.species et ref.species_name ; le motif P2
# « ref.species_group » n'y est atteint que par le nom de la colonne species_group de ref.species dans la liste de colonnes
# de l'INSERT (faux positif). Mêmes conditions que 0030 : nom exact, empreinte exacte, toute autre migration refusée.
PERIMETER_5C_EXCEPTIONS = {
    '0030_corpus_access_scope.sql': 'eb88c4b277148743aabcbf394d21efa3d9de8361355e76d7834c0b6b6965b5ea',
    '0045_species_combes_additions.sql': 'e25fd2fb126878a3e68311be85d35076e534a8f160c2349f826b68572a5e34c8',
}
# Exceptions temporaires des seuls auto-contrôles (jamais persistées, vidées en fin d'auto-contrôle).
_SELFTEST_EXCEPTIONS: dict[str, str] = {}


def _sql_code(text: str) -> str:
    """Texte SQL sans commentaires (-- et /* */), guillemets d'identifiant retirés, en minuscules."""
    text = re.sub(r'/\*.*?\*/', ' ', text, flags=re.S)
    text = re.sub(r'--[^\n]*', ' ', text)
    return text.replace('"', '').lower()


def _mig_no(name: str) -> int | None:
    m = re.match(r'^(\d{4})', name)
    return int(m.group(1)) if m else None


def perimeter_5c(mig_dir: Path = MIGRATIONS_DIR) -> tuple[set[str], set[str], set[str]]:
    """(P2 objets créés, P3 relations dépendantes, P3 fonctions dépendantes), dérivés des migrations de la baseline."""
    created, rels, funcs = set(), set(), set()
    for f in sorted(mig_dir.glob('*.sql')):
        n = _mig_no(f.name)
        if n is None or n > BASELINE_5C_LAST:
            continue
        code = _sql_code(f.read_text(encoding='utf-8'))
        if not re.search(r'\bcorpus\.', code):
            continue
        for m in re.finditer(r'\bcreate\s+(?:or\s+replace\s+)?(?:table|view|function|procedure|type|domain|sequence)\s+(?:if\s+not\s+exists\s+)?([a-z_]+)\.([a-z_][a-z0-9_]*)', code):
            if m.group(1) != 'corpus':
                created.add(f'{m.group(1)}.{m.group(2)}')
        for m in re.finditer(r'\breferences\s+([a-z_]+)\.([a-z_][a-z0-9_]*)', code):
            if m.group(1) != 'corpus':
                rels.add(f'{m.group(1)}.{m.group(2)}')
        for m in re.finditer(r'\b(app|core|ref|gov|audit|geo|inv)\.([a-z_][a-z0-9_]*)\s*\(', code):
            funcs.add(f'{m.group(1)}.{m.group(2)}')
    funcs -= rels
    return created, rels - created, funcs - created


def migration_perimeter_hits(code: str, created: set[str], rels: set[str], funcs: set[str]) -> list[str]:
    """Motifs du périmètre figé 5C touchés par un texte de migration (déjà passé par _sql_code)."""
    hits = []
    if re.search(r'\bcorpus\b', code):
        hits.append('P1 schéma corpus')
    for o in sorted(created):
        bare = o.split('.', 1)[1]
        if re.search(rf'\b{re.escape(o)}\b', code) or re.search(rf'(?<![.\w]){re.escape(bare)}\b', code):
            hits.append(f'P2 {o}')
    for o in sorted(rels):
        q = re.escape(o)
        if (re.search(rf'\b(drop|truncate)\s+(?:table|view|materialized\s+view)?\s*(?:if\s+exists\s+)?[^;]*\b{q}\b', code)
                or re.search(rf'\balter\s+table\s+(?:only\s+)?(?:if\s+exists\s+)?{q}\b[^;]*\b(drop|rename|alter\s+column|alter\s+constraint|disable|no\s+force|set\s+schema|owner\s+to)\b', code)
                or re.search(rf'\bdrop\s+(?:policy|trigger)\s+[^;]*\bon\s+{q}\b', code)
                or re.search(rf'\b(update|delete\s+from)\s+(?:only\s+)?{q}\b', code)):
            hits.append(f'P3 {o}')
    for o in sorted(funcs):
        if re.search(rf'\b(create\s+or\s+replace|alter|drop)\s+(function|procedure)\s+(?:if\s+exists\s+)?{re.escape(o)}\s*\(', code):
            hits.append(f'P3 {o}()')
    return hits


def perimeter_violations(mig_dir: Path = MIGRATIONS_DIR) -> list[str]:
    """Migrations de numéro > 0019 qui touchent le périmètre figé de 5C, avec le motif touché."""
    created, rels, funcs = perimeter_5c(mig_dir)
    exceptions = {**PERIMETER_5C_EXCEPTIONS, **_SELFTEST_EXCEPTIONS}
    out = []
    for f in sorted(mig_dir.glob('*.sql')):
        n = _mig_no(f.name)
        if n is None or n <= BASELINE_5C_LAST:
            continue
        hits = migration_perimeter_hits(_sql_code(f.read_text(encoding='utf-8')), created, rels, funcs)
        if hits:
            pinned = exceptions.get(f.name)
            if pinned is None:
                out.append(f"{f.name} ({', '.join(hits)})")
                continue
            actual = hashlib.sha256(f.read_bytes()).hexdigest()
            if actual != pinned:
                out.append(f"{f.name} ({', '.join(hits)} ; exception 5D-S1 invalidée : empreinte {actual[:12]} ≠ {pinned[:12]} épinglée)")
    return out


def json_walk(x):
    yield x
    if isinstance(x, dict):
        for v in x.values():
            yield from json_walk(v)
    elif isinstance(x, list):
        for v in x:
            yield from json_walk(v)


def region_code(lot: dict) -> tuple[str, str, str]:
    """Territoire par défaut du document (résolu dans le COG par le nom tel qu'écrit, comme en 5B)."""
    t = lot['default_territories'][0]
    cog = cl.load_lot(t['cog_lot'], cl.LOTS_DIR)
    c = cog['cog']
    f = {x['key']: x for x in cog['files']}[c[t['kind']]['file']]
    cols = c[t['kind']]['columns']
    rows = cl.read_csv(cl.file_path(Path(ARGS.data), cog, f), list(cols.values()))
    m = [r[cols['code']] for r in rows if r[cols['name']] == t['match']['name']]
    if len(m) != 1:
        raise Refus(f"territoire {t['match']['name']} trouvé {len(m)} fois")
    return t['kind'], m[0], c['validity_from']


def write_outputs(m: dict, lot: dict, out: Path, prior: list[tuple[str, dict]] | None = None) -> None:
    L = m['lot']
    q, qj, did = cl.q, cl.qj, cl.did
    pfx = m['batch'].lower()
    prior = prior or []
    docs = {d['key']: d for d in lot['documents']}
    kind, code, vfrom = region_code(lot)
    cits = {c['key']: c for c in m['citations']}
    owner = {c['key']: pfx for c in m['citations']}
    ext_vars, ext_rules = {}, {}
    for bp, pm in prior:
        for c in pm['citations']:
            cits.setdefault(c['key'], c)
            owner.setdefault(c['key'], bp)
        for v in pm['variables']:
            ext_vars.setdefault(v['code'], bp)
        for r in pm['rules']:
            ext_rules.setdefault(r['id'], bp)
    cit_id = lambda k: did(L, f'{owner[k]}-citation', k)
    ver_id = lambda rid: did(L, f'{ext_rules.get(rid, pfx)}-version', rid + '@1')
    label = 'Lot pilote' if pfx == 't1' else 'Lot'
    sql = ["-- Généré par tooling/corpus/rules_5c.py prepare — ne pas modifier à la main.",
           f"-- {label} {m['batch']} ({L}) : DRAFT / candidate, compte pilote transcripteur seulement ; aucune vérification ni validation.",
           "\\set ON_ERROR_STOP 1", "BEGIN;", "SET LOCAL ROLE foret_app;",
           "SELECT app.set_context_for_subject(:'issuer', :'subject', :'org') \\g /dev/null",
           "INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability)",
           "SELECT :'org', app.current_user_id(), 'transcriber' WHERE NOT EXISTS (SELECT 1 FROM corpus.reviewer_grant",
           "  WHERE organization_id = :'org' AND user_id = app.current_user_id() AND capability = 'transcriber' AND revoked_at IS NULL);"]
    res = {'batch': m['batch'], 'lot': L, 'territory': f'{kind}:{code}', 'citations': {}, 'variables': {}, 'rules': {}, 'relations': []}
    hash_in = []
    for c in m['citations']:
        cid = cit_id(c['key'])
        doc_id = did(L, 'document', c['document'])
        sql.append("INSERT INTO corpus.citation (id, document_id, file_page_from, file_page_to, printed_page_from, printed_page_to, section, locator, excerpt, extraction_method, scope, organization_id)\n"
                   f"SELECT {q(cid)}, {q(doc_id)}, {c['file_page']}, {c['file_page']}, {q(c.get('printed_page'))}, {q(c.get('printed_page'))}, {q(c['section'])}, {q(c['locator'])},\n"
                   f"       {q(c['expect_text'])}, 'pdf_text', 'organization', :'org' WHERE NOT EXISTS (SELECT 1 FROM corpus.citation WHERE id = {q(cid)});")
        res['citations'][c['key']] = {'id': cid, 'passage': c['passage'], 'file_page': c['file_page'], 'printed_page': c.get('printed_page')}
    for v in m['variables']:
        vid = did(L, f'{pfx}-variable', v['code'])
        cid = cit_id(v['citation']) if v.get('citation') else None
        sql.append("INSERT INTO corpus.variable (id, code, version, value_type, canonical_unit, origin, metric_code, definition, citation_id, scope, organization_id)\n"
                   f"SELECT {q(vid)}, {q(v['code'])}, {v['version']}, {q(v['value_type'])}, {q(v['canonical_unit'])}, {q(v['origin'])}, NULL, {q(v['definition'])}, {q(cid)}, 'organization', :'org'\n"
                   f" WHERE NOT EXISTS (SELECT 1 FROM corpus.variable WHERE id = {q(vid)});")
        res['variables'][v['code']] = {'id': vid, 'origin': v['origin']}
    doc = docs['srgs-2023'] if 'srgs-2023' in docs else None
    for r in m['rules']:
        sc = cits[r['statement_citation']]
        d = docs[sc['document']]
        eff_from = d['in_force_from']
        rid, vid = did(L, f'{pfx}-rule', r['id']), did(L, f'{pfx}-version', r['id'] + '@1')
        sql.append(f"INSERT INTO corpus.rule (id, code, scope, organization_id, rule_family) SELECT {q(rid)}, {q(r['id'])}, 'organization', :'org', 'regulatory'\n"
                   f" WHERE NOT EXISTS (SELECT 1 FROM corpus.rule WHERE id = {q(rid)});")
        sql.append("INSERT INTO corpus.rule_version (id, rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from,\n"
                   "       species_scope_mode, stage_scope_mode, station_scope_mode, condition, interpretation_note, breach_effect, scope, organization_id)\n"
                   f"SELECT {q(vid)}, {q(rid)}, 1, 'regulatory', {q(r['normative_force'])}, {q(r['rule_kind'])}, {q(sc['expect_text'])}, {q(eff_from)},\n"
                   f"       'all', 'all', 'not_restricted', {qj(r['condition'])}, {q(note_of({**r, '_batch': m['batch']}))}, {q(r['breach_effect'])}, 'organization', :'org'\n"
                   f" WHERE NOT EXISTS (SELECT 1 FROM corpus.rule_version WHERE id = {q(vid)});")
        sql.append("INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id)\n"
                   f"SELECT {q(vid)}, 1, t.id FROM ref.territory t WHERE t.kind = {q(kind)} AND t.code = {q(code)} AND t.validity @> {q(vfrom)}::date\n"
                   f"   AND NOT EXISTS (SELECT 1 FROM corpus.rule_territory x WHERE x.rule_version_id = {q(vid)} AND x.territory_id = t.id);")
        for p in r['parameters']:
            sql.append("INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_min, value_max, min_inclusive, max_inclusive, category_values, value_as_written, citation_id)\n"
                       f"SELECT {q(vid)}, {q(p['name'])}, {q(p['value_type'])}, {q(p['unit'])}, {q(p['min'])}, {q(p['max'])}, {q(p['min_inclusive'])}, {q(p['max_inclusive'])},\n"
                       f"       {('ARRAY[' + ', '.join(q(x) for x in p['category_values']) + ']::text[]') if p.get('category_values') else 'NULL'}, {q(p['value_as_written'])}, {q(cit_id(p['citation']))}\n"
                       f" WHERE NOT EXISTS (SELECT 1 FROM corpus.rule_parameter WHERE rule_version_id = {q(vid)} AND name = {q(p['name'])});")
        roles = ([('statement', r['statement_citation'])] + [('statement', k) for k in r.get('additional_statement_citations', [])]
                 + [('effect', k) for k in r.get('effect_citations', [])]
                 + [('definition', k) for k in r.get('definition_citations', [])] + [('scope', k) for k in r.get('scope_citations', [])])
        for role, k in roles:
            cid = cit_id(k)
            sql.append(f"INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) SELECT {q(vid)}, {q(cid)}, {q(role)}\n"
                       f" WHERE NOT EXISTS (SELECT 1 FROM corpus.rule_citation WHERE rule_version_id = {q(vid)} AND citation_id = {q(cid)} AND role = {q(role)});")
        res['rules'][r['id']] = {'rule_id': rid, 'version_id': vid, 'breach_effect': r['breach_effect'], 'evaluation': r['evaluation'],
                                 'ambiguity_refs': r['ambiguity_refs'], 'normative_force': r['normative_force'], 'effective_from': eff_from,
                                 'parameters': [p['name'] for p in r['parameters']], 'statement_citation': r['statement_citation'],
                                 'effect_citations': r.get('effect_citations', []), 'definition_citations': r.get('definition_citations', []),
                                 **({'scope_citations': r['scope_citations']} if r.get('scope_citations') else {}),
                                 'exception_of': r.get('exception_of', []), 'transcription_decisions': r.get('transcription_decisions', []),
                                 'variables': sorted(vars_of(r['condition'])), 'condition': r['condition'],
                                 **({'additional_statement_citations': r['additional_statement_citations']} if r.get('additional_statement_citations') else {})}

        def ck(k):
            c = cits[k]
            dd = docs[c['document']]
            return {'document': {'issuer': dd['issuer'], 'code': dd['document_code'], 'edition': dd['edition_as_written']},
                    'filePages': [c['file_page'], c['file_page']], 'printedPages': [c['printed_page'], c['printed_page']] if c.get('printed_page') else None,
                    'article': None, 'section': c['section'], 'locator': c['locator'], 'excerpt': c['expect_text']}
        hash_in.append({'code': r['id'], 'version_id': vid, 'input': {
            'family': 'regulatory', 'code': r['id'], 'version': 1, 'normativeForce': r['normative_force'], 'ruleKind': r['rule_kind'],
            'statement': sc['expect_text'], 'effectiveFrom': eff_from,
            'species': {'mode': 'all', 'codes': [], 'groups': []}, 'stages': {'mode': 'all', 'terms': []}, 'stations': {'mode': 'not_restricted', 'terms': []},
            'territoryClauses': [[f'{kind}:{code}']], 'condition': r['condition'],
            'parameters': [{'name': p['name'], 'valueType': p['value_type'], 'unit': p['unit'], 'min': p['min'], 'max': p['max'],
                            'minInclusive': p['min_inclusive'], 'maxInclusive': p['max_inclusive'], 'categories': p.get('category_values'),
                            'asWritten': p['value_as_written'], 'citation': ck(p['citation'])} for p in r['parameters']],
            'citations': [{'role': role, 'citation': ck(k)} for role, k in roles],
            'breachEffect': r['breach_effect']}})
    for r in m['rules']:
        links = [('exception_of', t, 'Exception sourcée (' + r['statement_citation'] + ') ; lot ' + m['batch']) for t in r.get('exception_of', [])]
        links += [(dr['kind'], dr['to'], dr['note']) for dr in r.get('documentary_relations', [])]
        for kind_, t, note in links:
            f_, t_ = ver_id(r['id']), ver_id(t)
            sql.append("INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note)\n"
                       f"SELECT {q(f_)}, {q(t_)}, {q(kind_)}, {q(note)}\n"
                       f" WHERE NOT EXISTS (SELECT 1 FROM corpus.rule_relation WHERE from_version_id = {q(f_)} AND to_version_id = {q(t_)} AND relation = {q(kind_)});")
            res['relations'].append({'from': r['id'], 'to': t, 'kind': kind_, 'note': note})
    sql.append('COMMIT;')
    if prior:
        used_vars = sorted({v for r in m['rules'] for v in vars_of(r['condition']) if v in ext_vars})
        used_cits = sorted({k for r in m['rules'] for k in ([r['statement_citation']] + r.get('additional_statement_citations', []) + r.get('effect_citations', []) + r.get('definition_citations', [])
                            + r.get('scope_citations', []) + [p['citation'] for p in r['parameters']]) if owner[k] != pfx})
        res['depends_on'] = [bp for bp, _ in prior]
        res['external'] = {'variables': {v: {'id': did(L, f'{ext_vars[v]}-variable', v), 'batch': ext_vars[v]} for v in used_vars},
                           'citations': {k: {'id': cit_id(k), 'batch': owner[k]} for k in used_cits}}
    out.mkdir(parents=True, exist_ok=True)
    (out / f'{pfx}-load.sql').write_text('\n'.join(sql) + '\n', encoding='utf-8')
    res['load_sql_sha256'] = hashlib.sha256((out / f'{pfx}-load.sql').read_bytes()).hexdigest()
    (out / f'{pfx}-resolved.json').write_text(json.dumps(res, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    (out / f'{pfx}-hash-input.json').write_text(json.dumps(hash_in, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f"prepare {m['batch']} : {len(m['rules'])} règles, {sum(len(r['parameters']) for r in m['rules'])} paramètres, {len(m['citations'])} citations, "
          f"{len(m['variables'])} variables, {sum(x['kind'] == 'exception_of' for x in res['relations'])} relation(s) exception_of, "
          f"{sum(x['kind'] != 'exception_of' for x in res['relations'])} relation(s) documentaire(s)")


def run_cases(manifest: dict, data: Path, cases: list, accepted: list) -> int:
    """Chaque mutation doit être REFUSÉE (code 1) pour le motif attendu ; chaque variante « acceptée » doit passer."""
    out, rc = [], 0
    for _, expect, cid, mutate in cases:
        m = copy.deepcopy(manifest)
        mutate(m)
        code = prepare(m, data, None, quiet=True)
        hit = [e for e in LAST_ERRS if expect in e]
        ok = code == 1 and bool(hit)
        rc |= 0 if ok else 1
        out.append({'check': cid, 'status': 'PASS' if ok else 'FAIL', 'detail': (hit[0] if hit else f'code {code}, motif attendu « {expect} » absent : {LAST_ERRS[:2]}')})
    for cid, mutate in accepted:
        m = copy.deepcopy(manifest)
        mutate(m)
        code = prepare(m, data, None, quiet=True)
        out.append({'check': cid, 'status': 'PASS' if code == 0 else 'FAIL', 'detail': f'code {code} {LAST_ERRS[:2]}'})
        rc |= 0 if code == 0 else 1
    for o in out:
        print(json.dumps(o, ensure_ascii=False))
    print(json.dumps({'summary': {'PASS': sum(o['status'] == 'PASS' for o in out), 'FAIL': sum(o['status'] == 'FAIL' for o in out)}}, ensure_ascii=False))
    return rc


def selftest_t2a(manifest: dict, data: Path) -> int:
    """Auto-contrôle d'un lot postérieur à T1 (T2a) : réutilisation des objets T1, bornes, preuves de bloc, effets."""
    P = 'FR-BFC.SRGS.2023.'
    rule = lambda i, rid: next(r for r in i['rules'] if r['id'] == P + rid)
    cit = lambda i, k: next(c for c in i['citations'] if c['key'] == k)
    par = lambda i, rid, n: next(x for x in rule(i, rid)['parameters'] if x['name'] == n)
    t1 = json.loads((RULES_DIR / manifest['depends_on'][0]).read_text(encoding='utf-8'))
    t1var = next(v for v in t1['variables'] if v['code'] == 'fiche_itineraire_retenue')
    t1cit = next(c for c in t1['citations'] if c['key'] == 'c-fiche11')
    nb2 = {'key': 'c-nb2', 'passage': 'P-SRGS-078', 'document': 'srgs-2023', 'file_page': 81, 'printed_page': '81', 'section': 'Fiche 2.4', 'locator': 'NB2',
           'expect_text': 'doit faire l’objet d’un argumentaire car il s’agit d’une régression'}
    cases = [
        ('TA01', 'déjà définie par le lot t1', 'TA01 variable T1 réémise par T2a (nouvelle définition)', lambda i: i['variables'].append({**copy.deepcopy(t1var), 'definition': 'autre définition'})),
        ('TA02', 'déjà définie par le lot t1', 'TA02 citation T1 réémise par T2a', lambda i: i['citations'].append(copy.deepcopy(t1cit))),
        ('TA03', 'déjà utilisé', 'TA03 objets T2a dans l\'espace d\'identifiants t1 (lot renommé T1)', lambda i: i.update(batch='T1')),
        ('TA04', 'déjà transcrite par le lot t1', 'TA04 règle T1 retranscrite en T2a', lambda i: i['rules'].append({**copy.deepcopy(rule(i, 'R0304')), 'id': P + 'R0303'})),
        ('TA05', 'transcrite large', 'TA05 borne stricte « < 20 ans » transcrite large (R0373)', lambda i: par(i, 'R0373', 'f11_bandes_successives_duree_max').update(max_inclusive=True)),
        ('TA06', 'transcrite stricte', 'TA06 borne large « excéder 25 % » transcrite stricte (R0323)', lambda i: par(i, 'R0323', 'f31_taillis_prelevement_max').update(max_inclusive=False)),
        ('TA07', 'absente de', 'TA07 borne _min différente de la valeur telle qu\'écrite (R0304 : 20 pour « 25 à 50 % »)', lambda i: par(i, 'R0304', 'f11_ensemencement_prelevement_min').update(min=20)),
        ('TA08', 'texte trouvé sur []', 'TA08 paramètre de fiche cité sur une page où il est absent', lambda i: cit(i, 'c-fiche12').update(expect_text='FICHE 1.9')),
        ('TA09', 'sans citation de rôle', 'TA09 effet AVIS sans citation p. 74 (R0304)', lambda i: rule(i, 'R0304').update(effect_citations=[])),
        ('TA10', 'divergence non justifiée sur breach_effect', 'TA10 effet p. 74 appliqué par analogie à la durée de régénération (R0373)', lambda i: rule(i, 'R0373').update(breach_effect='avis_defavorable_instructeur', effect_citations=['c-limites-fourchettes'])),
        ('TA11', 'divergence non justifiée sur breach_effect', 'TA11 effet NULL sans décision tracée (R0310)', lambda i: rule(i, 'R0310').update(transcription_decisions=[])),
        ('TA12', 'ambiguïtés de l\'inventaire supprimées', 'TA12 AMB-29 retirée silencieusement (R0304)', lambda i: rule(i, 'R0304').update(ambiguity_refs=[])),
        ('TA13', 'preuve visuelle de bloc invalide', 'TA13 preuve visuelle altérée (empreinte)', lambda i: i['block_evidence']['P-SRGS-069'].update(evidence_sha256='0' * 64)),
        ('TA14', 'hors encadré', 'TA14 énoncé de tableau sans preuve de bloc (R0306)', lambda i: i['block_evidence'].pop('P-SRGS-065')),
        ('TA15', 'hors encadré', 'TA15 R0327 (encadré NB2, hors « Règles à respecter ») refusée', lambda i: (i['citations'].append(nb2), i['excluded_candidates'].pop(0),
            i['rules'].append({**copy.deepcopy(rule(i, 'R0326')), 'id': P + 'R0327', 'statement_citation': 'c-nb2', 'transcription_decisions': []}))),
        ('TA17', 'inexistante dans l\'inventaire', 'TA17 exclusion motivée par une ambiguïté inexistante (AMB-99)', lambda i: i['excluded_candidates'][0].update(reason='motif AMB-99')),
        ('TA18', 'non rattachée au candidat', 'TA18 exclusion de R0327 motivée par une ambiguïté non rattachée (AMB-12)', lambda i: i['excluded_candidates'][0].update(reason='encadré NB2 (AMB-12)')),
        ('TA16', 'variable non déclarée', 'TA16 variable inexistante (ni T2a ni T1)', lambda i: rule(i, 'R0326')['condition']['or'][1].update(left={'var': 'densite_inventee'})),
    ]
    return run_cases(manifest, data, cases, [('TA00 manifeste T2a nominal accepté', lambda i: None)])


def selftest_t2b(manifest: dict, data: Path) -> int:
    """Auto-contrôle du lot T2b : réutilisation T1 / T2a, R0342 / R0343 reportées, fenêtre d'âge de R0357, bornes, ambiguïtés."""
    P = 'FR-BFC.SRGS.2023.'
    rule = lambda i, rid: next(r for r in i['rules'] if r['id'] == P + rid)
    par = lambda i, rid, n: next(x for x in rule(i, rid)['parameters'] if x['name'] == n)
    t2a = json.loads((RULES_DIR / 'fr-bfc-srgs-2023.t2a.json').read_text(encoding='utf-8'))
    t2a_var = next(v for v in t2a['variables'] if v['code'] == 'base_calcul_prelevement')
    t2a_cit = next(c for c in t2a['citations'] if c['key'] == 'c-limites-fourchettes')
    t2a_rule = lambda rid: copy.deepcopy(next(r for r in t2a['rules'] if r['id'] == P + rid))
    cases = [
        ('TB01', 'déjà définie par le lot t2a', 'TB01 variable T2a réémise par T2b', lambda i: i['variables'].append(copy.deepcopy(t2a_var))),
        ('TB02', 'déjà définie par le lot t2a', 'TB02 citation T2a réémise par T2b', lambda i: i['citations'].append(copy.deepcopy(t2a_cit))),
        ('TB03', 'déjà transcrite par le lot t2a', 'TB03 doublon de R0301 (consolidée en T2a, fiche 5.5.2)', lambda i: i['rules'].append(t2a_rule('R0301'))),
        ('TB04', 'déjà transcrite par le lot t2a', 'TB04 doublon de R0318 (visites diagnostic, fiche 5.3)', lambda i: i['rules'].append(t2a_rule('R0318'))),
        ('TB05', 'à la fois transcrite et exclue', 'TB05 R0342 transcrite malgré AMB-30', lambda i: i['rules'].append({**copy.deepcopy(rule(i, 'R0345')), 'id': P + 'R0342'})),
        ('TB06', 'hors du lot et des lots antérieurs', 'TB06 exception R0357 vers R0342 (non transcrite)', lambda i: rule(i, 'R0357').update(exception_of=[P + 'R0342'])),
        ('TB07', 'transcrite stricte', 'TB07 « à partir de 6 ans » transcrit strict (R0357)', lambda i: par(i, 'R0357', 'f552_avance_age_min').update(min_inclusive=False)),
        ('TB08', 'transcrite large', 'TB08 « moins de 25 % » transcrit large (R0345)', lambda i: par(i, 'R0345', 'f42_taillis_suivantes_max').update(max_inclusive=True)),
        ('TB09', 'non utilisé par la condition', 'TB09 R0357 sans borne haute (âge ≥ 6 seul) : paramètre orphelin détecté', lambda i: [rule(i, 'R0357')['condition']['and'].pop(k) for k in (7, 5)]),
        ('TB15', "garde de portée d'exception", 'TB15 R0357 sans fenêtre sur rotation_coupe_prevue (pourrait lever la borne haute de R0356)', lambda i: [rule(i, 'R0357')['condition']['and'].pop(k) for k in (7, 6)]),
        ('TB10', "ambiguïtés de l'inventaire supprimées", 'TB10 AMB-32 retirée de R0353', lambda i: rule(i, 'R0353').update(ambiguity_refs=['AMB-29'])),
        ('TB11', "ambiguïtés de l'inventaire supprimées", 'TB11 AMB-34 retirée de R0357', lambda i: rule(i, 'R0357').update(ambiguity_refs=['AMB-33'])),
        ('TB12', 'divergence non justifiée sur breach_effect', 'TB12 effet de R0357 sans décision tracée', lambda i: rule(i, 'R0357').update(transcription_decisions=[])),
        ('TB13', 'non rattachée au candidat', 'TB13 exclusion de R0342 motivée par une ambiguïté non rattachée', lambda i: i['excluded_candidates'][0].update(reason='AMB-31')),
        ('TB14', 'absente de', 'TB14 borne d\'âge 6 remplacée par 5 (R0357)', lambda i: par(i, 'R0357', 'f552_avance_age_min').update(min=5)),
    ]
    return run_cases(manifest, data, cases, [('TB00 manifeste T2b nominal accepté', lambda i: None)])


def selftest_t2c(manifest: dict, data: Path) -> int:
    """Auto-contrôle du lot T2c : paramètres catégoriels sourcés seulement, effets décidés, déclencheurs de revue,
    R0121 / R0131 sans relation, réutilisation T1 / T2a / T2b, aucune constante, aucun is_true, aucune migration 0020."""
    P = 'FR-BFC.SRGS.2023.'
    rule = lambda i, rid: next(r for r in i['rules'] if r['id'] == P + rid)
    par = lambda i, rid, n: next(x for x in rule(i, rid)['parameters'] if x['name'] == n)
    cit = lambda i, k: next(c for c in i['citations'] if c['key'] == k)
    t1 = json.loads((RULES_DIR / 'fr-bfc-srgs-2023.t1.json').read_text(encoding='utf-8'))
    t2b = json.loads((RULES_DIR / 'fr-bfc-srgs-2023.t2b.json').read_text(encoding='utf-8'))
    t1_var = next(v for v in t1['variables'] if v['code'] == 'situation_cynegetique_parcelle')
    t1_cit = next(c for c in t1['citations'] if c['key'] == 'c-limites-effet')
    t2b_var = next(v for v in t2b['variables'] if v['code'] == 'coupe_avec_cloisonnements')
    # Migration temporaire de numéro > 0019 (jamais versionnée, retirée en fin d'auto-contrôle).
    mig = MIGRATIONS_DIR / '9990_selftest_t2c.sql'
    # Exception 5D-S1 : fichier réel 0030 (copié tel quel pour TC14h) et contenu touchant le corpus pour TC14i / TC14j.
    EXC_0030 = MIGRATIONS_DIR / '0030_corpus_access_scope.sql'
    EXC_SQL = "-- fichier temporaire de l'auto-contrôle T2c (exception épinglée)\nALTER FUNCTION corpus.policy_for(uuid) SECURITY INVOKER;\n".encode('utf-8')

    def numeric_param(i):
        p = par(i, 'R0142', 't2c_r0142_perimetres')
        p.update(value_type='quantity', unit='m', min=None, max=200, max_inclusive=True, min_inclusive=None, category_values=None, value_as_written='200')

    def with_migration(sql):
        return lambda i: mig.write_text("-- fichier temporaire de l'auto-contrôle T2c\n" + sql, encoding='utf-8')

    cases = [
        ('TC01', 'déjà définie par le lot t1', 'TC01 variable T1 situation_cynegetique_parcelle réémise (domaine détourné)', lambda i: i['variables'].append({**copy.deepcopy(t1_var), 'definition': 'contexte ACCA (sens détourné)'})),
        ('TC02', 'déjà définie par le lot t1', 'TC02 citation T1 c-limites-effet réémise', lambda i: i['citations'].append(copy.deepcopy(t1_cit))),
        ('TC03', 'déjà définie par le lot t2b', 'TC03 variable T2b réémise', lambda i: i['variables'].append(copy.deepcopy(t2b_var))),
        ('TC04', 'non catégoriel', 'TC04 paramètre numérique (« 200 m » inventé) refusé par la politique', numeric_param),
        ('TC05', 'absente de la citation', 'TC05 catégorie inventée (« non démontables », absente du texte)', lambda i: par(i, 'R0105', 't2c_r0105_demontables').update(category_values=['non démontables'])),
        ('TC06', 'absente de la citation', 'TC06 catégorie inventée « oui » pour R0101', lambda i: par(i, 'R0101', 't2c_r0101_presente').update(category_values=['oui'])),
        ('TC07', 'divergence non justifiée sur breach_effect', 'TC07 R0103 en exclusion sans décision tracée', lambda i: rule(i, 'R0103').update(transcription_decisions=[])),
        ('TC08', 'divergence non justifiée sur breach_effect', 'TC08 R0112 durcie en exclusion sans décision', lambda i: rule(i, 'R0112').update(breach_effect='exclusion_document_gestion')),
        ('TC09', 'aucune divergence vers ou depuis cet effet', 'TC09 déclencheur de revue converti en avis défavorable (décision tracée)', lambda i: rule(i, 'R0113').update(breach_effect='avis_defavorable_instructeur',
            transcription_decisions=[{'field': 'breach_effect', 'inventory': 'attention_conseil', 'transcribed': 'avis_defavorable_instructeur', 'justification': 'x'}])),
        ('TC10', 'relation documentaire interdite', 'TC10 relation refines R0121 → R0131 (non sourcée)', lambda i: rule(i, 'R0121').update(documentary_relations=[{'kind': 'refines', 'to': P + 'R0131', 'note': 'doublon'}])),
        ('TC11', 'clé hors grammaire 0016', 'TC11 opérateur is_true introduit', lambda i: rule(i, 'R0101').update(condition={'is_true': {'var': 'production_bois_presente_qualifiee'}})),
        ('TC12', 'constante', 'TC12 booléen de règle dans la condition', lambda i: rule(i, 'R0101').update(condition={'or': [rule(i, 'R0101')['condition'], True]})),
        ('TC13', 'hors encadré', 'TC13 citation d\'énoncé supplémentaire hors « Limites » (p. 46, partie « recommandations »)',
            lambda i: (i['citations'].append({'key': 'c-t2c-reco', 'passage': 'P-SRGS-009', 'document': 'srgs-2023', 'file_page': 46, 'printed_page': '46', 'section': 'Partie II', 'locator': 'recommandations',
                       'expect_text': 'La production de bois d’œuvre, lorsqu’elle est possible, devra toujours être favorisée.'}),
                       rule(i, 'R0101')['additional_statement_citations'].append('c-t2c-reco'))),
        ('TC15', 'déjà transcrite par le lot t1', 'TC15 doublon de R0358 (TCR / TTCR, T1) dans T2c', lambda i: i['rules'].append({**copy.deepcopy(rule(i, 'R0104')), 'id': P + 'R0358', 'transcription_decisions': []})),
        ('TC16', 'non figé', 'TC16 identifiant R0381 consommé', lambda i: rule(i, 'R0142').update(id=P + 'R0381')),
        ('TC17', 'non figé', 'TC17 identifiant never_assigned R0375 utilisé', lambda i: rule(i, 'R0142').update(id=P + 'R0375')),
        ('TC18', 'texte trouvé sur', 'TC18 citation répétée de R0101 réduite à la phrase commune (plusieurs pages)', lambda i: cit(i, 'c-t2c-production-52').update(expect_text='la production de bois devra toujours être présente.')),
        ('TC19', 'champ review_trigger interdit', 'TC19 drapeau review_trigger (non persisté, hors empreinte) réintroduit', lambda i: rule(i, 'R0113').update(review_trigger=True)),
        ('TC20', 'aucune divergence vers ou depuis cet effet', 'TC20 obligation R0101 convertie en attention_conseil (décision tracée)', lambda i: rule(i, 'R0101').update(breach_effect='attention_conseil',
            transcription_decisions=[{'field': 'breach_effect', 'inventory': 'avis_defavorable_instructeur', 'transcribed': 'attention_conseil', 'justification': 'x'}])),
        # TC14 : une migration ultérieure qui touche le périmètre figé 5C est refusée (quelle que soit sa forme).
        ('TC14a', 'périmètre figé 5C : 9990_selftest_t2c.sql (P1', 'TC14a migration ultérieure : ALTER TABLE corpus.rule_version',
            with_migration('ALTER TABLE corpus.rule_version ADD COLUMN selftest text;\n')),
        ('TC14b', 'périmètre figé 5C : 9990_selftest_t2c.sql (P1', 'TC14b migration ultérieure : SET search_path TO corpus puis nom non qualifié',
            with_migration('SET search_path TO corpus, public;\nALTER TABLE rule_version DROP COLUMN status;\n')),
        ('TC14c', 'périmètre figé 5C : 9990_selftest_t2c.sql (P1', 'TC14c migration ultérieure : schéma corpus entre guillemets, casse mêlée',
            with_migration('DROP TRIGGER rule_version_check ON "Corpus"."rule_version";\n')),
        ('TC14d', 'périmètre figé 5C : 9990_selftest_t2c.sql (P2 ref.species_group', 'TC14d migration ultérieure : objet hors corpus créé par la baseline 5C',
            with_migration('ALTER TABLE ref.species_group DROP COLUMN code;\n')),
        ('TC14e', 'périmètre figé 5C : 9990_selftest_t2c.sql (P3 ref.territory', 'TC14e migration ultérieure : suppression de colonne d\'une dépendance de 5C',
            with_migration('ALTER TABLE ref.territory DROP COLUMN code;\n')),
        ('TC14f', 'périmètre figé 5C : 9990_selftest_t2c.sql (P3 app.current_org_id()', 'TC14f migration ultérieure : redéfinition d\'une fonction dont dépend 5C',
            with_migration('CREATE OR REPLACE FUNCTION app.current_org_id() RETURNS uuid LANGUAGE sql AS $$ SELECT NULL::uuid $$;\n')),
        # Exception 5D-S1 (nominative, épinglée par SHA-256) : le contenu exact de 0030 sous un autre nom reste refusé ;
        # une exception dont l'empreinte ne correspond plus au fichier est invalidée (refus).
        ('TC14h', 'périmètre figé 5C : 9990_selftest_t2c.sql (P1', 'TC14h exception 5D-S1 nominative : contenu exact de 0030 sous un autre nom refusé',
            lambda i: (_SELFTEST_EXCEPTIONS.clear(), mig.write_bytes(EXC_0030.read_bytes()))),
        ('TC14i', 'exception 5D-S1 invalidée', 'TC14i exception épinglée puis contenu modifié : exception invalidée, migration refusée',
            lambda i: (_SELFTEST_EXCEPTIONS.clear(), _SELFTEST_EXCEPTIONS.update({mig.name: hashlib.sha256(EXC_SQL).hexdigest()}),
                       mig.write_bytes(EXC_SQL + '-- contenu modifié après épinglage\nALTER TABLE corpus.rule_version ADD COLUMN selftest text;\n'.encode('utf-8')))),
    ]
    try:
        # TC14a–f (fichier temporaire de migration) sont les derniers cas refusés. TC14g : migration ultérieure hors
        # périmètre 5C (nouvelle table, ajout additif à une dépendance, « corpus » seulement en commentaire) ACCEPTÉE ;
        # le fichier est ensuite retiré avant TC00.
        unrelated = ('-- évolution sans rapport avec le corpus (patron corpus cité en commentaire seulement)\n'
                     'CREATE TABLE core.selftest_unrelated (id uuid PRIMARY KEY, organization_id uuid REFERENCES core.organization(id));\n'
                     'ALTER TABLE core.organization ADD COLUMN selftest_note text;\n'
                     'CREATE TRIGGER selftest_unrelated_audit AFTER INSERT ON core.selftest_unrelated FOR EACH ROW EXECUTE FUNCTION audit.capture();\n')
        return run_cases(manifest, data, cases, [('TC14j exception épinglée, contenu identique : migration touchant le corpus acceptée',
                                                  lambda i: (_SELFTEST_EXCEPTIONS.clear(), _SELFTEST_EXCEPTIONS.update({mig.name: hashlib.sha256(EXC_SQL).hexdigest()}),
                                                             mig.write_bytes(EXC_SQL))),
                                                 ('TC14g migration ultérieure hors périmètre 5C acceptée', lambda i: (_SELFTEST_EXCEPTIONS.clear(), with_migration(unrelated)(i))),
                                                 ('TC00 manifeste T2c nominal accepté', lambda i: (_SELFTEST_EXCEPTIONS.clear(), mig.unlink(missing_ok=True)))])
    finally:
        _SELFTEST_EXCEPTIONS.clear()
        mig.unlink(missing_ok=True)


def selftest(manifest: dict, data: Path) -> int:
    if manifest.get('batch') == 'T2c':
        return selftest_t2c(manifest, data)
    if manifest.get('batch') == 'T2b':
        return selftest_t2b(manifest, data)
    if manifest.get('depends_on'):
        return selftest_t2a(manifest, data)

    def rule(i, rid):
        return next(r for r in i['rules'] if r['id'] == rid)
    R1, RE, RX = 'FR-BFC.SRGS.2023.R0151', 'FR-BFC.SRGS.2023.R0117', 'FR-BFC.SRGS.2023.R0154'
    cit = lambda i, k: next(c for c in i['citations'] if c['key'] == k)
    cases = [
        ('SC01', 'non figé', 'SC01 identifiant non figé', lambda i: rule(i, R1).update(id='FR-BFC.SRGS.2023.R9990')),
        ('SC02', 'BLOCKED', 'SC02 règle BLOCKED AMB-11 (Travaux et coupes indispensables)', lambda i: i['rules'].append({**copy.deepcopy(rule(i, R1)), 'id': 'FR-BFC.SRGS.2023.R0324', 'exception_of': []})),
        ('SC03', 'famille', 'SC03 famille cnpf_technical', lambda i: rule(i, R1).update(family='cnpf_technical')),
        ('SC04', 'statut', 'SC04 statut ACTIVE', lambda i: rule(i, R1).update(status='ACTIVE')),
        ('SC05', 'valeur numérique', 'SC05 valeur numérique dans la condition', lambda i: rule(i, R1)['condition']['or'][1].update(right={'literal': 2})),
        ('SC06', 'hors vocabulaire', 'SC06 effet inventé', lambda i: rule(i, R1).update(breach_effect='refus_definitif')),
        ('SC07', 'sans citation de rôle', 'SC07 effet sans citation « effect »', lambda i: rule(i, R1).update(effect_citations=[])),
        ('SC08', 'ambiguïtés de l\'inventaire supprimées', 'SC08 ambiguïté supprimée silencieusement', lambda i: rule(i, R1).update(ambiguity_refs=['AMB-02'])),
        ('SC09', '« auto » impossible', 'SC09 « auto » avec variable manuelle (sans justification)', lambda i: rule(i, R1).update(evaluation='auto')),
        ('SC10', 'valeur par défaut', 'SC10 valeur par défaut d\'une variable inconnue', lambda i: i['variables'][0].update(default=0)),
        ('SC11', 'texte trouvé sur []', 'SC11 extrait altéré (absent de la page)', lambda i: cit(i, 'c-cr-forte').update(expect_text=cit(i, 'c-cr-forte')['expect_text'] + ' inventé')),
        ('SC12', 'absent de la citation', 'SC12 valeur telle qu\'écrite absente de la citation', lambda i: rule(i, R1)['parameters'][2].update(value_as_written='3 ha')),
        ('SC13', 'groupes interdits', 'SC13 groupe d\'essences', lambda i: rule(i, R1).update(species_groups=['f11_essences_faible_densite'])),
        ('SC14', 'hors du lot', 'SC14 exception vers une règle hors lot', lambda i: rule(i, RE).update(exception_of=['FR-BFC.SRGS.2023.R0209'])),
        ('SC15', 'hors encadré', 'SC15 énoncé hors « Limites » / « Règles à respecter » (AMB-01)', lambda i: cit(i, 'c-cr-forte').update(passage='P-SRGS-009', file_page=46, expect_text='La production de bois d’œuvre, lorsqu’elle est possible, devra toujours être favorisée.', printed_page='46')),
        ('SC16', 'zéro ou deux bornes', 'SC16 paramètre à deux bornes utilisé comme valeur', lambda i: rule(i, R1)['parameters'][1].update(max=40, max_inclusive=True)),
        ('SC17', 'incompatibles', 'SC17 grandeurs incompatibles (pente comparée à une surface)', lambda i: rule(i, R1)['parameters'][1].update(unit='ha')),
        ('SC18', 'territoire et période', 'SC18 territoire autre que celui du document', lambda i: i.update(territory='country')),
        ('SC20', 'divergence non justifiée sur breach_effect', 'SC20 divergence inventaire → transcription sans justification (R0358)', lambda i: next(r for r in i['rules'] if r['id'].endswith('R0358')).update(transcription_decisions=[])),
        ('SC21', 'divergence non justifiée sur exception_of', 'SC21 R0154 redevenue exception sans justification', lambda i: rule(i, RX).update(exception_of=[], transcription_decisions=[d for d in rule(i, RX)['transcription_decisions'] if d['field'] != 'exception_of'])),
        ('SC22', 'sans divergence', 'SC22 décision de transcription périmée (aucune divergence)', lambda i: rule(i, 'FR-BFC.SRGS.2023.R0118').update(transcription_decisions=[{'field': 'evaluation', 'inventory': 'partial', 'transcribed': 'partial', 'justification': 'x'}])),
        ('SC23', 'relation documentaire exception_of interdite', 'SC23 relation « documentaire » exécutable (exception_of) refusée', lambda i: rule(i, RX)['documentary_relations'].append({'kind': 'exception_of', 'to': R1, 'note': 'x'})),
        ('SC19', 'non comparable', 'SC19 variable booléenne (non comparable)', lambda i: i['variables'][0].update(value_type='boolean')),
    ]
    out, rc = [], 0
    for _, expect, cid, mutate in cases:
        m = copy.deepcopy(manifest)
        mutate(m)
        code = prepare(m, data, None, quiet=True)
        hit = [e for e in LAST_ERRS if expect in e]
        ok = code == 1 and bool(hit)
        rc |= 0 if ok else 1
        out.append({'check': cid, 'status': 'PASS' if ok else 'FAIL', 'detail': (hit[0] if hit else f'code {code}, motif attendu « {expect} » absent : {LAST_ERRS[:2]}')})
    m = copy.deepcopy(manifest)
    rule(m, 'FR-BFC.SRGS.2023.R0118').update(breach_effect='attention_conseil', transcription_decisions=[{'field': 'breach_effect', 'inventory': 'avis_defavorable_instructeur',
        'transcribed': 'attention_conseil', 'justification': 'divergence fictive justifiée (auto-contrôle)'}])
    code = prepare(m, data, None, quiet=True)
    out.append({'check': 'SC24 divergence justifiée acceptée', 'status': 'PASS' if code == 0 else 'FAIL', 'detail': f'code {code} {LAST_ERRS[:2]}'})
    rc |= 0 if code == 0 else 1
    code = prepare(manifest, data, None, quiet=True)
    out.append({'check': 'SC00 manifeste nominal accepté', 'status': 'PASS' if code == 0 else 'FAIL', 'detail': f'code {code}'})
    rc |= 0 if code == 0 else 1
    for o in out:
        print(json.dumps(o, ensure_ascii=False))
    print(json.dumps({'summary': {'PASS': sum(o['status'] == 'PASS' for o in out), 'FAIL': sum(o['status'] == 'FAIL' for o in out)}}, ensure_ascii=False))
    return rc


ARGS = None
LAST_ERRS: list[str] = []
_PAGES: dict[str, list[str]] = {}


def main() -> int:
    global ARGS
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd', choices=['prepare', 'selftest'])
    ap.add_argument('--manifest', default=str(RULES_DIR / 'fr-bfc-srgs-2023.t1.json'))
    ap.add_argument('--data', default=str(ROOT / 'data/corpus'))
    ap.add_argument('--out')
    ARGS = ap.parse_args()
    m = json.loads(Path(ARGS.manifest).read_text(encoding='utf-8'))
    if ARGS.cmd == 'selftest':
        return selftest(m, Path(ARGS.data))
    return prepare(m, Path(ARGS.data), Path(ARGS.out) if ARGS.out else Path(tempfile.mkdtemp()))


if __name__ == '__main__':
    sys.exit(main())
