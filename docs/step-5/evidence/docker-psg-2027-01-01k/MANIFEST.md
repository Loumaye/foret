# Docker run-psg de l'utilisateur (01/01/2027 à 17h51, heure de Paris) : PASS

Lancé par Loumaye sur le code b666b54 (lot G180 : RTG et CBPS essayés de bout en bout ; le lot G179, commit 43bed0c, arbres gardés en réserves, est dans ce code).
502 tests OK (6 sautés : les 5 des passages précédents et `test_g180.FormTests.test_libelle_du_type`, le formulaire du CNPF étant hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01k/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T16:51:34Z », « code : b666b54 », « Ran 502 tests in 42.876s », « OK (skipped=6) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur b666b54.
- Les tests des deux lots ont tourné (`test_g178` pour G179, `test_g180`), sans échec ni erreur dans le journal.
- `main` est avancé sur b666b54.

## Ce que ce passage ne valide pas

- Le remplissage du formulaire du CNPF (type de peuplement en clair, croix Natura 2000) n'est pas testé dans le conteneur : vu en local seulement.
- Aucun forestier ni le CNPF n'a relu les règles du CBPS relevées (lecture IA) ; le texte en vigueur du Code forestier n'a pas été relu.
- Le lot G181 (CBPS et RTG dans « En transition » et « En application ») n'était pas dans le code testé.
