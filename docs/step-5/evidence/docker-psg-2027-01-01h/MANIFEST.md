# Docker run-psg de l'utilisateur (01/01/2027 à 14h57, heure de Paris) : PASS

Lancé par Loumaye sur le code da52422 (lot G175 : PSG Word allégé, tableaux regroupés, observations longues en notes, traces de travail hors du texte imprimé).
470 tests OK (5 sautés, comme aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01h/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T13:57:03Z », « code : da52422 », « Ran 470 tests in 43.053s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur da52422.
- Les quatre tests du lot ont tourné (`test_g175.AllegementG175`), sans échec ni erreur dans le journal.
- `main` est avancé sur da52422.

## Ce que ce passage ne valide pas

- Le nombre de pages (Combes 26 → 22, V2 14 → 13) a été mesuré en local avec Word sur le PC, sur des copies ; Word n'est pas dans le conteneur.
- La mise en page des tableaux regroupés n'a pas été relue par Loumaye : les deux Word allégés attendent sa relecture.
- Les longueurs qui viennent de réponses tapées dans la fiche (2.1, 4.3, 3.5 des Combes) ne sont pas traitées par ce lot.
