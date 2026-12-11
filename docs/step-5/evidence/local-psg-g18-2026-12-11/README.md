# Preuves locales PSG-G18 (2026-12-11) — exécution locale, PAS une validation Docker

Écran « Relevé de terrain » du serveur local : flore par unité, liste à cocher et recherche dans la liste de référence
(`docs/step-5/PSG_G18_RELEVE_DE_TERRAIN.md`). Le module flore n'est pas terminé.

- `tests-unitaires.txt` : `python -m unittest discover -p "test_*.py" -v` dans `tooling/psg` : 103/103 (95 existants,
  8 nouveaux : `test_flore_ref` (5), `test_saisie.ReleveTests` (2), `test_build_psg_docx` g18 (1)).
- `essai-copie-combes.txt` : brouillon v20 reconstruit identique au v23 ; essai dans le navigateur sur une copie de la
  fiche v31 hors de `data/` ; brouillon de la v32 avec les noms latins en 2.4.
- `empreintes.sha256` : empreintes des fichiers livrés.

Les fichiers de noms lus dans la Flore forestière française restent dans data/ (hors Git, usage personnel).
