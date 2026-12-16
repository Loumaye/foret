# Lot G129 : correction d'affichage de « En transition » et « En application » (signalé par François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

- Défaut : ces deux pages n'étaient pas déclarées « pleine page » (classe is-full) ; le cadre de rédaction restait dessous et la page entière défilait, laissant apparaître le menu et la barre de rédaction sous l'écran.
- Correction : même mode pleine page que l'accueil et RTG / CBPS. Vérifié sur l'appli de François (lecture seule, enregistrement coupé) : hauteur du document = hauteur de la fenêtre sur les deux pages.
- L'anneau de progression du suivi était invisible sur fond blanc : fond de l'anneau en gris clair.

Tests : `tests-unitaires.txt` (325 tests, OK).
