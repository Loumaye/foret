# Lot G100 — appli téléphone version 14 (15/12/2026) — exécution LOCALE, PAS Docker

Corrections après analyse complète de l'appli téléphone version 13 (lecture du code puis essai dans un écran de
téléphone simulé 375 × 812, GPS simulé, paquet de la forêt d'essai hors git).

1. Écran redessiné sans remonter en haut (`render` garde le défilement ; `go` remet en haut seulement en changeant
   d'écran). Avant : chaque appui sur une essence ramenait en haut de la placette (défilement 600 → 0).
2. Écran placette : essences, total et lignes de comptage juste sous n° / unité / placette prévue ; rayon, pente,
   position GPS et carte en dessous. Première ligne de comptage à 558 px au lieu de 1 312 px.
3. « Effacer les relevés » refusé si des relevés ont été ajoutés ou modifiés après le dernier envoi au PC (bouton
   remplacé par une note) ; la remise à zéro de l'accueil, avalée par un commentaire, est rétablie.
4. « Terminer la placette » sans aucune tige : confirmation, puis placette gardée « à zéro tige » (`kept`). Le retour
   sans « Terminer » retire toujours une placette ouverte par erreur et vide. Le PC l'importait déjà (une ligne sans
   essence dans placettes.csv) et `placettes_synthese.py` la compte à 0 tige/ha dans la moyenne de l'unité.
5. Version 14, cache `psg-terrain-v14`.

Essai simulé (navigateur intégré) : défilement gardé 600 → 600 ; placette à zéro tige gardée ; placette vide retirée
au retour ; effacement refusé après ajout, note affichée ; accueil « aucun relevé en attente » après effacement.

Aucune règle, valeur ni calcul ajouté. Tests : `tests-unitaires.txt` (291, OK) ; `tests-unitaires-2.txt` (291, OK,
après ajout des repères de la version 14 au test des fichiers de l'appli).
