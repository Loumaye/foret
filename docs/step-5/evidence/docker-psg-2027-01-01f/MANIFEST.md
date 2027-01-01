# Docker run-psg de l'utilisateur (01/01/2027 à 14h03, heure de Paris) : PASS

Lancé par Loumaye sur le code 97cf829 (lot G173 : flore, jeu d'écologie retenu des 291 fiches hors herbacées ; le module flore n'est PAS terminé).
462 tests OK (5 sautés, comme aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01f/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T13:03:22Z », « code : 97cf829 », « Ran 462 tests in 50.337s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur 97cf829.
- Le test du lot a tourné, « ok » (`test_flore_ref.FloreRefTests.test_ecology_ligneux_retenu`).
- `main` est avancé sur 97cf829.

## Ce que ce passage ne valide pas

- Les données de flore elles-mêmes : elles sont hors Git et absentes du conteneur ; les tests n'utilisent que des fichiers d'essai. Le jeu retenu n'a été contrôlé qu'en local, en lecture.
- Les deux lectures de l'écologie sont de l'assistant : aucune validation botanique ni humaine. Quatre noms restent à trancher par un botaniste.
- Le module flore n'est pas terminé.
