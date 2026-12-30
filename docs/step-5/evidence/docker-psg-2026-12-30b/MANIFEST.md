# Docker run-psg de l'utilisateur (dixième passage, 30/12/2026 vers 1h10, heure de Paris) : PASS

Lancé par Loumaye sur le code 9f6dbd2 (lot G146 : finitions du martelage et du carnet, bois sec dans les bilans et le tableau 4.3).
363 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-30b/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-30T00:09:24Z » et « code : 9f6dbd2 ». Le dossier de travail était propre : le lot suivant (page d'accueil) s'écrivait dans une copie hors du dépôt pendant le passage.
- `main` est avancé sur 9f6dbd2.
