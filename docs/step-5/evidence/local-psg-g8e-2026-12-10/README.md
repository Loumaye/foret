# Preuves locales PSG-G8e (2026-12-10) — exécution locale, PAS une validation Docker

Demande du propriétaire (10/12, 20 h 36 heure de Paris) : comparer le relevé des règles envoyé (Regles_SRGS_a_valider.docx)
avec le SRGS. Relecture des 21 règles dans le PDF (p. 65, 74, 76-78, 86-87, 89-92, 104-105 ; annexe 8 p. 2 et 4) et de la
matrice p. 72-73 (couleurs relevées au pixel). Tous les chiffres et toutes les cases de la matrice concordent.

Écarts trouvés :
1. Moindre intervention (7.0) : colonne jaune « possible, mais à argumenter » p. 73 (classes FRE à ACC). Le relevé n'en donnait
   pas l'avis et le moteur le traitait comme « possible » : corrigé (`moindre_intervention_avis`, à confirmer par le propriétaire).
   Combes : 6-T13 (friche en libre évolution) reçoit maintenant une alerte « à argumenter ».
2. Messages du moteur complétés avec les réserves du SRGS : G02 « sauf cas particulier argumenté » (p. 74) ; F52 « taillis
   pauvres, de qualité médiocre ou mal adaptés à la station » (p. 90).
3. Proposés au propriétaire, non appliqués (règles validées inchangées) : F12r ne vaut pas pour la fiche 5.5.2 et son tableau
   par densité est p. 77 ; « < » strict (F41, F42, F51, F53, F551, G04) relevé « maximal » ; G02 « sauf cas particulier argumenté ».

`unit-tests.txt` : 31/31. `combes-check.txt` : brouillon conforme. `combes-manifest.json` : 8 passages, 1 alerte (6-T13, 7.0),
30 NON_EVALUABLE, 3 itinéraires à choisir.
