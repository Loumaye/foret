# PSG-G29 — Appli terrain sur téléphone, iPhone et Android (2026-12-12, nuit)

Maquette 6 (carte et placette, flore et envoi) montrée le 11/12 ; accord de François le 12/12 vers 0 h
(« OK pour la maquette et OK pour la page publiée sur GitHub »). Exécution **locale**, PAS une validation Docker.

## Principe

- Appli web hors connexion (`tooling/psg/terrain_app/`), installée depuis Safari (iPhone) ou Chrome (Android) sur
  l'écran d'accueil. Les fichiers de l'appli ne contiennent **aucune donnée** : ils pourront être publiés tels quels
  (dépôt public séparé, page GitHub, à faire avec l'accord de François).
- Les données de la forêt viennent d'un fichier préparé par le PC (« Préparer le téléphone ») que François copie sur
  le téléphone et ouvre dans l'appli ; elles restent dans le stockage du navigateur du téléphone. L'appli ne contacte
  aucune adresse Internet (politique de sécurité `default-src 'self'`).
- Les relevés repartent vers le PC dans un seul fichier (« Vers le PC ») ; le PC les archive et montre chaque ligne
  avant de l'ajouter.

## Téléphone

- **Carte** : contours des unités et photo aérienne IGN emportée (4 niveaux de détail, marge de 100 m autour de la
  forêt) ; position GPS convertie en Lambert-93 (`l93.js`, algorithmes IGN ALG0001/ALG0054/ALG0003, WGS84 assimilé
  au RGF93, écart inférieur au mètre) ; « Vous êtes dans 1-T3 » avec la précision du GPS ; déplacement au doigt,
  pincement, recentrage.
- **Placette** : numéro, date, observateur, unité (celle du GPS par défaut), strate, pente ; longueur à tendre dans le
  sens de la pente affichée selon la décision du 10/12/2026 (17,84 × (1 + pente/100)), longueur réellement tendue
  notée ; comptage par essence et classe de 5 cm (décision du 10/12/2026 : la classe 10 va de 7,5 à 12,5 cm) avec
  les essences et classes de la fiche papier (`terrain.py`) ; hauteurs facultatives. **Aucun calcul** (ni surface
  terrière, ni volume, ni hauteur) : la hauteur LiDAR reste la référence.
- **Flore** : strate, nom tel que reconnu, abondance, observation ; noms proposés à partir des groupes indicateurs du
  guide des stations (lecture IA, non vérifiée) et des espèces déjà notées dans la fiche. La liste de la Flore
  forestière française (usage personnel) **n'est pas** mise dans le fichier du téléphone. L'appli ne détermine rien ;
  le module flore n'est pas terminé.
- **Sol** : mêmes colonnes et mêmes listes que le tableau Sol de la fiche ; aucune interprétation.
- **Photo** : réduite à 1600 px, gardée avec la position et l'unité.
- **Relevés** : liste, reprise d'une placette, suppression avec confirmation ; tout reste après fermeture de l'appli.
- **Vers le PC** : fichier `releve-<forêt>-<date>-<id>.json` (partage du téléphone ou téléchargement) ; effacement
  des relevés du téléphone seulement à la demande, avec confirmation.

## PC (écran Relevé de terrain, carte « Téléphone »)

- « Préparer le téléphone » : fichier `terrain-<forêt>-<date>.json` (Combes, copie v41 : 2,8 Mo, 196 morceaux de
  photo aérienne).
- « Importer un relevé du téléphone » : refusé si le fichier n'est pas un relevé ou concerne une autre forêt ; sinon
  archivé tel quel dans `releves-terrain/<id>/` à côté de la fiche (`releve.json`, photos en `.jpg`,
  `placettes.csv` et `hauteurs.csv` pour le report dans le classeur d'inventaire, nombres bruts) ; jamais écrasé (un
  relevé déjà importé est signalé, un import interrompu aussi).
- Les lignes de flore et de sol sont montrées dans un tableau à cocher ; la position GPS et la référence de la saisie
  au téléphone sont ajoutées aux observations. Une ligne déjà ajoutée par un import précédent est décochée et marquée
  « déjà ajoutée ». Rien n'est écrit dans la fiche avant l'enregistrement habituel (nouvelle version).
- Les placettes ne sont pas versées automatiquement dans le classeur d'inventaire : la garde dendrométrique et le
  calcul existant ne sont pas touchés.
- Limite de taille portée à 80 Mo pour cette seule route, et seulement avec le jeton de la page.

## Vérifications (locales)

- Tests `tooling/psg` : 134/134 ([preuves](evidence/local-psg-g29-2026-12-12/README.md)), dont : conversion Lambert-93
  comparée à PROJ 9.8.1 sur 8 points (écart toléré 1 mm, écart constaté 3,7e-9 m) ; archive écrite une seule fois ;
  refus (format, identifiant, photo qui n'est pas une image, import interrompu) ; route d'import (jeton, taille) ;
  fichiers de l'appli sans adresse extérieure et tous gardés pour le hors connexion ; liste personnelle de flore
  absente du fichier du téléphone.
- Essais à l'écran (taille iPhone 390 px et Android 412 px) avec une position GPS simulée au centre de 1-T3 :
  carte, placette (pente 25 % : 22,30 m à tendre), flore, sondage, photo, relevés gardés après rechargement, fichier
  vers le PC, puis import sur une copie de la fiche v41 (archive, tableau à cocher, ajout, deuxième import signalé,
  ligne déjà ajoutée décochée). Rien n'a été enregistré dans la fiche.
- Hors connexion : Chrome sans fenêtre, appli servie localement, puis réseau coupé et page rechargée : l'appli
  s'ouvre (8 fichiers gardés).
- **Pas encore essayé sur un vrai téléphone** : GPS réel, appareil photo, partage du fichier, installation sur
  l'écran d'accueil.
