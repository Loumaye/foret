# Docker run-psg de l'utilisateur (01/01/2027 à 18h42, heure de Paris) : PASS

Lancé par l'utilisateur sur le code 00c35e4 (lot G181 : CBPS et RTG dans « En transition » et « En application »).
512 tests OK (6 sautés : les mêmes qu'au passage précédent). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01l/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T17:42:05Z », « code : 00c35e4 », « Ran 512 tests in 51.501s », « OK (skipped=6) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur 00c35e4.
- Les dix tests de `test_g181` ont tourné, sans échec ni erreur dans le journal (quatre avertissements « ResourceWarning : unclosed file » dans ce fichier de test).
- `main` est avancé sur 00c35e4.

## Ce que ce passage ne valide pas

- Le remplissage du formulaire du CNPF n'est pas testé dans le conteneur (formulaire hors Git) : vu en local seulement.
- Aucun forestier ni le CNPF n'a relu les règles du CBPS et du RTG relevées (lecture IA).
