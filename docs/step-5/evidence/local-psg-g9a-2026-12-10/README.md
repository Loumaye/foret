# Preuves locales PSG-G9a (2026-12-10) — exécution locale, PAS une validation Docker

Écrans de saisie simples (cadrage : `docs/step-5/PSG_G9_ECRANS_SAISIE.md`) : serveur local `tooling/psg/saisie.py`
(127.0.0.1 seulement, bibliothèque standard), page `tooling/psg/saisie.html` (sans ressource externe), tests
`tooling/psg/test_saisie.py`. Les contrôles de l'écran appellent `build_psg_docx.srgs_checks`, extraite de
`render_propositions` sans changement de calcul.

- `tests-unitaires.txt` : `python -m unittest test_saisie test_build_psg_docx` : 50/50 (40 existants, 10 nouveaux), six
  exécutions de suite sans échec après la correction d'un refus HTTP qui coupait la connexion sous Windows (corps non lu).
- `essai-combes.txt` :
  1. brouillon des Combes (fiche v12) identique octet pour octet avant et après l'extraction de `srgs_checks` ;
  2. écran ouvert sur la configuration des Combes : mêmes nombres que le manifeste du brouillon v12 (58 propositions,
     4 points à revoir ou à argumenter, 8 non évaluables, 27 unités de rotation, 4 calendriers de visites) ;
  3. essai dans le navigateur sur une copie de la fiche v12 hors de `data/` : ligne hors période signalée, proposition
     ajoutée au programme, enregistrement en v13 (v12 intacte ; réponses, stations et itinéraires identiques ; une seule
     ligne ajoutée), brouillon produit depuis l'écran et contrôle PSG-G1 « brouillon conforme ».

Hors git (`data/combes/psg-2026-12-10/`) : configuration `saisie.json` et copie de l'inventaire 4C utilisé par le brouillon
(`inventaire/db4c_runs.csv` sha256 65d272b72c217ba4…, `inventaire/db4c_results.csv` c8aab71b3d9dc2e0…), auparavant dans un
dossier de travail temporaire. Le fichier `psg_form.py` de la copie de travail, passé en fins de ligne CRLF, a été remis en LF :
contenu identique à celui du dépôt (même empreinte).
