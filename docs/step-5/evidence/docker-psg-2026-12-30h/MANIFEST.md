# Docker run-psg de l'utilisateur (seizième passage, 30/12/2026 vers 19h52, heure de Paris) : PASS

Lancé par Loumaye sur le code 8ee96d1 (lot G155 : écrans de rédaction reconstruits, onglets Documents et Bilans de la gestion).
387 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-30h/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-30T18:52:32Z » et « code : 8ee96d1 ». Résultat collé par l'utilisateur dans la conversation, et relu dans le journal. Rien n'a été écrit dans le dépôt pendant le passage (le travail suivant se fait dans une copie hors dépôt).
- `main` est avancé sur 8ee96d1.
