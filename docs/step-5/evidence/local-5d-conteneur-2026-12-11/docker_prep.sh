set -u
export PYTHONDONTWRITEBYTECODE=1
cd /src
eval "$(grep -E '^LOTS=' tooling/corpus/run-5da.sh)"
eval "$(grep -E '^LOTS="\$LOTS' tooling/corpus/run-5da.sh)"
echo "lots : $(echo $LOTS | wc -w)"
python3 tooling/corpus/corpus_lot.py lint $LOTS | tail -1
rm -rf /tmp/prep && mkdir -p /tmp/prep
python3 tooling/corpus/corpus_lot.py prepare $LOTS --data /src/data/corpus --out /tmp/prep/build > /tmp/prep/prepare.txt 2>&1; rc=$?
echo "prepare rc=$rc"
grep -iE "citation|problème|FAIL|erreur" /tmp/prep/prepare.txt | head -60
tail -5 /tmp/prep/prepare.txt
