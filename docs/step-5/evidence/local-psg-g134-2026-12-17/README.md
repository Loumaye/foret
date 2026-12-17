# Lot G134 : flore, clé des types de stations du guide pas à pas (demande de François, 17/12 : « avance sur la flore »)

Exécution **locale** sur le PC, **PAS Docker**.

- Relevé par lecture IA, **non vérifiée**, des clés synoptiques du catalogue de la Plaine de Saône (Bailly 1995, § 2.5) : clé des séries (p. 48), clés des séries 1 (p. 49), 2 et 3 (p. 51), 4 à 7 (p. 52), avec les encadrés d'espèces (mésohygrophiles, hygrophiles, mHygroNitro, mHygroA, HygroNitro, HygroA) et les renvois aux pages des types. Fichier nouveau, hors Git : data/stations-lecture-ia/plaine-saone-bailly-1995-cle-stations.json (+ .sha256 à part ; aucun fichier existant de data/ modifié). L'ordre des questions sur les disques suit les flèches « non » : à vérifier par une personne.
- Écran Stations : pour chaque unité, la clé pas à pas. Chaque réponse (oui, non, niveau trophique) est celle du rédacteur ; l'application montre seulement les espèces citées notées ou non, le compte des espèces notées des listes, et ce que disent les sondages de l'unité (taches, texture, profondeur, effervescence, position). Pour les niveaux trophiques, elle rappelle où mène la clé des niveaux (lot G76) sur la flore notée, sans choisir. À la fin : type, page du catalogue, notes pour les sous-types, et les fiches du guide dont le code commence par ce type (bouton Retenir, même champ que 5.5).
- Réponses gardées dans cle_stations.json à côté de la fiche (hors Git) ; GET/POST /api/cle-stations, réponses contrôlées.
- flore_ref.station_key_for_screen : fichier voisin de celui des groupes (« …-cle-stations.json »), sinon rien.
- Essai sur un serveur de test, enregistrement coupé : aucun fichier écrit dans le dossier de la forêt.

Module flore toujours loin d'être terminé.

Tests : `tests-unitaires.txt` (335 tests, OK).
