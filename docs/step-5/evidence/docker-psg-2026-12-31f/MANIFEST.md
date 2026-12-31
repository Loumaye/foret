# Docker run-psg de l'utilisateur (31/12/2026 à 16h18, heure de Paris) : PASS

Lancé par Loumaye sur le code e7cc8fd (lot G166 ; le module flore n'est PAS terminé).
439 tests OK (5 sautés, les mêmes qu'aux passages précédents : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-31f/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-31T15:18:35Z », « code : e7cc8fd », « Ran 439 tests in 47.888s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était propre et sur e7cc8fd. Le résultat n'a pas été collé dans la conversation par l'utilisateur.
- Les deux tests du lot ont tourné (`test_g165.G166Tests.test_ordre_des_especes_stable`, `test_page`).
- `main` est avancé sur e7cc8fd.

## Ce que ce passage ne valide pas

- L'aspect des écrans : regardé à part, en local (preuve `local-psg-g166-2026-12-31`).
- Le module flore n'est pas terminé ; les lectures du guide restent des lectures IA non vérifiées.
