# Contrôles positifs et négatifs de l'exception nominative 0030 du garde-fou 5C (copies jetables du dossier de migrations).
import hashlib, shutil, sys, tempfile
from pathlib import Path
root = Path(sys.argv[1]); sys.path.insert(0, str(root / 'tooling/corpus')); sys.argv = sys.argv[:1]
import rules_5c as r
mig = root / 'packages/db/migrations'
f30 = mig / '0030_corpus_access_scope.sql'
print('empreinte 0030 :', hashlib.sha256(f30.read_bytes()).hexdigest())
print('exception épinglée :', r.PERIMETER_5C_EXCEPTIONS)
def case(label, prep, expect_violation):
    with tempfile.TemporaryDirectory() as d:
        dd = Path(d) / 'migrations'; shutil.copytree(mig, dd); prep(dd)
        v = r.perimeter_violations(dd)
        ok = bool(v) == expect_violation
        print(('PASS' if ok else 'FAIL'), label, '→', v or 'aucune violation')
        return ok
res = [
 case('P1 dépôt réel (0001 → 0033) : aucune violation (0030 acceptée par son empreinte, 0033 hors périmètre 5C)', lambda d: None, False),
 case('N1 0030 modifiée (un octet ajouté) : exception invalidée', lambda d: (d / '0030_corpus_access_scope.sql').write_bytes(f30.read_bytes() + b'\n'), True),
 case('N2 contenu exact de 0030 sous un autre nom (0034_copie.sql) : refusé', lambda d: (d / '0034_copie.sql').write_bytes(f30.read_bytes()), True),
 case('N3 0030 renommée (même contenu, autre nom) : refusée', lambda d: (d / '0030_corpus_access_scope.sql').rename(d / '0030_autre_nom.sql'), True),
 case('N4 nouvelle migration corpus non autorisée (0034) : refusée', lambda d: (d / '0034_corpus_touch.sql').write_text('ALTER TABLE corpus.rule_version ADD COLUMN x int;\n'), True),
]
print('EXCEPTION 0030 :', 'PASS' if all(res) else 'FAIL', f'({sum(res)}/{len(res)})')
sys.exit(0 if all(res) else 1)
