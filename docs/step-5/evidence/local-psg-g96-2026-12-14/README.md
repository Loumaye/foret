# PSG-G96 — « Voir » des contrôles du programme (local, PAS Docker)

Signalement de François du 14/12/2026 20h32 : cliquer sur « 3-T3 2029 : 2 travaux voisins… » dans Contrôles de cohérence ouvrait la page du peuplement T1.

Cause : les points de type « programme » tombaient dans le cas par défaut de `cohGo` (écran Peuplements, avec un code d unité au lieu d un code de type).

Correction : `coherence.check_programme` donne l année et le tableau (`year`, `table`) ; « Voir » ouvre l écran Programme sur la case unité × année ; une case remplie liste ses lignes à choisir (au lieu de « Rien de prévu »). Vérifié dans l appli : 3-T3 2029 → case sélectionnée, 2 lignes proposées.

Exécution locale : pas une validation Docker. 282 tests OK (`tests-unitaires.txt`).
