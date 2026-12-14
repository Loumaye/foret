# PSG-G92 et G93 (local, PAS Docker)

Demande de François du 14/12/2026 14h52 : « continue à améliorer le Word du PSG puis l appli en elle-même, prends toutes les décisions tout seul ».

Exécution locale : pas une validation Docker. 278 tests OK (`tests-unitaires.txt`).

- G92 (appli) : bouton « Refaire » sur le brouillon dans l écran Documents (`/api/refaire`, `Session.redo_draft`). Brouillon, notes et manifeste mis de côté sous « _avant-AAAAMMJJ-HHMM » (rien d effacé), puis brouillon produit de nouveau. Fichier ouvert (Word) : rien ne bouge (tout ou rien) et message « fermez-le puis cliquez de nouveau sur Refaire ».
- G93 (Word) : 2.2 sans les chiffres déjà dans le tableau des stations (température, pluie, gelées, jours chauds) ; une phrase pour les mois extrêmes, une pour les limites de la fiche.
