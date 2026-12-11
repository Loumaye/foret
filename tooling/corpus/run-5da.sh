#!/usr/bin/env bash
# Étape 5D-A1 / 5D-A2 / 5D-A1 bis : lots documentaires CNPF (Douglas, chênes blancs et, depuis le 2026-12-08, les 16 autres guides du dossier « CNPF ESSENCE » ; copies fournies par l'utilisateur), SANS RÉSEAU.
#   0. outils ; cohérence des deux lots (lint) ; vérification des fichiers contre le verrou (jamais téléchargés : un fichier
#      absent donne BLOCKED_BY_ENVIRONMENT) ;
#   1. inventaire 5D-A2 : contrôle (D01–D12) et auto-contrôle par altérations ; inventaire 5D-A2 bis du hêtre (même contrôle
#      D01–D12, vocabulaire hérité, pages non encore inventoriées déclarées) ; inventaires des guides de stations (5D-C3a B,
#      inventory_stations.py : S01–S09 et auto-contrôle ; guide scanné : S09 NON_EVALUABLE avec motif) ;
#      inventaires des énoncés chiffrés des brochures chêne (préparation 5D-D3, inventory_brochures.py : B01–B07 et auto-contrôle) ;
#   2. run-5c complet (base conservée : KEEP_5C_DB=1) — non-régression 5C et empreintes figées T1–T2c avant tout chargement 5D-A ;
#   3. préparation des deux lots (load.sql déterministe) ; empreintes avant ; chargement deux fois (idempotence) ; empreintes après ;
#   4. contrôles A01–A10 (check_5da.py) : documents techniques tels que déclarés, aucune règle, aucune donnée Combes ni ligne T1–T2c
#      modifiée, empreintes figées 12/12 après chargement.
# Aucune règle, aucune recommandation, aucun seuil n'est transcrit. Statuts : PASS, FAIL, BLOCKED_BY_ENVIRONMENT (code 3).
# Résultats : docs/step-5/results/5da/ (et docs/step-5/results/5c/ pour l'étape 2).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DB="${FORET_5C_DB:-foret_5c}"
DATA="${CORPUS_DATA:-$ROOT/data/corpus}"
LOTS="fr-cnpf-douglas-2020 fr-cnpf-chenes-blancs-2020 fr-cnpf-cedre-2020 fr-cnpf-chataignier-2020 fr-cnpf-chene-rouge-2020 fr-cnpf-epicea-commun-2020 fr-cnpf-epicea-sitka-2020 fr-cnpf-feuillus-precieux-2020 fr-cnpf-hetre-2020 fr-cnpf-meleze-2020 fr-cnpf-noyers-2020 fr-cnpf-peuplier-2020 fr-cnpf-pin-alep-2020 fr-cnpf-pin-maritime-2020 fr-cnpf-pin-sylvestre-2020 fr-cnpf-pins-noirs-2020 fr-cnpf-robiniers-2020 fr-cnpf-sapin-pectine-2020"
# 5D-C3a : guides de stations et de choix des essences (famille other_technical, type catalogue_stations)
LOTS="$LOTS fr-stations-autunois-uchon fr-stations-champagne-humide-2002 fr-stations-depression-perivosgienne-2014 fr-stations-deuxieme-plateau-2001 fr-stations-morvan-2015 fr-stations-pentes-intermediaires-2001 fr-stations-plaine-saone-1998 fr-stations-plateaux-calcaires-hs-1999 fr-stations-plateaux-calcaires-nord-est fr-stations-premiers-plateaux-1999 fr-stations-sologne-bourbonnaise fr-stations-sundgau-belfort-2011 fr-stations-vallee-ognon-2010 fr-stations-vosges-comtoises-2008"
# 5D-C3a, lot IGN : copies des guides et catalogues de stations téléchargées depuis la base IGN (URL et date au manifeste et au verrou)
LOTS="$LOTS fr-ign-stations-annexes-morvan-1994 fr-ign-stations-autunois-uchon fr-ign-stations-champagne-humide-1991 fr-ign-stations-champagne-humide-2002-fiches fr-ign-stations-champagne-humide-parcours fr-ign-stations-cote-chalonnaise-1992 fr-ign-stations-milieux-alluviaux-2010 fr-ign-stations-mille-etangs-1993 fr-ign-stations-morvan-1997 fr-ign-stations-morvan-2015 fr-ign-stations-pays-othe-2005 fr-ign-stations-pays-othe-sylviculteur-1992 fr-ign-stations-plateaux-calcaires-bourguignons-1986 fr-ign-stations-plateaux-calcaires-champagne-bourgogne-2004 fr-ign-stations-plateaux-calcaires-ouest-bourgogne-2006 fr-ign-stations-sologne-bourbonnaise-cle-1995 fr-ign-stations-sundgau-1989 fr-ign-stations-terres-agricoles-haute-saone-1997"
# Brochures chênes et Douglas (CRPF / CNPF, fournies par l'utilisateur) : verrouillage seulement, aucun seuil (préparation 5D-D3)
LOTS="$LOTS fr-cnpf-brochure-chene-bois-moyens-2012 fr-cnpf-brochure-chene-chenaies-pauvres-2012 fr-cnpf-brochure-chene-diagnostic-2012 fr-cnpf-brochure-chene-entretien-jeunes-2012 fr-cnpf-brochure-chene-irregulier-travaux-2017 fr-cnpf-brochure-chene-renouveler-2012 fr-cnpf-brochure-chene-rouge-fiche-morvan fr-cnpf-brochure-chene-sessile-fiche-morvan fr-cnpf-brochure-chene-sessile-pedoncule-2012 fr-cnpf-brochure-chene-traitement-irregulier-bourgogne fr-cnpf-brochure-douglas-elagage fr-cnpf-brochure-douglas-fiche-1-melange-2023 fr-cnpf-brochure-douglas-fiche-2-regeneration-2023 fr-cnpf-brochure-douglas-fiche-3-climat-2023 fr-cnpf-brochure-douglas-fiche-4-sols-2023 fr-cnpf-brochure-douglas-fiche-5-reseau-2023 fr-cnpf-brochure-douglas-futaie-irreguliere-2013 fr-cnpf-brochure-douglas-itineraires fr-cnpf-brochure-douglas-quand-recolter-2010 fr-cnpf-brochure-douglas-regeneration-morvan fr-cnpf-brochure-douglas-sur-calcaire-2014 fr-cnpf-brochure-futaie-irreguliere-bourgogne fr-cnpf-brochure-resineux-plantation-2011 fr-cnpf-brochure-sylviculture-feuillus-irreguliers-2017 fr-cnpf-brochure-typologie-feuillus-irreguliers-fc-2003"
# 5D-N1 (2026-12-11) : documents remis par l'utilisateur la nuit du 11/12 (copies fournies) : guide de stations Yveline-Essonne,
# fiche de relevés du guide simplifié (Centre), plaquette couvert continu (CNPF Nouvelle-Aquitaine), guide des habitats Centre (2 fichiers)
LOTS="$LOTS fr-stations-yveline-essonne-2002 fr-stations-centre-fiche-releves fr-cnpf-brochure-scc-nouvelle-aquitaine fr-cnpf-pub-guide-habitats-centre-2023"
# 5D-N1b (2026-12-11) : documents téléchargés par l'assistant (autorisation de l'utilisateur, nuit du 11/12) depuis les liens remis :
# fichiers verrouillés au premier téléchargement (URL au manifeste, date au verrou) ; aucune règle ni seuil
LOTS="$LOTS fr-web-cnpf-copy-label-bas-carbone-boisement-2025 fr-web-cnpf-essences-bfc-fiches fr-web-cnpf-essences-ifc-fiches-2023 fr-web-cnpf-itineraires-complements-2020 fr-web-cnpf-pub-archi fr-web-cnpf-pub-couvert-continu-bilans fr-web-cnpf-pub-foret-entreprise fr-web-cnpf-pub-ibp-v3-2 fr-web-cnpf-pub-ifc-fiches-gestion-2023 fr-web-other-copy-cemagref-degats-gibier-2009 fr-web-other-copy-eforown-2019 fr-web-other-copy-guide-equilibre-foret-gibier-2016 fr-web-other-copy-oncfs-ice-2015 fr-web-other-demarche-equilibre-foret-gibier fr-web-other-ign-inventaire-forestier-2024"
# 5D-N1c (2026-12-11) : recherches complémentaires sur internet demandées par l'utilisateur (nuit du 11/12, 1 h 23), hors
# Bourgogne-Franche-Comté : mêmes règles que 5D-N1b (verrou au premier téléchargement, aucune règle ni seuil)
LOTS="$LOTS fr-web-other-copy-afi-futaie-irreguliere-2020 fr-web-other-inrae-reconstitution-post-tempete-2021 fr-web-cnpf-copy-crpf-ifc-traitements-sylvicoles-2013 fr-web-cnpf-copy-douglas-bretagne-2019"
# 5D-N1d (2026-12-11) : matériels forestiers de reproduction (fiches ministérielles, arrêté régional BFC 2026, instructions
# nationales) ; conditions d'aide citées, aucune règle ni seuil activé
LOTS="$LOTS fr-web-other-maa-conseils-mfr-fiches fr-web-other-draaf-bfc-arrete-mfr-2026 fr-web-other-maa-instructions-mfr"
# 5D-N27 (2026-12-11) : guide national « Réussir la plantation forestière » (2014) et fiche MFR du bouleau pubescent
LOTS="$LOTS fr-web-other-maa-guide-reussir-plantation-2014"
# 5D-N28 (2026-12-11) : habitats forestiers de Bourgogne (rapports du CBNBP, listes ZNIEFF BFC 2024) pour le volet flore
LOTS="$LOTS fr-web-other-cbnbp-habitats-critiques-bourgogne fr-web-other-cbn-habitats-znieff-bfc-2024"
# 5D-N29 (2026-12-11) : protocoles publics d'inventaire et de suivi (PSDRF 2012, naturalité 2014, habitats CBNFC 2008)
LOTS="$LOTS fr-web-other-copy-protocoles-inventaire-suivi"
# 5D-N30 (2026-12-11) : sylvoécorégion Morvan et Autunois (étude DRAAF après scolytes, charte forestière du PNR) et santé des forêts BFC
LOTS="$LOTS fr-web-other-draaf-bfc-morvan-renouvellement-scolyte fr-web-other-pnr-morvan-charte-forestiere-2022 fr-web-other-dsf-bfc-sante-forets"
# 5D-N31 (2026-12-11) : repères Saône-et-Loire (DDAF 2008) et carte régionale des sylvoécorégions et régions forestières (DRAAF BFC 2017)
LOTS="$LOTS fr-web-other-saone-et-loire-foret-sylvoecoregions"
# 5D-N32 (2026-12-11) : panoramas forestiers Saône-et-Loire (DDT 2014 et 2023) et BFC (DRAAF 2017)
LOTS="$LOTS fr-web-other-panoramas-forestiers-saone-et-loire-bfc"
# 5D-N33 (2026-12-11) : flore, liste rouge régionale de la flore vasculaire de Franche-Comté 2014 (CBNFC)
LOTS="$LOTS fr-web-other-cbnfc-liste-rouge-flore-franche-comte-2014"
# 5D-N34 (2026-12-11) : méthode label Bas-Carbone « conversion de taillis en futaie sur souches » (CNPF, v2 2020)
LOTS="$LOTS fr-web-cnpf-copy-label-bas-carbone-balivage-2020"
# 5D-N35 (2026-12-11) : méthode label Bas-Carbone « reconstitution de peuplements forestiers dégradés » (CNPF, v3 2025) et décision du 4 septembre 2025
LOTS="$LOTS fr-web-cnpf-copy-label-bas-carbone-reconstitution-2025 fr-web-other-decision-lbc-reconstitution-2025"
# 5D-N36 (2026-12-11) : méthodes d'inventaire (Forêt.Nature n° 144 2017, fiche « Qu'est-ce que la surface terrière ? »)
LOTS="$LOTS fr-web-other-copy-inventaire-amenagement-surface-terriere"
# 5D-N37 (2026-12-11) : prospective de la filière forêt-bois BFC à l'horizon 2040 (rapport final, février 2026)
LOTS="$LOTS fr-web-other-prospective-filiere-foret-bois-bfc-2040"
# 5D-N38 (2026-12-11) : cadre type national du PSG (circulaire C2012-3076), instruction 2020-567 sur la garantie de gestion durable, consultations du SRGS de BFC
LOTS="$LOTS fr-web-other-maa-psg-cadre-type-garantie-gestion fr-web-other-draaf-bfc-srgs-consultations-2022"
# 5D-N39 (2026-12-11) : instructions DGPE 2015-450 (instruction des PSG) et 2017-69 (autorisations de coupe sans document de gestion durable)
LOTS="$LOTS fr-web-other-maa-instructions-psg-coupes"
# 5D-N40 (2026-12-11) : loi 2023-580 (article 30, seuil du PSG) et décret 2023-1281 (mise en oeuvre)
LOTS="$LOTS fr-web-other-loi-2023-580-decret-2023-1281-seuil-psg"
# 5D-N41 (2026-12-11) : PSG concerté (instruction DGPE 2016-492) ; bois mort et libre évolution dans les documents de gestion (CNPF BFC, PNR du Morvan)
LOTS="$LOTS fr-web-other-maa-instruction-psg-concerte-2016 fr-web-cnpf-copy-bfc-bois-mort-libre-evolution-dgd"
# 5D-N42 (2026-12-11) : écosystèmes remarquables associés à la forêt (CRPF de Bourgogne, 2006 ; module flore)
LOTS="$LOTS fr-web-cnpf-copy-crpf-bourgogne-ecosystemes-remarquables-2006"
# 5D-N43 (2026-12-11) : Dire de l'État forêt-bois BFC (DRAAF, novembre 2025)
LOTS="$LOTS fr-web-other-draaf-bfc-dire-etat-foret-bois-2025"
# 5D-N44 (2026-12-11) : méthode DEPERIS du Département de la santé des forêts (notation de l'état des houppiers)
LOTS="$LOTS fr-web-other-dsf-deperis-notation-houppiers"
# 5D-N45 (2026-12-11) : guide de gestion des crises sanitaires en forêt (RMT AFORCE, 2e édition 2020)
LOTS="$LOTS fr-web-other-copy-guide-crises-sanitaires-foret-2020"
WORK="${CORPUS_WORK_5DA:-${TMPDIR:-/tmp}/foret-5da}"
RES="${CORPUS_RESULTS_5DA:-$ROOT/docs/step-5/results/5da}"
RES5C="${CORPUS_RESULTS_5C:-$ROOT/docs/step-5/results/5c}"
RULES="$ROOT/sources/corpus/rules"
ORG=0f0f0f0f-0000-4000-8000-000000000001
ISS=urn:foret:local-dev
SUBJ='local|pilot-manager'
mkdir -p "$RES"
rm -rf "$WORK"; mkdir -p "$WORK"
status() {
  printf '{"status": "%s", "message": "%s", "finished_at": "%s"}\n' "$1" "$2" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$RES/status.json"
  echo "Statut 5D-A : $1 — $2"
}
for t in pdftotext pdfinfo psql python3 node; do command -v "$t" >/dev/null || { status BLOCKED_BY_ENVIRONMENT "outil absent : $t"; exit 3; }; done

echo "== 0. Lots CNPF : cohérence et fichiers (fournis par l'utilisateur, jamais téléchargés)"
python3 "$ROOT/tooling/corpus/corpus_lot.py" lint $LOTS > "$RES/lint.txt" || { cat "$RES/lint.txt"; status FAIL "lots 5D-A incohérents"; exit 1; }
tail -1 "$RES/lint.txt"
python3 "$ROOT/tooling/corpus/corpus_lot.py" fetch $LOTS --data "$DATA" > "$RES/files.jsonl"; rc=$?
cat "$RES/files.jsonl"
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier CNPF absent : copier les PDF fournis dans data/corpus/<lot>/ (voir 5D_A1_LOTS_CNPF.md)"; exit 3; }
[ "$rc" = 0 ] || { status FAIL "fichier CNPF différent du verrou"; exit 1; }

echo "== 1. Inventaire 5D-A2 (contrôle et auto-contrôle)"
python3 "$ROOT/tooling/corpus/inventory_5da.py" check --data "$DATA" > "$RES/inventory-check.jsonl"; rc=$?
tail -1 "$RES/inventory-check.jsonl"
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent pour l'inventaire"; exit 3; }
[ "$rc" = 0 ] || { status FAIL "inventaire 5D-A2 (voir inventory-check.jsonl)"; exit 1; }
python3 "$ROOT/tooling/corpus/inventory_5da.py" selftest --data "$DATA" > "$RES/inventory-selftest.jsonl" || { tail -1 "$RES/inventory-selftest.jsonl"; status FAIL "auto-contrôle de l'inventaire 5D-A2"; exit 1; }
tail -1 "$RES/inventory-selftest.jsonl"
# 5D-A2 bis et suivants : un inventaire par guide (fr-cnpf-<essence>-2020.inventory.json), tous contrôlés
cp "$RES/inventory-check.jsonl" "$RES/inventory-check-all.jsonl"
GUIDES=""
for INVF in "$ROOT"/sources/corpus/inventory/fr-cnpf-*-2020.inventory.json; do
  G=$(basename "$INVF" .inventory.json); G=${G#fr-cnpf-}; G=${G%-2020}; GUIDES="$GUIDES $G"
  python3 "$ROOT/tooling/corpus/inventory_5da.py" check --data "$DATA" --inventory "$INVF" > "$RES/inventory-check-$G.jsonl"; rc=$?
  tail -1 "$RES/inventory-check-$G.jsonl"
  [ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent pour l'inventaire du guide $G"; exit 3; }
  [ "$rc" = 0 ] || { status FAIL "inventaire du guide $G (voir inventory-check-$G.jsonl)"; exit 1; }
  cat "$RES/inventory-check-$G.jsonl" >> "$RES/inventory-check-all.jsonl"
done
[ -n "$GUIDES" ] || { status FAIL "aucun inventaire de guide trouvé"; exit 1; }
# 5D-C3a, étape B : inventaires des guides de stations (fr-stations-<guide>.inventory.json, contrôle S01–S09 et auto-contrôle
# par altérations ; guide scanné : S09 NON_EVALUABLE avec motif, lecture visuelle déclarée)
STATIONS=""
for INVF in "$ROOT"/sources/corpus/inventory/fr-stations-*.inventory.json; do
  G=$(basename "$INVF" .inventory.json); G=${G#fr-stations-}; STATIONS="$STATIONS $G"
  python3 "$ROOT/tooling/corpus/inventory_stations.py" check --data "$DATA" --inventory "$INVF" > "$RES/inventory-stations-check-$G.jsonl"; rc=$?
  tail -1 "$RES/inventory-stations-check-$G.jsonl"
  [ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent pour l'inventaire du guide de stations $G"; exit 3; }
  [ "$rc" = 0 ] || { status FAIL "inventaire du guide de stations $G (voir inventory-stations-check-$G.jsonl)"; exit 1; }
  python3 "$ROOT/tooling/corpus/inventory_stations.py" selftest --data "$DATA" --inventory "$INVF" > "$RES/inventory-stations-selftest-$G.jsonl"     || { tail -1 "$RES/inventory-stations-selftest-$G.jsonl"; status FAIL "auto-contrôle de l'inventaire du guide de stations $G"; exit 1; }
  tail -1 "$RES/inventory-stations-selftest-$G.jsonl"
done

# Préparation 5D-D3 : inventaires des énoncés chiffrés des brochures (fr-cnpf-brochure-<slug>.statements.json, contrôle B01–B07
# et auto-contrôle par altérations) ; 5D-N2 : mêmes contrôles pour les documents téléchargés (fr-web-<slug>.statements.json) ;
# 5D-N21 : idem pour les publications remises par l'utilisateur (fr-cnpf-pub-<slug>.statements.json) ; aucune valeur activée
BROCHURES=""
for INVF in "$ROOT"/sources/corpus/inventory/fr-cnpf-brochure-*.statements.json "$ROOT"/sources/corpus/inventory/fr-web-*.statements.json "$ROOT"/sources/corpus/inventory/fr-cnpf-pub-*.statements.json; do
  [ -e "$INVF" ] || continue
  G=$(basename "$INVF" .statements.json); G=${G#fr-cnpf-brochure-}; BROCHURES="$BROCHURES $G"
  python3 "$ROOT/tooling/corpus/inventory_brochures.py" check --data "$DATA" --inventory "$INVF" > "$RES/inventory-brochure-check-$G.jsonl"; rc=$?
  tail -1 "$RES/inventory-brochure-check-$G.jsonl"
  [ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent pour l'inventaire de la brochure $G"; exit 3; }
  [ "$rc" = 0 ] || { status FAIL "inventaire de la brochure $G (voir inventory-brochure-check-$G.jsonl)"; exit 1; }
  python3 "$ROOT/tooling/corpus/inventory_brochures.py" selftest --data "$DATA" --inventory "$INVF" > "$RES/inventory-brochure-selftest-$G.jsonl" || { tail -1 "$RES/inventory-brochure-selftest-$G.jsonl"; status FAIL "auto-contrôle de l'inventaire de la brochure $G"; exit 1; }
  tail -1 "$RES/inventory-brochure-selftest-$G.jsonl"
done

echo "== 2. run-5c (non-régression, base conservée pour le chargement 5D-A)"
KEEP_5C_DB=1 FORET_5C_DB="$DB" CORPUS_DATA="$DATA" CORPUS_WORK="$WORK/5c" CORPUS_RESULTS_5C="$RES5C" bash "$ROOT/tooling/corpus/run-5c.sh" > "$RES/run-5c.log" 2>&1; rc=$?
tail -1 "$RES/run-5c.log"
cp "$RES5C/status.json" "$RES/run-5c-status.json" 2>/dev/null
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "run-5c bloqué (voir run-5c.log)"; exit 3; }
[ "$rc" = 0 ] || { status FAIL "run-5c en échec : aucun chargement 5D-A (voir run-5c.log)"; exit 1; }
B5C="$WORK/5c/build"

echo "== 3. Préparation et chargement des lots CNPF (deux fois)"
python3 "$ROOT/tooling/corpus/corpus_lot.py" prepare $LOTS --data "$DATA" --out "$WORK/build" > "$RES/prepare.txt" 2>&1; rc=$?
cat "$RES/prepare.txt"
cp "$WORK/build/prepare-status.json" "$RES/prepare-status.json" 2>/dev/null
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent"; exit 3; }
[ "$rc" = 0 ] || { status FAIL "préparation des lots CNPF refusée"; exit 1; }
cp "$WORK/build/resolved.json" "$RES/resolved-5da.json"
sha256sum "$WORK/build/load.sql" | sed "s#  .*#  load-5da.sql#" > "$RES/load-5da.sha256"
LV=(-X -q -v ON_ERROR_STOP=1 -d "$DB" -v issuer="$ISS" -v subject="$SUBJ" -v org="$ORG")
SNAP=(--resolved "$B5C/t1-resolved.json" --resolved "$B5C/t2a-resolved.json" --resolved "$B5C/t2b-resolved.json" --resolved "$B5C/t2c-resolved.json")
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-before.txt" || { status FAIL "comptages avant"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/checksum-db.sql" > "$WORK/checksum-before.txt" || { status FAIL "empreintes avant"; exit 1; }
python3 "$ROOT/tooling/corpus/snapshot_5c.py" --db "$DB" "${SNAP[@]}" > "$WORK/snapshot-before.txt" || { status FAIL "empreinte des lignes T1–T2c avant"; exit 1; }
psql "${LV[@]}" -f "$WORK/build/load.sql" > "$WORK/load-1.log" 2>&1 || { tail -20 "$WORK/load-1.log"; status FAIL "chargement 5D-A refusé par la base"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-after1.txt"
psql "${LV[@]}" -f "$WORK/build/load.sql" > "$WORK/load-2.log" 2>&1 || { tail -20 "$WORK/load-2.log"; status FAIL "second chargement 5D-A refusé"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-after2.txt"
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/checksum-db.sql" > "$WORK/checksum-after.txt" || { status FAIL "empreintes après"; exit 1; }
python3 "$ROOT/tooling/corpus/snapshot_5c.py" --db "$DB" "${SNAP[@]}" > "$WORK/snapshot-after.txt" || { status FAIL "empreinte des lignes T1–T2c après"; exit 1; }
cp "$WORK/counts-before.txt" "$WORK/counts-after1.txt" "$WORK/counts-after2.txt" "$RES/"
python3 "$ROOT/tooling/corpus/frozen_5c.py" --db "$DB" --build "$B5C" \
  --pair "$RULES/fr-bfc-srgs-2023.t1.hashes.json" "$RES5C/hash-ts.jsonl" --pair "$RULES/fr-bfc-srgs-2023.t2a.hashes.json" "$RES5C/hash-ts-t2a.jsonl" \
  --pair "$RULES/fr-bfc-srgs-2023.t2b.hashes.json" "$RES5C/hash-ts-t2b.jsonl" --pair "$RULES/fr-bfc-srgs-2023.t2c.hashes.json" "$RES5C/hash-ts-t2c.jsonl" \
  --out "$RES/frozen-after-5da.jsonl" > "$RES/frozen-after-5da.txt"
tail -1 "$RES/frozen-after-5da.txt"

echo "== 4. Contrôles 5D-A1"
python3 "$ROOT/tooling/corpus/check_5da.py" --db "$DB" --resolved "$WORK/build/resolved.json" \
  --counts-before "$WORK/counts-before.txt" --counts-after1 "$WORK/counts-after1.txt" --counts-after2 "$WORK/counts-after2.txt" \
  --checksum-before "$WORK/checksum-before.txt" --checksum-after "$WORK/checksum-after.txt" \
  --snapshot-before "$WORK/snapshot-before.txt" --snapshot-after "$WORK/snapshot-after.txt" \
  --frozen "$RES/frozen-after-5da.txt" --inventory "$RES/inventory-check-all.jsonl" --out "$RES/checks-5da.jsonl" | tee "$RES/checks-5da.txt"
rc=${PIPESTATUS[0]}
[ "${KEEP_5C_DB:-0}" = 1 ] || psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null
msg="run-5c $(python3 -c "import json,sys;print(json.load(open(sys.argv[1]))['status'])" "$RES/run-5c-status.json") ; $(tail -1 "$RES/checks-5da.txt") ; $(tail -1 "$RES/inventory-check.jsonl" | python3 -c "import json,sys;print(json.load(sys.stdin)['summary'])") ; $(tail -1 "$RES/inventory-selftest.jsonl" | python3 -c "import json,sys;print(json.load(sys.stdin)['summary'])") ; $(for G in $GUIDES; do tail -1 "$RES/inventory-check-$G.jsonl" | python3 -c "import json,sys;print(json.load(sys.stdin)['summary'], end=' ; ')"; done)$(for G in $STATIONS; do for K in check selftest; do tail -1 "$RES/inventory-stations-$K-$G.jsonl" | python3 -c "import json,sys;print(json.load(sys.stdin)['summary'], end=' ; ')"; done; done)$(for G in $BROCHURES; do for K in check selftest; do tail -1 "$RES/inventory-brochure-$K-$G.jsonl" | python3 -c "import json,sys;print(json.load(sys.stdin)['summary'], end=' ; ')"; done; done) après chargement $(tail -1 "$RES/frozen-after-5da.txt")"
echo "$msg" > "$RES/summary.txt"
if [ "$rc" = 0 ]; then status PASS "$msg"; else status FAIL "$msg"; fi
exit "$rc"
