# Contrôles locaux du lot 4C-D3 (2026-12-10) — PAS une validation Docker de l'utilisateur

Lancés par l'assistant dans le conteneur `runner` du dépôt (PostgreSQL 16 + PostGIS), sur l'arbre de travail du lot 4C-D3.

1. Régénération voulue de la référence dorée : `WRITE_GOLDEN=1 combes-e2e.sh` (journal `write-golden-e2e.log`) ;
   tests unitaires `unit-summary.txt` ; contrôles K du calcul 4C `checks4c.jsonl` (33/33).
2. `docker compose run --rm -T runner run-combes-e2e` contre la nouvelle référence (journal `run-combes-e2e.log`) :
   contrôles de bout en bout **34/34 PASS**, auto-contrôle du harnais **4/4 PASS** (`e2e-checks.*`, `selftest.jsonl`, `status.json`).
