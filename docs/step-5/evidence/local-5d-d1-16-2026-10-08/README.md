# Preuves locales 5D-D1-16 (2026-10-08)

Environnement : PostgreSQL 16.15 (Ubuntu), **sans PostGIS** ; Node 22 ; espace de travail cloud de l'assistant,
copie du dépôt synchronisée depuis le poste de l'utilisateur. **Aucune exécution Docker** (registre d'images
inaccessible depuis cet environnement) : la validation Docker reste à faire (voir `5D_D1_16_ATTACHMENT_HARDENING.md` § J).

| Fichier | Contenu |
|---|---|
| 00-reference-avant-0025.txt | base de référence avant le lot : 1122/1122 |
| 01 | ordre des migrations |
| 02, 02b, 02c | `test-db.sh` (sortie, NOTICES brutes, registre des migrations) |
| 03-d116-checks.jsonl | les 92 contrôles D1-16 (JSON brut) |
| 04 → 07b | auto-contrôles D1, D2a, C1, C2a, C2b2a |
| 07c, 07d | auto-contrôle D1-16 (mutations, contrôle préalable, concurrence) |
| 08 | tests unitaires |
| 09 | Combes de bout en bout |
| 10 | run-5b |
| 11, 11b | run-5da (avec run-5c) |
| 12 | tests D1-16 exécutés sur une base SANS 0025 (vulnérabilités avant le lot) |
| 13, 14 | empreintes des migrations 0001 → 0024 avant / après |
| SHA256SUMS.txt | empreintes de ces fichiers |
