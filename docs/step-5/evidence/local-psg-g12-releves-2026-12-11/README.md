# Preuves locales — PSG-G12, complément : relevés papier du 30/03/2024 (2026-12-11)

Exécutions **locales** de l'assistant (Windows, Python sans PostgreSQL). **Ce n'est pas une validation Docker.**
Document du lot : [PSG_G12_VISITE_TERRAIN.md](../../PSG_G12_VISITE_TERRAIN.md), § 7.

| Fichier | Contenu |
| --- | --- |
| `tests-unitaires.txt` | 73 tests (`test_build_psg_docx`, `test_saisie`, `test_hauteurs_lidar`), tous OK, dont PG50 (unité incertaine) |
| `combes-v17-v18-fiches.txt` | sorties de `fiche_v17.py` (relevés saisis) et `fiche_v18.py` (réponse 2.3-1) |
| `combes-v18-build.txt` | construction des brouillons v17 et v18 (21 / 5 / 1), relance identique à l'octet |
| `combes-v18-check.txt` | contrôle PSG-G1 du brouillon v18 : conforme |
| `combes-v18-manifest.json` | manifeste du brouillon v18 |
| `combes-v18-extraits.txt` | texte des rubriques 2.3, 2.4 et du rappel 5.5 du brouillon v18 |
| `combes-v16-non-regression.txt` | fiche v16 reconstruite avec le code modifié : même texte, seul le pied de page change |
| `ecran-sol.txt` | contrôle de l'onglet Sol dans le navigateur intégré |
| `empreintes.sha256` | SHA-256 des photos, de la transcription, des fiches, brouillons et scripts (hors git) et du code |

Limites : la transcription des fiches est une lecture IA des photos, **non vérifiée** par François ; l'unité des
placettes 9 et 17 n'est pas connue (« 1-T3 ou 2-T3 ») ; le rattachement de la placette 7 à 1-T11 est une déduction de
l'assistant, non confirmée ; la fiche « parcelle 2 » n'est pas saisie. Aucune station n'est déduite des relevés. Le
module flore reste très loin d'être terminé.
