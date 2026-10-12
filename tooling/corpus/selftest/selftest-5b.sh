#!/usr/bin/env bash
# Auto-contrôle de la chaîne 5B sur jeu SYNTHÉTIQUE : un cas nominal et des altérations qui doivent être détectées.
# SB01 nominal → PASS ; SB02 fichier publié altéré → FAIL ; SB03 fichier publié introuvable → BLOCKED_BY_ENVIRONMENT ;
# SB04 citation absente du fichier → FAIL ; SB05 citation présente sur deux pages → FAIL ;
# SB06 territoire introuvable dans le COG → FAIL ; SB07-SB08 verrou observed / validated ; SB09 fichier local modifié ; SB10 notice avec fichier ; SB11 projet d'annexe approuvé ; SB12 page non citable ; SB13 extrait sur une notice sans fichier. Résultats : docs/step-5/results/5b/selftest-5b.jsonl
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
BASE="${TMPDIR:-/tmp}/foret-5b-selftest"
OUT="${CORPUS_RESULTS:-$ROOT/docs/step-5/results/5b}"
mkdir -p "$OUT"; : > "$OUT/selftest-5b.jsonl"
pass=0; total=0
run() {  # id titre code_attendu mutation
  local id="$1" title="$2" want="$3" mut="$4" F="$BASE/$1"
  rm -rf "$F" "$BASE/sb09-data" "$BASE/sb09-build"; python3 "$ROOT/tooling/corpus/selftest/make_fixture.py" "$F"
  ( cd "$F" && eval "$mut" )
  CORPUS_DATA=$F/data CORPUS_LOTS="syn-cog syn-ser syn-srgs" CORPUS_LOTS_DIR=$F/lots CORPUS_LOCK=$F/lock.json COMBES_SOURCES=/nonexistent \
    CORPUS_WORK=$F/work CORPUS_RESULTS=$F/res CORPUS_PILOT=$F/pilot.json FORET_5B_DB=foret_5b_selftest \
    bash "$ROOT/tooling/corpus/run-5b.sh" > "$F/run.log" 2>&1
  local rc=$? st; st=$(python3 -c "import json;print(json.load(open('$F/res/status.json'))['status'])" 2>/dev/null || echo none)
  total=$((total + 1)); local v=FAIL; [ "$rc" = "$want" ] && v=PASS && pass=$((pass + 1))
  printf '{"id": "%s", "title": "%s", "expected": "code %s", "obtained": "code %s (%s)", "verdict": "%s"}\n' "$id" "$title" "$want" "$rc" "$st" "$v" | tee -a "$OUT/selftest-5b.jsonl"
}
run SB01 "Jeu synthétique nominal : PASS" 0 "true"
# SB07, SB08 : sémantique du verrou après le passage nominal (observed / validated).
lockchk() {  # id titre expression_python
  local L="$BASE/SB01/res/sources.lock.after-fetch.json" v=FAIL ob
  ob=$(python3 -c "import json;L=json.load(open('$L'))['files'];print($3)" 2>&1)
  total=$((total + 1)); [ "$ob" = "True" ] && v=PASS && pass=$((pass + 1))
  printf '{"id": "%s", "title": "%s", "expected": "True", "obtained": "%s", "verdict": "%s"}\n' "$1" "$2" "$ob" "$v" | tee -a "$OUT/selftest-5b.jsonl"
}
lockchk SB07 "Empreinte fixée au premier téléchargement : statut observed, jamais validated" "L['syn-cog-commune']['status']=='observed' and L['syn-cog-commune']['validated_by'] is None and [o['by'] for o in L['syn-cog-commune']['observations']]==['first_fetch']"
lockchk SB08 "Observation concordante ajoutée sans changer le statut (observed reste observed, validated reste validated)" "[o['by'] for o in L['syn-ser-pub']['observations']]==['fixture','chain_fetch'] and L['syn-ser-pub']['status']=='observed' and L['syn-srgs']['status']=='validated'"
# SB09 : fichier local modifié après téléchargement → la préparation (hors réseau) le refuse.
F1="$BASE/SB01"; cp -r "$F1/data" "$BASE/sb09-data"; printf x >> "$BASE/sb09-data/syn-srgs/syn-srgs.pdf"
python3 "$ROOT/tooling/corpus/corpus_lot.py" prepare syn-cog syn-ser syn-srgs --lots-dir "$F1/lots" --lock "$F1/res/sources.lock.after-fetch.json" \
  --data "$BASE/sb09-data" --out "$BASE/sb09-build" > "$BASE/sb09.log" 2>&1; rc9=$?
total=$((total + 1)); v=FAIL; [ "$rc9" = 1 ] && grep -q "empreinte ou taille différente" "$BASE/sb09.log" && v=PASS && pass=$((pass + 1))
printf '{"id": "SB09", "title": "Fichier local modifié après téléchargement : FAIL à la préparation (SHA-256)", "expected": "code 1", "obtained": "code %s", "verdict": "%s"}\n' "$rc9" "$v" | tee -a "$OUT/selftest-5b.jsonl"
run SB02 "Fichier publié altéré (un octet ajouté) : FAIL au téléchargement" 1 "printf x >> remote/syn-srgs.pdf"
run SB03 "Fichier publié introuvable : BLOCKED_BY_ENVIRONMENT, jamais PASS" 3 "rm remote/syn-annexe.pdf"
run SB04 "Citation absente du fichier : FAIL à la préparation" 1 "sed -i 's/NOR : SYNT0000000A Par arrete/NOR : SYNT9999999Z Par arrete/' lots/syn-srgs.json"
run SB05 "Citation présente sur deux pages : FAIL (page unique exigée)" 1 "sed -i 's/Arrete du 4 mars 2020 portant approbation/Le present arrete entrera en vigueur/' lots/syn-srgs.json"
run SB06 "Territoire du document introuvable dans le COG : FAIL" 1 "sed -i 's/\"Région Fictive Une\"/\"Région Inexistante\"/' lots/syn-srgs.json"
run SB10 "Notice officielle déclarée avec un fichier : FAIL (aucun faux fichier ni faux SHA-256)" 1 "python3 -c \"import json;p='lots/syn-srgs.json';d=json.load(open(p));[x.update(file='syn-arrete') for x in d['documents'] if x['key']=='act-notice'];json.dump(d,open(p,'w'))\""
run SB11 "Annexe en cours d'approbation reliée à un acte d'approbation : FAIL" 1 "python3 -c \"import json;p='lots/syn-srgs.json';d=json.load(open(p));[x.update(links=[{'kind':'approved_by','to':'act-notice'}]) for x in d['documents'] if x['key']=='annexe-projet'];json.dump(d,open(p,'w'))\""
run SB12 "Citation trouvée sur une page non citable (p. 2 d'une copie limitée à la p. 1) : FAIL" 1 "python3 -c \"import json;p='lots/syn-srgs.json';d=json.load(open(p));[c.update(expect_text='Texte non date (copie de travail fictive)') for c in d['citations'] if c['key']=='titre'];json.dump(d,open(p,'w'))\""
run SB13 "Citation de notice sans fichier portant un extrait ou une page : FAIL" 1 "python3 -c \"import json;p='lots/syn-srgs.json';d=json.load(open(p));d['notice_citations'][0]['expect_text']='texte inventé';json.dump(d,open(p,'w'))\""
echo "Auto-contrôle de la chaîne 5B : $pass/$total PASS"
[ "$pass" = "$total" ]
