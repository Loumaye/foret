set -u
export PYTHONDONTWRITEBYTECODE=1
cd /src
n=0; f=0
for INVF in sources/corpus/inventory/fr-web-*.statements.json sources/corpus/inventory/fr-cnpf-brochure-*.statements.json sources/corpus/inventory/fr-cnpf-pub-*.statements.json; do
  G=$(basename "$INVF" .statements.json)
  c=$(python3 tooling/corpus/inventory_brochures.py check --inventory "$INVF" --data /src/data/corpus | tail -1)
  rc1=$?
  s=$(python3 tooling/corpus/inventory_brochures.py selftest --inventory "$INVF" --data /src/data/corpus | tail -1)
  echo "$G | $c | $s"
  n=$((n+1))
  case "$c$s" in *FAIL*|*BLOCKED_BY*|*impossible*) f=$((f+1));; esac
done
echo "TOTAL $n inventaires ; $f avec FAIL"
