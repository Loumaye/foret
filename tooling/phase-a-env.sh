#!/usr/bin/env bash
# PHASE A UNIQUEMENT — environnement sans accès npm.
# Relie les définitions de types Node présentes sur la machine pour permettre `tsc`.
# En Phase B, remplacer par `pnpm add -D -w @types/node typescript vitest`.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${FORET_TYPES_NODE_DIR:-/opt/node-tools/node_modules/@types/node}"
mkdir -p "$ROOT/node_modules/@types"
if [ ! -e "$ROOT/node_modules/@types/node" ]; then ln -s "$SRC" "$ROOT/node_modules/@types/node"; fi
echo "@types/node -> $SRC"
