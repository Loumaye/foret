# Docker run-psg de l'utilisateur (01/01/2027 à 12h06, heure de Paris) : PASS

Lancé par Loumaye sur le code 12ef828 (lot G168 et sa suite ; le module flore n'est PAS terminé).
447 tests OK (5 sautés, les mêmes qu'aux passages précédents : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01a/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2027-01-01T11:06:35Z », « code : 12ef828 », « Ran 447 tests in 33.266s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était propre et sur 12ef828.
- Les six tests du lot ont tourné, « ok » (classe `test_g165.G168Tests`).
- `main` est avancé sur 12ef828.

## Ce que ce passage ne valide pas

- Le comportement des boutons à l'écran : essayé à part, en local (preuves `local-psg-g168-2026-12-31` et `local-psg-g168b-2027-01-01`, avec leurs limites).
- Le module flore n'est pas terminé ; les lectures du guide restent des lectures IA non vérifiées.
