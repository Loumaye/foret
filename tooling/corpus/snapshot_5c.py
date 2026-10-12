#!/usr/bin/env python3
"""Étape 5C : empreinte des lignes d'un lot déjà chargé (T1), pour prouver qu'un lot postérieur ne les modifie pas.

Pour chaque table du corpus, nombre de lignes et MD5 de leur texte complet (toutes colonnes), restreints aux objets du
lot (identifiants lus dans <lot>-resolved.json). Sortie : une ligne « table=nombre:md5 » par table, ordre fixe.
Usage : snapshot_5c.py --db <base> --resolved <build>/t1-resolved.json [--resolved <build>/t2a-resolved.json …]
Plusieurs lots : une série de lignes par lot, préfixées par le lot (« T1 corpus.rule=… »).
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--db', required=True)
    ap.add_argument('--resolved', required=True, action='append')
    a = ap.parse_args()
    out = []
    for f in a.resolved:
        res = json.loads(Path(f).read_text(encoding='utf-8'))
        arr = lambda xs: "ARRAY[" + ','.join(f"'{x}'" for x in sorted(xs)) + "]::uuid[]"
        V = arr(r['version_id'] for r in res['rules'].values())
        R = arr(r['rule_id'] for r in res['rules'].values())
        C = arr(c['id'] for c in res['citations'].values())
        W = arr(v['id'] for v in res['variables'].values())
        tables = [
            ('corpus.rule', f'id = ANY({R})'),
            ('corpus.rule_version', f'id = ANY({V})'),
            ('corpus.rule_parameter', f'rule_version_id = ANY({V})'),
            ('corpus.rule_citation', f'rule_version_id = ANY({V})'),
            ('corpus.rule_territory', f'rule_version_id = ANY({V})'),
            ('corpus.rule_relation', f'from_version_id = ANY({V}) OR to_version_id = ANY({V})'),
            ('corpus.citation', f'id = ANY({C})'),
            ('corpus.variable', f'id = ANY({W})'),
        ]
        q = ' UNION ALL '.join(f"SELECT '{res['batch']} {t}' || '=' || count(*) || ':' || md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM {t} x WHERE {w}"
                               for t, w in tables)
        r = subprocess.run(['psql', '-X', '-At', '-v', 'ON_ERROR_STOP=1', '-d', a.db, '-c', q], capture_output=True, text=True)
        if r.returncode != 0:
            print(r.stderr.strip(), file=sys.stderr)
            return 1
        out.append(r.stdout.strip())
    print('\n'.join(out))
    return 0


if __name__ == '__main__':
    sys.exit(main())
