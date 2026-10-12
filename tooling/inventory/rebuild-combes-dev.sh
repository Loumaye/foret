#!/usr/bin/env bash
# Reconstruit entièrement la base de développement Combes (foret_dev) depuis les sources de data/combes :
# chaîne complète tooling/e2e/combes-chain.sh (étapes 3, 4B, 4C). Détruit et recrée la base.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
bash "$ROOT/tooling/e2e/combes-chain.sh" "$ROOT/data/combes" "$ROOT/data/combes" "${FORET_DEV_DB:-foret_dev}"
