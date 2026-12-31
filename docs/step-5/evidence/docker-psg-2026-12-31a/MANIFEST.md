# Docker run-psg de l'utilisateur (dix-huitième passage, 31/12/2026 vers 11h55, heure de Paris) : PASS

Lancé par Loumaye sur le code ff17710 (lot G157 : relectures IA à l'aveugle du guide montrées sous chaque élément de l'écran de relecture, en lecture seule, sans aucune coche ; le module flore n'est PAS terminé).
421 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-31a/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-31T10:55:25Z » et « code : ff17710 ». L'utilisateur n'a pas collé le résultat dans la conversation : il a été relu dans le journal, une fois le passage terminé (« Ran 421 tests in 49.741s », « OK (skipped=5) », « Statut run-psg : PASS »).
- Le test qui exécute la page sous node (`test_relectures_ia.PageTests.test_la_page_executee`) a bien tourné dans le conteneur : « ok », pas « sauté ».
- Rien n'a été écrit dans le dépôt pendant le passage (le dossier du journal a été vu à 11h53 ; les travaux en cours sur l'impression sont restés dans un dossier de travail hors dépôt jusqu'à la fin du journal).
- `main` est avancé sur ff17710.

## Ce que ce passage ne valide pas

- Les relectures IA elles-mêmes (fichiers de `data/`, hors Git) ne sont pas dans le conteneur : le passage valide le programme qui les montre, pas leur contenu. Elles restent des lectures IA non vérifiées, et aucune des 77 lectures du guide n'est cochée par l'utilisateur.
- Les corrections d'impression (bilan annuel, calendrier, état de la flore) ne sont pas dans ce code : elles viendront dans un lot suivant, avec leur propre passage.
