# Preuves locales PSG-G1 (2026-12-10) — exécution locale sur le PC, PAS une validation Docker

- `unit-tests.txt` : `python tooling/psg/test_build_psg_docx.py` (PG01–PG08, données fictives) : 8/8 OK.
- `combes-check.txt` : contrôle du brouillon des Combes (`… test_build_psg_docx.py DOCX MANIFEST`) : conforme.
- `combes-manifest.json` : manifeste du brouillon (statuts des rubriques, contrôles de surface).
- `combes-docx.sha256` : empreinte du brouillon (hors git, `data/combes/psg-2026-12-10/`).
- `sources-cnpf.sha256` : empreintes des 5 documents CNPF fournis par l'utilisateur (hors git, `data/reference/cnpf-psg-2026/`).

Entrées : reconstruction `data/combes/vue-d3-2026-12-10/out/export.json` et `dc301.json` ; inventaire : sortie locale de la
chaîne Combes 4C-D7 (moteur 4c.6, run strict `bea6708f`).
