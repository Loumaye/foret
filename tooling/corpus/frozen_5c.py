#!/usr/bin/env python3
"""Étape 5C : contrôle des empreintes figées de TOUS les lots transcrits (T1, T2a, T2b, T2c…).

Pour chaque fichier `<lot>.<lot>.hashes.json` (schéma corpus-rules-frozen-hashes-v1) :
  F1 empreintes TypeScript du passage courant (hash-ts*.jsonl) = empreintes figées (identifiant, version, spécification,
     empreinte), ni plus ni moins ;
  F2 sorties régénérées par rules_5c.py prepare (load.sql, resolved.json, hash-input.json) = SHA-256 figés, octet pour
     octet ;
  F3 empreintes calculées par la base (corpus.content_hash) pour les versions figées = empreintes figées.
Aucune valeur n'est recalculée ni corrigée : toute différence est un FAIL.
Usage : frozen_5c.py --db <base> --build <dossier> --pair <hashes.json> <hash-ts.jsonl> [--pair …] --out <jsonl>
Code de sortie : 0 si tout est PASS, 1 sinon.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path


def sql(db: str, query: str):
    r = subprocess.run(['psql', '-X', '-At', '-v', 'ON_ERROR_STOP=1', '-d', db, '-c', query], capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stderr.strip())
    out = r.stdout.strip()
    return json.loads(out) if out else None


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--db', required=True)
    ap.add_argument('--build', required=True)
    ap.add_argument('--pair', nargs=2, action='append', required=True, metavar=('HASHES', 'HASH_TS'))
    ap.add_argument('--out', required=True)
    a = ap.parse_args()
    rows = []

    def check(cid: str, title: str, expected, obtained):
        rows.append({'id': cid, 'title': title, 'expected': expected, 'obtained': obtained,
                     'verdict': 'PASS' if expected == obtained else 'FAIL'})

    for hashes, hash_ts in a.pair:
        fr = json.loads(Path(hashes).read_text(encoding='utf-8'))
        b = fr['batch']
        cur = {}
        for line in Path(hash_ts).read_text(encoding='utf-8').splitlines():
            if line.strip():
                d = json.loads(line)
                cur[d['code']] = {'version_id': d['version_id'], 'spec': d['spec'], 'hash': d['hash']}
        check(f'F1:{b}', f'{b} : empreintes TypeScript du passage = {len(fr["versions"])} empreintes figées', fr['versions'], cur)
        regen = {k: hashlib.sha256((Path(a.build) / k).read_bytes()).hexdigest() if (Path(a.build) / k).is_file() else None
                 for k in fr['generated']}
        check(f'F2:{b}', f'{b} : sorties régénérées = SHA-256 figés (octet pour octet)', fr['generated'], regen)
        ids = ','.join(f"'{x['version_id']}'" for x in fr['versions'].values())
        got = sql(a.db, f"""SELECT coalesce(json_object_agg(r.code, json_build_object('version_id', v.id,
              'spec', corpus.content_rule_version(v.id) ->> 'spec', 'hash', corpus.content_hash(corpus.content_rule_version(v.id)))), '{{}}')
              FROM corpus.rule_version v JOIN corpus.rule r ON r.id = v.rule_id WHERE v.id = ANY(ARRAY[{ids}]::uuid[])""") or {}
        check(f'F3:{b}', f'{b} : empreintes calculées par la base = empreintes figées', fr['versions'],
              {k: {'version_id': got[k]['version_id'], 'spec': got[k]['spec'], 'hash': got[k]['hash']} for k in sorted(got)})

    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    with open(a.out, 'w', encoding='utf-8') as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + '\n')
    for r in rows:
        print(f"{r['id']} {r['verdict']} {r['title']}")
    n = sum(r['verdict'] == 'PASS' for r in rows)
    print(f'Empreintes figées : {n}/{len(rows)} PASS')
    return 0 if n == len(rows) else 1


if __name__ == '__main__':
    sys.exit(main())
