# Docker run-psg de l'utilisateur (quatorzième passage, 30/12/2026 vers 15h, heure de Paris) : PASS

Lancé par Loumaye sur le code c8dc35f (lot G153 : écrans de rédaction du PSG refaits dans le style de l'accueil).
363 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-30f/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-30T13:57:10Z » et « code : c8dc35f ». Résultat lu dans le journal ; l'utilisateur ne l'a pas collé dans la conversation. Rien n'a été écrit dans le dépôt pendant le passage (le guide PDF a été fabriqué hors du dépôt).
- `main` est avancé sur c8dc35f.
