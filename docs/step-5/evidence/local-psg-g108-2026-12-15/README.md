# Lot PSG-G108 (15/12/2026) : écran « Tarifs de cubage » refait — local, PAS Docker

Demande de François le 15/12/2026 : « l'interface de tarif de cubage, je n'aime pas du tout … pas du tout pratique ».

- Une carte par unité : tarif, numéro Chaudé et hauteur (gros champs), volume à l'hectare affiché en gros.
- Chaque changement est enregistré tout seul (même API `/api/tarifs`, mêmes contrôles) ; une valeur refusée s'affiche
  sur la carte et rien n'est écrit (essayé : hauteur « abc » refusée, choix inchangé).
- Nature du volume « à préciser » : question posée en haut de page, avec son champ.
- Tarif par essence et bibliothèque « Mes tarifs » repliés. Aucune fonction serveur changée.
- Tests : 300 OK (`tests-unitaires.txt`), exécution locale, PAS Docker.
