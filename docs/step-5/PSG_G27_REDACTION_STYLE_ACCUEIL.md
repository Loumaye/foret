# PSG-G27 — Rédaction dans le style de l'accueil (2026-12-11, nuit)

Demande de François : « j'aimerais que tu appliques le style de l'interface de l'accueil à la page de rédaction des
PSG ». Exécution **locale**, PAS une validation Docker.

## Ce qui change

- Tous les écrans de rédaction (tableau de bord, rubriques, peuplements, itinéraires, coupes, travaux, relevé de
  terrain, flore, sol, documents) sont dans le cadre de l'accueil et de la carte : bande verte (logo vers l'accueil,
  forêt vers le tableau de bord, recherche d'unité, rubriques remplies, état d'enregistrement ou bouton Enregistrer),
  colonne d'icônes (Accueil, Carte, Rédaction, Programme, Terrain, Documents ; l'écran ouvert est surligné), barre du
  bas au téléphone.
- L'ancien menu sombre devient une colonne claire de sous-écrans (Tableau de bord, Rubriques, Peuplements, …) ; au
  téléphone, une bande de boutons qui défile.
- Couleurs, cartes et boutons de l'accueil (fond #f3f4f0, vert #1d5a38, cartes ombrées, boutons plus hauts) ; titres
  sans empattement. Le mode sombre automatique est retiré : l'accueil et la carte sont clairs, pour la lecture au
  soleil.
- Aucune fonction de saisie, de contrôle ou de document n'est modifiée (rendu seulement).

## Vérifications (locales)

- Tests `tooling/psg` : 128/128 ; la page doit contenir le cadre (`app-frame`, `renderFrame`, `frameRail`) et les
  marqueurs des fonds de carte ([preuves](evidence/local-psg-g27-2026-12-11/README.md)).
- Essai sur l'appli réelle (fiche v48, sans écrire) : tableau de bord, rubriques et coupes à 1280 px (icône
  Rédaction ou Programme surlignée selon l'écran), rubriques à 390 px (barre du bas, Rédaction surlignée) ; le bouton
  Enregistrer apparaît dans la bande dès qu'une modification est en attente.
