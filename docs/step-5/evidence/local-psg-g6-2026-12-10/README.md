# Preuves locales PSG-G6 (2026-12-10) — exécution locale sur le PC, PAS une validation Docker

- `releve-guide.sha256` : empreinte du relevé `data/stations-lecture-ia/morvan-2015-choix-essences.json` (hors Git, ouvrage
  protégé, usage personnel) et du PDF du guide du Morvan 2015 (lot `fr-stations-morvan-2015`). Relevé : tableaux « Choix des
  essences » des 13 fiches d'unité (PDF p. 24 à 36), lus visuellement par l'assistant (`AI_VISUAL_READ`), tels qu'écrits
  (orthographe conservée, dont « chêne pédondulé » p. 27, appels de note et notes de bas de tableau) ; `verified_by_user: false`.
- Aucune station attribuée par l'application ; aucune règle, aucun seuil, aucun score ; le guide reste hors aire de validité
  (mention DC3-01 reprise dans la rubrique).
- Aller-retour réel par Excel : feuille « Stations » (27 unités préremplies, liste 1 à 13 proposée) ; saisie de 3 stations
  (1-T3 → 8 production ligneuse ; ligne 5 → 10 ; ligne 6 → 7 valeur patrimoniale), enregistrement Excel, génération :
  3 stations reprises, rubrique 5.5 partielle, brouillon conforme, rendu Word vérifié (page 10). Manifeste : `excel-stations-manifest.json`.
- ClimEssences (CNPF/ONF, réseau AFORCE) : site consulté le 2026-12-10 ; pas de données téléchargeables repérées et mentions
  légales réservant tous les droits ; non intégré : avis climatique à saisir par le rédacteur (colonne « Observations »).
- `unit-tests.txt` : PG01–PG26 (PG25 table des essences, refus, statut ; PG26 aller-retour de la feuille « Stations ») : 26/26.
- `combes-check.txt`, `combes-manifest.json` : brouillon des Combes sans station saisie : conforme (2 remplies, 10 partielles, 15 à compléter).
