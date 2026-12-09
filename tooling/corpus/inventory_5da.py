#!/usr/bin/env python3
"""Étape 5D-A2 : inventaire documentaire des références techniques CNPF (Douglas, chênes blancs ; hêtre depuis 5D-A2 bis).

L'inventaire (sources/corpus/inventory/fr-cnpf-5da.inventory.json) relève, sans rien transcrire en base, chaque énoncé des
fiches « Itinéraires techniques » : page, cadre (bbox), ligne et colonne du tableau, classe, extrait exact, valeurs
écrites, dimensions d'entrée dont l'énoncé dépend, pictogramme, ambiguïtés. Il ne crée ni règle, ni recommandation, ni
seuil, ni variable : une dimension absente du modèle rend seulement la référence non évaluable.

Sous-commandes
  check     vérifie l'inventaire contre les fichiers verrouillés (poppler : pdftotext -bbox, pdfinfo ; aucun réseau) ;
  selftest  altère l'inventaire de façon contrôlée et exige que chaque altération soit détectée ;
  render    écrit les documents de revue (synthèse et registre) dans docs/step-5/.
Codes de sortie : 0 PASS ; 1 FAIL ; 3 BLOCKED_BY_ENVIRONMENT (fichier absent).

Un inventaire d'un autre guide (5D-A2 bis, un fichier par guide) déclare « vocabulary_from » : classes, dimensions et
pictogrammes sont alors lus dans l'inventaire désigné, jamais redéfinis ; une ambiguïté qui y existe déjà n'y déclare que
ses documents (code, intitulé et description hérités). Son rendu suit les champs de « render ».
"""
from __future__ import annotations

import argparse
import collections
import copy
import html
import json
import re
import subprocess
import sys
import unicodedata
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corpus_lot as cl  # noqa: E402

ROOT = cl.ROOT
INV = ROOT / 'sources/corpus/inventory/fr-cnpf-5da.inventory.json'
ENTRY_KEYS = {'key', 'doc', 'page', 'itinerary', 'row', 'column', 'colpos', 'class', 'excerpt', 'bbox', 'values', 'dims', 'pictogram',
              'force_as_written', 'repeat_of', 'ambiguities', 'note'}
HEADER_ROWS = {'en-tête', 'note de bas de page'}
# Déclencheurs de cohérence : un énoncé qui contient ce motif cite l'ambiguïté correspondante (« t/ha » isolé : pas la fin de
# « arbres-habitat/ha », hêtre I3).
TRIGGERS = [(r'(?<![^\W\d_])t/ha', 'DA-11'), (r'stères', 'DA-15'), (r'exploitabilit', 'DA-08'), (r'le\(s\) chêne\(s\)|celui \(ceux\)', 'DA-12'),
            (r'catégories? de (diamètre|grosseur)|Gros Bois|Petit Bois|gros bois|petits bois', 'DA-10')]
MODAL = re.compile(r'\b(doit|doivent|il faut|impérati\w*|indispensables?|obligatoire|interdit\w*|exig\w*)\b', re.I)
FIXED_HEADER = ['Itinéraires techniques de', 'Description', 'Recommandations de gestion', 'Recommandation de gestion', 'et recommandations de gestion',
                'Centre National de la Propriété Forestière', 'CENTRE NATIONAL DE LA PROPRIÉTÉ FORESTIÈRE', 'Avril 2020',
                'Objectifs', 'valeurs', 'Valeurs', 'Enjeux', 'Gestion', 'Gestion recommandée', 'Attentions particulières', 'Attentions', 'particulières',
                'Objectifs et recommandations de gestion', 'Enjeux et attentions', 'Contexte', 'A', 'B']


def norm(s: str) -> str:
    s = unicodedata.normalize('NFC', s).replace('’', "'").replace('ʼ', "'").replace('\u00a0', ' ').replace('\u202f', ' ')
    s = s.replace('ﬁ', 'fi').replace('ﬂ', 'fl').replace('Ö', '')  # « Ö » : glyphe de puce (flèche) de la police des fiches
    return re.sub(r'\s+', '', s)


class Pdf:
    """Mots d'un PDF verrouillé (pdftotext -bbox), largeur des pages (pdfinfo). Aucune autre dépendance que poppler."""

    def __init__(self, path: Path):
        self.path, self._w, self._pw = path, {}, {}

    def words(self, page: int) -> list[tuple]:
        if page not in self._w:
            out = subprocess.run(['pdftotext', '-enc', 'UTF-8', '-bbox', '-f', str(page), '-l', str(page), str(self.path), '-'],
                                 capture_output=True, text=True, check=True).stdout
            self._w[page] = [(float(a), float(b), float(c), float(d), html.unescape(t)) for a, b, c, d, t in
                             re.findall(r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*?)</word>', out, re.S)]
        return self._w[page]

    def width(self, page: int) -> float:
        if page not in self._pw:
            out = subprocess.run(['pdfinfo', '-f', str(page), '-l', str(page), str(self.path)], capture_output=True, text=True, check=True).stdout
            self._pw[page] = float(re.search(r'Page\s+%d size:\s+([\d.]+)' % page, out).group(1))
        return self._pw[page]

    def pages(self) -> int:
        out = subprocess.run(['pdfinfo', str(self.path)], capture_output=True, text=True, check=True).stdout
        return int(re.search(r'^Pages:\s+(\d+)', out, re.M).group(1))

    def text_in(self, page: int, b) -> str:
        """Texte des mots dont le centre est dans le cadre, regroupés en lignes (même ordonnée à 3 points près)."""
        x0, t, x1, bt = b
        sel = sorted((w for w in self.words(page) if x0 <= (w[0] + w[2]) / 2 <= x1 and t <= (w[1] + w[3]) / 2 <= bt), key=lambda w: (w[1], w[0]))
        lines: list = []
        for w in sel:
            if lines and abs(lines[-1][0] - w[1]) < 3:
                lines[-1][1].append(w)
            else:
                lines.append([w[1], [w]])
        return '\n'.join(' '.join(x[4] for x in sorted(ln[1], key=lambda w: w[0])) for ln in lines)


def contains(text: str, excerpt: str) -> bool:
    """L'extrait (morceaux séparés par « […] », dans l'ordre) figure dans le texte ; césures de fin de ligne tolérées."""
    for t in (norm(text), norm(re.sub(r'-\n', '', text))):
        pos, ok = 0, True
        for part in excerpt.split(' […] '):
            i = t.find(norm(part), pos)
            if i < 0:
                ok = False
                break
            pos = i + len(norm(part))
        if ok:
            return True
    t = norm(re.sub(r'-\n', '\x00', text))  # césure ambiguë : trait d'union réel ou coupure, décidé position par position
    pos = 0
    for part in excerpt.split(' […] '):
        rx = ''.join('(?:-|\x00)' if c == '-' else re.escape(c) + '\x00?' for c in norm(part))
        m = re.compile(rx).search(t, pos)
        if not m:
            return False
        pos = m.end()
    return True


def col_ok(pdf: Pdf, page: int, b, colname: str) -> bool:
    parts = [p.strip() for p in colname.replace('→', '+').split('+') if p.strip()]
    for bottom in (b[1] + 2, b[1] + 30):  # en-tête au-dessus du cadre, ou inclus dans son haut
        t = norm(pdf.text_in(page, [b[0] + 1, 100, b[2] - 1, bottom]))
        if any(norm(p)[:8] in t for p in parts):
            return True
    return False


def pos_ok(pdf: Pdf, page: int, b, colpos) -> bool:
    if not colpos:
        return True
    c, w = (b[0] + b[2]) / 2, pdf.width(page)
    return c < w / 2 if colpos == 1 else c > w / 2


def row_ok(pdf: Pdf, page: int, b, row: str, subtoks: frozenset = frozenset()) -> bool:
    """Intitulé de ligne : le mot vertical le plus proche du cadre (à sa gauche) appartient à l'intitulé déclaré ; pour une
    sous-ligne (« valeurs — A », « … — Terrain nu »), le sous-intitulé le plus proche parmi ceux de la page est le bon
    (« A + B » : cellule commune aux deux sous-lignes)."""
    left = [w for w in pdf.words(page) if w[2] <= b[0] + 2]
    # Mot vertical : plus haut que large et d'au moins 4 lettres (les intitulés de ligne en ont 5 ou plus ; « la », « le », « si »
    # d'une petite police horizontale peuvent être plus hauts que larges : hêtre, 5D-A2 bis).
    vs = [w for w in left if (w[3] - w[1]) > 1.5 * (w[2] - w[0]) and re.search(r'[^\W\d_]{4,}', w[4])]

    def dist(w):
        return max(0.0, w[1] - b[3], b[1] - w[3])

    def nearest_in(cands, toks):
        if not cands:
            return False
        m = min(dist(w) for w in cands)
        return any(w[4] in toks for w in cands if dist(w) == m)
    parts = row.split(' — ')
    main = set(parts[0].split())
    if not nearest_in(vs, main | {t for p in parts[1:] for t in p.replace('+', ' ').split()}):
        return False
    if len(parts) == 1:
        return True
    sub = set(parts[1].replace('+', ' ').split())
    return nearest_in([w for w in left if w[4] in (subtoks | sub) and w[4] not in main], sub)


# Texte invisible déclaré (« hidden_text_as_found » d'un itinéraire : [page, cadre]) : texte vectoriel minuscule masqué par une
# illustration (vignettes d'autres fiches, pin noir I12 p. 7). Seuls les mots dont la plus petite dimension est < 5 pt et dont
# le cadre est entièrement dans la zone sont retirés de toutes les vérifications ; un mot de taille normale ne l'est jamais.
HIDDEN_MAX = 5.0


def tiny_in(w, b) -> bool:
    return min(w[2] - w[0], w[3] - w[1]) < HIDDEN_MAX and b[0] <= w[0] and w[2] <= b[2] and b[1] <= w[1] and w[3] <= b[3]


class Masked(Pdf):
    """PDF dont les mots minuscules des zones de texte invisible déclarées sont retirés."""

    def __init__(self, pdf: Pdf, zones: dict):
        super().__init__(pdf.path)
        self.base, self.zones = pdf, zones

    def words(self, page: int) -> list[tuple]:
        return [w for w in self.base.words(page) if not any(tiny_in(w, b) for b in self.zones.get(page, []))]

    def width(self, page: int) -> float:
        return self.base.width(page)

    def pages(self) -> int:
        return self.base.pages()


VOCAB = ('classes', 'dimensions', 'user_dimensions', 'pictograms')


def load(path: Path = INV) -> dict:
    inv = json.loads(path.read_text(encoding='utf-8'))
    src = inv.get('vocabulary_from')
    if src:
        base = json.loads((ROOT / src).read_text(encoding='utf-8'))
        if base.get('vocabulary_from'):
            raise SystemExit(f'{path.name} : vocabulaire hérité d’un inventaire qui hérite lui-même')
        for k in VOCAB:
            if k in inv:
                raise SystemExit(f'{path.name} : « {k} » redéfini alors que le vocabulaire vient de {src}')
            inv[k] = base[k]
        for code, a in inv['ambiguities'].items():
            if code in base['ambiguities']:
                if set(a) != {'documents'}:
                    raise SystemExit(f'{path.name} : {code} existe dans {src} ; seuls ses documents se déclarent ici')
                inv['ambiguities'][code] = dict(base['ambiguities'][code], documents=a['documents'])
            elif not {'title', 'description', 'documents'} <= set(a):
                raise SystemExit(f'{path.name} : {code} nouvelle ambiguïté incomplète')
    return inv


def open_pdfs(inv: dict, data: Path) -> tuple[dict, list]:
    lock = cl.read_lock(cl.LOCK)['files']
    pdfs, blocked = {}, []
    for d in inv['documents']:
        lot = cl.load_lot(d['lot'], cl.LOTS_DIR)
        f = next(x for x in lot['files'] if x['key'] == d['file'])
        p = cl.file_path(data, lot, f)
        st = cl.check_file(p, lock.get(d['file']))
        if st != 'VERIFIED':
            blocked.append(f"{d['file']} : {st}")
        else:
            pdfs[d['code']] = Pdf(p)
    return pdfs, blocked


def run_checks(inv: dict, pdfs: dict) -> list[dict]:
    rows: list[dict] = []

    def check(cid: str, title: str, bad: list):
        rows.append({'id': cid, 'title': title, 'verdict': 'PASS' if not bad else 'FAIL', 'n_bad': len(bad), 'bad': bad[:25]})

    E = inv['entries']
    docs = {d['code']: d for d in inv['documents']}
    its = {(i['doc'], i['code']): i for i in inv['itineraries']}
    keys = [e['key'] for e in E]
    K = {e['key']: e for e in E}
    classes, dims, picto, amb = set(inv['classes']), set(inv['dimensions']), set(inv['pictograms']), inv['ambiguities']
    raw, zones = pdfs, collections.defaultdict(lambda: collections.defaultdict(list))
    for i in inv['itineraries']:
        for p, b in i.get('hidden_text_as_found', []):
            zones[i['doc']][p].append(b)
    pdfs = {c: Masked(x, zones[c]) if c in zones else x for c, x in raw.items()}

    # D01 structure ---------------------------------------------------------------------------------------------------
    bad = [k for k, n in collections.Counter(keys).items() if n > 1]
    bad += [e.get('key', '?') + ' : champ ' + ','.join(sorted(set(e) - ENTRY_KEYS)) for e in E if set(e) - ENTRY_KEYS]
    bad += [e['key'] + ' : préfixe' for e in E if not e['key'].startswith(f"{e['doc']}.{e['itinerary']}.")]
    bad += [e['key'] + ' : itinéraire inconnu' for e in E if (e['doc'], e['itinerary']) not in its]
    check('D01', f'Structure : {len(E)} clés uniques, champs connus, préfixe DOC.ITINÉRAIRE, itinéraire déclaré', bad)
    # D02 vocabulaires ------------------------------------------------------------------------------------------------
    bad = [e['key'] + ' : classe ' + e['class'] for e in E if e['class'] not in classes]
    bad += [e['key'] + ' : dimension ' + d for e in E for d in e['dims'] if d not in dims]
    bad += [e['key'] + ' : sans dimension' for e in E if not e['dims'] and e['class'] != 'contexte']
    bad += [e['key'] + ' : pictogramme ' + p for e in E if e['pictogram'] for p in e['pictogram'].split('+') if p not in picto]
    order = list(inv['pictograms'])  # combinaison (icône composée) : éléments uniques, dans l'ordre du vocabulaire
    bad += [e['key'] + ' : combinaison ' + e['pictogram'] for e in E if e['pictogram'] and all(p in picto for p in e['pictogram'].split('+'))
            and e['pictogram'].split('+') != sorted(set(e['pictogram'].split('+')), key=order.index)]
    bad += [e['key'] + ' : ambiguïté ' + a for e in E for a in e['ambiguities'] if a not in amb]
    bad += [d + ' : dimension utilisateur absente du vocabulaire' for d in inv['user_dimensions'] if d not in dims]
    check('D02', 'Vocabulaires : classes, dimensions (dont les 17 de l’utilisateur), pictogrammes, ambiguïtés', bad)
    # D03 itinéraires tels qu'écrits ------------------------------------------------------------------------------------
    bad = []
    for d in inv['documents']:
        pdf = pdfs[d['code']]
        if pdf.pages() != d['pages']:
            bad.append(f"{d['code']} : {pdf.pages()} pages au lieu de {d['pages']}")
        owner = collections.Counter(p for i in inv['itineraries'] if i['doc'] == d['code'] for p in i['pages'])
        todo = set(d.get('pages_not_yet_inventoried', []))  # inventaire en cours (5D-A2 bis) : pages déclarées, jamais rattachées
        bad += [f"{d['code']} p. {p} : rattachée {owner.get(p, 0)} fois" for p in range(1, d['pages'] + 1) if owner.get(p, 0) != (0 if p in todo else 1)]
        bad += [f"{d['code']} p. {p} : page « à inventorier » hors du document" for p in todo if not 1 <= p <= d['pages']]
    for i in inv['itineraries']:
        pdf = pdfs[i['doc']]
        full = {p: norm(pdf.text_in(p, [-1e4, -1e4, 1e4, 1e4])) for p in i['pages']}
        for p, kind in zip(i['pages'], i['page_kinds']):
            v = dict(i, **i.get('page_variants', {}).get(str(p), {}))  # variante d'écriture propre à une page, déclarée
            for s in [v['code'], v['taxa_as_written'], v['name_as_written'], v['title_as_written'], kind] + v['phases']:
                if norm(s) not in full[p]:
                    bad.append(f"{i['doc']}.{i['code']} p. {p} : « {s} » absent")
        if norm(i['territory_as_written']) not in full[i['territory_page']]:
            bad.append(f"{i['doc']}.{i['code']} : territoire « {i['territory_as_written']} » absent p. {i['territory_page']}")
        for ctx in i.get('contexts_as_written', {}).values():
            if norm(ctx) not in full[i['pages'][0]]:
                bad.append(f"{i['doc']}.{i['code']} : contexte « {ctx} » absent")
        for s in i.get('situations_as_written', []):  # texte vertical : mots présents sur une page de l'itinéraire
            if not any(all(t in {w[4] for w in pdf.words(p)} for t in s.split()) for p in i['pages']):
                bad.append(f"{i['doc']}.{i['code']} : situation « {s} » absente")
        for p, s in i.get('structural_text_as_written', []):
            if norm(s) not in full[p]:
                bad.append(f"{i['doc']}.{i['code']} p. {p} : texte de structure « {s} » absent")
        for p, b in i.get('hidden_text_as_found', []):  # zone de texte invisible : au moins un mot minuscule, aucun mot de taille normale
            inside = [w for w in raw[i['doc']].words(p) if b[0] <= w[0] and w[2] <= b[2] and b[1] <= w[1] and w[3] <= b[3]] if p in i['pages'] else []
            if not any(tiny_in(w, b) for w in inside):
                bad.append(f"{i['doc']}.{i['code']} p. {p} : zone de texte invisible {b} sans mot minuscule")
            bad += [f"{i['doc']}.{i['code']} p. {p} : mot de taille normale « {w[4]} » dans la zone de texte invisible" for w in inside if not tiny_in(w, b)][:3]
    check('D03', f"Itinéraires ({len(inv['itineraries'])}) : code, taxons, nom, intitulé, territoire, type de page, phases tels qu’écrits ; "
                 'chaque page rattachée à un seul itinéraire', bad)
    # D04 extraits dans leur cadre ----------------------------------------------------------------------------------------
    bad = []
    for e in E:
        it = its.get((e['doc'], e['itinerary']))
        if it and e['page'] not in it['pages']:
            bad.append(f"{e['key']} : page {e['page']} hors de l'itinéraire")
            continue
        if len(e['excerpt']) > 300:
            bad.append(f"{e['key']} : extrait de {len(e['excerpt'])} caractères")
        if not contains(pdfs[e['doc']].text_in(e['page'], e['bbox']), e['excerpt']):
            bad.append(f"{e['key']} : extrait absent du cadre {e['bbox']} p. {e['page']}")
    check('D04', 'Extraits exacts (≤ 300 caractères) présents dans leur cadre, sur leur page', bad)
    # D05 colonnes, D06 lignes ----------------------------------------------------------------------------------------------
    bad, bad6 = [], []
    subtoks = collections.defaultdict(set)
    for e in E:
        if ' — ' in e['row']:
            subtoks[(e['doc'], e['page'])] |= set(e['row'].split(' — ')[1].replace('+', ' ').split())
    for e in E:
        pdf, it = pdfs[e['doc']], its.get((e['doc'], e['itinerary']))
        if e['column'] != 'page':
            parts = [p.strip() for p in e['column'].replace('→', '+').split('+')]
            phases = it.get('page_variants', {}).get(str(e['page']), {}).get('phases', it['phases']) if it else []  # intitulé propre à une page, déclaré
            bad += [f"{e['key']} : colonne « {p} » hors des phases" for p in parts if it and p not in phases]
            if '→' not in e['column'] and not (col_ok(pdf, e['page'], e['bbox'], e['column']) and pos_ok(pdf, e['page'], e['bbox'], e.get('colpos'))):
                bad.append(f"{e['key']} : en-tête de colonne « {e['column']} » non trouvé au-dessus du cadre")
        if e['row'] not in HEADER_ROWS and not row_ok(pdf, e['page'], e['bbox'], e['row'], frozenset(subtoks[(e['doc'], e['page'])])):
            bad6.append(f"{e['key']} : intitulé de ligne « {e['row']} » absent à gauche du cadre")
    check('D05', 'Colonnes : phase de l’itinéraire, en-tête au-dessus du cadre, position déclarée si deux colonnes homonymes', bad)
    check('D06', 'Lignes : l’intitulé le plus proche du cadre appartient à l’intitulé déclaré (casse comprise), sous-lignes A / B et situations I12 comprises', bad6)
    # D07 valeurs, D08 formulations -------------------------------------------------------------------------------------------
    bad = [f"{e['key']} : valeur « {v} » absente de l'extrait" for e in E for v in e['values'] if norm(v) not in norm(e['excerpt'])]
    bad += [f"{e['key']} : extrait chiffré sans valeur relevée" for e in E
            if not e['values'] and e['class'] in ('valeur_de_reference',) and re.search(r'\d', e['excerpt'])]
    check('D07', f"Valeurs écrites ({sum(len(e['values']) for e in E)}) : chacune figure dans l’extrait ; aucune valeur hors extrait", bad)
    bad = [f"{e['key']} : formulation « {e['force_as_written']} » absente" for e in E
           if e['force_as_written'] and norm(e['force_as_written']).lower() not in norm(e['excerpt']).lower()]
    bad += [f"{e['key']} : modal « {m.group(0)} » sans formulation relevée" for e in E for m in [MODAL.search(e['excerpt'])] if m and not e['force_as_written']]
    check('D08', 'Formulations de force (doit, il faut, impératif…) : toutes relevées telles qu’écrites, jamais converties en force normative', bad)
    # D09 répétitions ------------------------------------------------------------------------------------------------------
    bad = [f"{e['key']} → {e['repeat_of']}" for e in E if e['repeat_of'] and (e['repeat_of'] not in K or K[e['repeat_of']]['doc'] != e['doc']
                                                                               or e['repeat_of'] == e['key'])]
    seen = collections.defaultdict(list)
    for e in E:
        seen[(e['doc'], e['page'], tuple(e['bbox']), norm(e['excerpt']))].append(e['key'])
    bad += ['doublon : ' + ', '.join(v) for v in seen.values() if len(v) > 1]
    check('D09', 'Répétitions : renvoi vers un relevé existant du même document ; aucun relevé en double (même cadre, même texte)', bad)
    # D10 pictogrammes et ambiguïtés -----------------------------------------------------------------------------------------
    bad = [e['key'] for e in E if bool(e['pictogram']) != ('DA-01' in e['ambiguities'])]
    for pat, a in TRIGGERS:
        bad += [f"{e['key']} : « {pat} » sans {a}" for e in E if re.search(pat, e['excerpt']) and a not in e['ambiguities']]
    bad += [e['key'] + ' : rappel réglementaire sans DA-16' for e in E if e['class'] == 'rappel_reglementaire' and 'DA-16' not in e['ambiguities']]
    used = collections.defaultdict(set)
    for e in E:
        for a in e['ambiguities']:
            used[a].add(e['doc'])
    bad += [f"{a} : documents déclarés {v['documents']} ≠ {sorted(used.get(a, set()))}" for a, v in amb.items() if v['documents'] != sorted(used.get(a, set()))]
    bad += [f'{a} : jamais citée' for a in amb if a not in used]
    check('D10', 'Ambiguïtés : pictogramme ⇔ DA-01, déclencheurs (t/ha, stères, exploitabilité, catégories, choix du chêne), rappel réglementaire ⇒ DA-16', bad)
    # D11 couverture --------------------------------------------------------------------------------------------------------
    # Décompte mot à mot : chaque occurrence d'un mot de la page (≥ 4 caractères ou chiffré) consomme une occurrence du même mot
    # dans les extraits de la page ; les intitulés (en-tête, lignes, colonnes, contextes) sont couverts. Seuls les fragments
    # de mise en page sont tolérés : début de mot coupé (« … - »), fin ou début d'un mot d'extrait (césure, ligature),
    # chiffre en exposant (m², 1re).
    def toks(s: str) -> list[str]:
        return [norm(t).rstrip('-') for t in re.split(r'\s+', s.replace(' […] ', ' ')) if norm(t)]
    bad = []
    for d in inv['documents']:
        pdf = pdfs[d['code']]
        for i in (x for x in inv['itineraries'] if x['doc'] == d['code']):
            for p in i['pages']:
                ex = [e for e in E if e['doc'] == d['code'] and e['page'] == p]
                if not ex:
                    bad.append(f"{d['code']} p. {p} : aucun relevé")
                    continue
                X = collections.Counter(t for e in ex for t in toks(e['excerpt']))
                allx = set(X)
                labels = FIXED_HEADER + [i['code'], d['code'], i['taxa_as_written'], i.get('page_variants', {}).get(str(p), {}).get('taxa_as_written', ''),
                                         i['name_as_written'], i['title_as_written'], i['territory_as_written']] \
                    + i['phases'] + i.get('page_variants', {}).get(str(p), {}).get('phases', []) + i.get('situations_as_written', []) + [s for pp, s in i.get('structural_text_as_written', []) if pp == p] \
                    + [e['row'] for e in ex] + list(i.get('contexts_as_written', {}).values())
                lab = {t for s in labels for t in toks(s)}
                # Un « mot » du PDF contenant des espaces (« x  entretiens », peuplier p. 1) compte pour chacun de ses morceaux.
                for t in (norm(m) for w in pdf.words(p) for m in w[4].split()):
                    if t.endswith('-') or not (len(t) > 3 or re.search(r'\d', t)):
                        continue
                    if X[t] > 0:
                        X[t] -= 1
                    elif t in lab:
                        continue
                    elif len(t) > 3 and any(x != t and (x.endswith(t) or x.startswith(t)) for x in allx):
                        continue
                    elif re.fullmatch(r'\(?\d', t) and any(t.strip('(') in x for x in allx):
                        continue
                    else:
                        bad.append(f"{d['code']} p. {p} : « {t} » non couvert")
    check('D11', 'Couverture : chaque page a des relevés ; chaque occurrence de mot de la page est dans un extrait ou un intitulé', bad)
    # D12 aucune force normative ---------------------------------------------------------------------------------------------
    txt = json.dumps(inv, ensure_ascii=False)
    bad = [k for k in ('"breach_effect"', '"normative_force"', '"obligation"', '"prohibition"', '"conformity_condition"', '"ACTIVE"', '"validated"', '"rule_id"')
           if k in txt]
    bad += [e['key'] for e in E if e['class'] not in classes]
    check('D12', 'Aucune force normative, aucun effet, aucun identifiant de règle, aucun statut ACTIVE ou validé dans l’inventaire', bad)
    return rows


def cmd_check(a) -> int:
    inv = load(Path(a.inventory))
    pdfs, blocked = open_pdfs(inv, Path(a.data))
    if blocked:
        for b in blocked:
            print(json.dumps({'status': 'BLOCKED', 'file': b}, ensure_ascii=False))
        print(json.dumps({'summary': 'BLOCKED_BY_ENVIRONMENT', 'BLOCKED': len(blocked)}, ensure_ascii=False))
        return 3
    rows = run_checks(inv, pdfs)
    for r in rows:
        print(json.dumps(r, ensure_ascii=False))
    n = sum(r['verdict'] == 'PASS' for r in rows)
    label = f"Inventaire {inv['step']} ({', '.join(d['code'] for d in inv['documents'])})" if inv.get('vocabulary_from') else 'Inventaire 5D-A'
    print(json.dumps({'summary': f'{label} : {n}/{len(rows)} PASS', 'entries': len(inv['entries']), 'BLOCKED': 0}, ensure_ascii=False))
    return 0 if n == len(rows) else 1


MUTATIONS = [
    ('M01', 'D04', 'mot de l’extrait altéré', lambda i: i['entries'][0].update(excerpt=i['entries'][0]['excerpt'].replace('e', 'é', 1))),
    ('M02', 'D04', 'cadre déplacé', lambda i: i['entries'][5].update(bbox=[b + 300 for b in i['entries'][5]['bbox']])),
    ('M03', 'D04', 'page fausse', lambda i: i['entries'][7].update(page=i['entries'][7]['page'] + 1)),
    ('M04', 'D07', 'valeur absente de l’extrait', lambda i: next(e for e in i['entries'] if e['values'])['values'].append('999 tiges/ha')),
    ('M05', 'D02', 'dimension inventée', lambda i: i['entries'][3]['dims'].append('fertilite_inventee')),
    ('M06', 'D02', 'classe normative', lambda i: i['entries'][4].update({'class': 'obligation'})),
    ('M07', 'D10', 'pictogramme sans DA-01', lambda i: next(e for e in i['entries'] if e['pictogram'])['ambiguities'].remove('DA-01')),
    ('M08', 'D11', 'relevé supprimé (page incomplète)', lambda i: i['entries'].pop(10)),
    ('M09', 'D08', 'formulation de force inventée', lambda i: i['entries'][2].update(force_as_written='il est obligatoire')),
    ('M10', 'D04', 'extrait > 300 caractères', lambda i: i['entries'][1].update(excerpt=i['entries'][1]['excerpt'] + ' […] ' + 'x' * 300)),
    ('M11', 'D06', 'intitulé de ligne faux', lambda i: next(e for e in i['entries'] if e['row'] == 'Enjeux').update(row='Objectifs')),
    ('M12', 'D05', 'colonne homonyme mal placée', lambda i: next(e for e in i['entries'] if e.get('colpos') == 1).update(colpos=3)),
    ('M13', 'D10', '« t/ha » sans DA-11', lambda i: next(e for e in i['entries'] if 't/ha' in e['excerpt'])['ambiguities'].remove('DA-11')),
    ('M14', 'D03', 'territoire réécrit', lambda i: next(x for x in i['itineraries'] if x['territory_as_written'] == 'Zone méditerranéenne').update(
        territory_as_written='Bourgogne-Franche-Comté')),
    ('M15', 'D12', 'effet réglementaire ajouté', lambda i: i.update(breach_effect='non_conformite')),
    ('M16', 'D09', 'renvoi de répétition vers une clé absente', lambda i: i['entries'][20].update(repeat_of='CB.I99.X')),
    ('M17', 'D05', 'colonne hors des phases', lambda i: i['entries'][12].update(column='Phase inventée')),
    ('M18', 'D10', 'rappel réglementaire sans DA-16', lambda i: next(e for e in i['entries'] if e['class'] == 'rappel_reglementaire')['ambiguities'].remove('DA-16')),
    ('M19', 'D11', 'cellule répétée sur la même page supprimée (I8M, 3e colonne)',
     lambda i: i['entries'].remove(next(e for e in i['entries'] if e['key'] == 'CB.I8M.D.VAL.MFT3.B'))),
    ('M21', 'D08', 'modal « doit » sans formulation relevée', lambda i: next(e for e in i['entries'] if e['force_as_written'] == 'doit').update(force_as_written=None)),
    ('M22', 'D02', 'combinaison de pictogrammes hors ordre', lambda i: next(e for e in i['entries'] if e['pictogram'] == 'oiseau+globe_thermometre').update(
        pictogram='globe_thermometre+oiseau')),
    ('M23', 'D06', 'sous-ligne A / B intervertie (I6M p. 14)', lambda i: next(e for e in i['entries'] if e['key'] == 'CB.I6M.R.VAL.CONV.A.1').update(
        row='valeurs — B')),
    ('M20', 'D06', 'sous-ligne I12 mal attribuée', lambda i: next(e for e in i['entries'] if e['key'] == 'CB.I12.B.RB.PREP').update(
        row='Objectifs et recommandations de gestion — Terrain nu')),
    ('M24', 'D03', 'page inventoriée déclarée « non encore inventoriée » (5D-A2 bis)',
     lambda i: i['documents'][1].update(pages_not_yet_inventoried=[30])),
    ('M25', 'D03', 'zone de texte invisible déclarée sur du texte de taille normale (5D-A2 ter)',
     lambda i: i['itineraries'][0].update(hidden_text_as_found=[[i['itineraries'][0]['pages'][0], [0, 0, 10000, 10000]]])),
    ('M26', 'D03', 'zone de texte invisible déclarée sans mot minuscule (5D-A2 ter)',
     lambda i: i['itineraries'][0].update(hidden_text_as_found=[[i['itineraries'][0]['pages'][0], [0, 0, 1, 1]]])),
]
MUTATIONS.sort(key=lambda m: m[0])


def cmd_selftest(a) -> int:
    base = load(Path(a.inventory))
    pdfs, blocked = open_pdfs(base, Path(a.data))
    if blocked:
        print(json.dumps({'summary': 'BLOCKED_BY_ENVIRONMENT', 'BLOCKED': len(blocked)}, ensure_ascii=False))
        return 3
    ok = 0
    ref = {r['id']: r['verdict'] for r in run_checks(base, pdfs)}
    if any(v != 'PASS' for v in ref.values()):
        print(json.dumps({'summary': 'inventaire de référence en échec : auto-contrôle impossible'}, ensure_ascii=False))
        return 1
    for mid, expect, title, fn in MUTATIONS:
        inv = copy.deepcopy(base)
        fn(inv)
        got = {r['id']: r['verdict'] for r in run_checks(inv, pdfs)}
        hit = got.get(expect) == 'FAIL'
        ok += hit
        print(json.dumps({'id': mid, 'title': title, 'expected_fail': expect, 'detected': hit,
                          'failed': sorted(k for k, v in got.items() if v == 'FAIL')}, ensure_ascii=False))
    print(json.dumps({'summary': f'Auto-contrôle inventaire 5D-A : {ok}/{len(MUTATIONS)} altérations détectées'}, ensure_ascii=False))
    return 0 if ok == len(MUTATIONS) else 1


# --------------------------------------------------------------------------------------------------------------------
def md_cell(s) -> str:
    return str(s if s is not None else '').replace('|', '\\|').replace('\n', ' ')


DEFAULT_RENDER = {  # rendu de l'inventaire 5D-A2 (Douglas, chênes blancs), inchangé
    'title': 'Étape 5D-A2 — Inventaire des références CNPF : Douglas et chênes blancs',
    'manifests': 'manifestes `sources/corpus/lots/fr-cnpf-douglas-2020.json` et `fr-cnpf-chenes-blancs-2020.json`.',
    'combes': ['- Les libellés d’inventaire des Combes (futaies et jeunes futaies de Douglas et de chêne) ne sont rattachés à aucun itinéraire : '
               'ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.',
               '- Les repères de phase (hauteur, Dg, G/ha, âge) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.',
               '- La densité (N/ha) est la seule dimension calculable ; sans itinéraire ni phase, elle ne permet d’évaluer aucune référence.'],
    'next': ['- L’inventaire est terminé pour ces deux documents ; la proposition de schéma (5D-A3) n’est pas faite tant que tu ne l’as pas relu.',
             '- Points à trancher avant 5D-A3 : DA-02 (statut des valeurs), DA-09 (territoires hors référentiel), DA-17/DA-20 (contextes méditerranéens), '
             'DA-12 (choix du chêne), classes et dimensions proposées ici, codes documentaires.'],
    'synthesis': '5D_A_INVENTAIRE_DOUGLAS_CHENES.md',
    'register': '5D_A_REGISTRE_REFERENCES_CNPF.md',
    'register_title': 'Étape 5D-A2 — Registre des relevés CNPF (Douglas, chênes blancs)',
}


def cmd_render(a) -> int:
    inv = load(Path(a.inventory))
    out = Path(a.out)
    E = inv['entries']
    its = inv['itineraries']
    dims = inv['dimensions']
    C = collections.Counter
    by_it = collections.defaultdict(list)
    for e in E:
        by_it[(e['doc'], e['itinerary'])].append(e)
    docs = {d['code']: d for d in inv['documents']}
    codes = list(docs)
    rd = inv.get('render') or DEFAULT_RENDER
    try:
        inv_rel = Path(a.inventory).resolve().relative_to(ROOT).as_posix()
    except ValueError:
        inv_rel = Path(a.inventory).name
    # ---- Synthèse ----
    L = [f"# {rd['title']}", '',
         f"Date : {inv['date']}. Document généré par `tooling/corpus/inventory_5da.py render` depuis "
         f'`{inv_rel}` — ne pas modifier à la main.', '',
         f"**{inv['status']}**", '',
         '- ' + inv['keys_note'], '- ' + inv['excerpt_note'], '- ' + inv['repeat_note'], '- ' + inv['copyright_note'], '',
         '## 1. Documents', '', '| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |', '| --- | --- | --- | --- | --- | --- | --- |']
    for d in inv['documents']:
        L.append(f"| {d['code']} | `{d['lot']}` | `{d['file']}` | {d['pages']} | {d['label_by_user']} | {', '.join(d['taxa_by_user'])} | "
                 f"{sum(e['doc'] == d['code'] for e in E)} |")
    for d in inv['documents']:
        if d.get('pages_not_yet_inventoried'):
            todo = d['pages_not_yet_inventoried']
            L += ['', f"**Inventaire partiel** : {d['code']}, {d['pages'] - len(todo)} pages sur {d['pages']} inventoriées ; "
                  f"pages {todo[0]} à {todo[-1]} non encore inventoriées (aucun relevé, aucune conclusion)."]
    L += ['', 'Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : '
          + rd['manifests'], '',
          '## 2. Itinéraires tels qu’écrits', '',
          '| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |', '| --- | --- | --- | --- | --- | --- | --- | --- | --- |']
    for i in its:
        ex = by_it[(i['doc'], i['code'])]
        L.append(f"| {i['doc']} | {i['code']} | {'-'.join(map(str, i['pages']))} | {md_cell(i['taxa_as_written'])} | {md_cell(i['title_as_written'])} | "
                 f"{md_cell(i['territory_as_written'])} | {' → '.join(i['phases'])} | {len(ex)} | {sum(len(e['values']) for e in ex)} |")
    notes = [f"- {i['doc']}.{i['code']} : {i['note']}" for i in its if i.get('note')]
    notes += [f"- {i['doc']}.{i['code']} : contextes {'; '.join(k + ' = « ' + v + ' »' for k, v in i['contexts_as_written'].items())}" for i in its if i.get('contexts_as_written')]
    notes += [f"- {i['doc']}.{i['code']} : situations de départ {', '.join(i['situations_as_written'])}" for i in its if i.get('situations_as_written')]
    L += ['', *notes, '', '## 3. Classes de relevé', '', '| Classe | Définition | ' + ' | '.join(codes) + ' |', '| --- | --- |' + ' --- |' * len(codes)]
    for k, v in inv['classes'].items():
        L.append(f"| `{k}` | {md_cell(v)} | " + ' | '.join(str(sum(e['class'] == k and e['doc'] == c for e in E)) for c in codes) + ' |')
    L += ['', 'Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » '
          'reste une référence technique, jamais une obligation ni un seuil de conformité.', '',
          '## 4. Dimensions d’entrée dont dépendent les références', '',
          'Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. '
          'Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.', '',
          '| Dimension | Origine | ' + ' | '.join('Relevés ' + c for c in codes) + ' | Disponibilité dans le modèle actuel | Étape qui la fournira |',
          '| --- | --- |' + ' --- |' * len(codes) + ' --- | --- |']
    for k, v in dims.items():
        L.append(f"| `{k}` ({v['label']}) | {v['origin']} | " + ' | '.join(str(sum(k in e['dims'] and e['doc'] == c for e in E)) for c in codes)
                 + f" | {md_cell(v['model_availability'])} | {v['future_step']} |")
    evaluable = {'densite'}
    ne = [e for e in E if any(d not in evaluable for d in e['dims']) or not e['dims']]
    L += ['', f"Sur {len(E)} relevés, {len(E) - len(ne)} ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois "
          "l’itinéraire et la phase connus, qui ne sont jamais déduits. "
          f"{len(ne)} dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.", '',
          '## 5. Ambiguïtés et divergences (aucune n’est résolue)', '', '| Code | Intitulé | Description | Documents | Relevés |', '| --- | --- | --- | --- | --- |']
    for k, v in inv['ambiguities'].items():
        L.append(f"| {k} | {md_cell(v['title'])} | {md_cell(v['description'])} | {', '.join(v['documents'])} | {sum(k in e['ambiguities'] for e in E)} |")
    L += ['', '## 6. Pictogrammes', '', 'Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée '
          '(ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.', '',
          '| Code | Description visuelle | Relevés |', '| --- | --- | --- |']
    for k, v in inv['pictograms'].items():
        L.append(f"| `{k}` | {v} | {sum(1 for e in E if e['pictogram'] and k in e['pictogram'].split('+'))} |")
    L += ['', '## 7. Formulations de force relevées (telles qu’écrites)', '',
          'Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).', '',
          '| Formulation | Relevés |', '| --- | --- |']
    for k, n in C(e['force_as_written'] for e in E if e['force_as_written']).most_common():
        L.append(f'| « {k} » | {n} |')
    L += ['', '## 8. Mentions réglementaires dans les sources techniques', '']
    for e in E:
        if e['class'] == 'rappel_reglementaire' or 'DA-16' in e['ambiguities']:
            L.append(f"- `{e['key']}` (p. {e['page']}) — {md_cell(e['note'])}")
    L += ['', 'Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte '
          'réglementaire (lot distinct), jamais déduite d’un document CNPF.', '',
          '## 9. Pertinence pour les Combes (sans évaluation)', '', *rd['combes'], '',
          '## 10. Vers 5D-A3 (aucune migration proposée ici)', '', *rd['next'], '',
          f"Registre détaillé des {len(E)} relevés : `{rd['register']}`.", '']
    (out / rd['synthesis']).write_bytes('\n'.join(L).encode('utf-8'))  # LF, y compris sous Windows
    # ---- Registre ----
    R = [f"# {rd['register_title']}", '',
         'Généré par `tooling/corpus/inventory_5da.py render` — ne pas modifier à la main. Document de revue : extraits exacts, privé.', '']
    for i in its:
        R += [f"## {i['doc']}.{i['code']} — {i['name_as_written']} : {i['title_as_written']} ({i['territory_as_written']}, p. {'-'.join(map(str, i['pages']))})", '',
              '| Clé | p. | Ligne | Colonne | Classe | Extrait | Valeurs | Dépend de | Picto | Force écrite | Répète | Ambiguïtés | Note |',
              '| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |']
        for e in by_it[(i['doc'], i['code'])]:
            R.append(f"| `{e['key']}` | {e['page']} | {md_cell(e['row'])} | {md_cell(e['column'])}{' (' + str(e['colpos']) + ')' if e.get('colpos') else ''} | "
                     f"{e['class']} | {md_cell(e['excerpt'])} | {md_cell('; '.join(e['values']))} | {', '.join(e['dims'])} | {e['pictogram'] or ''} | "
                     f"{md_cell(e['force_as_written'])} | {e['repeat_of'] or ''} | {', '.join(e['ambiguities'])} | {md_cell(e['note'])} |")
        R.append('')
    (out / rd['register']).write_bytes('\n'.join(R).encode('utf-8'))  # LF, y compris sous Windows
    print(f"render : {len(E)} relevés, {len(its)} itinéraires")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    for name in ('check', 'selftest', 'render'):
        s = sub.add_parser(name)
        s.add_argument('--inventory', default=str(INV))
        s.add_argument('--data', default=str(ROOT / 'data/corpus'))
        if name == 'render':
            s.add_argument('--out', default=str(ROOT / 'docs/step-5'))
    a = ap.parse_args()
    return {'check': cmd_check, 'selftest': cmd_selftest, 'render': cmd_render}[a.cmd](a)


if __name__ == '__main__':
    sys.exit(main())
