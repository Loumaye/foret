# Docker run-psg de l'utilisateur (01/01/2027 à 16h57, heure de Paris) : PASS

Lancé par Loumaye sur le code 2df0b41 (lot G177 : propositions de coupes et travaux relues sur les Combes et le bois d'entraînement).
486 tests OK (5 sautés, comme aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01i/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T15:57:33Z », « code : 2df0b41 », « Ran 486 tests in 50.002s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur 2df0b41.
- Les seize tests du lot ont tourné (`test_g177`), sans échec ni erreur dans le journal.
- `main` est avancé sur 2df0b41.

## Ce que ce passage ne valide pas

- Les règles appliquées sont les 39 règles du SRGS validées par Loumaye en décembre 2026 ; aucun forestier n'a relu les propositions de coupes et travaux.
- Les choix de gestion relevés par la relecture (dates de première éclaircie, coupes regroupées, itinéraires du bois d'entraînement) ont été appliqués ensuite dans les fiches Combes v51 et V2 v74, hors Git ; ils ne font pas partie de ce passage.
- Le lot G178 (dernières coupes de natures différentes, régénération naturelle engagée) n'était pas dans le code testé.
