# Docker run-psg de l'utilisateur (vingtième passage, 31/12/2026 à 14h44, heure de Paris) : PASS

Lancé par Loumaye sur la branche au commit 87107b3 (lots G162 et G163 : défauts graves et gênants de la visite des écrans ; le module flore n'est PAS terminé).
433 tests OK (5 sautés, les mêmes qu'au passage précédent : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-31c/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-31T13:44:18Z », « Ran 433 tests in 47.717s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu directement sur le disque, une fois le passage terminé.
- Le contrôle de syntaxe du script de la page (`test_g163.PageTests.test_syntaxe_du_script`) a tourné dans le conteneur : « ok », pas « sauté ».
- Rien n'a été écrit dans le dépôt pendant le passage.
- `main` est avancé sur 87107b3.

## Ce que ce passage ne valide pas

- L'aspect des écrans : regardé à part, en local, avec Edge (preuves `local-psg-g162-2026-12-31` et `local-psg-g163-2026-12-31`).
- Le module flore n'est pas terminé ; les lectures du guide restent des lectures IA non vérifiées.
