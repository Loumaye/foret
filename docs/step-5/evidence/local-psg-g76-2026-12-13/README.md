# Lot G76 — flore : clé des niveaux trophiques du guide dans l'aide au choix de la station — exécution LOCALE

Exécution locale du 2026-12-13 (pas une validation Docker). Le module flore n'est pas terminé.

- Clé des niveaux trophiques du catalogue de la Plaine de Saône (Bailly, 1995, § 2.5, p. 50) relevée par lecture IA,
  non vérifiée, dans le relevé hors Git des groupes indicateurs (clé `trophic_key` : 6 groupes de la clé, 7 questions,
  6 résultats, conditions telles qu'écrites : « au moins 1, 2, 3, 4 », « pas d'espèce de »).
- flore_ref : `key_for_screen()`, `key_counts()` ; écran « Relevé de terrain », carte « Aide au choix de la station » :
  pour chaque question, espèces notées des groupes cités et « condition de flore remplie / non remplie ». L'humus et le
  recouvrement ne sont pas lus : la réponse reste celle du rédacteur ; aucun niveau trophique ni station n'est conclu.
- La mention « DC3-01 » (choix du guide des Combes) ne s'affiche plus que pour le guide du Morvan.

Tests : `tests-unitaires.txt` (237 tests, OK).
