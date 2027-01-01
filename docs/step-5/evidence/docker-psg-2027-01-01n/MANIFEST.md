# Docker run-psg de l'utilisateur (01/01/2027 à 21h55, heure de Paris) : PASS

Lancé par l'utilisateur sur le code 5916b2b (lot G183 : correcteur automatique, rédaction de la rubrique 4.3, essences sous leur bon nom, propriétaire anonyme sur la garde et l'annexe 1).
541 tests OK (8 sautés : les 6 habituels et 2 tests de `test_g183` qui demandent Grammalecte, absent du conteneur). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01n/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`. Il ne contient aucun chemin du poste de l'utilisateur (vérifié).
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T20:55:17Z », « code : 5916b2b », « Ran 541 tests in 44.000s », « OK (skipped=8) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur 5916b2b.
- Les 8 tests de `test_g183` apparaissent dans le journal, sans échec ni erreur.
- `main` est avancé sur 5916b2b.

## Ce que ce passage ne valide pas

- Les corrections du correcteur avec Grammalecte ne sont testées qu'en local (Grammalecte absent du conteneur).
- Aucun forestier ni le CNPF n'a relu les textes produits.
