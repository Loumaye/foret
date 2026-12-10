# Preuves locales PSG-G8d (2026-12-10) — exécution locale, PAS une validation Docker

Demande du propriétaire (10/12, 20:20 heure de Paris) : remplir lui-même la feuille « Itinéraires » avec les données disponibles.

- Fiche v5 (hors Git, `data/combes/psg-2026-12-10/`, scripts `fiche_v5.py` et `programme_ancien.py`) remplie d'après l'ancien
  PSG des Combes : traitement par type (p. 12-16) → itinéraire SRGS ; dernières coupes datées (p. 7 : 7-T3 en 2000, 2-T7 en
  2015) ; programme de coupes (p. 18, 16 lignes → 47 lignes par unité) et de travaux (p. 19, 24 lignes → 48 lignes).
  Tiges d'avenir et G de qualité : non disponibles, laissés vides (NON_EVALUABLE). 10A/10B/10C-T13 : non décrites, itinéraire vide.
- Corrections du moteur : règle choisie selon le groupe d'essences (douglas → SRGS-F12b et non F12a) ; rotation comparée entre
  coupes de même nature (définition du glossaire du SRGS, annexe 9) ; moindre intervention (7.0) admise pour toute classe,
  sans coupe proposée.
- `unit-tests.txt` : 31/31. `combes-check.txt` : brouillon conforme. Résultat (`combes-manifest.json`) : 8 passages proposés,
  0 alerte sur les 47 coupes de l'ancien programme, 30 points NON_EVALUABLE, 3 unités sans itinéraire.
