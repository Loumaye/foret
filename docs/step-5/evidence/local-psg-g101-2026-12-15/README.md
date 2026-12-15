# Lot G101 — appli téléphone version 15 et classes 95, 105, 115 (15/12/2026) — exécution LOCALE, PAS Docker

Décisions de l'utilisateur du 15/12/2026 (après l'analyse de la version 13) : ajouter les classes 95, 105 et 115 ;
points 7, 8, 9 et 10 acceptés ; point 6 laissé à mon choix.

- Classes de diamètre : `terrain.INV_CLASSES` = 5 à 120 cm de 5 en 5, sans trou (95, 105, 115 ajoutées). Fiche de
  placette imprimée et fichier du téléphone (refait le 15/12 depuis la fiche v53). Le calcul de `placettes_synthese.py`
  prend la classe comme diamètre, sans changement.
- 6. Photos : chaque image dans sa propre case du stockage du téléphone (`photo:<forêt>:<id>`) ; les relevés ne gardent
  que légende, position et unité, donc une lettre tapée ne réécrit plus toutes les images. Reprise automatique des
  photos des versions précédentes à l'ouverture de la forêt. L'envoi au PC remet les images (`photosOut`), format
  inchangé pour le PC.
- 7. Sondage à la tarière gardé à chaque saisie (`solbrouillon:<forêt>`), repris à la réouverture ; abandon confirmé.
- 8. Suppression immédiate avec « Annuler » pendant 7 s (relevés, flore) ; avertissement si un n° de placette est déjà pris.
- 9. GPS coupé sur « Relevés » et « Vers le PC » et quand l'appli passe en arrière-plan, relancé ailleurs.
- 10. Plus de `prompt()` : champ « Autre essence » dans l'écran placette ; formulaire « Relier au PC » dans « Vers le PC ».

Essai sur téléphone simulé (375 × 812, GPS simulé, paquet hors git) : reprise d'une photo ancienne, photo prise gardée
à part et remise à l'envoi, suppression puis annulation, GPS coupé puis relancé, avertissement de n° en double, autre
essence, brouillon de sondage repris après réouverture, liaison au PC par le formulaire. L'essai a trouvé un défaut
(variable `img` masquée dans `takePhoto` : aucune photo gardée), corrigé avant les tests.

Tests : `tests-unitaires.txt` (291, 1 échec : repère de test erroné « function photosOut », c'est une constante) ;
`tests-unitaires-2.txt` (291, OK) après correction du repère. Aucune règle ni valeur inventée.
