# Lot G103 — interface de l'appli téléphone, version 17 (15/12/2026) — exécution LOCALE, PAS Docker

Demande de l'utilisateur du 15/12/2026 : améliorer largement l'interface (page d'accueil, etc.). Captures de chaque
écran en 375 × 812 avant et après, avec le fichier de la forêt d'essai (hors git).

- Accueil : date du jour ; position GPS en bandeau pleine largeur (vert quand on est dans une forêt, un appui l'ouvre) ;
  une carte par forêt avec photo aérienne réduite, état des relevés, avancement du plan d'inventaire (placettes prévues
  faites / prévues, d'après le PC et le téléphone, avec barre), un seul bouton principal « Continuer dans cette
  forêt », « Mettre à jour le fichier » et « Retirer du téléphone » en lien discret ; « Ajouter une autre forêt » en
  bas ; aide d'installation repliée. Premier lancement : trois étapes et un bouton.
- Bandeau de tous les écrans : état du GPS (« GPS ± 7 m », « GPS… », « GPS en pause ») et « hors ligne » au lieu de
  « réseau », mis à jour à chaque position.
- Flore : nom, abondance, observation et « Noter l'espèce » en haut ; raccourcis « Déjà dans la fiche » dessous,
  12 visibles et « tout voir ».
- Sondage : listes courtes (position, exposition, cause de l'arrêt, cailloux, acide) en boutons à un appui.
- Relevés : dates au format français ; placettes avec placette prévue, date, « zéro tige ».
- Vers le PC : étapes numérotées.
- Correction : le n° de fiche affiché prenait le premier « v » du nom (« fiche v2 » pour …_v2_v53.xlsx) ; il prend
  maintenant la version en fin de nom (« fiche v53 »).
- Version 17, cache `psg-terrain-v17`.

Fichier du téléphone du 15/12 : il manquait le plan d'inventaire et la liaison Wi-Fi (script de reconstruction hors
dépôt incomplet) ; complétés depuis l'appli du PC avant tout usage (10 placettes prévues, toutes faites d'après le PC).

Tests : `tests-unitaires.txt` (291, OK). Aucune règle ni valeur ajoutée.
