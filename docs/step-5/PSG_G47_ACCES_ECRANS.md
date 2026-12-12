# PSG-G47 — Inventaire des écrans sans accès ; relance des étapes de préparation (2026-12-12, soir)

Demande de François : trouver les pages sans bouton d'accès ou sans interface.

## Inventaire (PC et téléphone)

- Téléphone : tous les écrans (accueil, carte, guidage, placette, flore, sol, photo, relevés, vers le PC) sont joignables.
- PC, fonctions sans bouton :
  1. étapes de préparation d'une forêt (relief, cartes, géologie, climat, enjeux, LiDAR) : lancées seulement pendant
     « Nouveau PSG », aucune relance possible ensuite → **corrigé ici** ;
  2. pré-diagnostic des stations (`prediag.py`) : ligne de commande seulement ; son résultat est lu par l'écran Relevé
     de flore. Non automatisé (propositions de l'IA à relire) : en attente de l'avis de François ;
  3. écran Unités : seulement pour une forêt créée dans l'appli (voulu : il faut le cadastre).
- PC, boutons « à venir » : « Placette » de la carte → **branché sur « Placettes relevées »** (filtré sur l'unité
  choisie) ; « Photo » de la carte et les tuiles d'accueil « En transition », « En application », « RTG / CBPS » restent
  à venir.
- PC, adresses du serveur appelées par aucune page : `POST /api/build`, `POST /api/documents` (laissées en place).

## Relance d'une étape

Tableau de bord (Rédaction), carte « Données du milieu » (forêts créées dans l'appli) : état de chaque étape lu dans
`nouveau.json`, bouton « Relancer » sur une étape « à compléter » ou « à faire ». Une étape faite n'est jamais refaite
et la fiche n'est jamais relancée (elle a ses propres versions). Si la relance réussit, le fichier produit entre dans la
configuration de la forêt (clé `build`, sans remplacer une entrée existante ; ancienne configuration gardée en
`saisie.N.json`) et la forêt est rouverte ; un nouveau brouillon est à produire depuis Documents.

Preuves (locales, PAS Docker) : tests `tooling/psg` 181/181 (5 nouveaux dans `test_etapes.py`, `run_step` simulé : la
relance réelle n'a pas été essayée, toutes les étapes du V2 étant faites) ; carte vérifiée sur le V2 ; bouton
« Placettes » de la carte vérifié.
