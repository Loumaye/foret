# Docker run-psg de l'utilisateur (01/01/2027 à 17h26, heure de Paris) : PASS

Lancé par Loumaye sur le code a73effe (lot G178 : dernières coupes de natures différentes, régénération naturelle engagée au programme).
492 tests OK (5 sautés, comme aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01j/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T16:26:22Z », « code : a73effe », « Ran 492 tests in 35.414s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur a73effe.
- Les six tests du lot ont tourné (`test_g178`), sans échec ni erreur dans le journal.
- `main` est avancé sur a73effe.

## Ce que ce passage ne valide pas

- Aucun forestier n'a relu les propositions de coupes et travaux ; les règles appliquées sont les 39 règles du SRGS validées par Loumaye en décembre 2026.
- Les fiches Combes et bois d'entraînement, hors Git, ne sont pas dans le conteneur.
- Le lot G179 (arbres gardés en réserves après une coupe d'ensemencement) n'était pas dans le code testé.
