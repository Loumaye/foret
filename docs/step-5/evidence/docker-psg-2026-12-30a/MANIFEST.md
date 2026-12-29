# Docker run-psg de l'utilisateur (neuvième passage, 30/12/2026 vers 0h25, heure de Paris) : PASS

Lancé par Loumaye sur le code c51154f (lot G145 : arbres verts ou secs au martelage et à l'inventaire, « Douglas sec » retiré).
361 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-30a/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-29T23:25:41Z » et « code : c51154f ». Le dossier de travail était propre et aucun lot n'était en cours d'écriture pendant le passage.
- `main` est avancé sur c51154f.
