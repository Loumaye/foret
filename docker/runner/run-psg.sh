#!/usr/bin/env bash
# Appli PSG (tooling/psg, lots G1 à G38) sous Docker : tests unitaires Python du dossier, SANS RÉSEAU ni base.
# Copie du dépôt sans data/ (hors Git) ; seul data/reference est recopié s'il existe (classeur du CNPF : sinon les tests
# qui en ont besoin sont sautés, et le journal le dit). Aucun fichier du dépôt monté n'est modifié.
set -uo pipefail
rm -rf /work && mkdir -p /work
cd /src
tar --exclude='./node_modules' --exclude='./packages/*/node_modules' --exclude='./data' -cf - . | tar -xf - -C /work
[ -d /src/data/reference ] && mkdir -p /work/data/reference && cp -r /src/data/reference/. /work/data/reference/
cd /work/tooling/psg
echo "run-psg : python $(python3 --version 2>&1 | cut -d' ' -f2), openpyxl $(python3 -c 'import openpyxl; print(openpyxl.__version__)' 2>/dev/null || echo absent), $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "code : $(cd /src && git rev-parse --short HEAD 2>/dev/null || echo inconnu)"
python3 -X utf8 -m unittest discover -p "test_*.py" -v; rc=$?
[ $rc -eq 0 ] && echo "Statut run-psg : PASS" || echo "Statut run-psg : FAIL (code $rc)"
exit $rc
