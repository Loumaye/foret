# Lot G136 : flore, chemin suivi dans la clé des stations repris dans les notes du brouillon (2.4) (17/12, en autonomie)

Exécution **locale** sur le PC, **PAS Docker**.

- flore_ref.station_key_walk : reprend, unité par unité, les réponses du rédacteur (cle_stations.json à côté de la fiche) dans la clé des types de stations relevée (lot G134) : questions répondues, type atteint et sa page, ou question en attente, ou « aucune question n'a reçu oui ». Rien n'est déduit : sans réponse, la clé s'arrête.
- build_psg_docx : ces chemins vont dans les **notes pour le rédacteur** (brouillon_notes.docx) sous la rubrique 2.4, jamais dans le texte du PSG ; source et mode de lecture (lecture IA non vérifiée) cités. Sans fichier de réponses : rien ne change dans le brouillon.
- Essai : brouillon construit depuis une **copie** de la fiche v66 dans le dossier temporaire, avec des réponses d'exemple : la note apparaît seulement dans brouillon_notes.docx (2-T2 : type 1113 ; 3-T3 : en cours). Aucun fichier écrit dans le dossier de la forêt. Une collision de nom (variable « end » = fin du PSG) trouvée à cet essai et corrigée avant le commit.

Module flore toujours loin d'être terminé.

Tests : `tests-unitaires.txt` (337 tests, OK).
