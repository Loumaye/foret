# Lot G140 (29/12/2026) : carte de la gestion et fiche par unité — exécution LOCALE, PAS Docker

Nouvelle rubrique « Carte » dans « En application » (page seulement, aucune route ni donnée nouvelle).
- Chaque unité est colorée selon l'état de ce qui est écrit au programme et déclaré par l'utilisateur : en retard, à faire cette année, à venir, année non écrite, reporté ou abandonné, tout est déclaré fait, rien au programme. Ce sont des états de saisie, pas une règle forestière.
- Un clic ouvre la fiche de l'unité : programme, ventes, dépenses (devis à part), martelages, carnet, pièces jointes, inventaire relevé ou non.
- Une ligne du programme visant plusieurs unités compte dans chacune (même découpage que le reste de l'appli, `unitsOf`). Une ligne visant une parcelle entière ou une unité inconnue est comptée à part, sans être rattachée.
- Un montant non écrit n'est jamais compté comme zéro : « — » ou « n sans montant ».
- Relecture croisée : 3 relecteurs puis 3 vérificateurs, 15 constats confirmés, tous corrigés (liens des pièces jointes, lignes multi-unités, « tout est fait » avec des reports, ligne sans année, totaux avec montants manquants, clavier et focus, accords).
- Tests : `tests-unitaires.txt`, 342 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur sur une copie du dossier de la forêt (1440 px et 800 px). Non exercés à l'écran faute de données : ligne multi-unités, ligne sans année, unité sans contour, forêt sans carte.
- Empreintes : `empreintes.sha256`.
