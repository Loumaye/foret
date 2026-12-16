# Lot G132 : pôle « En application », martelage et inventaire (demande de François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

- Onglet « Martelage » : un martelage = date, unité, marteleur, coupe du programme liée, note, et les arbres marqués comptés par essence et classe de diamètre de 5 cm (grille à toucher, +1 ou −1). Essences proposées : celles des placettes du téléphone, ou une autre tapée.
- Résultat calculé par le serveur (POST /api/martelage/calcul, sans écriture) avec les calculs déjà utilisés pour les placettes (lot G51) : tiges par essence ; G = Σ n × π × (d/200)² ; part de G par catégorie de grosseur du SRGS BFC 2023 (figure 14, p. 43, cas général) ; volume = Σ n × v(classe) avec les seuls tarifs saisis et choisis par le gestionnaire pour l'unité (tarifs.plot_volume sur 1 ha), BROUILLON ; sinon NON_EVALUABLE avec motif (pas d'unité, pas de tarif, classe hors tarif, natures différentes). Aucun chiffre ni règle ajoutés.
- Onglet « Inventaire » : synthèse des placettes déjà calculée par l'application (GET /api/inventaire), par unité : placettes, dates, tiges/ha, G/ha, m³/ha (moyenne ± erreur type), composition, catégories ; liens vers le relevé, les placettes et les tarifs.
- Martelages gardés dans gestion.json (champ marks), contrôlés (classes de 5 en 5 de 5 à 150 cm, nombres entiers).
- Essai à l'écran sur un serveur de test, enregistrement coupé ; aucun fichier écrit dans le dossier de la forêt.

Tests : `tests-unitaires.txt` (331 tests, OK).
