# Preuves locales PSG-G16 (2026-12-11) — exécution locale, PAS une validation Docker

Interface du serveur local : tableau de bord, rubriques (réponses et stations), documents
(cadrage et résultat : `docs/step-5/PSG_G16_CADRAGE_INTERFACE.md` § 6).

- `tests-unitaires.txt` : `python -m unittest discover -p "test_*.py" -v` dans `tooling/psg` : 94/94 (88 existants,
  6 nouveaux dans `test_saisie.py`).
- `essai-copie-combes.txt` : essai dans le navigateur sur une copie de la fiche v20 des Combes hors de `data/` : tableau de
  bord, trois documents produits depuis l'écran et comparés octet pour octet (brouillon = v23, tableaux = classeur v2,
  fiche de terrain = `terrain.py` en ligne de commande), réponse de test enregistrée en v21 sans toucher au reste.
- `empreintes.sha256` : empreintes des trois fichiers livrés.

Hors git : `data/combes/psg-2026-12-10/saisie.json` reçoit `manifest_form` (fiche v20) et `documents` (modèle et
répartition des tableaux du CNPF, espèces et prédiagnostic de la fiche de terrain, anciens classeurs).
