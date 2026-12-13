# Lot G79 — écrans RTG / CBPS refaits — exécution LOCALE

Exécution locale du 2026-12-13 (pas une validation Docker). Demande de François : pages RTG / CBPS « trop simples,
fades et trop de texte ».

- Accueil RTG / CBPS : deux grandes cartes (CBPS, RTG) avec chiffres clés, création dans la carte ; dossiers en cartes
  avec l'état des contrôles ; explications repliées.
- Dossier : parcours par étapes avec état de chaque étape (CBPS : adhésion, parcelles, objectifs, programme, document ;
  RTG : organisme, parcelles, document). Parcelles en cartes, peuplement en pastilles colorées, fiche du CBPS en tuiles ;
  objectifs en tuiles ; programme en frise sur les 10 ans (parcelles × années), prélèvement au curseur avec les plafonds
  écrits de la fiche ; page Document avec anneau d'avancement, contrôles par étape, pièces à joindre, bouton Word.
- `cbps.check` : chaque contrôle porte son étape et sa parcelle ou sa ligne ; textes raccourcis. `cbps.listing` donne le
  décompte des contrôles. Création d'un RTG : plus de double suffixe « -rtg ». Tableau RTG : type de peuplement repris
  de la pastille choisie.
- Vérifié dans l'appli sur le PC (1366 px et téléphone 375 px) avec un dossier CBPS et un dossier RTG d'essai (hors Git).

Tests : `tests-unitaires.txt` (248 tests, OK).
