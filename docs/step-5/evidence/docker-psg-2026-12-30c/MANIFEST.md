# Docker run-psg de l'utilisateur (onzième passage, 30/12/2026 vers 12h15, heure de Paris) : PASS

Lancé par Loumaye sur le code ffe7934 (lot G147 : page d'accueil refaite d'après sa maquette, avec ses deux photos).
363 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-30c/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-30T11:13:59Z » et « code : ffe7934 ». Le dossier de travail était propre : le lot suivant (menu vert sur tous les écrans) s'écrivait dans une copie hors du dépôt pendant le passage.
- Résultat lu dans le journal, le passage ayant fini avant que Loumaye le recopie dans le fil.
- `main` est avancé sur ffe7934.
