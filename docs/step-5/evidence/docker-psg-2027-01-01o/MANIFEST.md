# Docker run-psg de l'utilisateur (01/01/2027 à 22h11, heure de Paris) : PASS

Lancé par l'utilisateur sur le code f072095 (lot G184 : tableau des coupes simplifié, durée du PSG, rubrique 3.3).
543 tests OK (8 sautés : les mêmes qu'au passage précédent). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01o/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`. Il ne contient aucun chemin du poste de l'utilisateur (vérifié).
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T21:11:51Z », « code : f072095 », « Ran 543 tests in 49.846s », « OK (skipped=8) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur f072095.
- Les 10 tests de `test_g183` apparaissent dans le journal, sans échec ni erreur.
- `main` est avancé sur f072095.

## Ce que ce passage ne valide pas

- Le retrait des colonnes OLD et Observations du tableau des coupes et l'absence de répétition en 3.3 sont vérifiés en local sur les brouillons des deux forêts, sans test automatique dédié de la mise en page.
- La durée de 10 à 20 ans vient de la page du CNPF, qui ne cite pas d'article pour cette durée.
- Aucun forestier ni le CNPF n'a relu les textes produits.
