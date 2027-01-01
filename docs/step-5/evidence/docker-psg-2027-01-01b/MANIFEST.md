# Docker run-psg de l'utilisateur (01/01/2027 à 12h23, heure de Paris) : PASS

Lancé par Loumaye sur le code 2901c4a (lot G169 ; le module flore n'est PAS terminé).
454 tests OK (5 sautés, les mêmes qu'aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01b/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2027-01-01T11:23:21Z », « code : 2901c4a », « Ran 454 tests in 33.422s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était propre et sur 2901c4a.
- Les sept tests du lot ont tourné, « ok » (`test_g169`).
- `main` est avancé sur 2901c4a.

## Ce que ce passage ne valide pas

- Les parcours à l'écran (« Faire mon PSG », « Nouveau PSG », import du téléphone) : essayés à part, en local, sur une copie jetable (preuve `local-psg-g169-2027-01-01`, avec ses limites).
- L'étape « Enjeux réglementaires » n'a pas été vue réussie : le site Géorisques était en maintenance ce jour-là.
- Le module flore n'est pas terminé ; les lectures du guide restent des lectures IA non vérifiées.
