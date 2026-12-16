# Lot G130 : pôle de gestion « En application », première partie (demande de François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

- Page d'un PSG en application, en onglets : Tableau de bord, Interventions (le suivi existant), Ventes de bois, Dépenses.
- Ventes de bois : date, acheteur, lot, mode (sur pied, façonné bord de route, autre), volume (m³, stère, tonne), montant total, unité, coupe du programme liée, note. Seul calcul : montant ÷ volume, affiché comme tel.
- Dépenses : date, type, objet, entreprise, montant, état (devis, facture, payé), unité, travail du programme lié, note.
- Tableau de bord : à faire cette année, en retard, ventes et dépenses de l'année ; tableau « prévu et réel » par année. Prévu = prix saisis par le propriétaire dans l'écran Économie, sinon « non évaluable » ; les devis ne comptent pas dans le réel. Aucun prix, seuil ni règle ajoutés.
- Registres dans gestion.json à côté de la fiche (hors Git), une copie de l'état d'avant par séance ; POST/GET /api/gestion avec contrôles (dates, nombres, listes fermées, longueurs).
- Essai sur un serveur de test, enregistrement coupé ; aucun fichier écrit dans le dossier de la forêt.

Tests : `tests-unitaires.txt` (327 tests, OK).
