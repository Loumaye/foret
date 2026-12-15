# Lot G102 — appli téléphone version 16, écran PC des placettes (15/12/2026) — exécution LOCALE, PAS Docker

Accord de l'utilisateur du 15/12/2026 (« vasy ») pour les points 11 à 13 proposés.

- 11. Photos envoyées à part : examiné puis écarté. Le PC remplace un relevé par sa copie la plus récente
  (`reception.store_synced`) et l'envoi par OneDrive ne confirme pas la réception : un relevé sans ses images pourrait
  faire perdre des photos sur le PC. À la place, « Vers le PC » affiche le poids du fichier à envoyer (essai : environ
  0,4 Mo pour une photo de 1 600 px très chargée).
- 12. Écran flore : toutes les espèces déjà notées sur le téléphone dans l'unité (et plus seulement celles du jour), avec
  leur date si ce n'est pas aujourd'hui ; un appui ouvre la correction.
- 13. Écran PC « Placettes relevées » : une placette gardée à zéro tige (`kept`, version 14) est marquée « zéro tige »
  dans la liste et « Placette à zéro tige, confirmée sur le terrain » dans le détail.
- Version 16, cache `psg-terrain-v16`.

Essai sur téléphone simulé avec le fichier du 15/12 (classes 95 à 115 présentes) : espèce notée le 10/12 affichée avec sa
date ; poids affiché. Tests : `tests-unitaires.txt` (291, OK). Aucune règle ni valeur ajoutée.
