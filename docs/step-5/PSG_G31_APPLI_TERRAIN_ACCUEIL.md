# PSG-G31 — Appli terrain, version 3 : accueil « Mes forêts » (2026-12-12, nuit)

Demande de François le 12/12 vers 1 h 50 : une page d'accueil pour plusieurs PSG, dans le style de l'appli du PC.
Maquette 7 puis 7b ; accord le 12/12 à 1 h 58 (« Oui, c'est bien »), avec une demande : la photo aérienne comme fond
de toutes les cartes. Exécution **locale**, PAS Docker.

## Changements

- **Plusieurs forêts** sur le même téléphone : chaque fichier « Préparer le téléphone » ajoute une forêt (ou met à
  jour celle du même nom, relevés gardés). Stockage par forêt (`paquet:<id>`, `releves:<id>`) et liste courte
  `forets` (nom, période, fiche, contours, photo aérienne la moins détaillée, relevés en attente).
- **Accueil** (maquette 7b, style de l'appli du PC) : bandeau vert avec logo et nom dans un cadre ; « Bonjour » ;
  tuiles « Ajouter une forêt » et « Vous êtes dans … » (forêt et unité trouvées au GPS parmi toutes les forêts, un
  appui l'ouvre) ; carte « Forêts sur ce téléphone » avec, pour chacune, sa petite carte sur **photo aérienne**, l'état
  des relevés et les boutons Ouvrir, Mettre à jour, Retirer.
- **Retirer** est refusé tant que des relevés de la forêt ne sont pas partis vers le PC ; sinon confirmation.
- Dans une forêt : même bandeau (logo et nom renvoient à l'accueil), barre du bas Accueil, Carte, Relevés, Vers le
  PC ; « Vers le PC » n'envoie que les relevés de la forêt ouverte. Carte de la forêt sur photo aérienne (inchangé).
- **Reprise** de la version 1 ou 2 : la forêt et ses relevés déjà sur le téléphone passent tels quels dans la liste.
- Cache `psg-terrain-v3`.

## Vérifications (locales)

- Tests `tooling/psg` : 134/134 ([preuves](evidence/local-psg-g31-2026-12-12/README.md)).
- Essais à l'écran (390 px, position simulée) : reprise d'une version 2 avec 5 relevés, mise à jour du fichier,
  deuxième forêt d'essai, tuile « Vous êtes dans 1-T3 », retrait refusé avec relevés non envoyés puis accepté pour la
  forêt d'essai, carte, Relevés, Vers le PC, Flore, Sol, Photo sans débordement.
- Hors connexion (Chrome sans fenêtre) : l'appli s'ouvre réseau coupé, 8 fichiers gardés.
- Pas encore essayé sur un vrai téléphone.
