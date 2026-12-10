# Preuves locales PSG-G8f (2026-12-10) — exécution locale, PAS une validation Docker

Demande du propriétaire (10/12, 20 h 49 heure de Paris) : remplir lui-même la feuille « Saisie » de la fiche, vide, avec
toutes les données disponibles.

- Fiche v6 (hors Git, `data/combes/psg-2026-12-10/`, scripts `fiche_v6.py` et `reponses_v6.py`) : 30 réponses sur 41, rédigées
  par l'assistant d'après le PSG existant 2026-2045 (pages citées dans chaque réponse), l'inventaire (run bea6708f), les
  données du brouillon (climat Météo-France, géologie BRGM, zonages IGN / Géorisques) et le code officiel géographique 2026 de
  l'Insee (canton de Givry, code 7117 ; fichier des cantons téléchargé le 10/12, sha256 23631c3a…dd61).
- 11 questions laissées vides, faute de données : signature (SIG-1), identité (1.1-1), flore (2.4-1), forêt de protection /
  biotope / réglementation des boisements (3.3-1), incendie (3.5-1 à 3), PSG précédent (4.1-1 et 2), classes de hauteur
  (4.4-2), date du tableau cadastral (A1-1).
- Le brouillon imprime ces réponses avec la mention « déclaration du propriétaire ou du gestionnaire, non vérifiée par
  l'application » : elles restent à relire par le propriétaire.
- `combes-build.txt` : 18 rubriques remplies, 6 partielles, 3 à compléter (avant : 3 / 12 / 12). `combes-check.txt` : brouillon
  conforme. Aucun code modifié dans ce lot.
